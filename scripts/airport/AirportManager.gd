class_name AirportManager
extends Node
## Gerencia os aeroportos do jogador: desbloqueio, aeroporto ativo (hub) e melhorias.
## Carrega os dados de res://data/airports.json, com aeroportos padrão se o arquivo faltar.

signal aeroporto_desbloqueado(aeroporto: AirportData)
signal aeroporto_ativo_alterado(aeroporto: AirportData)
signal aeroporto_melhorado(aeroporto: AirportData)
signal desbloqueio_falhou(id: String, motivo: String)

const CAMINHO_DADOS: String = "res://data/airports.json"
const HUB_INICIAL: String = "GRU"

# Economia do jogador (o jogo principal debita/credita aqui).
@export var dinheiro: float = 10000.0
@export var nivel_jogador: int = 1

# Todos os aeroportos conhecidos, por id.
var aeroportos: Dictionary = {}
# Ids dos aeroportos já desbloqueados.
var desbloqueados: Array[String] = []
# Aeroporto ativo (hub) atual.
var aeroporto_ativo: AirportData = null


func _ready() -> void:
	carregar_aeroportos()
	# O hub inicial já começa desbloqueado.
	if aeroportos.has(HUB_INICIAL):
		desbloqueados.append(HUB_INICIAL)
		aeroporto_ativo = aeroportos[HUB_INICIAL]


## Carrega res://data/airports.json; sem o arquivo, usa aeroportos padrão.
func carregar_aeroportos() -> void:
	aeroportos.clear()
	if FileAccess.file_exists(CAMINHO_DADOS):
		var arquivo := FileAccess.open(CAMINHO_DADOS, FileAccess.READ)
		if arquivo != null:
			var texto := arquivo.get_as_text()
			var dados = JSON.parse_string(texto)
			if dados is Array:
				for item in dados:
					if item is Dictionary:
						var aeroporto := AirportData.from_dict(item)
						if aeroporto.id != "":
							aeroportos[aeroporto.id] = aeroporto
				return
	# Arquivo ausente ou inválido: aeroportos padrão para o jogo começar.
	_carregar_aeroportos_padrao()


func _carregar_aeroportos_padrao() -> void:
	var padroes: Array[Dictionary] = [
		{"id": "GRU", "nome": "Aeroporto Internacional de Guarulhos", "codigo_iata": "GRU", "cidade": "Guarulhos", "pais": "Brasil", "latitude": -23.4356, "longitude": -46.4731, "custo_desbloqueio": 0.0, "nivel": 1, "capacidade_passageiros": 500, "taxa_pouso": 1200.0},
		{"id": "CGH", "nome": "Aeroporto de Congonhas", "codigo_iata": "CGH", "cidade": "São Paulo", "pais": "Brasil", "latitude": -23.6261, "longitude": -46.6554, "custo_desbloqueio": 8000.0, "nivel": 1, "capacidade_passageiros": 350, "taxa_pouso": 900.0},
		{"id": "SDU", "nome": "Aeroporto Santos Dumont", "codigo_iata": "SDU", "cidade": "Rio de Janeiro", "pais": "Brasil", "latitude": -22.9100, "longitude": -43.1630, "custo_desbloqueio": 15000.0, "nivel": 1, "capacidade_passageiros": 400, "taxa_pouso": 1000.0},
		{"id": "BSB", "nome": "Aeroporto Internacional de Brasília", "codigo_iata": "BSB", "cidade": "Brasília", "pais": "Brasil", "latitude": -15.8711, "longitude": -47.9186, "custo_desbloqueio": 25000.0, "nivel": 1, "capacidade_passageiros": 450, "taxa_pouso": 1100.0},
	]
	for item in padroes:
		var aeroporto := AirportData.from_dict(item)
		aeroportos[aeroporto.id] = aeroporto


## Retorna o aeroporto pelo id, ou null se não existir.
func obter_aeroporto(id: String) -> AirportData:
	return aeroportos.get(id, null)


## Desbloqueia um aeroporto se houver dinheiro e nível mínimo (nível 1 por padrão).
## O nível mínimo exigido é 1 + (número de desbloqueados / 2).
func desbloquear_aeroporto(id: String) -> bool:
	var aeroporto := obter_aeroporto(id)
	if aeroporto == null:
		desbloqueio_falhou.emit(id, "Aeroporto não encontrado.")
		return false
	if desbloqueados.has(id):
		desbloqueio_falhou.emit(id, "Aeroporto já desbloqueado.")
		return false
	var nivel_minimo := 1 + desbloqueados.size() / 2
	if nivel_jogador < nivel_minimo:
		desbloqueio_falhou.emit(id, "Nível %d necessário (atual: %d)." % [nivel_minimo, nivel_jogador])
		return false
	if dinheiro < aeroporto.custo_desbloqueio:
		desbloqueio_falhou.emit(id, "Dinheiro insuficiente.")
		return false
	dinheiro -= aeroporto.custo_desbloqueio
	desbloqueados.append(id)
	aeroporto_desbloqueado.emit(aeroporto)
	return true


## Define o aeroporto ativo (hub). Só aceita aeroportos desbloqueados.
func definir_aeroporto_ativo(id: String) -> bool:
	if not desbloqueados.has(id):
		return false
	var aeroporto := obter_aeroporto(id)
	if aeroporto == null:
		return false
	aeroporto_ativo = aeroporto
	aeroporto_ativo_alterado.emit(aeroporto)
	return true


## Soma da capacidade de passageiros de todos os aeroportos desbloqueados.
func capacidade_total() -> int:
	var total := 0
	for id in desbloqueados:
		var aeroporto := obter_aeroporto(id)
		if aeroporto != null:
			total += aeroporto.capacidade_passageiros
	return total


## Soma da receita base por hora de todos os aeroportos desbloqueados.
func receita_base_por_hora() -> float:
	var total := 0.0
	for id in desbloqueados:
		var aeroporto := obter_aeroporto(id)
		if aeroporto != null:
			total += aeroporto.receita_base_por_hora()
	return total


## Melhora o aeroporto ativo, pagando o custo de melhoria.
func melhorar_aeroporto_ativo() -> bool:
	if aeroporto_ativo == null:
		return false
	var custo := aeroporto_ativo.custo_melhoria()
	if dinheiro < custo:
		return false
	dinheiro -= custo
	aeroporto_ativo.aplicar_melhoria()
	aeroporto_melhorado.emit(aeroporto_ativo)
	return true
