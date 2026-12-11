class_name Terminal
extends Node3D
## Terminal de passageiros: capacidade simultânea, filas de check-in e embarque.

signal passageiros_admitidos(quantidade: int)
signal passageiros_removidos(quantidade: int)
signal terminal_cheio()
signal terminal_melhorado(novo_nivel: int)

@export var nivel: int = 1
@export var capacidade_simultanea: int = 100
@export var taxa_embarque: float = 2.0 # Passageiros embarcados por segundo.
@export var numero_filas_checkin: int = 3

# Estado atual.
var passageiros_atuais: int = 0
var passageiros_embarcados_total: int = 0
var filas_checkin: Array[int] = [] # Passageiros esperando em cada fila.
var fila_embarque: int = 0 # Passageiros aguardando embarque no portão.


func _ready() -> void:
	filas_checkin.resize(numero_filas_checkin)
	filas_checkin.fill(0)


func _process(delta: float) -> void:
	# Embarca passageiros do portão ao longo do tempo, respeitando a taxa.
	if fila_embarque > 0 and passageiros_atuais > 0:
		var embarcados := int(taxa_embarque * delta)
		# Garante ao menos 1 embarcado por segundo quando há fila.
		if embarcados < 1 and taxa_embarque > 0.0:
			embarcados = 1
		embarcados = mini(embarcados, mini(fila_embarque, passageiros_atuais))
		fila_embarque -= embarcados
		passageiros_atuais -= embarcados
		passageiros_embarcados_total += embarcados


## Índice da fila de check-in com menos passageiros.
func menor_fila() -> int:
	var menor_indice := 0
	for i in range(filas_checkin.size()):
		if filas_checkin[i] < filas_checkin[menor_indice]:
			menor_indice = i
	return menor_indice


## Coloca um passageiro na menor fila de check-in. Retorna a fila escolhida.
func entrar_na_fila() -> int:
	var fila := menor_fila()
	filas_checkin[fila] += 1
	return fila


## Retira um passageiro de uma fila (após o check-in) e o envia ao portão.
func sair_da_fila(fila: int) -> bool:
	if fila < 0 or fila >= filas_checkin.size():
		return false
	if filas_checkin[fila] <= 0:
		return false
	filas_checkin[fila] -= 1
	fila_embarque += 1
	return true


## Admite passageiros no terminal, até a capacidade. Retorna quantos entraram.
func admitir_passageiros(n: int) -> int:
	if n <= 0:
		return 0
	var espaco_livre := capacidade_simultanea - passageiros_atuais
	var admitidos := mini(n, maxi(espaco_livre, 0))
	passageiros_atuais += admitidos
	passageiros_admitidos.emit(admitidos)
	if admitidos < n:
		terminal_cheio.emit()
	return admitidos


## Remove passageiros do terminal (desistência ou saída). Retorna quantos saíram.
func remover_passageiros(n: int) -> int:
	if n <= 0:
		return 0
	var removidos := mini(n, passageiros_atuais)
	passageiros_atuais -= removidos
	# A fila de embarque não pode ser maior que os passageiros restantes.
	fila_embarque = mini(fila_embarque, passageiros_atuais)
	passageiros_removidos.emit(removidos)
	return removidos


## Total de pessoas esperando nas filas de check-in.
func total_na_fila() -> int:
	var total := 0
	for quantidade in filas_checkin:
		total += quantidade
	return total


## Sobe o nível: +50% de capacidade, +1 fila e +0,5 na taxa de embarque.
func upgrade() -> void:
	nivel += 1
	capacidade_simultanea = int(round(float(capacidade_simultanea) * 1.5))
	numero_filas_checkin += 1
	filas_checkin.append(0)
	taxa_embarque += 0.5
	terminal_melhorado.emit(nivel)
