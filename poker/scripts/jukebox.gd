## Jukebox de vinil gigante (estilo anos 50, desenho próprio) que toca as músicas da pasta "musicas".
## Pasta procurada: ao lado do .exe ("musicas"), na pasta do projeto (G:\jogos\GODOT\musicas) e user://musicas.
## Aceita .mp3, .ogg e .wav. As luzes pulsam com a batida. Tecla J = próxima música.
## A música não vai dentro do jogo (o repositório é público): cada um põe as suas na pasta.
extends Node3D

signal track_changed(title: String)

const EXTS := ["mp3", "ogg", "wav"]
const TUBE_COLORS := [Color(1, 0.25, 0.2), Color(1, 0.75, 0.15), Color(0.2, 0.9, 0.5), Color(0.25, 0.6, 1), Color(0.85, 0.3, 1)]

var tracks: Array[String] = []
var index := -1
var title := ""
var player: AudioStreamPlayer3D
var record: Node3D
var tubes: Array[StandardMaterial3D] = []
var glow: OmniLight3D
var label: Label3D
var _spectrum: AudioEffectSpectrumAnalyzerInstance
var _beat := 0.0
var _t := 0.0


func _ready() -> void:
	_build()
	player = AudioStreamPlayer3D.new()
	player.bus = "Music"
	player.unit_size = 7.0
	player.max_db = 3.0
	player.position = Vector3(0, 0.6, 0.2)
	add_child(player)
	player.finished.connect(next_track)
	_setup_spectrum()
	tracks = find_tracks()
	if not tracks.is_empty():
		next_track()
	else:
		_set_title("Ponha músicas na pasta \"musicas\"")


static func music_dirs() -> Array[String]:
	var out: Array[String] = []
	if OS.has_feature("template"):
		out.append(OS.get_executable_path().get_base_dir().path_join("musicas"))
	out.append(ProjectSettings.globalize_path("res://").path_join("../musicas").simplify_path())
	out.append(ProjectSettings.globalize_path("user://musicas"))
	return out


static func find_tracks() -> Array[String]:
	var out: Array[String] = []
	for d in music_dirs():
		var dir := DirAccess.open(d)
		if dir == null:
			continue
		for f in dir.get_files():
			if f.get_extension().to_lower() in EXTS:
				out.append(d.path_join(f))
	out.sort()
	return out


static func load_track(path: String) -> AudioStream:
	match path.get_extension().to_lower():
		"mp3":
			return AudioStreamMP3.load_from_file(path)
		"ogg":
			return AudioStreamOggVorbis.load_from_file(path)
		"wav":
			return AudioStreamWAV.load_from_file(path)
	return null


func next_track() -> void:
	if tracks.is_empty():
		return
	for tries in tracks.size():
		index = (index + 1) % tracks.size()
		var s := load_track(tracks[index])
		if s != null:
			if s is AudioStreamMP3:
				(s as AudioStreamMP3).loop = false
			player.stream = s
			player.play()
			_set_title(_pretty(tracks[index].get_file().get_basename()))
			return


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


