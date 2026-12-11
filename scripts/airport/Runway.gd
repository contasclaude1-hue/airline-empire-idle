class_name Runway
extends Node3D
## Pista de pouso/decolagem: controla ocupação, nível e tempo de uso.

enum Estado { LIVRE, OCUPADA, MANUTENCAO }

signal estado_alterado(novo_estado: Estado)

@export var comprimento_metros: float = 3000.0
@export var nivel: int = 1
@export var estado: Estado = Estado.LIVRE

# Contagem de ocupação.
var tempo_ocupacao_atual: float = 0.0 # Segundos desde a ocupação atual.
var tempo_total_ocupacao: float = 0.0 # Segundos acumulados de ocupação.
var total_operacoes: int = 0 # Quantas vezes a pista foi ocupada.
var ocupada_por: String = "" # Identificador da aeronave/voo que ocupa a pista.


func _process(delta: float) -> void:
	# Conta o tempo enquanto a pista está ocupada.
	if estado == Estado.OCUPADA:
		tempo_ocupacao_atual += delta
		tempo_total_ocupacao += delta


## Ocupa a pista. Falha se já estiver ocupada ou em manutenção.
func ocupar(identificador: String = "") -> bool:
	if estado != Estado.LIVRE:
		return false
	estado = Estado.OCUPADA
	ocupada_por = identificador
	tempo_ocupacao_atual = 0.0
	total_operacoes += 1
	estado_alterado.emit(estado)
	return true


## Libera a pista após uma operação.
func liberar() -> void:
	if estado == Estado.OCUPADA:
		estado = Estado.LIVRE
		ocupada_por = ""
		tempo_ocupacao_atual = 0.0
		estado_alterado.emit(estado)


## Coloca a pista em manutenção (só se estiver livre) e libera ao terminar.
func iniciar_manutencao() -> bool:
	if estado != Estado.LIVRE:
		return false
	estado = Estado.MANUTENCAO
	estado_alterado.emit(estado)
	return true


func terminar_manutencao() -> void:
	if estado == Estado.MANUTENCAO:
		estado = Estado.LIVRE
		estado_alterado.emit(estado)


## Verdadeiro se a pista pode receber uma operação agora.
func esta_livre() -> bool:
	return estado == Estado.LIVRE


## Sobe o nível da pista: aumenta o comprimento em 300 m por nível.
func melhorar() -> void:
	nivel += 1
	comprimento_metros += 300.0
