class_name AircraftData
extends RefCounted
## Dados de um modelo de aeronave: capacidade, desempenho e custos.
## Não é um nó de cena — é apenas um objeto de dados (RefCounted).

# Categorias válidas.
const CATEGORIA_TURBOELICE: String = "Turboelice"
const CATEGORIA_JATO_REGIONAL: String = "JatoRegional"
const CATEGORIA_JATO_MEDIO: String = "JatoMedio"
const CATEGORIA_WIDEBODY: String = "Widebody"

# Identificação e categoria.
var id: String = ""
var nome: String = ""
var categoria: String = CATEGORIA_TURBOELICE

# Desempenho.
var capacidade_passageiros: int = 0
var velocidade_kmh: float = 0.0
var alcance_km: float = 0.0

# Economia.
var custo_compra: float = 0.0
var custo_operacao_por_voo: float = 0.0
var consumo_combustivel: float = 0.0 # Litros por quilômetro.


## Cria um AircraftData a partir de um dicionário (ex.: linha de res://data/aircraft.json).
static func from_dict(d: Dictionary) -> AircraftData:
	var aeronave := AircraftData.new()
	aeronave.id = str(d.get("id", ""))
	aeronave.nome = str(d.get("nome", ""))
	aeronave.categoria = str(d.get("categoria", CATEGORIA_TURBOELICE))
	aeronave.capacidade_passageiros = int(d.get("capacidade_passageiros", 0))
	aeronave.velocidade_kmh = float(d.get("velocidade_kmh", 0.0))
	aeronave.alcance_km = float(d.get("alcance_km", 0.0))
	aeronave.custo_compra = float(d.get("custo_compra", 0.0))
	aeronave.custo_operacao_por_voo = float(d.get("custo_operacao_por_voo", 0.0))
	aeronave.consumo_combustivel = float(d.get("consumo_combustivel", 0.0))
	return aeronave


## Converte os dados de volta para dicionário (para salvar o progresso).
func to_dict() -> Dictionary:
	return {
		"id": id,
		"nome": nome,
		"categoria": categoria,
		"capacidade_passageiros": capacidade_passageiros,
		"velocidade_kmh": velocidade_kmh,
		"alcance_km": alcance_km,
		"custo_compra": custo_compra,
		"custo_operacao_por_voo": custo_operacao_por_voo,
		"consumo_combustivel": consumo_combustivel,
	}


## Verdadeiro se a aeronave consegue voar a distância informada (com 10% de margem).
func alcanca_distancia(distancia_km: float) -> bool:
	return distancia_km > 0.0 and distancia_km <= alcance_km * 0.9


## Tempo de voo em minutos para a distância, incluindo 30 min de solo.
func tempo_voo_minutos(distancia_km: float) -> float:
	if velocidade_kmh <= 0.0 or distancia_km <= 0.0:
		return 0.0
	return (distancia_km / velocidade_kmh) * 60.0 + 30.0


## Litros de combustível necessários para a distância (com 10% de reserva).
func combustivel_necessario(distancia_km: float) -> float:
	if distancia_km <= 0.0:
		return 0.0
	return distancia_km * consumo_combustivel * 1.1


## Custo total de um voo nessa distância: operação fixa + combustível.
func custo_voo(distancia_km: float, preco_combustivel_por_litro: float = 5.0) -> float:
	return custo_operacao_por_voo + combustivel_necessario(distancia_km) * preco_combustivel_por_litro
