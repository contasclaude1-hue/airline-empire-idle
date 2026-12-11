# UpdateManager.gd — Atualização OTA (over-the-air).
# Verifica um version.json remoto, compara o version_code com o atual e,
# se houver versão nova, baixa o pacote. Nunca apaga user://save.json:
# a atualização só toca nos arquivos do jogo, nunca no save do jogador.
class_name UpdateManager
extends Node

# Sinal emitido quando há atualização disponível (nova versão + URL).
signal update_disponivel(nova_versao: int, url_download: String)
# Sinal emitido quando não há atualização (já está na versão mais recente).
signal sem_atualizacao(versao_atual: int)
# Sinal de progresso do download, de 0.0 a 1.0.
signal progresso_download(progresso: float)
# Sinal emitido quando o download termina e passa na validação.
signal download_concluido(caminho: String)
# Sinal emitido quando algo falha (rede, JSON inválido, validação).
signal update_falhou(motivo: String)
# Sinal emitido quando a instalação foi solicitada (o Android abre o
# instalador e pede a confirmação do jogador — não há instalação
# silenciosa fora da Play Store).
signal instalacao_solicitada(caminho: String)

# Versão atual do jogo (incrementar a cada release — acompanha o
# version_code do preset de exportação e o version.json do repositório).
const VERSAO_ATUAL: int = 2
# URL do version.json no GitHub (repositório público do jogo).
# A OTA verifica este arquivo ao abrir o jogo; sem placeholder.
const UPDATE_URL_PADRAO: String = "https://raw.githubusercontent.com/contasclaude1-hue/airline-empire-idle/main/version.json"

# URL do version.json remoto (padrão: GitHub do projeto).
var update_url: String = UPDATE_URL_PADRAO
# Caminho local onde o pacote baixado é salvo.
var caminho_download: String = "user://update/airline-empire-v%s.apk"

var _http_verificacao: HTTPRequest = null
var _http_download: HTTPRequest = null
var _baixando: bool = false
var _tamanho_esperado: int = 0
var _versao_baixada: int = 0
# Último resultado da verificação, para a UI ler ao abrir (a verificação
# pode terminar antes da UI conectar os sinais).
var ultima_verificacao: Dictionary = {"estado": "nao_verificado"}
# Caminho do pacote baixado e validado, pronto para instalar.
var caminho_baixado: String = ""
# Redirecionamentos seguidos nesta verificação/download (limite de segurança).
var _redirecionamentos: int = 0
const MAX_REDIRECIONAMENTOS: int = 5
const CODIGOS_REDIRECIONAMENTO: Array[int] = [301, 302, 303, 307, 308]


func _ready() -> void:
	_http_verificacao = HTTPRequest.new()
	_http_verificacao.name = "HTTPVerificacao"
	add_child(_http_verificacao)
	_http_verificacao.request_completed.connect(_on_verificacao_concluida)

	_http_download = HTTPRequest.new()
	_http_download.name = "HTTPDownload"
	add_child(_http_download)
	_http_download.request_completed.connect(_on_download_concluido)


func _process(_delta: float) -> void:
	# HTTPRequest não tem sinal de progresso: sondamos os bytes baixados.
	if _baixando and _http_download != null:
		var total: int = _http_download.get_body_size()
		if total > 0:
			var baixado: int = _http_download.get_downloaded_bytes()
			progresso_download.emit(clampf(float(baixado) / float(total), 0.0, 1.0))


# Verifica se há atualização no GitHub. Retorna false se a URL estiver
# vazia. Uma verificação por sessão é o bastante (o jogo chama ao abrir).
func verificar_atualizacao() -> bool:
	if update_url.is_empty():
		return false
	if ultima_verificacao.get("estado") == "verificando":
		return false
	_redirecionamentos = 0
	ultima_verificacao = {"estado": "verificando"}
	var erro: Error = _http_verificacao.request(update_url)
	if erro != OK:
		ultima_verificacao = {"estado": "falha", "motivo": "Falha ao iniciar a verificação: %s" % error_string(erro)}
		update_falhou.emit(String(ultima_verificacao["motivo"]))
		return false
	return true


