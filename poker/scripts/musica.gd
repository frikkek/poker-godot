## Tocador de música do jogo: um só, na raiz, fora das cenas. Entrar e sair dos jogos não mexe nele: a música continua,
## o arquivo que estava carregando termina de carregar e, quando uma acaba, a próxima começa em qualquer tela.
## A música muda com o lugar (vai_para): no cassino e nas mesas, a jukebox; na sala de música e nos quartos, o rádio de lá,
## que toca de vez em quando; no quintal, nada (só os grilos).
## Jukebox: se a pessoa tem músicas dela na pasta "musicas" ao lado do jogo (.mp3, .ogg, .wav), tocam SÓ as dela (no PC dela).
## Sem nenhuma (ou escolhendo "Músicas do jogo"), tocam as que vêm dentro do jogo, como uma rádio pelo relógio:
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
## lugar → [pasta das músicas do jogo, de onde sai o som, silêncio entre uma e outra (s)]
const LUGARES := {"cassino": ["res://assets/musicas", Vector3(0, 1.3, -8.0), 0.0], "sala": ["res://assets/musicas/sala", Vector3(12.45, 0.75, 5.6), 100.0],
	"porao": ["res://assets/musicas/porao", Vector3(3.4, 1.0, -1.5), 0.0], "disco": ["res://assets/musicas/disco", Vector3(25.8, -1.6, 15.0), 0.0], "": ["", Vector3(0, 1.3, -8.0), 0.0]}
var lugar := "cassino"
var _sozinha := false
var pausada := false                 # a pessoa apertou pausa
var pulos := 0                       # músicas puladas na discoteca (igual para todos)
var tv := false                      # a televisão está passando filme: o rádio da sala abaixa
var _quer := "cassino"
var _espera := 0.0
var _abafado := 0.0
var _corta := 0.0                    # 1 = calada para trocar de lugar
var _guarda := {}                    # lugar → o que estava tocando lá
var _silencio := 0.0                 # segundos até a próxima do rádio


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
	faixas = find_tracks(lugar)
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


static func find_tracks(onde := "cassino") -> Array[String]:
	var minhas := minhas_musicas("disco" if onde == "disco" else "") if onde in ["cassino", "disco"] else ([] as Array[String])   # discoteca: a pasta musicas/disco
	if Settings.jukebox_fonte == 0 and not minhas.is_empty():
		return minhas
	var out: Array[String] = []
	var pasta: String = LUGARES[onde][0]
	for f in ResourceLoader.list_directory(pasta) if pasta != "" else PackedStringArray():
		if f.get_extension() == "ogg":
			out.append(pasta.path_join(f))
	out.sort()
	return out


## Músicas da pasta da pessoa (a mesma música em duas pastas conta uma vez).
static func minhas_musicas(sub := "") -> Array[String]:
	var out: Array[String] = []
	var nomes := {}
	for d in music_dirs():
		if sub != "":
			d = d.path_join(sub)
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
	_guarda.erase("cassino")
	_guarda.erase("disco")
	if lugar != "cassino":
		return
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


## O lugar onde a pessoa está ("cassino", "sala" ou ""). Troca com calma, para não picotar em cima da porta.
func vai_para(l: String) -> void:
	if l != _quer:
		_quer = l
		_espera = 1.2


func origem() -> Vector3:
	return LUGARES[lugar][1]


func _muda_lugar() -> void:
	_guarda[lugar] = [stream, index, radio, titulo, get_playback_position() if playing else -1.0, Time.get_ticks_msec(), faixas]
	stop()
	lugar = _quer
	_silencio = 0.0
	var g: Array = _guarda.get(lugar, [])
	if g.is_empty() or g[2] or g[0] == null:
		faixas = find_tracks(lugar)
		if faixas.is_empty():
			index = -1
			titulo = ""
			stream = null
			trocou.emit("")
		else:
			comeca()
		return
	stream = g[0]
	index = g[1]
	radio = false
	faixas = g[6]
	titulo = g[3]
	trocou.emit(titulo)
	var em: float = g[4] + (Time.get_ticks_msec() - g[5]) / 1000.0   # (continuou tocando lá)
	if g[4] < 0.0 or em >= stream.get_length():
		proxima()
	else:
		play(em)


