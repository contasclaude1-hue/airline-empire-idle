extends Control
class_name AirportPanel
## Painel do aeroporto: exibe nome, nível e capacidade do hub atual
## e oferece upgrades de terminal, pista e hangar com custo.

signal upgrade_solicitado(tipo: String, custo: int)

const NIVEL_MAXIMO := 5

var nome_aeroporto: String = "Guarulhos"
var codigo_iata: String = "GRU"
var nivel: int = 1
var capacidade_passageiros: int = 500

var nivel_terminal: int = 1
var nivel_pista: int = 1
var nivel_hangar: int = 1

# Custo base de cada upgrade por nível (índice = nível atual).
var custos_terminal: Array[int] = [0, 8000, 20000, 45000, 90000, 160000]
var custos_pista: Array[int] = [0, 12000, 30000, 65000, 120000, 220000]
var custos_hangar: Array[int] = [0, 6000, 15000, 35000, 70000, 130000]

var _rotulo_info: Label
var _botao_terminal: Button
var _botao_pista: Button
var _botao_hangar: Button

func _ready() -> void:
	_montar_interface()
	_atualizar_textos()

func _montar_interface() -> void:
	var caixa := VBoxContainer.new()
	caixa.set_anchors_preset(Control.PRESET_FULL_RECT)
	caixa.add_theme_constant_override("separation", 12)
	add_child(caixa)

	_rotulo_info = Label.new()
	_rotulo_info.name = "InfoLabel"
	_rotulo_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caixa.add_child(_rotulo_info)

	_botao_terminal = Button.new()
	_botao_terminal.name = "UpgradeTerminalButton"
	_botao_terminal.pressed.connect(_on_upgrade_terminal)
	caixa.add_child(_botao_terminal)

	_botao_pista = Button.new()
	_botao_pista.name = "UpgradePistaButton"
	_botao_pista.pressed.connect(_on_upgrade_pista)
	caixa.add_child(_botao_pista)

	_botao_hangar = Button.new()
	_botao_hangar.name = "UpgradeHangarButton"
	_botao_hangar.pressed.connect(_on_upgrade_hangar)
	caixa.add_child(_botao_hangar)

func _atualizar_textos() -> void:
	if _rotulo_info == null:
		return
	_rotulo_info.text = (
		"%s (%s)\nNível: %d\nCapacidade: %d passageiros/hora\n"
		+ "Terminal: nv. %d | Pista: nv. %d | Hangar: nv. %d"
	) % [
		nome_aeroporto, codigo_iata, nivel, capacidade_passageiros,
		nivel_terminal, nivel_pista, nivel_hangar,
	]
	_botao_terminal.text = "Melhorar terminal — %s" % _texto_custo("terminal")
	_botao_pista.text = "Melhorar pista — %s" % _texto_custo("pista")
	_botao_hangar.text = "Melhorar hangar — %s" % _texto_custo("hangar")
	_botao_terminal.disabled = nivel_terminal >= NIVEL_MAXIMO
	_botao_pista.disabled = nivel_pista >= NIVEL_MAXIMO
	_botao_hangar.disabled = nivel_hangar >= NIVEL_MAXIMO

func _texto_custo(tipo: String) -> String:
	var nivel_atual := _nivel_de(tipo)
	if nivel_atual >= NIVEL_MAXIMO:
		return "NÍVEL MÁXIMO"
	return UIManager.formatar_moeda(_custo_de(tipo))

func _nivel_de(tipo: String) -> int:
	match tipo:
		"terminal":
			return nivel_terminal
		"pista":
			return nivel_pista
		"hangar":
			return nivel_hangar
	return 1

func _custo_de(tipo: String) -> int:
	var nivel_atual := _nivel_de(tipo)
	match tipo:
		"terminal":
			return custos_terminal[nivel_atual]
		"pista":
			return custos_pista[nivel_atual]
		"hangar":
			return custos_hangar[nivel_atual]
	return 0

## Aplica os dados de um aeroporto carregado de data/airports.json.
func carregar_aeroporto(dados: Dictionary) -> void:
	nome_aeroporto = str(dados.get("nome", nome_aeroporto))
	codigo_iata = str(dados.get("codigoIATA", codigo_iata))
	nivel = int(dados.get("nivel", nivel))
	capacidade_passageiros = int(dados.get("capacidadePassageiros", capacidade_passageiros))
	_atualizar_textos()

## Aplica os custos de upgrade vindos de data/balance.json.
func carregar_custos_upgrade(custos: Dictionary) -> void:
	if custos.has("terminal"):
		custos_terminal = _para_array_int(custos["terminal"])
	if custos.has("pista"):
		custos_pista = _para_array_int(custos["pista"])
	if custos.has("hangar"):
		custos_hangar = _para_array_int(custos["hangar"])
	_atualizar_textos()

func _para_array_int(valores) -> Array[int]:
	var resultado: Array[int] = []
	for valor in valores:
		resultado.append(int(valor))
	return resultado

func _on_upgrade_terminal() -> void:
	upgrade_solicitado.emit("terminal", _custo_de("terminal"))

func _on_upgrade_pista() -> void:
	upgrade_solicitado.emit("pista", _custo_de("pista"))

func _on_upgrade_hangar() -> void:
	upgrade_solicitado.emit("hangar", _custo_de("hangar"))

## Chamado pelo controlador do jogo após confirmar o pagamento do upgrade.
func aplicar_upgrade(tipo: String) -> void:
	match tipo:
		"terminal":
			nivel_terminal = mini(nivel_terminal + 1, NIVEL_MAXIMO)
			capacidade_passageiros += 250
		"pista":
			nivel_pista = mini(nivel_pista + 1, NIVEL_MAXIMO)
		"hangar":
			nivel_hangar = mini(nivel_hangar + 1, NIVEL_MAXIMO)
	nivel = maxi(maxi(nivel_terminal, nivel_pista), nivel_hangar)
	_atualizar_textos()
