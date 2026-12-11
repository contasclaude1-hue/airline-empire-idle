class_name FuelStation
extends Node3D
## Posto de combustível: tanque com nível, preço por litro e abastecimento de aeronaves.

signal abastecimento_concluido(aeronave: Aircraft, litros: float, custo: float)
signal tanque_vazio()
signal tanque_reabastecido(nivel_atual: float)

@export var capacidade_tanque: float = 10000.0 # Litros máximos do tanque.
@export var nivel_tanque: float = 10000.0 # Litros disponíveis agora.
@export var preco_por_litro: float = 5.0
@export var vazao_litros_por_segundo: float = 50.0 # Velocidade de abastecimento.

var litros_vendidos_total: float = 0.0
var receita_total: float = 0.0
# Tempo (s) do último abastecimento, calculado a partir da vazão.
var ultimo_tempo_abastecimento: float = 0.0


## Abastece uma aeronave até o tanque cheio (ou até o combustível acabar).
## Retorna o custo total; retorna 0.0 se não foi possível abastecer.
## O tempo é simulado a partir da vazão (litros / vazão = segundos de operação).
func abastecer(aeronave: Aircraft) -> float:
	if aeronave == null:
		return 0.0
	if nivel_tanque <= 0.0:
		tanque_vazio.emit()
		return 0.0
	var espaco_livre := aeronave.capacidade_combustivel - aeronave.combustivel_atual
	if espaco_livre <= 0.0:
		return 0.0
	var litros := minf(espaco_livre, nivel_tanque)
	var custo := litros * preco_por_litro
	# Tempo necessário (em segundos) para bombear essa quantidade.
	var tempo_segundos := litros / vazao_litros_por_segundo
	aeronave.abastecer(litros)
	nivel_tanque -= litros
	litros_vendidos_total += litros
	receita_total += custo
	abastecimento_concluido.emit(aeronave, litros, custo)
	# Registra o tempo da operação para a interface (ex.: animação da bomba).
	ultimo_tempo_abastecimento = tempo_segundos
	if nivel_tanque <= 0.0:
		tanque_vazio.emit()
	return custo


## Repõe o tanque da estação até a capacidade máxima.
func reabastecer_tanque() -> void:
	nivel_tanque = capacidade_tanque
	tanque_reabastecido.emit(nivel_tanque)


## Fração do tanque restante (0.0 a 1.0).
func fracao_tanque() -> float:
	if capacidade_tanque <= 0.0:
		return 0.0
	return clampf(nivel_tanque / capacidade_tanque, 0.0, 1.0)
