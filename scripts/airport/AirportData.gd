class_name AirportData
extends RefCounted
## Dados de um aeroporto: identidade, custo, nível, capacidade e taxas.
## Não é um nó de cena — é apenas um objeto de dados (RefCounted).

# Identificação.
var id: String = ""
var nome: String = ""
var codigo_iata: String = ""
var cidade: String = ""
var pais: String = ""

# Posição geográfica (necessária para o cálculo de distância por Haversine).
var latitude: float = 0.0
var longitude: float = 0.0

# Progressão e economia.
var custo_desbloqueio: float = 0.0
var nivel: int = 1
var capacidade_passageiros: int = 0
var taxa_pouso: float = 0.0

# Constantes de progressão.
const CUSTO_MELHORIA_BASE: float = 5000.0
const FATOR_CUSTO_POR_NIVEL: float = 1.6
const RECEITA_POR_PASSAGEIRO_HORA: float = 0.45


## Cria um AirportData a partir de um dicionário (ex.: linha de res://data/airports.json).
static func from_dict(d: Dictionary) -> AirportData:
	var aeroporto := AirportData.new()
	aeroporto.id = str(d.get("id", ""))
	aeroporto.nome = str(d.get("nome", ""))
	aeroporto.codigo_iata = str(d.get("codigo_iata", d.get("iata", "")))
	aeroporto.cidade = str(d.get("cidade", ""))
	aeroporto.pais = str(d.get("pais", ""))
	aeroporto.latitude = float(d.get("latitude", 0.0))
	aeroporto.longitude = float(d.get("longitude", 0.0))
	aeroporto.custo_desbloqueio = float(d.get("custo_desbloqueio", 0.0))
	aeroporto.nivel = int(d.get("nivel", 1))
	aeroporto.capacidade_passageiros = int(d.get("capacidade_passageiros", 0))
	aeroporto.taxa_pouso = float(d.get("taxa_pouso", 0.0))
	return aeroporto


## Converte os dados de volta para dicionário (para salvar o progresso).
func to_dict() -> Dictionary:
	return {
		"id": id,
		"nome": nome,
		"codigo_iata": codigo_iata,
		"cidade": cidade,
		"pais": pais,
		"latitude": latitude,
		"longitude": longitude,
		"custo_desbloqueio": custo_desbloqueio,
		"nivel": nivel,
		"capacidade_passageiros": capacidade_passageiros,
		"taxa_pouso": taxa_pouso,
	}


## Receita base gerada por hora: capacidade x taxa por passageiro x nível.
func receita_base_por_hora() -> float:
	if capacidade_passageiros <= 0:
		return 0.0
	return float(capacidade_passageiros) * RECEITA_POR_PASSAGEIRO_HORA * float(nivel)


## Custo para subir um nível. Cresce exponencialmente com o nível atual.
func custo_melhoria() -> float:
	return CUSTO_MELHORIA_BASE * pow(FATOR_CUSTO_POR_NIVEL, float(nivel - 1))


## Aplica a melhoria: sobe o nível e aumenta a capacidade em 25%.
func aplicar_melhoria() -> void:
	nivel += 1
	capacidade_passageiros = int(round(float(capacidade_passageiros) * 1.25)) + 50


## Distância em quilômetros até outro aeroporto (fórmula de Haversine).
func distancia_ate(outro: AirportData) -> float:
	if outro == null:
		return 0.0
	var raio_terra_km := 6371.0
	var lat1 := deg_to_rad(latitude)
	var lat2 := deg_to_rad(outro.latitude)
	var dlat := deg_to_rad(outro.latitude - latitude)
	var dlon := deg_to_rad(outro.longitude - longitude)
	var a := sin(dlat / 2.0) * sin(dlat / 2.0) \
		+ cos(lat1) * cos(lat2) * sin(dlon / 2.0) * sin(dlon / 2.0)
	var c := 2.0 * atan2(sqrt(a), sqrt(1.0 - a))
	return raio_terra_km * c
