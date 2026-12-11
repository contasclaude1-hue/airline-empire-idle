# GameManager.gd — Gerenciador principal do jogo (autoload).
# Coordena EconomyManager, SaveSystem, TimeManager, OfflineEarnings,
# Prestige e UpdateManager. Controla os estados MENU / JOGANDO / PAUSADO
# e o tick de receita por segundo.
extends Node

# Estados possíveis do jogo.
enum Estado { MENU, JOGANDO, PAUSADO }

# Sinal emitido quando uma nova partida começa (ou um save é carregado).
signal game_started
# Sinal emitido sempre que o dinheiro muda. Repassa o sinal do EconomyManager.
signal money_changed(novo_valor: int)
# Sinal emitido quando o estado do jogo muda.
signal estado_mudou(novo_estado: int)

# Dinheiro inicial de uma nova partida (em reais, sem centavos).
const DINHEIRO_INICIAL: int = 50000
# Aeroporto hub inicial.
const HUB_INICIAL: String = "GRU"
# Aeronaves iniciais de uma nova partida.
const AERONAVES_INICIAIS: int = 1

var estado: int = Estado.MENU

# Referências aos gerenciadores criados em _ready().
var economy: EconomyManager = null
var save_system: SaveSystem = null
var time_manager: TimeManager = null
var offline_earnings: OfflineEarnings = null
var prestige: Prestige = null
var update_manager: UpdateManager = null
# AirportManager pertence a outra frente e pode não existir ainda.
# Por isso fica como Node genérico, com null-check em todo uso.
var airport_manager: Node = null

# Acumulador do tick de receita (1 segundo).
var _tick_acumulado: float = 0.0


func _ready() -> void:
	# Cria os gerenciadores desta frente como filhos.
	economy = EconomyManager.new()
	economy.name = "EconomyManager"
	add_child(economy)

	save_system = SaveSystem.new()
	save_system.name = "SaveSystem"
	add_child(save_system)

	time_manager = TimeManager.new()
	time_manager.name = "TimeManager"
	add_child(time_manager)

	offline_earnings = OfflineEarnings.new()
	offline_earnings.name = "OfflineEarnings"
	add_child(offline_earnings)

	prestige = Prestige.new()
	prestige.name = "Prestige"
	add_child(prestige)

	update_manager = UpdateManager.new()
	update_manager.name = "UpdateManager"
	add_child(update_manager)

	# AirportManager é opcional: só instancia se o script existir no projeto.
	if ResourceLoader.exists("res://scripts/airport/AirportManager.gd"):
		var script: Script = load("res://scripts/airport/AirportManager.gd")
		airport_manager = script.new()
		airport_manager.name = "AirportManager"
		add_child(airport_manager)
	else:
		push_warning("GameManager: AirportManager.gd não encontrado; seguindo sem ele.")

	# Repassa o sinal de dinheiro do EconomyManager.
	economy.money_changed.connect(_on_economy_money_changed)

	# Carrega o save existente ou cria um novo jogo.
	if save_system.existe_save():
		carregar_jogo()
	else:
		novo_jogo()


func _process(delta: float) -> void:
	# O tick de receita só roda enquanto o jogo está em andamento.
	if estado != Estado.JOGANDO:
		return
	if economy == null:
		return

	_tick_acumulado += delta
	if _tick_acumulado >= 1.0:
		_tick_acumulado -= 1.0
		var lucro: int = economy.lucro_por_segundo()
		if lucro != 0:
			economy.add_money(lucro)


func _notification(what: int) -> void:
	# Salva o progresso quando o jogador fecha a janela do jogo.
	if what == NOTIFICATION_WM_CLOSE_REQUEST:
		salvar_jogo()
		get_tree().quit()


# Inicia (ou reinicia) a partida: entra em JOGANDO e emite game_started.
func iniciar_jogo() -> void:
	estado = Estado.JOGANDO
	if time_manager != null:
		time_manager.retomar()
	estado_mudou.emit(estado)
	game_started.emit()


# Pausa o jogo: para o tick de receita e o relógio.
func pausar() -> void:
	if estado != Estado.JOGANDO:
		return
	estado = Estado.PAUSADO
	if time_manager != null:
		time_manager.pausar()
	estado_mudou.emit(estado)


