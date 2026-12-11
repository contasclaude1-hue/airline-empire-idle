class_name Pilot
extends AgentBase
## Piloto: descansa para recuperar horas, vai até a aeronave e fica pronto para voar.

enum Estado { DESCANSANDO, A_CAMINHO, PRONTO }

signal ficou_pronto()
signal descanso_recuperado(horas: float)

@export var estado: Estado = Estado.DESCANSANDO
@export var horas_descanso: float = 12.0 # Horas de descanso disponíveis.
@export var horas_descanso_maximas: float = 12.0
@export var taxa_recuperacao: float = 1.0 # Horas recuperadas por hora de descanso.
@export var horas_minimas_para_voar: float = 8.0

var aeronave_designada: Aircraft = null


func _ready() -> void:
	super._ready()
	chegou_ao_destino.connect(_ao_chegar)


func _process(delta: float) -> void:
	# Descansando, recupera as horas de descanso ao longo do tempo.
	if estado == Estado.DESCANSANDO and horas_descanso < horas_descanso_maximas:
		horas_descanso = minf(horas_descanso + taxa_recuperacao * delta, horas_descanso_maximas)
		descanso_recuperado.emit(horas_descanso)


## Começa o descanso (recupera horas até o máximo).
func descansar() -> void:
	estado = Estado.DESCANSANDO
	aeronave_designada = null
	parar()


## Vai até a aeronave designada para assumir o voo.
func ir_para_aeronave(aeronave: Aircraft) -> bool:
	if aeronave == null:
		return false
	if not pode_voar():
		return false
	aeronave_designada = aeronave
	estado = Estado.A_CAMINHO
	mover_para(aeronave.global_position)
	return true


func _ao_chegar() -> void:
	if estado == Estado.A_CAMINHO:
		estado = Estado.PRONTO
		ficou_pronto.emit()


## Consome horas de descanso por um voo. Retorna falso se não houver horas suficientes.
func consumir_horas_voo(horas_voo: float) -> bool:
	if horas_descanso < horas_voo:
		return false
	horas_descanso -= horas_voo
	return true


## Verdadeiro se tem descanso suficiente para assumir um voo.
func pode_voar() -> bool:
	return horas_descanso >= horas_minimas_para_voar


## Verdadeiro quando está pronto na aeronave.
func esta_pronto() -> bool:
	return estado == Estado.PRONTO
