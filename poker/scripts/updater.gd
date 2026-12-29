## Atualização pelo GitHub Releases (igual ao HandDump): sem login nem token.
## Segurança: só arquivos da Release do próprio repositório, por HTTPS com certificado verificado,
## e aceitos apenas se o SHA-256 bater com o SHA256SUMS.txt da mesma Release.
## Troca do .exe: o Windows deixa RENOMEAR um .exe aberto. Então: baixa o novo ao lado,
## renomeia o atual para ".old.exe", põe o novo no lugar, abre o novo e fecha este.
## O novo, ao abrir, apaga o ".old.exe" (remove_old()).
extends Node

signal status_changed(text: String)
signal update_available(version: String)
signal pronta(version: String)   # baixada e conferida: falta só trocar o arquivo e reabrir

const REPO := "frikkek/poker-godot"
const LATEST_API := "https://api.github.com/repos/" + REPO + "/releases/latest"
const DOWNLOAD_PREFIX := "https://github.com/" + REPO + "/releases/download/"
const ASSET := "PorCaria.exe"
const OLD_ASSET := "PokerDosAmigos.exe"   # nome antigo: as versões velhas ainda procuram por ele
const SUMS := "SHA256SUMS.txt"
const MAX_SIZE := 2000000000   # o jogo tem mais de 1 GB; o GitHub aceita até 2 GB por arquivo (com 400 MB aqui, nada atualizava desde a 0.20)
const TEMPO_LISTA := 30.0    # s: respostas pequenas (versões, lista de verificação)

var latest := ""             # versão nova achada ("" = nenhuma)
var _assets := {}            # nome → URL
var _page := ""
var _http: HTTPRequest
var _busy := false
var _responder := false      # clicaram em procurar enquanto a busca silenciosa ainda corria
var _novo := ""              # arquivo já conferido, esperando a troca
var no_menu := false         # com o menu na tela pode trocar e reabrir; dentro de um mundo, espera
var tentativas := 8          # quedas seguidas SEM chegar nada antes de desistir
var pausa := 2.0             # s entre uma tentativa e outra
const PEDACO := 48 * 1024 * 1024   # baixa em pedaços: se a internet cai, continua de onde parou
const DE_NOVO := 180.0       # s: com o menu aberto, procura outra vez
static var unico: Node = null
var limite_parado := 30.0    # s sem chegar NENHUM byte = conexão caiu (o download em si pode demorar)


## Um atualizador só para o jogo todo, preso na raiz: entrar num mundo não cancela o download.
static func do_jogo(tree: SceneTree) -> Node:
	if unico == null or not is_instance_valid(unico):
		unico = (load("res://scripts/updater.gd") as GDScript).new()
		unico.name = "Atualizador"
		tree.root.add_child.call_deferred(unico)
	return unico


static func current_version() -> String:
	return str(ProjectSettings.get_setting("application/config/version", "0.0.0"))


static func _parse(v: String) -> Array:
	var out: Array = []
	for part in v.lstrip("vV").split("-")[0].split("."):
		out.append(int(part))
	while out.size() < 3:
		out.append(0)
	return out


static func is_newer(remote: String, local: String) -> bool:
	var a := _parse(remote)
	var b := _parse(local)
	for i in 3:
		if a[i] != b[i]:
			return a[i] > b[i]
	return false


## Só o .exe exportado se atualiza sozinho (no editor do Godot não).
static func can_self_update() -> bool:
	return OS.has_feature("template") and OS.get_executable_path().get_extension().to_lower() == "exe"


