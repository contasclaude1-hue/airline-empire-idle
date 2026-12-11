extends Control
class_name FlightPanel
## Painel de voos: lista de rotas disponíveis, início de voo
## (verifica aeronave livre e pista) e voos ativos com progresso.

signal voo_iniciado(id_rota: String, id_aeronave: String)
signal voo_concluido(id_rota: String, passageiros: int, receita: int)

const VELOCIDADE_MINIMA_PISTA_NIVEL_2 := 600.0

var rotas: Array[Dictionary] = []
var voos_ativos: Array[Dictionary] = []
var nivel_pista: int = 1

var _lista_rotas: ItemList
var _lista_ativos: ItemList
var _rotulo_status: Label
var _botao_iniciar: Button
var _rota_selecionada: int = -1

func _ready() -> void:
	_montar_interface()

func _montar_interface() -> void:
	var caixa := VBoxContainer.new()
	caixa.set_anchors_preset(Control.PRESET_FULL_RECT)
	caixa.add_theme_constant_override("separation", 12)
	add_child(caixa)

	var titulo_rotas := Label.new()
	titulo_rotas.text = "Rotas disponíveis"
	caixa.add_child(titulo_rotas)

	_lista_rotas = ItemList.new()
	_lista_rotas.name = "RotasList"
	_lista_rotas.custom_minimum_size = Vector2(0, 180)
	_lista_rotas.item_selected.connect(_on_rota_selecionada)
	caixa.add_child(_lista_rotas)

	_botao_iniciar = Button.new()
	_botao_iniciar.name = "IniciarVooButton"
	_botao_iniciar.text = "Iniciar voo"
	_botao_iniciar.pressed.connect(_on_iniciar_voo)
	caixa.add_child(_botao_iniciar)

	_rotulo_status = Label.new()
	_rotulo_status.name = "StatusLabel"
	_rotulo_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	caixa.add_child(_rotulo_status)

	var titulo_ativos := Label.new()
	titulo_ativos.text = "Voos ativos"
	caixa.add_child(titulo_ativos)

	_lista_ativos = ItemList.new()
	_lista_ativos.name = "VoosAtivosList"
	_lista_ativos.custom_minimum_size = Vector2(0, 140)
	caixa.add_child(_lista_ativos)

## Carrega as rotas a partir de data/routes.json (lista de dicionários).
func carregar_rotas(lista_rotas: Array) -> void:
	rotas.clear()
	for rota in lista_rotas:
		rotas.append(rota)
	_preencher_rotas()

func _preencher_rotas() -> void:
	_lista_rotas.clear()
	for rota in rotas:
		var tipo := "Nacional" if bool(rota["nacional"]) else "Internacional"
		_lista_rotas.add_item("%s → %s  •  %d km  •  %s  •  %s/passageiro" % [
			rota["origemIATA"], rota["destinoIATA"], int(rota["distanciaKm"]),
			tipo, UIManager.formatar_moeda(int(rota["precoBasePorPassageiro"])),
		])

func _on_rota_selecionada(indice: int) -> void:
	_rota_selecionada = indice
	_rotulo_status.text = ""

## Tenta iniciar o voo da rota selecionada com a aeronave informada.
## Retorna false com mensagem de erro se faltar aeronave livre ou pista.
func tentar_iniciar_voo(id_aeronave: String, aeronave_livre: bool) -> bool:
	if _rota_selecionada < 0 or _rota_selecionada >= rotas.size():
		_rotulo_status.text = "Selecione uma rota primeiro."
		return false
	if not aeronave_livre:
		_rotulo_status.text = "Nenhuma aeronave livre. Compre mais aeronaves ou aguarde um pouso."
		return false
	var rota: Dictionary = rotas[_rota_selecionada]
	if not bool(rota["nacional"]) and nivel_pista < 2:
		_rotulo_status.text = "Voos internacionais exigem pista de nível 2 ou superior."
		return false
	var duracao := _duracao_voo_segundos(rota)
	voos_ativos.append({
		"idRota": str(rota["id"]),
		"idAeronave": id_aeronave,
		"origemIATA": str(rota["origemIATA"]),
		"destinoIATA": str(rota["destinoIATA"]),
		"distanciaKm": int(rota["distanciaKm"]),
		"duracaoTotal": duracao,
		"tempoDecorrido": 0.0,
		"passageiros": 0,
	})
	voo_iniciado.emit(str(rota["id"]), id_aeronave)
	_rotulo_status.text = "Voo %s → %s decolou!" % [rota["origemIATA"], rota["destinoIATA"]]
	_atualizar_ativos()
	return true

func _duracao_voo_segundos(rota: Dictionary) -> float:
	# Ritmo de jogo: 1 minuto real por 100 km, no mínimo 30 segundos.
	return maxf(30.0, float(rota["distanciaKm"]) / 100.0 * 60.0)

func _on_iniciar_voo() -> void:
	# O controlador do jogo conecta este sinal e chama tentar_iniciar_voo
	# com a aeronave livre da frota; o botão sozinho apenas sinaliza a intenção.
	_rotulo_status.text = "Escolha a rota e confirme a aeronave para decolar."

## Avança o progresso dos voos ativos; chame a cada _process(delta).
func avancar_voos(delta: float, passageiros_por_voo: int, receita_por_passageiro: int) -> void:
	var concluidos: Array[Dictionary] = []
	for voo in voos_ativos:
		voo["tempoDecorrido"] = float(voo["tempoDecorrido"]) + delta
		if float(voo["tempoDecorrido"]) >= float(voo["duracaoTotal"]):
			voo["passageiros"] = passageiros_por_voo
			concluidos.append(voo)
	for voo in concluidos:
		voos_ativos.erase(voo)
		var receita := int(voo["passageiros"]) * receita_por_passageiro
		voo_concluido.emit(str(voo["idRota"]), int(voo["passageiros"]), receita)
	_atualizar_ativos()

func _atualizar_ativos() -> void:
	_lista_ativos.clear()
	for voo in voos_ativos:
		var progresso := 0.0
		if float(voo["duracaoTotal"]) > 0.0:
			progresso = clampf(float(voo["tempoDecorrido"]) / float(voo["duracaoTotal"]), 0.0, 1.0)
		_lista_ativos.add_item("%s → %s  •  %d%% concluído" % [
			voo["origemIATA"], voo["destinoIATA"], int(round(progresso * 100.0)),
		])
