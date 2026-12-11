# OfflineEarnings.gd — Ganhos offline (idle).
# Quando o jogador volta ao jogo, calcula quanto ele ganhou enquanto
# estava fora: horas ausentes (teto de 8h) x lucro por hora x 50%.
class_name OfflineEarnings
extends Node

# Sinal emitido ao coletar os ganhos, com o valor e as horas ausentes.
signal offline_earnings_collected(valor: int, horas_ausentes: float)

# Teto de horas ausentes que geram lucro (8 horas).
const TETO_HORAS: float = 8.0
# Eficiência dos ganhos offline: 50% do lucro normal por hora.
const EFICIENCIA_OFFLINE: float = 0.5

# Último cálculo, guardado para o resumo em texto.
var ultimo_valor: int = 0
var ultimas_horas: float = 0.0


# Calcula as horas ausentes a partir da string ISO da última saída
# (ex.: "2026-12-11T01:00:00"). Retorna 0.0 se a string for inválida
# ou se a data estiver no futuro.
func horas_ausentes(ultima_saida_iso: String) -> float:
	if ultima_saida_iso.is_empty():
		return 0.0
	var instante_saida: int = Time.get_unix_time_from_datetime_string(ultima_saida_iso)
	if instante_saida <= 0:
		push_warning("OfflineEarnings: data de saída inválida: %s" % ultima_saida_iso)
		return 0.0
	var agora: int = Time.get_unix_time_from_system()
	var segundos_fora: int = agora - instante_saida
	if segundos_fora <= 0:
		return 0.0
	var horas: float = float(segundos_fora) / 3600.0
	return minf(horas, TETO_HORAS)


# Calcula o valor dos ganhos offline sem creditar nada.
# Precisa do lucro por hora atual (vem do EconomyManager).
func calcular_ganhos(ultima_saida_iso: String, lucro_por_hora: float) -> int:
	var horas: float = horas_ausentes(ultima_saida_iso)
	if horas <= 0.0 or lucro_por_hora <= 0.0:
		return 0
	return int(horas * lucro_por_hora * EFICIENCIA_OFFLINE)


# Calcula e credita os ganhos offline. Busca o lucro por hora no
# EconomyManager via GameManager (com null-checks) e emite o sinal.
# Retorna o valor creditado (0 quando não há nada a coletar).
func collect_offline_earnings(ultima_saida_iso: String) -> int:
	ultimas_horas = horas_ausentes(ultima_saida_iso)
	ultimo_valor = 0
	if ultimas_horas <= 0.0:
		return 0

	var lucro_hora: float = 0.0
	var game_manager: Node = get_node_or_null("/root/GameManager")
	if game_manager != null and game_manager.get("economy") != null:
		var economy: EconomyManager = game_manager.get("economy")
		lucro_hora = economy.lucro_por_hora()

	if lucro_hora <= 0.0:
		return 0

	ultimo_valor = int(ultimas_horas * lucro_hora * EFICIENCIA_OFFLINE)
	if ultimo_valor > 0 and game_manager != null and game_manager.get("economy") != null:
		var economy2: EconomyManager = game_manager.get("economy")
		economy2.add_money(ultimo_valor)

	offline_earnings_collected.emit(ultimo_valor, ultimas_horas)
	return ultimo_valor


# Resumo em pt-BR do último cálculo, para mostrar ao jogador na volta.
func resumo_texto() -> String:
	if ultimo_valor <= 0:
		return "Nenhum ganho offline desta vez."
	var horas_texto: String = "%.1f" % ultimas_horas
	horas_texto = horas_texto.replace(".", ",")
	var valor_texto: String = EconomyManager.formatar_moeda(ultimo_valor)
	return "Enquanto você estava fora (%s h), sua companhia lucrou %s (50%% do normal, teto de 8 h)." % [horas_texto, valor_texto]