## Chamado ao abrir: apaga o .exe antigo que ficou da última atualização.
static func remove_old() -> void:
	if not can_self_update():
		return
	var exe := OS.get_executable_path()
	var dir := exe.get_base_dir()
	# Nome novo. NÃO dá para renomear o .exe aberto: o jogo lê as cenas de dentro dele
	# enquanto roda (renomear quebrava "Criar mundo"). Então o PokerDosAmigos.exe faz uma
	# cópia PorCaria.exe, abre a cópia e fecha; o PorCaria.exe apaga o nome antigo.
	if exe.get_file().to_lower() == OLD_ASSET.to_lower():
		var novo := dir.path_join(ASSET)
		if not FileAccess.file_exists(novo):
			DirAccess.copy_absolute(exe, novo)
		if FileAccess.file_exists(novo) and FileAccess.get_size(novo) == FileAccess.get_size(exe):
			var user_args := OS.get_cmdline_user_args()
			OS.create_process(novo, (["--"] + Array(user_args)) if user_args.size() > 0 else [])
			(Engine.get_main_loop() as SceneTree).quit()
		return
	for old in [exe.get_basename() + ".old.exe", dir.path_join("PokerDosAmigos.old.exe"), dir.path_join("PorCaria.old.exe"), dir.path_join(OLD_ASSET)]:
		for i in 20:
			if not FileAccess.file_exists(old) or DirAccess.remove_absolute(old) == OK:
				break
			OS.delay_msec(250)
	for f in DirAccess.get_files_at(dir):   # sobra de download de uma versão que já não interessa
		if f.begins_with("PorCaria-") and f.ends_with(".part") and not is_newer(f.trim_prefix("PorCaria-").trim_suffix(".part"), current_version()):
			DirAccess.remove_absolute(dir.path_join(f))


func _ready() -> void:
	_http = HTTPRequest.new()
	# Pedaços grandes: com o padrão baixa só 64 KB por quadro (4 MB/s a 60 fps).
	# Sem thread de propósito: com ela, cancelar uma conexão parada trava o jogo.
	_http.download_chunk_size = 1024 * 1024
	add_child(_http)
	var tm := Timer.new()
	tm.wait_time = DE_NOVO
	tm.autostart = true
	tm.timeout.connect(func():
		if no_menu and _novo == "":
			check(true))
	add_child(tm)


func _fetch(url: String) -> Array:
	_http.download_file = ""
	_http.body_size_limit = 8 * 1024 * 1024
	_http.timeout = TEMPO_LISTA
	var err := _http.request(url, ["User-Agent: PorCaria-updater", "Accept: application/vnd.github+json"])
	if err != OK:
		return [ERR_CANT_CONNECT, 0, PackedByteArray()]
	var r: Array = await _http.request_completed
	return [r[0], r[1], r[3]]


## Procura uma versão nova. Emite update_available se achar.
func check(quiet := true) -> void:
	if not quiet:
		_responder = true
	if _busy:
		return
	_busy = true
	if not quiet:
		status_changed.emit("Procurando atualização...")
	var r := await _fetch(LATEST_API)
	var achou := ""
	var arquivos := {}
	if r[0] == HTTPRequest.RESULT_SUCCESS and r[1] == 200:
		var data = JSON.parse_string((r[2] as PackedByteArray).get_string_from_utf8())
		if typeof(data) == TYPE_DICTIONARY and data.has("tag_name"):
			achou = str(data.tag_name).lstrip("vV")
			_page = str(data.get("html_url", ""))
			for a in data.get("assets", []):
				var url := str(a.get("browser_download_url", ""))
				if url.begins_with(DOWNLOAD_PREFIX):
					arquivos[str(a.get("name", ""))] = url
	if achou == "":   # o GitHub limita as perguntas por hora: a página comum da versão não tem esse limite
		achou = await _pela_pagina()
		if achou != "":
			_page = "https://github.com/%s/releases/tag/v%s" % [REPO, achou]
			for n in [ASSET, SUMS]:
				arquivos[n] = "%sv%s/%s" % [DOWNLOAD_PREFIX, achou, n]
	_busy = false
	var dizer := _responder
	_responder = false
	if achou == "":
		if dizer:
			status_changed.emit("Não deu para ver as versões (sem internet ou o repositório não é público). Código %d." % r[1])
		return
	if is_newer(achou, current_version()) and (arquivos.has(ASSET) or arquivos.has(OLD_ASSET)):
		var ja := latest == achou
		latest = achou
		_assets = arquivos
		if not ja or dizer:
			update_available.emit(achou)
		if dizer:
			status_changed.emit("Versão nova: %s (você tem a %s)." % [achou, current_version()])
	elif dizer:
		status_changed.emit("Você já tem a versão mais nova (%s)." % current_version())


