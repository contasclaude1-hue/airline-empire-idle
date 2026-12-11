extends Control
class_name MissionPanel
## Painel de missões: 3 missões diárias fixas do dia com progresso
## e resgate, e 5 conquistas com estado desbloqueado/bloqueado.

signal missao_resgatada(id_missao: String, recompensa: int)
signal conquista_desbloqueada(id_conquista: String)

# As 3 missões fixas do dia (espelham data/missions.json).
const MISSOES_DO_DIA: Array[Dictionary] = [
	{
		"id": "diaria_voos_5", "titulo": "Cinco decolagens",
		"descricao": "Complete 5 voos hoje.", "meta": 5,
		"tipo": "voos", "recompensa": 2500,
	},
	{
		"id": "diaria_passageiros_500", "titulo": "Terminal cheio",
		"descricao": "Transporte 500 passageiros hoje.", "meta": 500,
		"tipo": "passageiros", "recompensa": 4000,
	},
	{
		"id": "diaria_dinheiro_10000", "titulo": "Caixa forte",
		"descricao": "Fature R$ 10.000 em voos hoje.", "meta": 10000,
		"tipo": "dinheiro", "recompensa": 5000,
	},
]

# As 5 conquistas permanentes do jogo.
const CONQUISTAS: Array[Dictionary] = [
	{
		"id": "primeiro_voo", "titulo": "Primeira decolagem",
		"descricao": "Complete seu primeiro voo.", "meta": 1, "tipo": "voos",
	},
	{
		"id": "passageiros_100", "titulo": "Cem sorrisos",
		"descricao": "Transporte 100 passageiros no total.", "meta": 100, "tipo": "passageiros",
	},
	{
		"id": "primeiro_internacional", "titulo": "Além das fronteiras",
		"descricao": "Complete seu primeiro voo internacional.", "meta": 1, "tipo": "voosInternacionais",
	},
	{
		"id": "frota_3", "titulo": "Frota em crescimento",
		"descricao": "Tenha 3 aeronaves na frota.", "meta": 3, "tipo": "aeronaves",
	},
	{
		"id": "milionario", "titulo": "Milionário do ar",
		"descricao": "Acumule R$ 1.000.000 em caixa.", "meta": 1000000, "tipo": "dinheiroTotal",
	},
]

var progresso: Dictionary = {
	"voos": 0,
	"passageiros": 0,
	"dinheiro": 0,
	"voosInternacionais": 0,
	"aeronaves": 0,
	"dinheiroTotal": 0,
}
var missoes_resgatadas: Array[String] = []
var conquistas_desbloqueadas: Array[String] = []

var _lista_missoes: ItemList
var _lista_conquistas: ItemList
var _rotulo_info: Label

func _ready() -> void:
	_montar_interface()
	_atualizar_listas()

func _montar_interface() -> void:
	var caixa := VBoxContainer.new()
	caixa.set_anchors_preset(Control.PRESET_FULL_RECT)
	caixa.add_theme_constant_override("separation", 12)
	add_child(caixa)

	var titulo_missoes := Label.new()
	titulo_missoes.text = "Missões diárias"
	caixa.add_child(titulo_missoes)

	_lista_missoes = ItemList.new()
	_lista_missoes.name = "MissoesList"
	_lista_missoes.custom_minimum_size = Vector2(0, 150)
	_lista_missoes.item_activated.connect(_on_missao_ativada)
	caixa.add_child(_lista_missoes)

	var titulo_conquistas := Label.new()
	titulo_conquistas.text = "Conquistas"
	caixa.add_child(titulo_conquistas)

	_lista_conquistas = ItemList.new()
	_lista_conquistas.name = "ConquistasList"
	_lista_conquistas.custom_minimum_size = Vector2(0, 180)
	caixa.add_child(_lista_conquistas)

	_rotulo_info = Label.new()
	_rotulo_info.name = "InfoLabel"
	_rotulo_info.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_rotulo_info.text = "Toque duas vezes numa missão concluída para resgatar a recompensa."
	caixa.add_child(_rotulo_info)

## Soma progresso de um tipo (voos, passageiros, dinheiro etc.) e verifica conquistas.
func registrar_progresso(tipo: String, quantidade: int) -> void:
	if not progresso.has(tipo):
		return
	progresso[tipo] = int(progresso[tipo]) + quantidade
	if tipo == "dinheiro":
		progresso["dinheiroTotal"] = maxi(int(progresso["dinheiroTotal"]), int(progresso["dinheiro"]))
	_verificar_conquistas()
	_atualizar_listas()

## Define o total atual de um tipo (usado para aeronaves e dinheiro em caixa).
func definir_total(tipo: String, valor: int) -> void:
	if not progresso.has(tipo):
		return
	progresso[tipo] = valor
	_verificar_conquistas()
	_atualizar_listas()

func _missao_concluida(missao: Dictionary) -> bool:
	return int(progresso.get(str(missao["tipo"]), 0)) >= int(missao["meta"])

func _atualizar_listas() -> void:
	_lista_missoes.clear()
	for missao in MISSOES_DO_DIA:
		var atual := int(progresso.get(str(missao["tipo"]), 0))
		var meta := int(missao["meta"])
		var estado := "Resgatada"
		if not missoes_resgatadas.has(str(missao["id"])):
			estado = "Concluída — toque 2x para resgatar" if atual >= meta else "Em andamento"
		_lista_missoes.add_item("%s — %d/%d  •  Recompensa: %s  •  %s" % [
			missao["titulo"], mini(atual, meta), meta,
			UIManager.formatar_moeda(int(missao["recompensa"])), estado,
		])

	_lista_conquistas.clear()
	for conquista in CONQUISTAS:
		var atual := int(progresso.get(str(conquista["tipo"]), 0))
		var desbloqueada := conquistas_desbloqueadas.has(str(conquista["id"]))
		var icone := "🏆 Desbloqueada" if desbloqueada else "🔒 Bloqueada"
		_lista_conquistas.add_item("%s — %s  •  %d/%d" % [
			conquista["titulo"], icone, mini(atual, int(conquista["meta"])), int(conquista["meta"]),
		])

func _on_missao_ativada(indice: int) -> void:
	if indice < 0 or indice >= MISSOES_DO_DIA.size():
		return
	var missao: Dictionary = MISSOES_DO_DIA[indice]
	var id_missao := str(missao["id"])
	if missoes_resgatadas.has(id_missao):
		return
	if not _missao_concluida(missao):
		_rotulo_info.text = "Missão ainda não concluída: %s" % missao["titulo"]
		return
	missoes_resgatadas.append(id_missao)
	missao_resgatada.emit(id_missao, int(missao["recompensa"]))
	_rotulo_info.text = "Recompensa resgatada: %s" % UIManager.formatar_moeda(int(missao["recompensa"]))
	_atualizar_listas()

func _verificar_conquistas() -> void:
	for conquista in CONQUISTAS:
		var id_conquista := str(conquista["id"])
		if conquistas_desbloqueadas.has(id_conquista):
			continue
		var atual := int(progresso.get(str(conquista["tipo"]), 0))
		if atual >= int(conquista["meta"]):
			conquistas_desbloqueadas.append(id_conquista)
			conquista_desbloqueada.emit(id_conquista)

## Zera o progresso diário (chame à meia-noite); conquistas não são afetadas.
func reiniciar_dia() -> void:
	progresso["voos"] = 0
	progresso["passageiros"] = 0
	progresso["dinheiro"] = 0
	missoes_resgatadas.clear()
	_atualizar_listas()