# Retoma o jogo pausado.
func retomar() -> void:
	if estado != Estado.PAUSADO:
		return
	estado = Estado.JOGANDO
	if time_manager != null:
		time_manager.retomar()
	estado_mudou.emit(estado)


# Volta ao menu principal (pausa o relógio e salva o progresso).
func voltar_ao_menu() -> void:
	estado = Estado.MENU
	if time_manager != null:
		time_manager.pausar()
	salvar_jogo()
	estado_mudou.emit(estado)


# Cria uma nova partida: hub Guarulhos (GRU) e R$ 50.000 iniciais.
func novo_jogo() -> void:
	economy.dinheiro = DINHEIRO_INICIAL
	economy.total_ganho = 0
	economy.aeronaves = AERONAVES_INICIAIS
	economy.nivel_aeroporto = 1
	economy.numero_gerentes = 0
	if prestige != null:
		prestige.nivel = 0
		prestige.ganho_total_prestigio = 0
	if time_manager != null:
		time_manager.dia = 1
		time_manager.hora = 8.0
	salvar_jogo()
	estado = Estado.JOGANDO
	game_started.emit()


# Carrega o save e aplica os dados nos gerenciadores.
func carregar_jogo() -> void:
	var dados: Dictionary = save_system.carregar_jogo()
	if dados.is_empty():
		push_warning("GameManager: save vazio ou inválido; criando novo jogo.")
		novo_jogo()
		return

	economy.dinheiro = int(dados.get("dinheiro", DINHEIRO_INICIAL))
	economy.total_ganho = int(dados.get("total_ganho", 0))
	economy.aeronaves = int(dados.get("aeronaves", AERONAVES_INICIAIS))
	economy.nivel_aeroporto = int(dados.get("nivel_aeroporto", 1))
	economy.numero_gerentes = int(dados.get("numero_gerentes", 0))
	if prestige != null:
		prestige.nivel = int(dados.get("prestigio", 0))
		prestige.ganho_total_prestigio = int(dados.get("total_ganho", 0))
	if time_manager != null:
		time_manager.dia = int(dados.get("dia", 1))
		time_manager.hora = float(dados.get("hora", 8.0))

	# Ganhos offline: calcula a partir da última saída registrada no save.
	var ultima_saida: String = String(dados.get("ultima_saida", ""))
	if offline_earnings != null and not ultima_saida.is_empty():
		offline_earnings.collect_offline_earnings(ultima_saida)

	estado = Estado.JOGANDO
	game_started.emit()


# Monta o dicionário do save atual e grava em disco.
func salvar_jogo() -> void:
	if save_system == null or economy == null:
		return
	var dados: Dictionary = {
		"dinheiro": economy.dinheiro,
		"total_ganho": economy.total_ganho,
		"aeroportos": _aeroportos_desbloqueados(),
		"aeronaves": economy.aeronaves,
		"nivel_aeroporto": economy.nivel_aeroporto,
		"numero_gerentes": economy.numero_gerentes,
		"prestigio": prestige.nivel if prestige != null else 0,
		"dia": time_manager.dia if time_manager != null else 1,
		"hora": time_manager.hora if time_manager != null else 8.0,
		# Data/hora ISO da saída, usada pelos ganhos offline na volta.
		"ultima_saida": Time.get_datetime_string_from_system(false, false),
		"missoes": {},
		"conquistas": [],
	}
	save_system.salvar_jogo(dados)


# Reseta o progresso para o prestígio: só dinheiro (R$ 10.000) e aeronaves (1).
# O nível de prestígio e os aeroportos desbloqueados são mantidos.
func resetar_para_prestigio() -> void:
	if economy == null:
		return
	economy.dinheiro = 10000
	economy.aeronaves = 1
	economy.total_ganho = 0
	economy.numero_gerentes = 0
	economy.money_changed.emit(economy.dinheiro)
	salvar_jogo()


# Lista de aeroportos desbloqueados. Usa o AirportManager se ele existir
# e expuser o método; caso contrário, devolve só o hub inicial.
func _aeroportos_desbloqueados() -> Array:
	if airport_manager != null and airport_manager.has_method("listar_aeroportos_desbloqueados"):
		var lista: Array = airport_manager.call("listar_aeroportos_desbloqueados")
		if not lista.is_empty():
			return lista
	return [HUB_INICIAL]


func _on_economy_money_changed(novo_valor: int) -> void:
	money_changed.emit(novo_valor)
