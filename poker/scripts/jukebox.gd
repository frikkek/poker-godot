## Jukebox de vinil gigante (estilo anos 50, desenho próprio). As luzes pulsam com a batida.
## As músicas vêm DENTRO do jogo (assets/musicas, todas livres, ver CREDITOS_SONS.md). A escolha segue o relógio,
## como uma rádio: todos os jogadores ouvem a mesma música, no mesmo ponto, sem gastar internet.
## Tecla J = próxima música (só para quem apertou). Quem quiser põe as suas (.mp3, .ogg, .wav) na pasta "musicas"
## ao lado do jogo: entram no fim da fila do J e tocam só no PC da pessoa.
extends Node3D

signal track_changed(title: String)

const EXTS := ["mp3", "ogg", "wav"]
const TUBE_COLORS := [Color(1, 0.25, 0.2), Color(1, 0.75, 0.15), Color(0.2, 0.9, 0.5), Color(0.25, 0.6, 1), Color(0.85, 0.3, 1)]

## A música toca num tocador que fica na raiz do jogo e NÃO morre ao trocar de cena (salão ↔ mesas):
## a música só continua. Cada jukebox 3D só mostra o disco, as luzes e o nome.
static var _music: AudioStreamPlayer
static var tracks: Array[String] = []
static var index := -1
static var radio := true               # seguindo o relógio (igual para todos)
static var title := ""
var player: AudioStreamPlayer
var record: Node3D
var tubes: Array[StandardMaterial3D] = []
var glow: OmniLight3D
var label: Label3D
var _spectrum: AudioEffectSpectrumAnalyzerInstance
static var _cache := {}             # músicas já carregadas (não lê o arquivo de novo)
var _beat := 0.0
var _loading := -1                   # tarefa que está lendo a música em segundo plano
var _loaded: AudioStream
var _t := 0.0


func _ready() -> void:
	_build()
	_setup_spectrum()
	if _music == null or not is_instance_valid(_music):
		_music = AudioStreamPlayer.new()
		_music.name = "MusicaJukebox"
		_music.bus = "Music"
		get_tree().root.add_child.call_deferred(_music)
		tracks = find_tracks()
	player = _music
	player.finished.connect(_on_finished)
	if title != "":
		_set_title(title)
	if not player.playing and not tracks.is_empty() and player.stream == null:
		tune_in.call_deferred()


static func music_dirs() -> Array[String]:
	var out: Array[String] = []
	if OS.has_feature("template"):
		out.append(OS.get_executable_path().get_base_dir().path_join("musicas"))
	out.append(ProjectSettings.globalize_path("res://").path_join("../musicas").simplify_path())
	out.append(ProjectSettings.globalize_path("user://musicas"))
	return out


static func find_tracks() -> Array[String]:
	var out: Array[String] = []
	for f in ResourceLoader.list_directory("res://assets/musicas"):
		if f.get_extension() == "ogg":
			out.append("res://assets/musicas/" + f)
	out.sort()
	for d in music_dirs():
		var dir := DirAccess.open(d)
		if dir == null:
			continue
		for f in dir.get_files():
			if f.get_extension().to_lower() in EXTS:
				out.append(d.path_join(f))
	return out


static func load_track(path: String) -> AudioStream:
	if path.begins_with("res://"):
		return load(path)
	match path.get_extension().to_lower():
		"mp3":
			return AudioStreamMP3.load_from_file(path)
		"ogg":
			return AudioStreamOggVorbis.load_from_file(path)
		"wav":
			return AudioStreamWAV.load_from_file(path)
	return null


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


## Entra na rádio, no ponto em que ela está.
func tune_in() -> void:
	radio = true
	var streams := []
	var lengths := []
	for p in tracks:
		if p.begins_with("res://"):
			streams.append(load(p))
			lengths.append((streams.back() as AudioStream).get_length())
	if streams.is_empty():
		next_track()
		return
	var a := on_air(Time.get_unix_time_from_system(), lengths)
	index = a[0]
	_set_title(_pretty(tracks[index].get_file().get_basename()))
	player.stream = streams[index]
	player.play(a[1])


func _on_finished() -> void:
	if radio:
		tune_in()
	else:
		next_track()


func next_track() -> void:
	if tracks.is_empty():
		return
	if _loading != -1:
		return
	index = (index + 1) % tracks.size()
	if index == 0 and not radio:   # deu a volta na fila: volta para a rádio
		tune_in()
		return
	radio = false
	var path := tracks[index]
	_set_title(_pretty(path.get_file().get_basename()))
	if _cache.has(path):
		_start(_cache[path])
		return
	# ler um mp3 grande trava o jogo: lê numa thread e toca quando terminar
	_loaded = null
	_loading = WorkerThreadPool.add_task(func(): _loaded = load_track(path))


