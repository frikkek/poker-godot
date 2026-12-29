## Fundo do menu: os bichos do clube em volta da mesa, de verdade (3D), com o seu boneco na frente.
extends SubViewportContainer

const Toon := preload("res://scripts/toon.gd")
const Chars := preload("res://scripts/characters.gd")
const CardArt := preload("res://scripts/poker/card_art.gd")
const Carta3D := preload("res://scripts/carta3d.gd")

var eu: Node3D
var _raiz: Node3D
var _cam: Camera3D
var _t := 0.0
var _turma: Array = []
var _lampadas: Array = []
var _soltas: Array = []   # cartas e fichas voando devagar


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	stretch = true
	Settings.pontilha(self)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	add_child(vp)
	_raiz = Node3D.new()
	vp.add_child(_raiz)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	var e := we.environment
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.09, 0.025, 0.035)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.72, 0.5, 0.48)
	e.ambient_light_energy = 0.75
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.glow_enabled = true
	e.glow_intensity = 0.35
	e.glow_hdr_threshold = 1.3
	e.fog_enabled = true
	e.fog_light_color = Color(0.14, 0.03, 0.045)
	e.fog_density = 0.055
	_raiz.add_child(we)
	var spot := SpotLight3D.new()
	spot.position = Vector3(0.6, 3.6, 0.2)
	spot.rotation_degrees = Vector3(-90, 0, 0)
	spot.spot_angle = 48
	spot.spot_range = 7.0
	spot.light_energy = 5.0
	spot.light_color = Color(1.0, 0.82, 0.58)
	spot.shadow_enabled = true
	_raiz.add_child(spot)
	var frente := DirectionalLight3D.new()
	frente.rotation_degrees = Vector3(-24, 28, 0)
	frente.light_energy = 0.75
	frente.light_color = Color(1.0, 0.9, 0.82)
	_raiz.add_child(frente)
	var fundo := OmniLight3D.new()   # contraluz roxa, recorta as silhuetas
	fundo.position = Vector3(1.0, 1.6, -2.6)
	fundo.light_color = Color(0.85, 0.25, 0.6)
	fundo.light_energy = 3.0
	fundo.omni_range = 5.0
	_raiz.add_child(fundo)
	_forma(CylinderMesh.new(), Color(0.3, 0.05, 0.075), Vector3(0, -0.03, 0), {"top_radius": 9.0, "bottom_radius": 9.0, "height": 0.06})
	_arco()
	# mesa redonda
	_forma(CylinderMesh.new(), Color(0.08, 0.42, 0.24), Vector3(0.65, 0.5, 0), {"top_radius": 0.8, "bottom_radius": 0.8, "height": 0.04, "radial_segments": 64})
	_forma(TorusMesh.new(), Color(0.36, 0.17, 0.08), Vector3(0.65, 0.505, 0), {"inner_radius": 0.77, "outer_radius": 0.89, "rings": 64})
	_forma(CylinderMesh.new(), Color(0.24, 0.11, 0.05), Vector3(0.65, 0.24, 0), {"top_radius": 0.1, "bottom_radius": 0.32, "height": 0.48})
	var ids: Array = Chars.LIST.map(func(c): return c.id)
	ids.erase(Settings.character)
	ids.shuffle()
	if OS.get_cmdline_user_args().has("--shot"):
		ids = ["porco", "gata", "jacare", "coaxo", "capivara"]
	var lugares := [[Vector3(-0.12, 0, -0.95), 0.45], [Vector3(0.72, 0, -1.25), 0.0], [Vector3(1.55, 0, -0.85), -0.5]]
	for k in lugares.size():
		_boneco(ids[k], lugares[k][0], PI + lugares[k][1])
	eu = _meu()
	Settings.look_changed.connect(func():
		if eu != null:
			eu.queue_free()
		eu = _meu())
	# cartas e fichas na mesa
	var verso := CardArt.back_texture(0, 0)
	for k in 5:
		var c := Carta3D.nova(Vector2(0.15, 0.21), CardArt.face_texture(0, ["As", "Kh", "Qd", "Jc", "Ts"][k]), verso)
		_raiz.add_child(c)
		c.position = Vector3(0.65 + (k - 2) * 0.165, 0.526 + k * 0.0005, 0.12)
		c.rotation = Vector3(-PI / 2, 0, (k - 2) * -0.06)
	for p in [[Vector3(0.35, 0.52, -0.3), 9, Color(0.85, 0.15, 0.15)], [Vector3(0.48, 0.52, -0.36), 6, Color(0.12, 0.35, 0.8)], [Vector3(0.93, 0.52, -0.32), 12, Color(0.13, 0.13, 0.15)], [Vector3(1.05, 0.52, -0.24), 5, Color(0.12, 0.55, 0.3)]]:
		for n in p[1]:
			_ficha(p[0] + Vector3(randf_range(-0.004, 0.004), 0.008 + n * 0.0165, 0), p[2])
	for k in 9:   # voando ao fundo e na frente
		var n: Node3D
		if k % 3 == 0:
			n = _ficha(Vector3.ZERO, [Color(0.85, 0.15, 0.15), Color(0.95, 0.72, 0.2), Color(0.12, 0.35, 0.8)][k / 3])
		else:
			n = Carta3D.nova(Vector2(0.15, 0.21), CardArt.face_texture(0, ["Ah", "Ks", "7d", "Qc", "2h", "9s", "Jh", "Td", "Ac"][k]), verso)
			_raiz.add_child(n)
		n.position = Vector3(-1.9 + k * 0.56, 0.6 + fposmod(k * 0.77, 1.9), -1.9 - fposmod(k * 0.41, 0.9))
		n.rotation = Vector3(k, k * 2.0, k * 0.7)
		_soltas.append([n, n.position, k])
	_cam = Camera3D.new()
	_cam.fov = 36
	_raiz.add_child(_cam)
	# sombra à esquerda para os textos lerem bem
	var g := Gradient.new()
	g.set_color(0, Color(0.05, 0.015, 0.02, 0.93))
	g.set_color(1, Color(0.05, 0.015, 0.02, 0.0))
	var gt := GradientTexture2D.new()
	gt.gradient = g
	gt.fill_to = Vector2(1, 0)
	var som := TextureRect.new()
	som.texture = gt
	som.set_anchors_preset(Control.PRESET_FULL_RECT)
	som.anchor_right = 0.62
	som.mouse_filter = Control.MOUSE_FILTER_IGNORE
	som.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	add_sibling.call_deferred(som)