# Resposta da verificação: segue redirecionamentos (o GitHub usa 302 em
# alguns endpoints), compara version_code e decide o próximo passo.
func _on_verificacao_concluida(resultado: int, codigo_resposta: int, cabecalhos: PackedStringArray, corpo: PackedByteArray) -> void:
	if resultado != HTTPRequest.RESULT_SUCCESS:
		_falhar_verificacao("Verificação falhou (rede).")
		return
	if codigo_resposta in CODIGOS_REDIRECIONAMENTO:
		var destino := _cabecalho(cabecalhos, "location")
		if destino.is_empty() or _redirecionamentos >= MAX_REDIRECIONAMENTOS:
			_falhar_verificacao("Verificação falhou (redirecionamento inválido).")
			return
		_redirecionamentos += 1
		var erro: Error = _http_verificacao.request(destino)
		if erro != OK:
			_falhar_verificacao("Verificação falhou ao seguir redirecionamento.")
		return
	if codigo_resposta != 200:
		_falhar_verificacao("Verificação falhou (HTTP %d)." % codigo_resposta)
		return

	var json: JSON = JSON.new()
	if json.parse(corpo.get_string_from_utf8()) != OK:
		_falhar_verificacao("version.json inválido.")
		return
	if typeof(json.data) != TYPE_DICTIONARY:
		_falhar_verificacao("version.json não é um dicionário.")
		return

	var dados: Dictionary = json.data
	var versao_remota: int = int(dados.get("version_code", 0))
	if versao_remota <= VERSAO_ATUAL:
		ultima_verificacao = {"estado": "atualizado", "versao": VERSAO_ATUAL}
		sem_atualizacao.emit(VERSAO_ATUAL)
		return

	_tamanho_esperado = int(dados.get("tamanho_bytes", 0))
	_versao_baixada = versao_remota
	var url_download: String = String(dados.get("download_url", ""))
	ultima_verificacao = {
		"estado": "disponivel",
		"versao": versao_remota,
		"versao_nome": String(dados.get("version_name", "")),
		"url_download": url_download,
		"notas": String(dados.get("notas", "")),
	}
	update_disponivel.emit(versao_remota, url_download)


func _falhar_verificacao(motivo: String) -> void:
	ultima_verificacao = {"estado": "falha", "motivo": motivo}
	update_falhou.emit(motivo)


## Extrai um cabeçalho HTTP (case-insensitive) da resposta.
func _cabecalho(cabecalhos: PackedStringArray, nome: String) -> String:
	for cabecalho in cabecalhos:
		var partes: PackedStringArray = cabecalho.split(":", true, 1)
		if partes.size() == 2 and partes[0].strip_edges().to_lower() == nome.to_lower():
			return partes[1].strip_edges()
	return ""


# Baixa o pacote da atualização para user://update/. Retorna false se a
# URL for vazia ou se já houver um download em andamento.
func baixar_atualizacao(url_download: String) -> bool:
	if url_download.is_empty():
		update_falhou.emit("URL de download vazia.")
		return false
	if _baixando:
		return false

	# Garante que a pasta de download exista (nunca toca em save.json).
	DirAccess.make_dir_recursive_absolute("user://update")
	var caminho: String = caminho_download % str(_versao_baixada)
	_http_download.download_file = caminho
	_redirecionamentos = 0
	var erro: Error = _http_download.request(url_download)
	if erro != OK:
		update_falhou.emit("Falha ao iniciar o download: %s" % error_string(erro))
		return false
	_baixando = true
	progresso_download.emit(0.0)
	return true