func _start(s: AudioStream) -> void:
	if s == null:   # arquivo ruim: pula para a próxima
		Net.after(self, 0.2, next_track)
		return
	if s is AudioStreamMP3:
		(s as AudioStreamMP3).loop = false
	_cache.clear()   # guarda só a atual (mp3 grande ocupa memória)
	_cache[tracks[index]] = s
	player.stream = s
	player.play()


static func _pretty(n: String) -> String:
	n = n.replace("_", " ")
	if n.length() > 42:
		n = n.substr(0, 40) + "…"
	return n


func _set_title(t: String) -> void:
	title = t
	label.text = "♪ " + t
	track_changed.emit(t)


func _unhandled_key_input(e: InputEvent) -> void:
	if e is InputEventKey and e.pressed and not e.echo and (e as InputEventKey).keycode == KEY_J:
		next_track()


func _setup_spectrum() -> void:
	var bus := AudioServer.get_bus_index("Music")
	if bus == -1:
		return
	var fx := -1
	for i in AudioServer.get_bus_effect_count(bus):
		if AudioServer.get_bus_effect(bus, i) is AudioEffectSpectrumAnalyzer:
			fx = i
	if fx == -1:
		AudioServer.add_bus_effect(bus, AudioEffectSpectrumAnalyzer.new())
		fx = AudioServer.get_bus_effect_count(bus) - 1
	_spectrum = AudioServer.get_bus_effect_instance(bus, fx) as AudioEffectSpectrumAnalyzerInstance


func _process(delta: float) -> void:
	_t += delta
	if _loading != -1 and WorkerThreadPool.is_task_completed(_loading):
		WorkerThreadPool.wait_for_task_completion(_loading)
		_loading = -1
		_start(_loaded)
	var level := 0.0
	if _spectrum != null and player.playing:
		var m := _spectrum.get_magnitude_for_frequency_range(30, 180)
		level = clampf((linear_to_db(maxf(m.x, m.y)) + 42.0) / 30.0, 0.0, 1.0)
	_beat = maxf(level, _beat - delta * 3.0)
	if player.playing:
		record.rotate_object_local(Vector3.UP, -delta * 3.5)   # 33 rpm, mais ou menos
	for i in tubes.size():
		var c: Color = TUBE_COLORS[(i + int(_t * 1.5)) % TUBE_COLORS.size()]
		tubes[i].emission = c
		tubes[i].emission_energy_multiplier = 1.4 + _beat * 3.0
	glow.light_energy = 0.8 + _beat * 2.2
	glow.light_color = TUBE_COLORS[int(_t * 1.5) % TUBE_COLORS.size()]


# ---------------------------------------------------------------- modelo 3D

func _mat(c: Color, metal := false) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	if metal:
		m.metallic = 0.9
		m.roughness = 0.25
	return m


func _glow_mat(c: Color) -> StandardMaterial3D:
	var m := _mat(c)
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = 1.6
	return m


func _add(mesh: Mesh, m: Material, pos: Vector3, rot := Vector3.ZERO, parent: Node3D = self) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.position = pos
	mi.rotation = rot
	parent.add_child(mi)
	return mi


func _box(size: Vector3, m: Material, pos: Vector3) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	return _add(b, m, pos)


## Perfil em arco (para extrudar): base reta com cantos arredondados e topo em meio círculo.
static func arch_profile(w: float, h: float, corner: float, seg := 24) -> PackedVector2Array:
	var pts := PackedVector2Array()
	var r := w / 2.0
	var cy := h - r
	for k in seg + 1:   # topo em semicírculo
		var a := PI * k / seg
		pts.append(Vector2(cos(a) * r, cy + sin(a) * r))
	for k in seg / 3 + 1:   # canto de baixo esquerdo
		var a := PI + (PI / 2) * k / (seg / 3)
		pts.append(Vector2(-r + corner + cos(a) * corner, corner + sin(a) * corner))
	for k in seg / 3 + 1:   # canto de baixo direito
		var a := PI * 1.5 + (PI / 2) * k / (seg / 3)
		pts.append(Vector2(r - corner + cos(a) * corner, corner + sin(a) * corner))
	return pts


