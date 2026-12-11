# Prestige.gd — Sistema de prestígio.
# A cada R$ 1.000.000 de ganho total, o jogador ganha 1 ponto de
# prestígio. Ao prestigiar, sobe 1 nível (+10% de receita por nível),
# reseta o dinheiro para R$ 10.000 e a frota para 1 aeronave, mantendo
# o nível de prestígio e os aeroportos desbloqueados.
class_name Prestige
extends Node

# Sinal emitido quando o prestígio é aplicado, com o novo nível.
signal prestigio_aplicado(novo_nivel: int)
# Sinal emitido quando os pontos de prestígio mudam.
signal pontos_mudaram(pontos_disponiveis: int)

# Ganho total necessário para 1 ponto de prestígio.
const GANHO_POR_PONTO: int = 1000000
# Bônus de receita por nível de prestígio (10%).
const BONUS_POR_NIVEL: float = 0.10
# Dinheiro após prestigiar.
const DINHEIRO_APOS_PRESTIGIO: int = 10000

# Nível atual de prestígio.
var nivel: int = 0
# Ganho total acumulado usado para calcular os pontos (não zera ao prestigiar).
var ganho_total_prestigio: int = 0


# Pontos totais já gerados pelo ganho acumulado.
func pontos_totais() -> int:
	return ganho_total_prestigio / GANHO_POR_PONTO


# Pontos disponíveis para gastar (totais menos os níveis já comprados).
func pontos_disponiveis() -> int:
	return maxi(pontos_totais() - nivel, 0)


# Retorna true se há pelo menos 1 ponto disponível para prestigiar.
func pode_prestigiar() -> bool:
	return pontos_disponiveis() >= 1


# Multiplicador de receita do prestígio: 1 + 10% por nível.
func multiplicador() -> float:
	return 1.0 + BONUS_POR_NIVEL * float(maxi(nivel, 0))


# Registra ganho para o cálculo de pontos. Chamado pelo GameManager
# (ou por quem controla a economia) sempre que o jogador lucra.
func registrar_ganho(valor: int) -> void:
	if valor <= 0:
		return
	var pontos_antes: int = pontos_disponiveis()
	ganho_total_prestigio += valor
	var pontos_depois: int = pontos_disponiveis()
	if pontos_depois != pontos_antes:
		pontos_mudaram.emit(pontos_depois)


# Aplica o prestígio. Sem confirmação (confirmar == false), nada acontece.
# Com confirmação e ponto disponível: +1 nível, reseta dinheiro e frota
# via GameManager e emite prestigio_aplicado. Retorna true se aplicou.
func aplicar_prestigio(confirmar: bool) -> bool:
	if not confirmar:
		return false
	if not pode_prestigiar():
		return false

	nivel += 1

	# O reset do progresso (dinheiro R$ 10.000, 1 aeronave) é feito pelo
	# GameManager, que é quem conhece a economia e o save.
	var game_manager: Node = get_node_or_null("/root/GameManager")
	if game_manager != null and game_manager.has_method("resetar_para_prestigio"):
		game_manager.call("resetar_para_prestigio")

	prestigio_aplicado.emit(nivel)
	pontos_mudaram.emit(pontos_disponiveis())
	return true


# Quanto falta ganhar (em reais) para o próximo ponto de prestígio.
func falta_para_proximo_ponto() -> int:
	var resto: int = ganho_total_prestigio % GANHO_POR_PONTO
	return GANHO_POR_PONTO - resto
