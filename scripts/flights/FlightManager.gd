class_name FlightManager
extends Node
## Gerencia os voos: criação, progresso em tempo real, conclusão com receita e cancelamento.

signal voo_criado(voo: Dictionary)
signal voo_concluido(voo: Dictionary, receita: float)
signal voo_cancelado(voo: Dictionary)
signal voo_falhou(motivo: String)

# Multiplicador de receita por ocupação: voo cheio paga 20% a mais.
const BONUS_OCUPACAO_CHEIA: float = 1.2

@export var preco_padrao_por_passageiro: float = 250.0
# Em segundos de jogo, quanto dura 1 minuto de voo (acelera o tempo idle).
@export var segundos_por_minuto_voo: float = 1.0

var voos_ativos: Array[Dictionary] = []
var voos_concluidos: Array[Dictionary] = []
var receita_total: float = 0.0
var _proximo_id: int = 1


func _process(delta: float) -> void:
	# Avança os voos ativos e conclui os que chegaram ao destino.
	for voo in voos_ativos.duplicate():
		voo["tempo_restante"] = float(voo["tempo_restante"]) - delta
		if float(voo["tempo_restante"]) <= 0.0:
			concluir_voo(int(voo["id"]))


## Cria um voo. A aeronave precisa alcançar a distância e ter assentos suficientes.
## Retorna o dicionário do voo, ou um dicionário vazio se não foi possível criar.
func criar_voo(origem: AirportData, destino: AirportData, aeronave: Aircraft, passageiros: int, preco_por_passageiro: float = -1.0) -> Dictionary:
	if origem == null or destino == null or aeronave == null:
		voo_falhou.emit("Origem, destino ou aeronave inválidos.")
		return {}
	if origem.id == destino.id:
		voo_falhou.emit("Origem e destino são o mesmo aeroporto.")
		return {}
	if passageiros <= 0:
		voo_falhou.emit("O voo precisa de ao menos 1 passageiro.")
		return {}
	var distancia := origem.distancia_ate(destino)
	if not aeronave.pode_voar(distancia):
		voo_falhou.emit("A aeronave não alcança essa distância ou está sem combustível.")
		return {}
	var capacidade := 0
	if aeronave.dados != null:
		capacidade = aeronave.dados.capacidade_passageiros
	if capacidade > 0 and passageiros > capacidade:
		voo_falhou.emit("Passageiros acima da capacidade da aeronave.")
		return {}
	var preco := preco_por_passageiro
	if preco < 0.0:
		preco = preco_padrao_por_passageiro
	var custo := 0.0
	if aeronave.dados != null:
		custo = aeronave.dados.custo_voo(distancia)
	var duracao_min := 30.0
	if aeronave.dados != null:
		duracao_min = aeronave.dados.tempo_voo_minutos(distancia)
	var voo := {
		"id": _proximo_id,
		"origem": origem.codigo_iata,
		"destino": destino.codigo_iata,
		"distancia_km": distancia,
		"aeronave_id": aeronave.dados.id if aeronave.dados != null else "",
		"passageiros": passageiros,
		"capacidade": capacidade,
		"preco_por_passageiro": preco,
		"custo": custo,
		"duracao_minutos": duracao_min,
		"tempo_restante": duracao_min * segundos_por_minuto_voo,
		"estado": "em_voo",
	}
	_proximo_id += 1
	voos_ativos.append(voo)
	# A aeronave consome o combustível do voo e sofre desgaste.
	if aeronave.dados != null:
		aeronave.consumir_combustivel(aeronave.dados.combustivel_necessario(distancia))
		aeronave.aplicar_desgaste_voo(distancia)
	voo_criado.emit(voo)
	return voo


## Conclui um voo pagando a receita: passageiros * preço * multiplicador - custo.
## Retorna a receita líquida, ou 0.0 se o voo não foi encontrado.
func concluir_voo(id: int) -> float:
	for i in range(voos_ativos.size()):
		if int(voos_ativos[i]["id"]) == id:
			var voo: Dictionary = voos_ativos[i]
			voos_ativos.remove_at(i)
			var receita := calcular_receita(voo)
			voo["estado"] = "concluido"
			voo["receita"] = receita
			voos_concluidos.append(voo)
			receita_total += receita
			voo_concluido.emit(voo, receita)
			return receita
	return 0.0


## Receita líquida de um voo: bilhetes menos o custo operacional.
func calcular_receita(voo: Dictionary) -> float:
	var passageiros := int(voo.get("passageiros", 0))
	var preco := float(voo.get("preco_por_passageiro", 0.0))
	var custo := float(voo.get("custo", 0.0))
	var capacidade := int(voo.get("capacidade", 0))
	var multiplicador := 1.0
	# Voo lotado (100% de ocupação) rende um bônus de 20%.
	if capacidade > 0 and passageiros >= capacidade:
		multiplicador = BONUS_OCUPACAO_CHEIA
	return float(passageiros) * preco * multiplicador - custo


## Cancela um voo ativo. Retorna verdadeiro se encontrou o voo.
func cancelar_voo(id: int) -> bool:
	for i in range(voos_ativos.size()):
		if int(voos_ativos[i]["id"]) == id:
			var voo: Dictionary = voos_ativos[i]
			voos_ativos.remove_at(i)
			voo["estado"] = "cancelado"
			voo_cancelado.emit(voo)
			return true
	return false


## Busca um voo ativo pelo id, ou um dicionário vazio se não existir.
func obter_voo(id: int) -> Dictionary:
	for voo in voos_ativos:
		if int(voo["id"]) == id:
			return voo
	return {}