func _extrude(poly: PackedVector2Array, depth: float, m: Material, z: float) -> CSGPolygon3D:
	var c := CSGPolygon3D.new()
	c.polygon = poly
	c.depth = depth
	c.material = m
	c.smooth_faces = true
	c.position = Vector3(0, 0, z)
	add_child(c)
	return c


## Tubo de luz que segue o contorno do arco (Path3D + CSGPolygon no modo caminho).
func _arch_tube(r: float, side_h: float, radius: float, m: Material, z: float) -> void:
	var path := Path3D.new()
	var curve := Curve3D.new()
	var cy := side_h
	curve.add_point(Vector3(-r, 0.12, z))
	curve.add_point(Vector3(-r, cy, z))
	for k in range(1, 24):
		var a := PI - PI * k / 24.0
		curve.add_point(Vector3(cos(a) * r, cy + sin(a) * r, z))
	curve.add_point(Vector3(r, cy, z))
	curve.add_point(Vector3(r, 0.12, z))
	path.curve = curve
	add_child(path)
	var tube := CSGPolygon3D.new()
	var circle := PackedVector2Array()
	for k in 12:
		var a := TAU * k / 12.0
		circle.append(Vector2(cos(a), sin(a)) * radius)
	tube.polygon = circle
	tube.mode = CSGPolygon3D.MODE_PATH
	tube.path_interval = 0.04
	tube.smooth_faces = true
	tube.material = m
	add_child(tube)
	tube.path_node = tube.get_path_to(path)


func _cyl(r: float, h: float, m: Material, pos: Vector3, rot := Vector3.ZERO, top := -1.0, parent: Node3D = self) -> MeshInstance3D:
	var c := CylinderMesh.new()
	c.top_radius = r if top < 0 else top
	c.bottom_radius = r
	c.height = h
	c.radial_segments = 32
	return _add(c, m, pos, rot, parent)


func _sphere(r: float, m: Material, pos: Vector3, sc := Vector3.ONE) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2
	var mi := _add(s, m, pos)
	mi.scale = sc
	return mi