# Resposta do download: segue redirecionamentos (o download da Release
# do GitHub usa 302), valida o tamanho e confirma a conclusão.
# Em caso de falha, o arquivo parcial é apagado; o save nunca é tocado.
func _on_download_concluido(resultado: int, codigo_resposta: int, cabecalhos: PackedStringArray, _corpo: PackedByteArray) -> void:
	var caminho: String = caminho_download % str(_versao_baixada)
	if resultado != HTTPRequest.RESULT_SUCCESS:
		_baixando = false
		_remover_arquivo_parcial(caminho)
		update_falhou.emit("Download falhou (rede).")
		return
	if codigo_resposta in CODIGOS_REDIRECIONAMENTO:
		var destino := _cabecalho(cabecalhos, "location")
		if destino.is_empty() or _redirecionamentos >= MAX_REDIRECIONAMENTOS:
			_baixando = false
			_remover_arquivo_parcial(caminho)
			update_falhou.emit("Download falhou (redirecionamento inválido).")
			return
		_redirecionamentos += 1
		# O HTTPRequest com download_file segue o redirecionamento
		# reenviando para a nova URL (o arquivo parcial é sobrescrito).
		var erro: Error = _http_download.request(destino)
		if erro != OK:
			_baixando = false
			_remover_arquivo_parcial(caminho)
			update_falhou.emit("Download falhou ao seguir redirecionamento.")
		return
	_baixando = false
	if codigo_resposta != 200:
		_remover_arquivo_parcial(caminho)
		update_falhou.emit("Download falhou (HTTP %d)." % codigo_resposta)
		return
	if not _validar_download(caminho):
		_remover_arquivo_parcial(caminho)
		update_falhou.emit("Download inválido: tamanho diferente do esperado.")
		return
	caminho_baixado = caminho
	progresso_download.emit(1.0)
	download_concluido.emit(caminho)


# Solicita a instalação do pacote baixado e validado.
# O Android NÃO permite instalação silenciosa fora da Play Store: o
# sistema abre o instalador e o jogador confirma com um toque. Como o
# pacote novo tem o mesmo nome de pacote e a mesma assinatura (debug
# keystore) da versão instalada, o Android atualiza por cima e o save
# (user://save.json) é preservado. Retorna false se não houver pacote
# validado.
func instalar_atualizacao() -> bool:
	if caminho_baixado.is_empty() or not FileAccess.file_exists(caminho_baixado):
		update_falhou.emit("Nenhuma atualização baixada para instalar.")
		return false
	if not OS.has_feature("android"):
		# Fora do Android (editor/teste): só informa onde está o arquivo.
		print("UpdateManager: pacote pronto em %s (instalar só no Android)." % caminho_baixado)
		instalacao_solicitada.emit(caminho_baixado)
		return true
	# Caminho absoluto do APK no armazenamento interno do app; o
	# FileProvider do template Godot expõe essa pasta (files-path).
	var caminho_absoluto: String = OS.get_user_data_dir() + "/update/airline-empire-v%s.apk" % str(_versao_baixada)
	var erro: Error = OS.shell_open("file://" + caminho_absoluto)
	if erro != OK:
		update_falhou.emit("Não foi possível abrir o instalador. Ative 'Instalar apps desconhecidos' para o jogo e tente de novo.")
		return false
	instalacao_solicitada.emit(caminho_baixado)
	return true


# Validação simples: arquivo existe, não está vazio e, quando o
# version.json informou o tamanho, bate com o esperado.
func _validar_download(caminho: String) -> bool:
	if not FileAccess.file_exists(caminho):
		return false
	var arquivo: FileAccess = FileAccess.open(caminho, FileAccess.READ)
	if arquivo == null:
		return false
	var tamanho: int = int(arquivo.get_length())
	arquivo.close()
	if tamanho <= 0:
		return false
	if _tamanho_esperado > 0 and tamanho != _tamanho_esperado:
		return false
	return true


func _remover_arquivo_parcial(caminho: String) -> void:
	if FileAccess.file_exists(caminho):
		DirAccess.remove_absolute(caminho)
