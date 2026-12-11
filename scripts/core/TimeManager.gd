# TimeManager.gd — Relógio do jogo.
# Controla hora (0–24), dia e velocidade do tempo (quantos segundos reais
# valem uma hora de jogo). Emite sinais quando a hora e o dia mudam.
class_name TimeManager
extends Node

# Sinal emitido quando a hora inteira muda (0–23).
signal hora_mudou(nova_hora: int)
# Sinal emitido quando o dia muda.
signal dia_mudou(novo_dia: int)

# Hora atual do dia, de 0.0 a 24.0.
var hora: float = 8.0
# Dia atual da partida (começa em 1).
var dia: int = 1
# Segundos reais que valem uma hora de jogo (padrão: 30 s por hora).
var segundos_por_hora: float = 30.0
# Multiplicador de velocidade do tempo (1.0 = normal, 2.0 = dobro).
var velocidade: float = 1.0
# Se true, o relógio não avança.
var pausado: bool = false


func _process(delta: float) -> void:
	if pausado:
		return
	if segundos_por_hora <= 0.0:
		return

	var hora_anterior: int = int(hora)
	hora += (delta * velocidade) / segundos_por_hora

	if hora >= 24.0:
		hora -= 24.0
		dia += 1
		dia_mudou.emit(dia)

	if int(hora) != hora_anterior:
		hora_mudou.emit(int(hora))


# Pausa o relógio.
func pausar() -> void:
	pausado = true


# Retoma o relógio.
func retomar() -> void:
	pausado = false


# Define a velocidade do tempo (mínimo 0.1x, máximo 10x).
func definir_velocidade(nova_velocidade: float) -> void:
	velocidade = clampf(nova_velocidade, 0.1, 10.0)


# Retorna a hora atual como texto "HH:MM".
func hora_formatada() -> String:
	var h: int = int(hora)
	var m: int = int((hora - float(h)) * 60.0)
	return "%02d:%02d" % [h, m]


# Retorna true se for dia (entre 6h e 18h).
func eh_dia() -> bool:
	return hora >= 6.0 and hora < 18.0


# Fator de luz do dia (0.0 a 1.0) para a luz direcional da cena.
# Sol nasce às 5h, pico ao meio-dia e se põe às 19h; à noite fica no
# mínimo 0.05 para a cena não ficar totalmente preta.
func fator_luz_dia() -> float:
	if hora < 5.0 or hora > 19.0:
		return 0.05
	var progresso: float = (hora - 5.0) / 14.0
	return clampf(sin(PI * progresso), 0.05, 1.0)