## Versão mais nova pelo endereço para onde a página "latest" manda. "" = não deu.
func _pela_pagina() -> String:
	_http.max_redirects = 0
	var err := _http.request("https://github.com/%s/releases/latest" % REPO, ["User-Agent: PorCaria-updater"], HTTPClient.METHOD_HEAD)
	var v := ""
	if err == OK:
		var r: Array = await _http.request_completed
		for c in r[2]:
			if str(c).to_lower().begins_with("location:") and "/releases/tag/v" in str(c):
				v = str(c).get_slice("/releases/tag/v", 1).strip_edges()
	_http.max_redirects = 8
	return v if v.split(".").size() == 3 and v.replace(".", "").is_valid_int() else ""


## Baixa, confere o SHA-256, troca o .exe e reinicia o jogo.
func install() -> void:
	if _novo != "":
		_troca()
		return
	if latest == "" or _busy:
		return
	if not can_self_update():
		status_changed.emit("Atualização automática só funciona no .exe. Abrindo a página da versão...")
		OS.shell_open(_page)
		return
	if not _assets.has(SUMS):
		status_changed.emit("A versão publicada não tem o arquivo de verificação (SHA256SUMS.txt).")
		return
	_busy = true
	status_changed.emit("Baixando a lista de verificação...")
	var r := await _fetch(_assets[SUMS])
	if r[0] != HTTPRequest.RESULT_SUCCESS or r[1] != 200:
		_fail("Não deu para baixar a lista de verificação (código %d)." % r[1])
		return
	var asset_name := ASSET if _assets.has(ASSET) else OLD_ASSET
	var expected := ""
	for line in (r[2] as PackedByteArray).get_string_from_utf8().split("\n"):
		var parts := line.strip_edges().split(" ", false)
		if parts.size() == 2 and parts[1].lstrip("*") == asset_name and parts[0].length() == 64:
			expected = parts[0].to_lower()
	if expected == "":
		_fail("O %s não está na lista de verificação." % asset_name)
		return

	var tmp := OS.get_executable_path().get_base_dir().path_join("PorCaria-%s.part" % latest)
	var res := await _baixar(_assets[asset_name], tmp)
	if res[0] != HTTPRequest.RESULT_SUCCESS or not res[1] in [200, 206]:   # o pedaço que veio fica guardado
		if res[0] == HTTPRequest.RESULT_DOWNLOAD_FILE_CANT_OPEN or res[0] == HTTPRequest.RESULT_DOWNLOAD_FILE_WRITE_ERROR:
			_fail("Não deu para gravar na pasta do jogo (sem espaço ou pasta protegida).")
		elif res[0] == HTTPRequest.RESULT_TIMEOUT:
			_fail("A internet parou no meio do download. Clique em atualizar para continuar de onde parou.")
		else:
			_fail("O download falhou (erro %d, código %d). Clique em atualizar para continuar de onde parou." % [res[0], res[1]])
		return
	status_changed.emit("Conferindo o arquivo...")
	var conta := Thread.new()   # 1 GB: uns segundos, sem travar a tela
	conta.start(func() -> String: return FileAccess.get_sha256(tmp).to_lower())
	while conta.is_alive():
		await get_tree().process_frame
	if conta.wait_to_finish() != expected:
		DirAccess.remove_absolute(tmp)
		_fail("O arquivo baixado não confere com a verificação (SHA-256). Atualização cancelada por segurança.")
		return
	_novo = tmp
	_busy = false
	if no_menu:
		_troca()
	else:   # está jogando: não fecha o jogo na cara da pessoa
		pronta.emit(latest)


## Troca o arquivo do jogo pelo novo e reabre.
func _troca() -> void:
	status_changed.emit("Instalando...")
	var exe := OS.get_executable_path()
	var target := exe.get_base_dir().path_join(ASSET)   # sempre instala com o nome novo
	var old := exe.get_basename() + ".old.exe"
	DirAccess.remove_absolute(old)
	if DirAccess.rename_absolute(exe, old) != OK:
		_fail("Não deu para trocar o arquivo do jogo (a pasta é protegida?). Baixe pela página da versão.")
		return
	if FileAccess.file_exists(target) and target != exe:
		DirAccess.remove_absolute(target)
	if DirAccess.rename_absolute(_novo, target) != OK:
		DirAccess.rename_absolute(old, exe)   # desfaz
		_fail("Não deu para colocar a versão nova no lugar.")
		return
	OS.create_process(target, [])
	get_tree().quit()


