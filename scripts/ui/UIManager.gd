extends CanvasLayer
class_name UIManager
## Gerenciador central da interface do Airline Empire Idle.
## Controla a exibição dos painéis, o HUD e as notificações (toast).

signal painel_aberto(nome_painel: String)
signal painel_fechado(nome_painel: String)

const NOMES_PAINES: Array[String] = [
	"Aeroporto",
	"Aeronaves",
	"Voos",
	"Missões",
	"Loja",
	"Configurações",
]

var _paineis: Dictionary = {}
var _painel_atual: String = ""

# Referências do HUD (ligadas via _ready ou por código externo).
var hud_dinheiro: Label
var hud_passageiros_hora: Label
var hud_nivel: Label
var toast_container: VBoxContainer

func _ready() -> void:
	_montar_hud()
	_montar_toast_container()

func _montar_hud() -> void:
	var hud := HBoxContainer.new()
	hud.name = "HUD"
	hud.set_anchors_preset(Control.PRESET_TOP_WIDE)
	hud.add_theme_constant_override("separation", 24)
	add_child(hud)

	hud_dinheiro = Label.new()
	hud_dinheiro.name = "DinheiroLabel"
	hud_passageiros_hora = Label.new()
	hud_passageiros_hora.name = "PassageirosHoraLabel"
	hud_nivel = Label.new()
	hud_nivel.name = "NivelLabel"

	hud.add_child(hud_dinheiro)
	hud.add_child(hud_passageiros_hora)
	hud.add_child(hud_nivel)

	atualizar_hud(50000, 0, 1)

func _montar_toast_container() -> void:
	toast_container = VBoxContainer.new()
	toast_container.name = "ToastContainer"
	toast_container.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	toast_container.add_theme_constant_override("separation", 8)
	add_child(toast_container)

## Registra um painel para ser controlado por nome.
func registrar_painel(nome_painel: String, painel: Control) -> void:
	_paineis[nome_painel] = painel
	painel.visible = false

## Mostra o painel indicado e oculta os demais.
func mostrar_painel(nome_painel: String) -> void:
	if not _paineis.has(nome_painel):
		push_warning("UIManager: painel não registrado: %s" % nome_painel)
		return
	for nome in _paineis:
		_paineis[nome].visible = (nome == nome_painel)
	_painel_atual = nome_painel
	painel_aberto.emit(nome_painel)

## Oculta todos os painéis.
func ocultar_todos() -> void:
	for nome in _paineis:
		_paineis[nome].visible = false
	_painel_atual = ""
	painel_fechado.emit("")

## Retorna o nome do painel atualmente visível ("" se nenhum).
func painel_atual() -> String:
	return _painel_atual

## Atualiza os valores do HUD.
func atualizar_hud(dinheiro: int, passageiros_por_hora: int, nivel: int) -> void:
	if hud_dinheiro:
		hud_dinheiro.text = "Dinheiro: %s" % formatar_moeda(dinheiro)
	if hud_passageiros_hora:
		hud_passageiros_hora.text = "Passageiros/h: %d" % passageiros_por_hora
	if hud_nivel:
		hud_nivel.text = "Nível: %d" % nivel

## Formata um valor inteiro como moeda brasileira (R$ 1.234.567).
static func formatar_moeda(valor: int) -> String:
	var negativo := valor < 0
	var digitos := str(abs(valor))
	var formatado := ""
	while digitos.length() > 3:
		formatado = "." + digitos.right(3) + formatado
		digitos = digitos.left(digitos.length() - 3)
	formatado = digitos + formatado
	if negativo:
		formatado = "-" + formatado
	return "R$ " + formatado

## Exibe uma notificação temporária (toast) que some sozinha.
func mostrar_toast(mensagem: String, duracao: float = 3.0) -> void:
	if toast_container == null:
		return
	var rotulo := Label.new()
	rotulo.text = mensagem
	rotulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	toast_container.add_child(rotulo)
	var temporizador := get_tree().create_timer(duracao)
	temporizador.timeout.connect(rotulo.queue_free)