## Arco de lâmpadas de letreiro atrás da turma.
func _arco() -> void:
	for r in 2:
		var raio := 1.75 + r * 0.32
		_forma(TorusMesh.new(), Color(0.3, 0.07, 0.09), Vector3(0.7, 0.75, -2.3 - r * 0.1), {"inner_radius": raio - 0.05, "outer_radius": raio + 0.05, "rings": 72}).rotation.x = PI / 2
		for k in 25:
			var a := lerpf(-0.12, PI + 0.12, k / 24.0)
			var b := _forma(SphereMesh.new(), Color(1, 0.8, 0.45), Vector3(0.7 + cos(a) * raio, 0.75 + sin(a) * raio, -2.24 - r * 0.1), {"radius": 0.034, "height": 0.068, "radial_segments": 12, "rings": 6})
			var m: StandardMaterial3D = b.material_override
			m.emission_enabled = true
			m.emission = Color(1.0, 0.66, 0.28)
			_lampadas.append(m)


func _forma(m: PrimitiveMesh, cor: Color, pos: Vector3, props: Dictionary) -> MeshInstance3D:
	for k in props:
		m.set(k, props[k])
	var mi := MeshInstance3D.new()
	mi.mesh = m
	var mt := StandardMaterial3D.new()
	mt.albedo_color = cor
	mt.roughness = 0.75
	mi.material_override = mt
	mi.position = pos
	_raiz.add_child(mi)
	return mi


func _ficha(pos: Vector3, cor: Color) -> Node3D:
	var f := _forma(CylinderMesh.new(), cor, pos, {"top_radius": 0.052, "bottom_radius": 0.052, "height": 0.015, "radial_segments": 28})
	for k in 6:
		var b := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.018, 0.0156, 0.012)
		b.mesh = bm
		var mt := StandardMaterial3D.new()
		mt.albedo_color = Color(0.96, 0.95, 0.9)
		b.material_override = mt
		b.position = Vector3(cos(k * PI / 3) * 0.0468, 0, sin(k * PI / 3) * 0.0468)
		b.rotation.y = -k * PI / 3 + PI / 2
		f.add_child(b)
	return f


func _boneco(key: String, pos: Vector3, giro: float) -> Node3D:
	var t := Toon.new()
	t.standing = true
	t.setup(Chars.by_id(key), 1)
	_raiz.add_child(t)
	t.position = pos
	t.rotation.y = giro
	_turma.append(t)
	return t


func _meu() -> Node3D:
	var t := _boneco(Settings.look_key(), Vector3(1.62, 0, 0.95), PI - 0.42)
	if t.face_quad != null:
		var m := StandardMaterial3D.new()
		m.albedo_texture = ImageTexture.create_from_image(Settings.load_face())
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		t.face_quad.material_override = m
	return t


func _process(delta: float) -> void:
	_t += delta
	var alvo := Vector3(-0.1, 0.78, 0)
	_cam.position = Vector3(-0.15 + sin(_t * 0.16) * 0.22, 1.3 + sin(_t * 0.23) * 0.05, 4.7)
	_cam.look_at(alvo)
	for s in _soltas:
		var n: Node3D = s[0]
		n.position = (s[1] as Vector3) + Vector3(sin(_t * 0.4 + s[2]) * 0.12, sin(_t * 0.55 + s[2] * 2.0) * 0.16, 0)
		n.rotation += Vector3(0.25, 0.4, 0.13) * delta
	for k in _lampadas.size():   # luz correndo pelo letreiro
		_lampadas[k].emission_energy_multiplier = 0.7 + 2.3 * pow(maxf(0.0, sin(_t * 2.6 - k * 0.52)), 3.0)
	if randf() < delta * 0.22 and not _turma.is_empty():   # de vez em quando alguém faz graça
		var t: Variant = _turma.pick_random()
		if is_instance_valid(t) and t.emote == "":
			t.play_emote(["acenar", "comemorar", "palmas", "joinha", "pensar"].pick_random())
	_turma = _turma.filter(func(x): return is_instance_valid(x) and not x.is_queued_for_deletion())
