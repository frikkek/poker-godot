## Tocador de música do jogo: um só, na raiz, fora das cenas. Entrar e sair dos jogos não mexe nele: a música continua,
## o arquivo que estava carregando termina de carregar e, quando uma acaba, a próxima começa em qualquer tela.
## Se a pessoa tem músicas dela na pasta "musicas" ao lado do jogo (.mp3, .ogg, .wav), tocam SÓ as dela (no PC dela).
## Sem nenhuma (ou escolhendo "Músicas do jogo" nas Opções), tocam as que vêm dentro do jogo, como uma rádio pelo relógio:
## todos ouvem a mesma, no mesmo ponto, sem gastar internet.
extends AudioStreamPlayer

signal trocou(titulo: String)

const EXTS := ["mp3", "ogg", "wav"]
static var _eu: AudioStreamPlayer
var faixas: Array[String] = []
var index := -1
var radio := true                    # seguindo o relógio (igual para todos)
var titulo := ""
var abafa := 0.0                     # 0 = normal, 1 = quase muda (alguém tocando piano por perto)
var _fonte := 0
var _tarefa := -1                    # tarefa que está lendo a música em segundo plano
var _lida: Array = [null]            # onde a tarefa deixa o que leu
var _lendo := ""
var _ruins := 0


## O tocador (criado na primeira vez que alguém pede).
static func pega() -> AudioStreamPlayer:
	if _eu == null or not is_instance_valid(_eu):
		_eu = (load("res://scripts/musica.gd") as GDScript).new()
		_eu.name = "MusicaJukebox"
		_eu.bus = "Music"
		(Engine.get_main_loop() as SceneTree).root.add_child.call_deferred(_eu)
	return _eu


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_fonte = Settings.jukebox_fonte
	faixas = find_tracks()
	finished.connect(_acabou)
	Settings.changed.connect(_opcoes)
	comeca()


static func music_dirs() -> Array[String]:
	var out: Array[String] = []
	if OS.has_feature("template"):
		var aqui := OS.get_executable_path().get_base_dir()
		out.append(aqui.path_join("musicas"))
		out.append(aqui.get_base_dir().path_join("musicas"))   # jogo dentro de uma subpasta: a pasta pode estar um nível acima
	else:
		out.append(ProjectSettings.globalize_path("res://").path_join("../musicas").simplify_path())
	out.append(ProjectSettings.globalize_path("user://musicas"))
	return out


static func find_tracks() -> Array[String]:
	var minhas := minhas_musicas()
	if Settings.jukebox_fonte == 0 and not minhas.is_empty():
		return minhas
	var out: Array[String] = []
	for f in ResourceLoader.list_directory("res://assets/musicas"):
		if f.get_extension() == "ogg":
			out.append("res://assets/musicas/" + f)
	out.sort()
	return out


## Músicas da pasta da pessoa (a mesma música em duas pastas conta uma vez).
static func minhas_musicas() -> Array[String]:
	var out: Array[String] = []
	var nomes := {}
	for d in music_dirs():
		var dir := DirAccess.open(d)
		if dir == null:
			continue
		for f in dir.get_files():
			if f.get_extension().to_lower() in EXTS and not nomes.has(f):
				nomes[f] = true
				out.append(d.path_join(f))
	return out


static func load_track(path: String) -> AudioStream:
	if path.begins_with("res://"):
		return load(path)
	match path.get_extension().to_lower():
		"mp3": return AudioStreamMP3.load_from_file(path)
		"ogg": return AudioStreamOggVorbis.load_from_file(path)
		"wav": return AudioStreamWAV.load_from_file(path)
	return null


## Trocou "Jukebox toca" nas Opções: muda na hora.
func _opcoes() -> void:
	if _fonte == Settings.jukebox_fonte:
		return
	_fonte = Settings.jukebox_fonte
	var novas := find_tracks()
	if novas == faixas:
		return
	faixas = novas
	index = -1
	stop()
	comeca()


## Que música a "rádio" está tocando agora: [índice, segundo]. Mesma conta em todos os PCs (hora do relógio).
static func on_air(now: float, lengths: Array) -> Array:
	var total := 0.0
	for l in lengths:
		total += l
	if total <= 0.0:
		return [0, 0.0]
	var at := fmod(now, total)
	for i in lengths.size():
		if at < lengths[i]:
			return [i, at]
		at -= lengths[i]
	return [0, 0.0]


## Entra na rádio, no ponto em que ela está (ou começa a fila da pessoa).
func comeca() -> void:
	radio = true
	var streams := []
	var lengths := []
	for p in faixas:
		if p.begins_with("res://"):
			streams.append(load(p))
			lengths.append((streams.back() as AudioStream).get_length())
	if streams.is_empty():
		proxima()
		return
	var a := on_air(Time.get_unix_time_from_system(), lengths)
	index = a[0]
	_nome(faixas[index])
	stream = streams[index]
	play(a[1])


func _acabou() -> void:
	if radio:
		comeca()
	else:
		proxima()


func proxima() -> void:
	if faixas.is_empty() or _tarefa != -1:
		return
	index = (index + 1) % faixas.size()
	if index == 0 and not radio and faixas[0].begins_with("res://"):   # deu a volta na fila: volta para a rádio
		comeca()
		return
	radio = false
	_lendo = faixas[index]
	_nome(_lendo)
	# ler um mp3 grande trava o jogo: lê numa tarefa e toca quando terminar
	var caminho := _lendo
	var caixa := [null]
	_lida = caixa
	_tarefa = WorkerThreadPool.add_task(func(): caixa[0] = load_track(caminho))


func _toca(s: AudioStream) -> void:
	if s == null:   # arquivo ruim: pula para a próxima (se todas forem ruins, para)
		_ruins += 1
		if _ruins <= faixas.size():
			proxima()
		return
	_ruins = 0
	if s is AudioStreamMP3:
		(s as AudioStreamMP3).loop = false
	stream = s
	# coletânea comprida entra no ponto do relógio, como rádio (não começa sempre do mesmo pedaço)
	play(fmod(Time.get_unix_time_from_system(), s.get_length()) if s.get_length() > 900.0 else 0.0)


func _nome(caminho: String) -> void:
	var n := caminho.get_file().get_basename().replace("_", " ")
	titulo = n if n.length() <= 42 else n.substr(0, 40) + "…"
	trocou.emit(titulo)


func _process(delta: float) -> void:
	if _tarefa != -1 and WorkerThreadPool.is_task_completed(_tarefa):
		WorkerThreadPool.wait_for_task_completion(_tarefa)
		_tarefa = -1
		if faixas.has(_lendo):   # (trocou a fonte no meio: a fila nova já está tocando)
			_toca(_lida[0])
		elif not playing:
			proxima()
	volume_db = lerpf(volume_db, lerpf(0.0, -26.0, clampf(abafa, 0.0, 1.0)), clampf(delta * 3.0, 0.0, 1.0))


func _exit_tree() -> void:
	if _tarefa != -1:
		WorkerThreadPool.wait_for_task_completion(_tarefa)
		_tarefa = -1
