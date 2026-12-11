class_name Tower
extends Node3D
## Torre de controle: fila de operações (pouso/decolagem) e autorizações.
## Só autoriza a próxima operação quando a pista está livre.

signal operacao_autorizada(operacao: Dictionary)
signal operacao_cancelada(operacao: Dictionary)
signal operacao_solicitada(operacao: Dictionary)

@export var pista: Runway = null

var fila_operacoes: Array[Dictionary] = []
var _proximo_id: int = 1


## Solicita um pouso. Retorna o id da operação na fila.
func solicitar_pouso(aeronave_id: String) -> int:
	return _adicionar_operacao("pouso", aeronave_id)


## Solicita uma decolagem. Retorna o id da operação na fila.
func solicitar_decolagem(aeronave_id: String) -> int:
	return _adicionar_operacao("decolagem", aeronave_id)


func _adicionar_operacao(tipo: String, aeronave_id: String) -> int:
	var operacao := {
		"id": _proximo_id,
		"tipo": tipo,
		"aeronave_id": aeronave_id,
		"tempo_espera": 0.0,
	}
	_proximo_id += 1
	fila_operacoes.append(operacao)
	operacao_solicitada.emit(operacao)
	return int(operacao["id"])


func _process(delta: float) -> void:
	# Acumula o tempo de espera de cada operação na fila.
	for operacao in fila_operacoes:
		operacao["tempo_espera"] = float(operacao["tempo_espera"]) + delta


## Autoriza a próxima operação da fila — só se houver pista livre.
## Retorna a operação autorizada ou um dicionário vazio quando não foi possível.
func autorizar_proxima_operacao() -> Dictionary:
	if fila_operacoes.is_empty():
		return {}
	if pista != null and not pista.esta_livre():
		return {}
	var operacao: Dictionary = fila_operacoes.pop_front()
	if pista != null:
		# A pista fica ocupada até a aeronave liberar (Runway.liberar()).
		pista.ocupar(str(operacao["aeronave_id"]))
	operacao_autorizada.emit(operacao)
	return operacao


## Cancela uma operação da fila pelo id. Retorna verdadeiro se encontrou.
func cancelar_operacao(id: int) -> bool:
	for i in range(fila_operacoes.size()):
		if int(fila_operacoes[i]["id"]) == id:
			var operacao: Dictionary = fila_operacoes[i]
			fila_operacoes.remove_at(i)
			operacao_cancelada.emit(operacao)
			return true
	return false


## Cancela todas as operações de uma aeronave específica. Retorna quantas foram canceladas.
func cancelar_operacoes_da_aeronave(aeronave_id: String) -> int:
	var canceladas := 0
	for i in range(fila_operacoes.size() - 1, -1, -1):
		if str(fila_operacoes[i]["aeronave_id"]) == aeronave_id:
			var operacao: Dictionary = fila_operacoes[i]
			fila_operacoes.remove_at(i)
			operacao_cancelada.emit(operacao)
			canceladas += 1
	return canceladas


## Quantas operações aguardam na fila.
func operacoes_na_fila() -> int:
	return fila_operacoes.size()
