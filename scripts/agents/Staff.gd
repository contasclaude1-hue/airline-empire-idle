class_name Staff
extends AgentBase
## Funcionário do aeroporto: função, posto de trabalho e turno com contagem de horas.

enum Funcao { CHECK_IN, LIMPEZA, SEGURANCA, ATENDIMENTO }

signal turno_iniciado()
signal turno_encerrado(horas_trabalhadas: float)

@export var funcao: Funcao = Funcao.CHECK_IN
@export var duracao_turno_horas: float = 8.0
@export var posto_trabalho: Vector3 = Vector3.ZERO

var em_turno: bool = false
var horas_trabalhadas: float = 0.0
var turnos_concluidos: int = 0
var esta_no_posto: bool = false


func _ready() -> void:
	super._ready()
	chegou_ao_destino.connect(_ao_chegar)


func _process(delta: float) -> void:
	if not em_turno:
		return
	# Conta as horas de trabalho (tempo de jogo em segundos = horas de turno).
	horas_trabalhadas += delta
	if horas_trabalhadas >= duracao_turno_horas:
		encerrar_turno()


## Inicia o turno e vai até o posto de trabalho.
func iniciar_turno() -> void:
	if em_turno:
		return
	em_turno = true
	horas_trabalhadas = 0.0
	turno_iniciado.emit()
	mover_para(posto_trabalho)


func _ao_chegar() -> void:
	# Chegou ao posto: marca presença e permanece trabalhando até o fim do turno.
	esta_no_posto = true


## Encerra o turno, conta um turno concluído e zera as horas.
func encerrar_turno() -> void:
	if not em_turno:
		return
	em_turno = false
	esta_no_posto = false
	turnos_concluidos += 1
	parar()
	turno_encerrado.emit(horas_trabalhadas)
	horas_trabalhadas = 0.0


## Fração do turno já cumprida (0.0 a 1.0).
func progresso_turno() -> float:
	if duracao_turno_horas <= 0.0:
		return 0.0
	return clampf(horas_trabalhadas / duracao_turno_horas, 0.0, 1.0)


## Nome legível da função do funcionário.
func nome_funcao() -> String:
	match funcao:
		Funcao.CHECK_IN:
			return "Check-in"
		Funcao.LIMPEZA:
			return "Limpeza"
		Funcao.SEGURANCA:
			return "Segurança"
		Funcao.ATENDIMENTO:
			return "Atendimento"
	return "Desconhecida"
