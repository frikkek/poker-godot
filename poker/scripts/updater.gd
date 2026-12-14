## Atualização pelo GitHub Releases (igual ao HandDump): sem login nem token.
## Segurança: só arquivos da Release do próprio repositório, por HTTPS com certificado verificado,
## e aceitos apenas se o SHA-256 bater com o SHA256SUMS.txt da mesma Release.
## Troca do .exe: o Windows deixa RENOMEAR um .exe aberto. Então: baixa o novo ao lado,
## renomeia o atual para ".old.exe", põe o novo no lugar, abre o novo e fecha este.
## O novo, ao abrir, apaga o ".old.exe" (remove_old()).
extends Node

signal status_changed(text: String)
signal update_available(version: String)

const REPO := "frikkek/poker-godot"
const LATEST_API := "https://api.github.com/repos/" + REPO + "/releases/latest"
const DOWNLOAD_PREFIX := "https://github.com/" + REPO + "/releases/download/"
const ASSET := "PorCaria.exe"
const OLD_ASSET := "PokerDosAmigos.exe"   # nome antigo: as versões velhas ainda procuram por ele
const SUMS := "SHA256SUMS.txt"
const MAX_SIZE := 400 * 1024 * 1024

var latest := ""             # versão nova achada ("" = nenhuma)
var _assets := {}            # nome → URL
var _page := ""
var _http: HTTPRequest
var _busy := false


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


func _ready() -> void:
	_http = HTTPRequest.new()
	_http.timeout = 30
	add_child(_http)


func _fetch(url: String) -> Array:
	_http.download_file = ""
	var err := _http.request(url, ["User-Agent: PorCaria-updater", "Accept: application/vnd.github+json"])
	if err != OK:
		return [ERR_CANT_CONNECT, 0, PackedByteArray()]
	var r: Array = await _http.request_completed
	return [r[0], r[1], r[3]]


## Procura uma versão nova. Emite update_available se achar.
func check(quiet := true) -> void:
	if _busy:
		return
	_busy = true
	if not quiet:
		status_changed.emit("Procurando atualização...")
	var r := await _fetch(LATEST_API)
	_busy = false
	if r[0] != HTTPRequest.RESULT_SUCCESS or r[1] != 200:
		if not quiet:
			status_changed.emit("Não deu para ver as versões (sem internet ou o repositório não é público). Código %d." % r[1])
		return
	var data = JSON.parse_string((r[2] as PackedByteArray).get_string_from_utf8())
	if typeof(data) != TYPE_DICTIONARY or not data.has("tag_name"):
		return
	_assets.clear()
	for a in data.get("assets", []):
		var url := str(a.get("browser_download_url", ""))
		if url.begins_with(DOWNLOAD_PREFIX):
			_assets[str(a.get("name", ""))] = url
	_page = str(data.get("html_url", ""))
	var v := str(data.tag_name).lstrip("vV")
	if is_newer(v, current_version()) and (_assets.has(ASSET) or _assets.has(OLD_ASSET)):
		latest = v
		update_available.emit(v)
		if not quiet:
			status_changed.emit("Versão nova: %s (você tem a %s)." % [v, current_version()])
	elif not quiet:
		status_changed.emit("Você já tem a versão mais nova (%s)." % current_version())


## Baixa, confere o SHA-256, troca o .exe e reinicia o jogo.
func install() -> void:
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

	var exe := OS.get_executable_path()
	var dir := exe.get_base_dir()
	var tmp := dir.path_join("PorCaria.new.exe")
	var target := dir.path_join(ASSET)   # sempre instala com o nome novo
	_http.download_file = tmp
	_http.body_size_limit = MAX_SIZE
	status_changed.emit("Baixando a versão %s..." % latest)
	var err := _http.request(_assets[asset_name], ["User-Agent: PorCaria-updater"])
	if err != OK:
		_fail("Não deu para começar o download.")
		return
	var watch := true
	_progress.call_deferred(func(): return watch)
	var res: Array = await _http.request_completed
	watch = false
	_http.download_file = ""
	if res[0] != HTTPRequest.RESULT_SUCCESS or res[1] != 200:
		DirAccess.remove_absolute(tmp)
		_fail("O download falhou (código %d)." % res[1])
		return
	var got := FileAccess.get_sha256(tmp).to_lower()
	if got != expected:
		DirAccess.remove_absolute(tmp)
		_fail("O arquivo baixado não confere com a verificação (SHA-256). Atualização cancelada por segurança.")
		return

	status_changed.emit("Instalando...")
	var old := exe.get_basename() + ".old.exe"
	DirAccess.remove_absolute(old)
	if DirAccess.rename_absolute(exe, old) != OK:
		DirAccess.remove_absolute(tmp)
		_fail("Não deu para trocar o arquivo do jogo (a pasta é protegida?). Baixe pela página da versão.")
		return
	if FileAccess.file_exists(target) and target != exe:
		DirAccess.remove_absolute(target)
	if DirAccess.rename_absolute(tmp, target) != OK:
		DirAccess.rename_absolute(old, exe)   # desfaz
		_fail("Não deu para colocar a versão nova no lugar.")
		return
	OS.create_process(target, [])
	get_tree().quit()


func _progress(still: Callable) -> void:
	while still.call():
		var total := _http.get_body_size()
		var done := _http.get_downloaded_bytes()
		if total > 0:
			status_changed.emit("Baixando a versão %s... %d%%" % [latest, int(done * 100.0 / total)])
		await get_tree().create_timer(0.3).timeout


func _fail(msg: String) -> void:
	_busy = false
	status_changed.emit(msg)
