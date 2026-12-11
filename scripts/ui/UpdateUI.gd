# UpdateUI.gd — Interface da atualização automática (OTA) do Airline Empire.
# Painel pequeno no rodapé da tela: mostra o estado da verificação, o
# progresso do download e os botões "Baixar atualização" e
# "Instalar atualização". A verificação acontece sozinha ao abrir o jogo
# (UpdateManager com a URL real do GitHub). A instalação NÃO é
# silenciosa: o Android abre o instalador e o jogador confirma com um
# toque — o texto do painel deixa isso claro. O save nunca é apagado:
# a atualização só baixa para user://update/ e instala por cima do
# mesmo pacote/assinatura, preservando user://save.json.
class_name UpdateUI
extends CanvasLayer

var _update_manager: UpdateManager = null
var _painel: PanelContainer = null
var _status: Label = null
var _progresso: ProgressBar = null
var _botao_baixar: Button = null
var _botao_instalar: Button = null
var _url_download: String = ""
var _verificacao_iniciada: bool = false


func _ready() -> void:
	_montar_painel()
	var gm := get_node_or_null("/root/GameManager")
	if gm == null or gm.get("update_manager") == null:
		_status.text = "Atualização automática indisponível."
		return
	_update_manager = gm.update_manager
	_update_manager.update_disponivel.connect(_on_update_disponivel)
	_update_manager.sem_atualizacao.connect(_on_sem_atualizacao)
	_update_manager.progresso_download.connect(_on_progresso_download)
	_update_manager.download_concluido.connect(_on_download_concluido)
	_update_manager.update_falhou.connect(_on_update_falhou)
	_update_manager.instalacao_solicitada.connect(_on_instalacao_solicitada)
	# Se a verificação já terminou antes da UI existir, aplica o estado.
	_aplicar_estado_atual()
	# Verificação automática ao abrir o jogo.
	if not _verificacao_iniciada:
		_verificacao_iniciada = true
		_status.text = "Verificando atualização…"
		_update_manager.verificar_atualizacao()


func _montar_painel() -> void:
	_painel = PanelContainer.new()
	_painel.name = "PainelAtualizacao"
	_painel.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_painel.offset_left = -260.0
	_painel.offset_right = 260.0
	_painel.offset_top = -118.0
	_painel.offset_bottom = -12.0
	var estilo := StyleBoxFlat.new()
	estilo.bg_color = Color(0.05, 0.08, 0.16, 0.88)
	estilo.corner_radius_top_left = 10
	estilo.corner_radius_top_right = 10
	estilo.corner_radius_bottom_left = 10
	estilo.corner_radius_bottom_right = 10
	estilo.content_margin_left = 12.0
	estilo.content_margin_right = 12.0
	estilo.content_margin_top = 8.0
	estilo.content_margin_bottom = 8.0
	_painel.add_theme_stylebox_override("panel", estilo)
	add_child(_painel)

	var coluna := VBoxContainer.new()
	coluna.add_theme_constant_override("separation", 6)
	_painel.add_child(coluna)

	_status = Label.new()
	_status.name = "StatusAtualizacao"
	_status.text = "Verificando atualização…"
	_status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	coluna.add_child(_status)

	_progresso = ProgressBar.new()
	_progresso.name = "ProgressoDownload"
	_progresso.min_value = 0.0
	_progresso.max_value = 1.0
	_progresso.value = 0.0
	_progresso.show_percentage = true
	_progresso.visible = false
	coluna.add_child(_progresso)

	_botao_baixar = Button.new()
	_botao_baixar.name = "BotaoBaixar"
	_botao_baixar.text = "Baixar atualização"
	_botao_baixar.visible = false
	_botao_baixar.pressed.connect(_on_botao_baixar)
	coluna.add_child(_botao_baixar)

	_botao_instalar = Button.new()
	_botao_instalar.name = "BotaoInstalar"
	_botao_instalar.text = "Instalar atualização"
	_botao_instalar.visible = false
	_botao_instalar.pressed.connect(_on_botao_instalar)
	coluna.add_child(_botao_instalar)


func _aplicar_estado_atual() -> void:
	if _update_manager == null:
		return
	var estado: Dictionary = _update_manager.ultima_verificacao
	match String(estado.get("estado", "")):
		"disponivel":
			_on_update_disponivel(int(estado.get("versao", 0)), String(estado.get("url_download", "")))
		"atualizado":
			_on_sem_atualizacao(int(estado.get("versao", 0)))
		"falha":
			_on_update_falhou(String(estado.get("motivo", "Falha na verificação.")))
	if not _update_manager.caminho_baixado.is_empty():
		_on_download_concluido(_update_manager.caminho_baixado)


func _on_update_disponivel(nova_versao: int, url_download: String) -> void:
	_url_download = url_download
	_status.text = "Nova versão disponível (v%d)! Baixe para atualizar." % nova_versao
	_botao_baixar.visible = true
	_botao_instalar.visible = false
	_progresso.visible = false


func _on_sem_atualizacao(_versao_atual: int) -> void:
	_status.text = "Você está com a versão mais recente."
	_botao_baixar.visible = false
	_botao_instalar.visible = false
	_progresso.visible = false


func _on_progresso_download(progresso: float) -> void:
	_progresso.visible = true
	_progresso.value = clampf(progresso, 0.0, 1.0)
	_status.text = "Baixando atualização… %d%%" % int(progresso * 100.0)


func _on_download_concluido(_caminho: String) -> void:
	_progresso.visible = false
	_botao_baixar.visible = false
	_botao_instalar.visible = true
	_status.text = "Atualização baixada e verificada! Toque em Instalar: o Android vai pedir a confirmação. Seu progresso será mantido."


func _on_update_falhou(motivo: String) -> void:
	_status.text = "Atualização: %s O jogo continua normalmente." % motivo
	_botao_baixar.visible = false
	_progresso.visible = false


func _on_instalacao_solicitada(_caminho: String) -> void:
	_botao_instalar.visible = false
	_status.text = "Abrindo o instalador do Android… Confirme a instalação. Seu progresso será mantido."


func _on_botao_baixar() -> void:
	if _update_manager == null or _url_download.is_empty():
		return
	_botao_baixar.visible = false
	_progresso.visible = true
	_progresso.value = 0.0
	_status.text = "Baixando atualização… 0%"
	_update_manager.baixar_atualizacao(_url_download)


func _on_botao_instalar() -> void:
	if _update_manager == null:
		return
	_update_manager.instalar_atualizacao()