func _build() -> void:
	var wood := _mat(Color(0.42, 0.18, 0.08))
	wood.roughness = 0.45
	var dark := _mat(Color(0.08, 0.05, 0.04))
	var chrome := _mat(Color(0.85, 0.85, 0.9), true)
	# corpo de madeira
	_box(Vector3(1.05, 1.15, 0.55), wood, Vector3(0, 0.575, 0))
	# arco do topo: meio cilindro deitado
	var arch := CylinderMesh.new()
	arch.top_radius = 0.525
	arch.bottom_radius = 0.525
	arch.height = 0.55
	arch.radial_segments = 32
	_add(arch, wood, Vector3(0, 1.15, 0), Vector3(PI / 2, 0, 0))
	# tubos de luz coloridos contornando o arco e descendo pelas laterais
	for k in 3:
		var tm := _glow_mat(TUBE_COLORS[k])
		tubes.append(tm)
		var r := 0.47 - k * 0.07
		var tor := TorusMesh.new()
		tor.inner_radius = r - 0.022
		tor.outer_radius = r + 0.022
		tor.rings = 40
		_add(tor, tm, Vector3(0, 1.15, 0.28), Vector3(PI / 2, 0, 0))
		for sx in [-1, 1]:
			var tube := CylinderMesh.new()
			tube.top_radius = 0.022
			tube.bottom_radius = 0.022
			tube.height = 0.85
			_add(tube, tm, Vector3(sx * r, 0.72, 0.28))
	# capa escura atrás dos tubos (esconde a metade de baixo dos anéis)
	_box(Vector3(0.84, 0.5, 0.02), dark, Vector3(0, 0.9, 0.29))
	# vitrine com o disco de vinil girando
	var glass := StandardMaterial3D.new()
	glass.albedo_color = Color(0.7, 0.85, 1, 0.18)
	glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glass.roughness = 0.05
	glass.metallic = 0.3
	_box(Vector3(0.66, 0.42, 0.01), glass, Vector3(0, 1.2, 0.3))
	_box(Vector3(0.66, 0.42, 0.02), _mat(Color(0.12, 0.08, 0.1)), Vector3(0, 1.2, 0.2))
	record = Node3D.new()
	record.position = Vector3(0, 1.15, 0.25)
	record.rotation.x = PI / 2 - 0.25
	add_child(record)
	var disc := CylinderMesh.new()
	disc.top_radius = 0.17
	disc.bottom_radius = 0.17
	disc.height = 0.006
	disc.radial_segments = 40
	var vinyl := _mat(Color(0.03, 0.03, 0.035))
	vinyl.roughness = 0.15
	_add(disc, vinyl, Vector3.ZERO, Vector3.ZERO, record)
	var lbl := CylinderMesh.new()
	lbl.top_radius = 0.055
	lbl.bottom_radius = 0.055
	lbl.height = 0.008
	_add(lbl, _mat(Color(0.85, 0.15, 0.12)), Vector3.ZERO, Vector3.ZERO, record)
	var mark := BoxMesh.new()   # risquinho no selo: mostra que está girando
	mark.size = Vector3(0.05, 0.01, 0.012)
	_add(mark, _mat(Color(1, 0.9, 0.5)), Vector3(0.025, 0, 0), Vector3.ZERO, record)
	# painel de seleção com botões
	_box(Vector3(0.8, 0.14, 0.04), chrome, Vector3(0, 0.88, 0.29))
	for i in 8:
		_box(Vector3(0.06, 0.05, 0.03), _glow_mat(Color(1, 0.95, 0.8)), Vector3(-0.3 + i * 0.086, 0.88, 0.315))
	# grade do alto-falante
	_box(Vector3(0.78, 0.5, 0.02), _mat(Color(0.25, 0.08, 0.06)), Vector3(0, 0.38, 0.28))
	for i in 7:
		var bar := CylinderMesh.new()
		bar.top_radius = 0.012
		bar.bottom_radius = 0.012
		bar.height = 0.5
		_add(bar, chrome, Vector3(-0.3 + i * 0.1, 0.38, 0.3))
	# base cromada
	_box(Vector3(1.1, 0.06, 0.6), chrome, Vector3(0, 0.03, 0))
	# luz colorida que pinta a parede e o chão
	glow = OmniLight3D.new()
	glow.position = Vector3(0, 1.0, 0.7)
	glow.omni_range = 3.2
	glow.light_energy = 1.0
	add_child(glow)
	# nome da música
	label = Label3D.new()
	label.position = Vector3(0, 1.75, 0.1)
	label.font_size = 40
	label.pixel_size = 0.0016
	label.outline_size = 12
	label.modulate = Color(1, 0.9, 0.6)
	label.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	add_child(label)
