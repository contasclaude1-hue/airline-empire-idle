# SaveSystem.gd — Persistência do jogo em JSON.
# Salva em user://save.json, com backup automático em
# user://save_backup.json antes de cada sobrescrita. Se o save principal
# estiver corrompido (JSON inválido), tenta carregar o backup.
class_name SaveSystem
extends Node

# Caminho do save principal e do backup.
const CAMINHO_SAVE: String = "user://save.json"
const CAMINHO_BACKUP: String = "user://save_backup.json"


# Retorna true se existir um arquivo de save (principal ou backup).
func existe_save() -> bool:
	return FileAccess.file_exists(CAMINHO_SAVE) or FileAccess.file_exists(CAMINHO_BACKUP)


# Salva o dicionário de dados em JSON. Antes de sobrescrever o save
# principal, copia o conteúdo anterior para o backup.
func salvar_jogo(dados: Dictionary) -> bool:
	# Faz backup do save anterior, se ele existir.
	if FileAccess.file_exists(CAMINHO_SAVE):
		var conteudo_antigo: String = FileAccess.get_file_as_string(CAMINHO_SAVE)
		var arquivo_backup: FileAccess = FileAccess.open(CAMINHO_BACKUP, FileAccess.WRITE)
		if arquivo_backup != null:
			arquivo_backup.store_string(conteudo_antigo)
			arquivo_backup.close()
		else:
			push_warning("SaveSystem: não foi possível criar o backup do save.")

	var texto_json: String = JSON.stringify(dados)
	var arquivo: FileAccess = FileAccess.open(CAMINHO_SAVE, FileAccess.WRITE)
	if arquivo == null:
		push_error("SaveSystem: não foi possível abrir %s para escrita." % CAMINHO_SAVE)
		return false
	arquivo.store_string(texto_json)
	arquivo.close()
	return true


# Carrega o save principal. Se o JSON estiver inválido, tenta o backup.
# Retorna um dicionário vazio quando não há save válido.
func carregar_jogo() -> Dictionary:
	if FileAccess.file_exists(CAMINHO_SAVE):
		var dados: Dictionary = _ler_json(CAMINHO_SAVE)
		if not dados.is_empty():
			return dados
		push_warning("SaveSystem: save principal corrompido; tentando o backup.")

	if FileAccess.file_exists(CAMINHO_BACKUP):
		var dados_backup: Dictionary = _ler_json(CAMINHO_BACKUP)
		if not dados_backup.is_empty():
			push_warning("SaveSystem: backup restaurado com sucesso.")
			return dados_backup
		push_error("SaveSystem: backup também está corrompido.")

	return {}


# Apaga o save principal e o backup.
func excluir_save() -> void:
	if FileAccess.file_exists(CAMINHO_SAVE):
		DirAccess.remove_absolute(CAMINHO_SAVE)
	if FileAccess.file_exists(CAMINHO_BACKUP):
		DirAccess.remove_absolute(CAMINHO_BACKUP)


# Lê um arquivo JSON e devolve o dicionário. Dicionário vazio em caso
# de arquivo ausente, JSON inválido ou conteúdo que não é dicionário.
func _ler_json(caminho: String) -> Dictionary:
	var arquivo: FileAccess = FileAccess.open(caminho, FileAccess.READ)
	if arquivo == null:
		push_error("SaveSystem: não foi possível abrir %s para leitura." % caminho)
		return {}
	var texto: String = arquivo.get_as_text()
	arquivo.close()

	var resultado: JSON = JSON.new()
	var erro: Error = resultado.parse(texto)
	if erro != OK:
		push_error("SaveSystem: JSON inválido em %s: %s" % [caminho, resultado.get_error_message()])
		return {}
	if typeof(resultado.data) != TYPE_DICTIONARY:
		push_error("SaveSystem: conteúdo de %s não é um dicionário." % caminho)
		return {}
	return resultado.data


# Garante os campos esperados no dicionário carregado, preenchendo os
# valores padrão quando algum campo estiver ausente (save de versão antiga).
func normalizar_dados(dados: Dictionary) -> Dictionary:
	var padroes: Dictionary = {
		"dinheiro": 50000,
		"total_ganho": 0,
		"aeroportos": ["GRU"],
		"aeronaves": 1,
		"nivel_aeroporto": 1,
		"numero_gerentes": 0,
		"prestigio": 0,
		"dia": 1,
		"hora": 8.0,
		"ultima_saida": "",
		"missoes": {},
		"conquistas": [],
	}
	for chave: String in padroes:
		if not dados.has(chave):
			dados[chave] = padroes[chave]
	return dados
