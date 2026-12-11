class_name RouteData
extends RefCounted
## Dados de uma rota entre dois aeroportos: distância, preço e tipo (nacional/internacional).

var id: String = ""
var origem_iata: String = ""
var destino_iata: String = ""
var distancia_km: float = 0.0
var preco_base_por_passageiro: float = 0.0
var nacional: bool = true


## Cria um RouteData a partir de um dicionário (ex.: linha de res://data/routes.json).
static func from_dict(d: Dictionary) -> RouteData:
	var rota := RouteData.new()
	rota.id = str(d.get("id", ""))
	rota.origem_iata = str(d.get("origem_iata", d.get("origem", "")))
	rota.destino_iata = str(d.get("destino_iata", d.get("destino", "")))
	rota.distancia_km = float(d.get("distancia_km", d.get("distancia", 0.0)))
	rota.preco_base_por_passageiro = float(d.get("preco_base_por_passageiro", d.get("preco_base", 0.0)))
	rota.nacional = bool(d.get("nacional", true))
	return rota


## Converte os dados de volta para dicionário (para salvar o progresso).
func to_dict() -> Dictionary:
	return {
		"id": id,
		"origem_iata": origem_iata,
		"destino_iata": destino_iata,
		"distancia_km": distancia_km,
		"preco_base_por_passageiro": preco_base_por_passageiro,
		"nacional": nacional,
	}


## Duração em minutos: tempo de voo + 30 min de solo (embarque/desembarque).
func duracao_minutos(velocidade_kmh: float) -> float:
	if velocidade_kmh <= 0.0 or distancia_km <= 0.0:
		return 30.0
	return (distancia_km / velocidade_kmh) * 60.0 + 30.0


## Preço total da rota para um número de passageiros.
func preco_total(passageiros: int) -> float:
	return float(maxi(passageiros, 0)) * preco_base_por_passageiro
