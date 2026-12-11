extends Control
class_name AircraftPanel
## Painel de aeronaves: catálogo de modelos, compra, melhoria
## (+10% de capacidade e +5% de velocidade por nível) e seleção.

signal aeronave_comprada(id_aeronave: String, custo: int)
signal aeronave_melhorada(id_aeronave: String, custo: int)
signal aeronave_selecionada(id_aeronave: String)

const BONUS_CAPACIDADE_POR_NIVEL := 0.10
const BONUS_VELOCIDADE_POR_NIVEL := 0.05
const NIVEL_MAXIMO_MELHORIA := 5

var catalogo: Array[Dictionary] = []
var frota: Array[Dictionary] = []
var indice_selecionado: int = -1

var _lista: ItemList
var _rotulo_detalhes: Label
var _botao_comprar: Button
var _botao_melhorar: Button
var _botao_anterior: Button
var _botao_proximo: Button

func _ready() -> void:
	_montar_interface()

func _montar_interface() -> void:
	var caixa := VBoxContainer.new()
	caixa.set_anchors_preset(Control.PRESET_FULL_RECT)
	caixa.add_theme_constant_override("separation", 12)
	add_child(caixa)

	_lista = ItemList.new()
	_lista.name = "CatalogoList"
	_lista.custom_minimum_size = Vector2(0, 220)
	_lista.item_selected.connect(_on_item_selecionado)
	caixa.add_child(_lista)

	_rotulo_detalhes = Label.new()
	_rotulo_detalhes.name = "DetalhesLabel"
	_rotulo_detalhes.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caixa.add_child(_rotulo_detalhes)

	var botoes_acao := HBoxContainer.new()
	botoes_acao.add_theme_constant_override("separation", 8)
	caixa.add_child(botoes_acao)

	_botao_comprar = Button.new()
	_botao_comprar.name = "ComprarButton"
	_botao_comprar.text = "Comprar"
	_botao_comprar.pressed.connect(_on_comprar)
	botoes_acao.add_child(_botao_comprar)

	_botao_melhorar = Button.new()
	_botao_melhorar.name = "MelhorarButton"
	_botao_melhorar.text = "Melhorar"
	_botao_melhorar.pressed.connect(_on_melhorar)
	botoes_acao.add_child(_botao_melhorar)

	var botoes_navegacao := HBoxContainer.new()
	botoes_navegacao.add_theme_constant_override("separation", 8)
	caixa.add_child(botoes_navegacao)

	_botao_anterior = Button.new()
	_botao_anterior.name = "AnteriorButton"
	_botao_anterior.text = "◀ Anterior"
	_botao_anterior.pressed.connect(selecionar_anterior)
	botoes_navegacao.add_child(_botao_anterior)

	_botao_proximo = Button.new()
	_botao_proximo.name = "ProximoButton"
	_botao_proximo.text = "Próxima ▶"
	_botao_proximo.pressed.connect(selecionar_proxima)
	botoes_navegacao.add_child(_botao_proximo)

## Carrega o catálogo a partir de data/aircraft.json (lista de dicionários).
func carregar_catalogo(modelos: Array) -> void:
	catalogo.clear()
	for modelo in modelos:
		catalogo.append(modelo)
	_preencher_lista()
	if not catalogo.is_empty():
		selecionar_indice(0)

func _preencher_lista() -> void:
	_lista.clear()
	for modelo in catalogo:
		var possuida := _contar_na_frota(str(modelo["id"]))
		var texto := "%s (%s) — %s" % [
			modelo["nome"], modelo["categoria"],
			UIManager.formatar_moeda(int(modelo["custoCompra"])),
		]
		if possuida > 0:
			texto += "  [na frota: %d]" % possuida
		_lista.add_item(texto)

func _contar_na_frota(id_aeronave: String) -> int:
	var total := 0
	for aeronave in frota:
		if str(aeronave.get("id", "")) == id_aeronave:
			total += 1
	return total

func selecionar_indice(indice: int) -> void:
	if catalogo.is_empty():
		return
	indice_selecionado = clampi(indice, 0, catalogo.size() - 1)
	_lista.select(indice_selecionado)
	_atualizar_detalhes()
	aeronave_selecionada.emit(str(catalogo[indice_selecionado]["id"]))

