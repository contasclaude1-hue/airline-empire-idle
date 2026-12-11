class_name Hangar
extends Node3D
## Hangar: estaciona aeronaves e faz manutenção progressiva nelas.

signal aeronave_estacionada(aeronave: Aircraft)
signal aeronave_retirada(aeronave: Aircraft)
signal manutencao_concluida(aeronave: Aircraft)

@export var vagas: int = 2
@export var taxa_manutencao: float = 5.0 # Pontos de condição recuperados por segundo.

var aeronaves: Array[Aircraft] = []
var em_manutencao: Array[Aircraft] = []


func _process(delta: float) -> void:
	# Repara progressivamente cada aeronave em manutenção até 100% de condição.
	for aeronave in em_manutencao.duplicate():
		if aeronave == null or not is_instance_valid(aeronave):
			em_manutencao.erase(aeronave)
			continue
		aeronave.reparar(taxa_manutencao * delta)
		if aeronave.condicao >= 100.0:
			em_manutencao.erase(aeronave)
			manutencao_concluida.emit(aeronave)


## Estaciona uma aeronave se houver vaga livre. Falha se estiver cheio.
func estacionar(aeronave: Aircraft) -> bool:
	if aeronave == null:
		return false
	if aeronaves.has(aeronave):
		return false
	if aeronaves.size() >= vagas:
		return false
	aeronaves.append(aeronave)
	aeronave.estado = Aircraft.Estado.ESTACIONADA
	aeronave_estacionada.emit(aeronave)
	return true


## Retira uma aeronave do hangar. Falha se ela não estiver aqui.
func retirar(aeronave: Aircraft) -> bool:
	if aeronave == null:
		return false
	if not aeronaves.has(aeronave):
		return false
	aeronaves.erase(aeronave)
	em_manutencao.erase(aeronave)
	aeronave_retirada.emit(aeronave)
	return true


## Inicia a manutenção de uma aeronave estacionada (condição sobe até 100%).
func iniciar_manutencao(aeronave: Aircraft) -> bool:
	if aeronave == null:
		return false
	if not aeronaves.has(aeronave):
		return false
	if aeronave.condicao >= 100.0:
		return false
	if em_manutencao.has(aeronave):
		return false
	aeronave.estado = Aircraft.Estado.MANUTENCAO
	em_manutencao.append(aeronave)
	return true


## Número de vagas livres no momento.
func vagas_livres() -> int:
	return maxi(vagas - aeronaves.size(), 0)


## Verdadeiro se o hangar está cheio.
func esta_cheio() -> bool:
	return aeronaves.size() >= vagas