func _build() -> void:
	var wood := _mat(Color(0.36, 0.14, 0.06))
	wood.roughness = 0.3
	wood.clearcoat_enabled = true   # verniz brilhante
	wood.clearcoat = 0.8
	var wood_light := _mat(Color(0.62, 0.36, 0.16))
	wood_light.roughness = 0.35
	var dark := _mat(Color(0.06, 0.04, 0.04))
	var chrome := _mat(Color(0.92, 0.92, 0.96), true)
	chrome.roughness = 0.12
	var gold := _mat(Color(0.95, 0.72, 0.3), true)
	var W := 1.1
	var H := 1.75
	var side_h := H - W / 2.0   # altura onde começa o arco
	# corpo: arco de madeira envernizada, cantos arredondados
	_extrude(arch_profile(W, H, 0.12), 0.6, wood, 0.3)
	# moldura clara interna (dá o relevo)
	var inner := arch_profile(W - 0.16, H - 0.1, 0.08)
	for i in inner.size():
		inner[i] += Vector2(0, 0.02)
	_extrude(inner, 0.03, wood_light, 0.32)
	var inner2 := arch_profile(W - 0.3, H - 0.24, 0.06)
	for i in inner2.size():
		inner2[i] += Vector2(0, 0.06)
	_extrude(inner2, 0.03, dark, 0.335)
	# tubos de luz: 3 arcos concêntricos que descem pelas laterais
	for k in 3:
		var tm := _glow_mat(TUBE_COLORS[k])
		tm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		tm.albedo_color.a = 0.85
		tubes.append(tm)
		_arch_tube(W / 2.0 - 0.09 - k * 0.055, side_h, 0.022, tm, 0.36 + k * 0.006)
	# janela de cúpula com o disco girando dentro
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.75, 0.88, 1, 0.16)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.02
	glass.metallic = 0.4
	glass.rim_enabled = true
	_sphere(0.27, glass, Vector3(0, side_h + 0.08, 0.34), Vector3(1.0, 0.85, 0.35))
	record = Node3D.new()
	record.position = Vector3(0, side_h + 0.04, 0.3)
	record.rotation.x = PI / 2 - 0.35
	add_child(record)
	var vinyl := _mat(Color(0.03, 0.03, 0.035))
	vinyl.roughness = 0.12
	_cyl(0.18, 0.006, vinyl, Vector3.ZERO, Vector3.ZERO, -1.0, record)
	for g in 5:   # sulcos do vinil
		var tor := TorusMesh.new()
		tor.inner_radius = 0.07 + g * 0.022
		tor.outer_radius = 0.072 + g * 0.022
		_add(tor, _mat(Color(0.12, 0.12, 0.14)), Vector3(0, 0.004, 0), Vector3.ZERO, record)
	_cyl(0.055, 0.008, _mat(Color(0.85, 0.15, 0.12)), Vector3.ZERO, Vector3.ZERO, -1.0, record)
	var mark := BoxMesh.new()
	mark.size = Vector3(0.05, 0.012, 0.012)
	_add(mark, _mat(Color(1, 0.9, 0.5)), Vector3(0.025, 0, 0), Vector3.ZERO, record)
	# braço da agulha
	var arm := _cyl(0.008, 0.2, chrome, Vector3(0.16, side_h + 0.12, 0.33), Vector3(0, 0, 0.9))
	arm.name = "Agulha"
	_sphere(0.022, chrome, Vector3(0.22, side_h + 0.17, 0.32))
	# painel cromado com os cartõezinhos das músicas
	var panel := _cyl(0.09, 0.78, chrome, Vector3(0, side_h - 0.33, 0.34), Vector3(0, 0, PI / 2))
	panel.scale = Vector3(1, 1, 0.45)
	for i in 10:
		var card := BoxMesh.new()
		card.size = Vector3(0.062, 0.05, 0.01)
		_add(card, _glow_mat(Color(1, 0.95, 0.82)), Vector3(-0.3 + i * 0.066, side_h - 0.33, 0.385))
	# botões redondos de escolher a música
	for i in 8:
		_cyl(0.022, 0.03, _glow_mat(TUBE_COLORS[i % TUBE_COLORS.size()]), Vector3(-0.245 + i * 0.07, side_h - 0.48, 0.36), Vector3(PI / 2, 0, 0))
	# alto-falante: tecido e raios cromados em leque (sol nascente)
	var fabric := _mat(Color(0.32, 0.09, 0.07))
	fabric.roughness = 1.0
	_sphere(0.33, fabric, Vector3(0, 0.55, 0.33), Vector3(1.0, 0.95, 0.1))
	for i in 9:
		var a := deg_to_rad(-60.0 + i * 15.0)
		var ray := _cyl(0.008, 0.34, chrome, Vector3(sin(a) * 0.15, 0.4 + cos(a) * 0.15, 0.36), Vector3(0, 0, -a))
		ray.name = "Raio%d" % i
	_sphere(0.06, gold, Vector3(0, 0.4, 0.36), Vector3(1, 1, 0.5))
	# colunas cromadas nas laterais, pés e rodapé
	for sx in [-1.0, 1.0]:
		_cyl(0.035, side_h - 0.12, chrome, Vector3(sx * (W / 2 + 0.01), side_h / 2 + 0.06, 0.24))
		_sphere(0.05, chrome, Vector3(sx * (W / 2 + 0.01), side_h, 0.24))
		_sphere(0.06, chrome, Vector3(sx * 0.42, 0.03, 0.2), Vector3(1, 0.5, 1))
		_sphere(0.06, chrome, Vector3(sx * 0.42, 0.03, -0.2), Vector3(1, 0.5, 1))
	var base := _cyl(0.6, 0.06, chrome, Vector3(0, 0.07, 0.0))
	base.scale = Vector3(1.0, 1.0, 0.55)
	# fenda da moeda dourada
	_cyl(0.035, 0.02, gold, Vector3(0.36, side_h - 0.62, 0.36), Vector3(PI / 2, 0, 0))
	# luz colorida que pinta a parede e o chão
	glow = OmniLight3D.new()
	glow.position = Vector3(0, 1.0, 0.8)
	glow.omni_range = 3.5
	glow.light_energy = 1.0
	glow.shadow_enabled = true
	add_child(glow)
	# nome da música
	label = Label3D.new()
	label.position = Vector3(0, H + 0.18, 0.1)
	label.font_size = 40
	label.pixel_size = 0.0016
	label.outline_size = 12
	label.modulate = Color(1, 0.9, 0.6)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	label.add_to_group("rotulo")
	add_child(label)

func _exit_tree() -> void:
	if player != null and player.finished.is_connected(_on_finished):
		player.finished.disconnect(_on_finished)
	if _loading != -1:   # não deixa a thread solta com a cena apagada; a música que carregou toca mesmo assim
		WorkerThreadPool.wait_for_task_completion(_loading)
		_loading = -1
		if _loaded != null and player != null:
			_start(_loaded)