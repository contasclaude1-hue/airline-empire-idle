# EconomyManager.gd — Economia do jogo.
# Dinheiro em reais inteiros (sem centavos). Controla receita por
# passageiro e por voo, custo operacional por hora e os multiplicadores
# de aeroporto, gerentes e prestígio.
class_name EconomyManager
extends Node

# Sinal emitido sempre que o dinheiro muda, com o novo valor.
signal money_changed(novo_valor: int)

# Receita base por passageiro transportado (em reais).
const RECEITA_POR_PASSAGEIRO: int = 25
# Receita base por voo concluído (em reais).
const RECEITA_POR_VOO: int = 500
# Custo operacional base por hora de operação (em reais).
const CUSTO_OPERACIONAL_POR_HORA: int = 120
# Passageiros médios por voo.
const PASSAGEIROS_POR_VOO: int = 80

# Dinheiro atual do jogador (em reais, sem centavos).
var dinheiro: int = 50000
# Total de dinheiro já ganho na partida (usado pelo prestígio).
var total_ganho: int = 0
# Número de aeronaves da frota.
var aeronaves: int = 1
# Voos concluídos por hora (base do cálculo de lucro).
var voos_por_hora: float = 2.0
# Nível do aeroporto principal: +10% de receita por nível.
var nivel_aeroporto: int = 1
# Número de gerentes contratados: +5% de receita por gerente.
var numero_gerentes: int = 0
# Nível de prestígio: +15% de receita por nível.
var nivel_prestigio: int = 0


# Soma dinheiro e registra no total ganho. Valores negativos são ignorados.
func add_money(valor: int) -> void:
	if valor <= 0:
		return
	dinheiro += valor
	total_ganho += valor
	money_changed.emit(dinheiro)


# Gasta dinheiro se houver saldo suficiente. Retorna true se gastou.
func spend_money(valor: int) -> bool:
	if valor <= 0:
		return false
	if not can_afford(valor):
		return false
	dinheiro -= valor
	money_changed.emit(dinheiro)
	return true


# Retorna true se o jogador tem dinheiro suficiente para o valor.
func can_afford(valor: int) -> bool:
	return dinheiro >= valor


# Multiplicador do aeroporto: +10% de receita por nível.
func multiplicador_aeroporto() -> float:
	return 1.0 + 0.10 * float(maxi(nivel_aeroporto, 1) - 1)


# Multiplicador dos gerentes: +5% de receita por gerente.
func multiplicador_gerentes() -> float:
	return 1.0 + 0.05 * float(maxi(numero_gerentes, 0))


# Multiplicador do prestígio: +15% de receita por nível.
func multiplicador_prestigio() -> float:
	return 1.0 + 0.15 * float(maxi(nivel_prestigio, 0))


# Multiplicador total aplicado sobre a receita bruta.
func multiplicador_total() -> float:
	return multiplicador_aeroporto() * multiplicador_gerentes() * multiplicador_prestigio()


# Receita bruta por hora, antes do custo operacional.
func receita_por_hora() -> float:
	var por_voo: float = float(RECEITA_POR_VOO + RECEITA_POR_PASSAGEIRO * PASSAGEIROS_POR_VOO)
	return por_voo * voos_por_hora * float(maxi(aeronaves, 1)) * multiplicador_total()


# Custo operacional por hora (cresce com o número de aeronaves).
func custo_por_hora() -> float:
	return float(CUSTO_OPERACIONAL_POR_HORA) * float(maxi(aeronaves, 1))


# Lucro líquido por hora (receita menos custo). Pode ser negativo.
func lucro_por_hora() -> float:
	return receita_por_hora() - custo_por_hora()


# Lucro líquido por segundo, usado pelo tick do GameManager.
# Arredonda para baixo; valores entre -1 e 1 viram 0 no tick.
func lucro_por_segundo() -> int:
	return int(lucro_por_hora() / 3600.0)


# Formata um valor em reais no padrão pt-BR: "R$ 1.234.567".
# Valores negativos ganham o sinal antes do cifrão: "-R$ 1.234".
static func formatar_moeda(valor: int) -> String:
	var negativo: bool = valor < 0
	var resto: int = absi(valor)
	var texto: String = str(resto)
	var formatado: String = ""
	while texto.length() > 3:
		formatado = "." + texto.substr(texto.length() - 3, 3) + formatado
		texto = texto.substr(0, texto.length() - 3)
	formatado = texto + formatado
	if negativo:
		return "-R$ " + formatado
	return "R$ " + formatado
