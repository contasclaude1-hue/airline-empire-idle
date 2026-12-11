class_name Mechanic
extends AgentBase
## Mecânico: vai até a aeronave e repara a condição dela ao longo do tempo, até 100%.

signal reparo_iniciado(aeronave: Aircraft)
signal reparo_concluido(aeronave: Aircraft)

@export var taxa_reparo: float = 8.0 # Pontos de condição reparados por segundo.
@export var distancia_reparo: float = 2.5 # Distância máxima para reparar.

var aeronave_alvo: Aircraft = null
var reparando: bool = false


func _ready() -> void:
	super._ready()
	chegou_ao_destino.connect(_ao_chegar)


func _process(delta: float) -> void:
	if not reparando or aeronave_alvo == null:
		return
	if not is_instance_valid(aeronave_alvo):
		_cancelar_reparo()
		return
	# Só repara quando está perto o bastante da aeronave.
	if global_position.distance_to(aeronave_alvo.global_position) > distancia_reparo:
		return
	aeronave_alvo.reparar(taxa_reparo * delta)
	if aeronave_alvo.condicao >= 100.0:
		var concluida := aeronave_alvo
		_cancelar_reparo()
		reparo_concluido.emit(concluida)


## Vai até a aeronave e começa o reparo ao chegar. Falha se ela já está em 100%.
func ir_reparar(aeronave: Aircraft) -> bool:
	if aeronave == null:
		return false
	if aeronave.condicao >= 100.0:
		return false
	aeronave_alvo = aeronave
	reparando = false
	aeronave.estado = Aircraft.Estado.MANUTENCAO
	mover_para(aeronave.global_position)
	return true


func _ao_chegar() -> void:
	if aeronave_alvo != null:
		reparando = true
		reparo_iniciado.emit(aeronave_alvo)


func _cancelar_reparo() -> void:
	reparando = false
	if aeronave_alvo != null and is_instance_valid(aeronave_alvo):
		if aeronave_alvo.estado == Aircraft.Estado.MANUTENCAO:
			aeronave_alvo.estado = Aircraft.Estado.ESTACIONADA
	aeronave_alvo = null


## Cancela o reparo em andamento e volta a ficar livre.
func cancelar_reparo() -> void:
	_cancelar_reparo()
	parar()