## Entra na rádio, no ponto em que ela está (ou começa a fila da pessoa).
func comeca() -> void:
	radio = true
	var streams := []
	var lengths := []
	for p in faixas:
		if p.begins_with("res://"):
			streams.append(load(p))
			lengths.append((streams.back() as AudioStream).get_length() + float(LUGARES[lugar][2]))
	if streams.is_empty():
		proxima()
		return
	var a := on_air(Time.get_unix_time_from_system(), lengths)
	index = a[0]
	stream = streams[index]
	if lugar == "disco" and pulos % streams.size() != 0:   # alguém trocou a música na cabine: todos pulam o mesmo tanto
		index = (index + pulos) % streams.size()
		stream = streams[index]
		a[1] = fmod(a[1], maxf(stream.get_length() - 1.0, 1.0))
	if a[1] >= stream.get_length():   # o rádio está quieto entre uma música e outra
		_silencio = maxf(0.5, lengths[index] - a[1])
		titulo = ""
		trocou.emit("")
		return
	_nome(faixas[index])
	play(a[1])


## Trocaram a música na cabine do DJ (discoteca.gd): a conta do relógio anda "n" músicas.
func pula_disco(n: int) -> void:
	if n == pulos:
		return
	pulos = maxi(n, 0)
	if lugar != "disco" or faixas.is_empty():
		return
	if radio:
		comeca()
	else:   # músicas da pasta da pessoa
		proxima()


func _acabou() -> void:
	if radio:
		comeca()
	else:
		_sozinha = true   # acabou e foi para a próxima: sem aviso
		proxima()


## J = próxima, Shift+J = anterior, K = pausar, em qualquer jogo (só no PC de quem apertou). Escrevendo no chat ou tocando um instrumento, a letra não chega aqui.
func _unhandled_key_input(e: InputEvent) -> void:
	if not e is InputEventKey or not e.pressed or e.echo or e.ctrl_pressed or e.alt_pressed:
		return
	var cena := get_tree().current_scene
	var andando := cena != null and (cena.scene_file_path.ends_with("lobby.tscn") or cena.scene_file_path.ends_with("arena.tscn"))
	match preload("res://scripts/teclas.gd").de(e, "salao" if andando else "mesa"):
		KEY_J:
			proxima(-1 if e.shift_pressed else 1)
		KEY_K:
			pausa()
			mostra_nome()


## O cartãozinho com o nome da música, no alto à esquerda, nas telas que não têm o do salão.
func mostra_nome() -> void:
	var cena := get_tree().current_scene
	if titulo == "" or cena == null or (cena.scene_file_path.ends_with("lobby.tscn") and not pausada):
		return
	Net.toast("%s  %s" % ["❚❚" if pausada else "♪", titulo], 2.2)


func pausa() -> void:
	pausada = not pausada
	stream_paused = pausada


func proxima(passo := 1) -> void:
	if _tarefa != -1:
		return
	if faixas.size() < 2:   # lugar sem música (quintal, mata-mata) ou com uma só (Pavio): entram as da jukebox
		for f in find_tracks("cassino"):
			if not f in faixas:
				faixas.append(f)
	if faixas.is_empty():
		return
	index = posmod(index + passo, faixas.size())
	_poe(index)
	if passo != 0 and not _sozinha:
		mostra_nome()
	_sozinha = false


## Toca uma da lista, só no PC desta pessoa.
func escolhe(i: int) -> void:
	if _tarefa == -1 and i >= 0 and i < faixas.size():
		_ruins = 0
		_poe(i)


func _poe(i: int) -> void:
	index = i
	_silencio = 0.0
	pausada = false
	stream_paused = false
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
	_espera -= delta
	var troca := _quer != lugar and _espera <= 0.0 and _tarefa == -1
	_corta = move_toward(_corta, 1.0 if troca else 0.0, delta / 0.9)
	if troca and _corta >= 1.0:
		_muda_lugar()
	if _silencio > 0.0:
		_silencio -= delta
		if _silencio <= 0.0:
			comeca()
	if _tarefa != -1 and WorkerThreadPool.is_task_completed(_tarefa):
		WorkerThreadPool.wait_for_task_completion(_tarefa)
		_tarefa = -1
		if faixas.has(_lendo):   # (trocou a fonte no meio: a fila nova já está tocando)
			_toca(_lida[0])
		elif not playing:
			proxima()
	_abafado = lerpf(_abafado, lerpf(0.0, -26.0, clampf(maxf(abafa, 1.0 if tv and lugar == "sala" else 0.0), 0.0, 1.0)), clampf(delta * 3.0, 0.0, 1.0))
	volume_db = _abafado - 50.0 * _corta * _corta + (-3.0 if lugar == "sala" else 0.0)


func _exit_tree() -> void:
	if _tarefa != -1:
		WorkerThreadPool.wait_for_task_completion(_tarefa)
		_tarefa = -1
