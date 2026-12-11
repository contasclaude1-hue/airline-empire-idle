class_name AgentBase
extends CharacterBody3D
## Base de todos os agentes (passageiros, pilotos, mecânicos e funcionários).
## Move-se até um destino e desvia/para brevemente ao encontrar outro agente perto.

signal chegou_ao_destino()
signal colisao_evitada(outro: Node3D)

@export var velocidade: float = 3.0 # Metros por segundo.
@export var raio_colisao: float = 1.0 # Distância mínima para outro agente.
@export var distancia_chegada: float = 0.3 # Perto o bastante para considerar que chegou.

var destino: Vector3 = Vector3.ZERO
var tem_destino: bool = false
var esta_movendo: bool = false
var em_pausa_colisao: bool = false

# Desvio temporário quando há outro agente no caminho.
var _tempo_pausa: float = 0.0
var _desvio: Vector3 = Vector3.ZERO
var _tempo_desvio: float = 0.0


func _ready() -> void:
	add_to_group("agentes")


func _physics_process(delta: float) -> void:
	if not tem_destino:
		velocity = Vector3.ZERO
		esta_movendo = false
		return
	if _tempo_pausa > 0.0:
		# Pausa breve por colisão: fica parado e conta o tempo.
		_tempo_pausa -= delta
		velocity = Vector3.ZERO
		esta_movendo = false
		move_and_slide()
		return
	var para_destino := destino - global_position
	para_destino.y = 0.0
	var distancia := para_destino.length()
	if distancia <= distancia_chegada:
		tem_destino = false
		esta_movendo = false
		velocity = Vector3.ZERO
		chegou_ao_destino.emit()
		return
	var direcao := para_destino.normalized()
	# Prevenção de colisão: procura outro agente do grupo "agentes" muito perto.
	var outro_perto := _agente_mais_proximo()
	if outro_perto != null:
		var distancia_outro := global_position.distance_to(outro_perto.global_position)
		if distancia_outro < raio_colisao:
			# Se o outro também está parado perto, espera um pouco; senão, desvia de lado.
			if _tempo_desvio <= 0.0:
				_desvio = Vector3(-direcao.z, 0.0, direcao.x)
				_tempo_desvio = 0.6
				_tempo_pausa = 0.4
				colisao_evitada.emit(outro_perto)
			_tempo_desvio -= delta
			direcao = (direcao + _desvio * 0.8).normalized()
	else:
		_tempo_desvio = 0.0
	velocity = direcao * velocidade
	esta_movendo = true
	move_and_slide()
	# Vira o corpo na direção do movimento.
	if velocity.length_squared() > 0.01:
		var alvo_olhar := global_position + Vector3(velocity.x, 0.0, velocity.z).normalized()
		look_at(alvo_olhar, Vector3.UP)


## Define um destino no chão (mantém a altura atual) e começa a andar até ele.
func mover_para(novo_destino: Vector3) -> void:
	destino = Vector3(novo_destino.x, global_position.y, novo_destino.z)
	tem_destino = true
	_tempo_pausa = 0.0


## Para imediatamente onde está, cancelando o destino atual.
func parar() -> void:
	tem_destino = false
	esta_movendo = false
	velocity = Vector3.ZERO


## Agente do grupo "agentes" mais próximo de mim (ignorando a mim mesmo).
func _agente_mais_proximo() -> Node3D:
	var mais_proximo: Node3D = null
	var menor_distancia := raio_colisao * 2.0
	for agente in get_tree().get_nodes_in_group("agentes"):
		if agente == self:
			continue
		if not (agente is Node3D):
			continue
		var d := global_position.distance_to((agente as Node3D).global_position)
		if d < menor_distancia:
			menor_distancia = d
			mais_proximo = agente as Node3D
	return mais_proximo