## Baixa em pedaços para um arquivo, mostrando a porcentagem. Devolve [resultado, código HTTP].
## Continua o que já estiver no disco; conexão que cai ou para tenta de novo sozinha.
func _baixar(url: String, destino: String) -> Array:
	var arq := FileAccess.open(destino, FileAccess.READ_WRITE if FileAccess.file_exists(destino) else FileAccess.WRITE)
	if arq == null:
		return [HTTPRequest.RESULT_DOWNLOAD_FILE_CANT_OPEN, 0]
	arq.seek_end()
	var feito := arq.get_length()
	var total := -1
	var quedas := 0
	var final := [HTTPRequest.RESULT_SUCCESS, 206]
	_http.download_file = ""
	_http.body_size_limit = MAX_SIZE
	_http.timeout = 0.0
	_diz_quanto(feito, total)
	while total < 0 or feito < total:
		var r := await _pedaco(url, feito, total)
		var certo: bool = r[0] == HTTPRequest.RESULT_SUCCESS
		if certo and r[1] == 416:   # já estava inteiro
			break
		if certo and r[1] >= 400 and r[1] < 500 and r[1] != 408 and r[1] != 429:
			final = [r[0], r[1]]
			break
		if certo and r[1] in [200, 206] and not (r[3] as PackedByteArray).is_empty():
			if r[1] == 200:   # servidor sem pedaços: veio tudo de uma vez
				arq.seek(0)
				feito = 0
				total = r[3].size()
				final[1] = 200
			else:
				for c in r[2]:
					if str(c).to_lower().begins_with("content-range:"):
						total = int(str(c).get_slice("/", 1))
			if not arq.store_buffer(r[3]):
				final = [HTTPRequest.RESULT_DOWNLOAD_FILE_WRITE_ERROR, 0]
				break
			feito += r[3].size()
			quedas = 0
			continue
		quedas += 1
		if quedas >= tentativas:
			final = [r[0] if not certo else HTTPRequest.RESULT_NO_RESPONSE, r[1]]
			break
		status_changed.emit("A internet caiu. Tentando de novo...")
		await get_tree().create_timer(pausa).timeout
	arq.close()
	return final


## Um pedaço do arquivo na memória: [resultado, código, cabeçalhos, bytes].
func _pedaco(url: String, de: int, total: int) -> Array:
	var fim: Array = []   # Array (e não bool): a função anônima guarda a referência, não uma cópia
	var ao_fim := func(res: int, codigo: int, cab: PackedStringArray, corpo: PackedByteArray) -> void:
		fim.append_array([res, codigo, cab, corpo])
	_http.request_completed.connect(ao_fim, CONNECT_ONE_SHOT)
	if _http.request(url, ["User-Agent: PorCaria-updater", "Range: bytes=%d-%d" % [de, de + PEDACO - 1]]) != OK:
		fim.append_array([HTTPRequest.RESULT_CANT_CONNECT, 0, PackedStringArray(), PackedByteArray()])
	var antes := -1
	var mudou := Time.get_ticks_msec()
	while fim.is_empty():
		await get_tree().create_timer(0.3).timeout
		if not fim.is_empty():
			break
		var veio := _http.get_downloaded_bytes()
		if veio != antes:
			antes = veio
			mudou = Time.get_ticks_msec()
		elif Time.get_ticks_msec() - mudou > limite_parado * 1000.0:
			_http.cancel_request()
			fim.append_array([HTTPRequest.RESULT_TIMEOUT, 0, PackedStringArray(), PackedByteArray()])
			break
		_diz_quanto(de + veio, total)
	if _http.request_completed.is_connected(ao_fim):
		_http.request_completed.disconnect(ao_fim)
	return fim


func _diz_quanto(feito: int, total: int) -> void:
	if total > 0:
		status_changed.emit("Baixando a versão %s... %d%% (%d de %d MB)" % [latest, int(feito * 100.0 / total), feito / 1000000, total / 1000000])
	else:
		status_changed.emit("Baixando a versão %s..." % latest)


func _fail(msg: String) -> void:
	_busy = false
	status_changed.emit(msg)
