class_name Passenger
extends AgentBase
## Passageiro: entra no terminal, passa pelo check-in, vai ao portão e embarca.

enum Estado { CHEGANDO, NA_FILA, EMBARCANDO, EMBARCADO }

signal embarcou()
signal entrou_na_fila(fila: int)

@export var estado: Estado = Estado.CHEGANDO
@export var tempo_checkin: float = 3.0 # Segundos parado na fila de check-in.

var terminal: Terminal = null
var fila_checkin: int = -1
var posicao_portao: Vector3 = Vector3.ZERO
var _tempo_na_fila: float = 0.0
var _etapa_portao: bool = false


func _ready() -> void:
	super._ready()
	chegou_ao_destino.connect(_ao_chegar)


## Começa o fluxo: anda até a entrada do terminal.
func ir_para_terminal(terminal_alvo: Terminal, entrada: Vector3) -> void:
	terminal = terminal_alvo
	estado = Estado.CHEGANDO
	_etapa_portao = false
	mover_para(entrada)


func _ao_chegar() -> void:
	match estado:
		Estado.CHEGANDO:
			# Chegou ao terminal: entra na menor fila de check-in.
			if terminal != null:
				fila_checkin = terminal.entrar_na_fila()
				estado = Estado.NA_FILA
				_tempo_na_fila = 0.0
				entrou_na_fila.emit(fila_checkin)
			else:
				estado = Estado.EMBARCANDO
		Estado.EMBARCANDO:
			# Chegou ao portão: embarque concluído.
			estado = Estado.EMBARCADO
			embarcou.emit()


func _physics_process(delta: float) -> void:
	# Na fila, conta o tempo de check-in parado; depois vai ao portão.
	if estado == Estado.NA_FILA:
		_tempo_na_fila += delta
		if _tempo_na_fila >= tempo_checkin:
			if terminal != null and fila_checkin >= 0:
				terminal.sair_da_fila(fila_checkin)
			estado = Estado.EMBARCANDO
			_etapa_portao = true
			mover_para(posicao_portao)
		return
	super._physics_process(delta)


## Define para qual portão o passageiro deve ir após o check-in.
func definir_portao(posicao: Vector3) -> void:
	posicao_portao = posicao


## Verdadeiro quando o passageiro já embarcou.
func esta_embarcado() -> bool:
	return estado == Estado.EMBARCADO