func selecionar_anterior() -> void:
	if indice_selecionado > 0:
		selecionar_indice(indice_selecionado - 1)

func selecionar_proxima() -> void:
	if indice_selecionado < catalogo.size() - 1:
		selecionar_indice(indice_selecionado + 1)

func _on_item_selecionado(indice: int) -> void:
	selecionar_indice(indice)

func _modelo_selecionado() -> Dictionary:
	if indice_selecionado < 0 or indice_selecionado >= catalogo.size():
		return {}
	return catalogo[indice_selecionado]

func _atualizar_detalhes() -> void:
	var modelo := _modelo_selecionado()
	if modelo.is_empty():
		_rotulo_detalhes.text = "Nenhuma aeronave selecionada."
		return
	var nivel_melhoria := _nivel_melhoria_de(str(modelo["id"]))
	var capacidade := _capacidade_efetiva(modelo, nivel_melhoria)
	var velocidade := _velocidade_efetiva(modelo, nivel_melhoria)
	_rotulo_detalhes.text = (
		"%s — %s\nCapacidade: %d passageiros (nv. %d)\n"
		+ "Velocidade: %d km/h | Alcance: %d km\n"
		+ "Custo de operação por voo: %s | Combustível: %.1f L/100 km"
	) % [
		modelo["nome"], modelo["categoria"], capacidade, nivel_melhoria,
		velocidade, int(modelo["alcanceKm"]),
		UIManager.formatar_moeda(int(modelo["custoOperacaoPorVoo"])),
		float(modelo["consumoCombustivel"]),
	]
	_botao_melhorar.disabled = nivel_melhoria >= NIVEL_MAXIMO_MELHORIA

func _nivel_melhoria_de(id_aeronave: String) -> int:
	for aeronave in frota:
		if str(aeronave.get("id", "")) == id_aeronave:
			return int(aeronave.get("nivelMelhoria", 0))
	return 0

func _capacidade_efetiva(modelo: Dictionary, nivel_melhoria: int) -> int:
	var base := float(modelo["capacidadePassageiros"])
	return int(round(base * (1.0 + BONUS_CAPACIDADE_POR_NIVEL * nivel_melhoria)))

func _velocidade_efetiva(modelo: Dictionary, nivel_melhoria: int) -> int:
	var base := float(modelo["velocidadeKmH"])
	return int(round(base * (1.0 + BONUS_VELOCIDADE_POR_NIVEL * nivel_melhoria)))

func _on_comprar() -> void:
	var modelo := _modelo_selecionado()
	if modelo.is_empty():
		return
	aeronave_comprada.emit(str(modelo["id"]), int(modelo["custoCompra"]))

func _on_melhorar() -> void:
	var modelo := _modelo_selecionado()
	if modelo.is_empty():
		return
	var id_aeronave := str(modelo["id"])
	if _contar_na_frota(id_aeronave) == 0:
		return
	var custo := int(round(int(modelo["custoCompra"]) * 0.25))
	aeronave_melhorada.emit(id_aeronave, custo)

## Chamado pelo controlador do jogo após confirmar a compra.
func adicionar_a_frota(id_aeronave: String) -> void:
	frota.append({"id": id_aeronave, "nivelMelhoria": 0, "emVoo": false})
	_preencher_lista()
	_atualizar_detalhes()

## Chamado pelo controlador do jogo após confirmar a melhoria.
func aplicar_melhoria(id_aeronave: String) -> void:
	for aeronave in frota:
		if str(aeronave.get("id", "")) == id_aeronave:
			aeronave["nivelMelhoria"] = mini(int(aeronave.get("nivelMelhoria", 0)) + 1, NIVEL_MAXIMO_MELHORIA)
			break
	_atualizar_detalhes()

## Retorna a primeira aeronave livre da frota, ou um dicionário vazio.
func aeronave_livre() -> Dictionary:
	for aeronave in frota:
		if not bool(aeronave.get("emVoo", false)):
			return aeronave
	return {}
