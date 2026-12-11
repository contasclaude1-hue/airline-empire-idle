class_name Aircraft
extends Node3D
## Aeronave na cena 3D: estado, combustível, condição e movimento simples até um destino.

enum Estado { ESTACIONADA, TAXIANDO, DECOLANDO, VOANDO, POUSANDO, MANUTENCAO }

signal estado_alterado(novo_estado: Estado)
signal chegou_ao_destino()
signal combustivel_baixo(nivel_atual: float)

var dados: AircraftData = null
@export var estado: Estado = Estado.ESTACIONADA
@export var velocidade: float = 10.0 # Velocidade de movimento na cena (m/s).
@export var capacidade_combustivel: float = 5000.0 # Litros máximos do tanque.
@export var combustivel_atual: float = 5000.0 # Litros no tanque agora.
@export var condicao: float = 100.0 # Condição da aeronave, de 0 a 100.

# Movimento simples: a aeronave anda em linha reta até o destino.
var destino: Vector3 = Vector3.ZERO
var tem_destino: bool = false
var altitude_voo: float = 50.0
var consumo_por_segundo: float = 1.0 # Litros consumidos por segundo em voo.


func _ready() -> void:
	if dados != null:
		# Tanque proporcional ao consumo do modelo (autonomia mínima de 1 h de voo).
		capacidade_combustivel = maxf(dados.consumo_combustivel * dados.alcance_km, 1000.0)
		combustivel_atual = capacidade_combustivel


func _process(delta: float) -> void:
	if not tem_destino:
		return
	# Só se move nos estados de deslocamento.
	if estado != Estado.TAXIANDO and estado != Estado.DECOLANDO \
			and estado != Estado.VOANDO and estado != Estado.POUSANDO:
		return
	var alvo := destino
	if estado == Estado.VOANDO or estado == Estado.DECOLANDO:
		# Em voo, mantém a altitude de cruzeiro.
		alvo.y = altitude_voo
	elif estado == Estado.POUSANDO:
		# Na aproximação final, desce até o solo.
		alvo.y = 0.0
	var distancia := global_position.distance_to(alvo)
	var passo := velocidade * delta
	if distancia <= passo:
		global_position = alvo
		tem_destino = false
		_ao_chegar()
	else:
		global_position = global_position.move_toward(alvo, passo)
		# Olha na direção do movimento.
		var direcao := (alvo - global_position).normalized()
		if direcao.length_squared() > 0.001:
			look_at(global_position + direcao, Vector3.UP)
	# Consumo de combustível durante o voo.
	if estado == Estado.VOANDO or estado == Estado.DECOLANDO:
		consumir_combustivel(consumo_por_segundo * delta)


func _ao_chegar() -> void:
	match estado:
		Estado.DECOLANDO:
			_mudar_estado(Estado.VOANDO)
		Estado.POUSANDO:
			_mudar_estado(Estado.ESTACIONADA)
		Estado.TAXIANDO:
			_mudar_estado(Estado.ESTACIONADA)
	chegou_ao_destino.emit()


func _mudar_estado(novo_estado: Estado) -> void:
	if estado == novo_estado:
		return
	estado = novo_estado
	estado_alterado.emit(estado)


## Define um destino e começa a se mover até ele (só em estados de deslocamento).
func mover_para(novo_destino: Vector3) -> void:
	destino = novo_destino
	tem_destino = true


## Inicia o táxi até um ponto da pista. Falha se não estiver estacionada.
func taxiar(ponto_pista: Vector3) -> bool:
	if estado != Estado.ESTACIONADA:
		return false
	_mudar_estado(Estado.TAXIANDO)
	mover_para(ponto_pista)
	return true


## Decola em direção a um destino no ar. Exige combustível e condição mínima.
func decolar(destino_voo: Vector3) -> bool:
	if estado != Estado.ESTACIONADA and estado != Estado.TAXIANDO:
		return false
	if combustivel_atual <= 0.0 or condicao < 20.0:
		return false
	_mudar_estado(Estado.DECOLANDO)
	mover_para(destino_voo)
	return true


## Pousa em um ponto no solo. Só funciona durante o voo.
func pousar(ponto_pouso: Vector3) -> bool:
	if estado != Estado.VOANDO:
		return false
	_mudar_estado(Estado.POUSANDO)
	mover_para(ponto_pouso)
	return true


## Adiciona combustível até a capacidade. Retorna quantos litros entraram de fato.
func abastecer(litros: float) -> float:
	if litros <= 0.0:
		return 0.0
	var espaco := capacidade_combustivel - combustivel_atual
	var adicionado := minf(litros, maxi(espaco, 0.0))
	combustivel_atual += adicionado
	return adicionado


## Consome combustível; emite aviso quando fica abaixo de 10% do tanque.
func consumir_combustivel(litros: float) -> void:
	combustivel_atual = maxf(combustivel_atual - litros, 0.0)
	if combustivel_atual <= capacidade_combustivel * 0.1:
		combustivel_baixo.emit(combustivel_atual)


## Repara a condição da aeronave (até 100%). Retorna a condição atual.
func reparar(quantidade: float) -> float:
	condicao = clampf(condicao + quantidade, 0.0, 100.0)
	if condicao >= 100.0 and estado == Estado.MANUTENCAO:
		_mudar_estado(Estado.ESTACIONADA)
	return condicao


## Desgaste de um voo: perde condição proporcional à distância.
func aplicar_desgaste_voo(distancia_km: float) -> void:
	condicao = clampf(condicao - distancia_km * 0.005, 0.0, 100.0)


## Verdadeiro se pode voar a distância com o combustível e o alcance atuais.
func pode_voar(distancia_km: float) -> bool:
	if dados == null:
		return combustivel_atual > 0.0 and condicao >= 20.0
	if not dados.alcanca_distancia(distancia_km):
		return false
	return combustivel_atual >= dados.combustivel_necessario(distancia_km) and condicao >= 20.0
