## Lobby do POR-CARIA: um salão para andar com as mesas dentro.
## WASD anda, mouse olha, Shift corre, V troca 1ª/3ª pessoa, E perto de uma mesa entra no jogo.
## Cenário: piso de madeira em chevron, cortinas vermelhas, bar com bebidas, poltronas,
## luminárias de pé, estátua, jukebox e luz volumétrica em cima das mesas.
extends Node3D

const Toon := preload("res://scripts/toon.gd")
const Chars := preload("res://scripts/characters.gd")
const Jukebox := preload("res://scripts/jukebox.gd")
const OptionsMenu := preload("res://scripts/ui/options_menu.gd")
const GAME_SCENE := "res://scenes/main.tscn"
const DOMINO_SCENE := "res://scenes/domino.tscn"

const ROOM := Vector2(22.0, 16.0)
const WALK := 2.6
const RUN := 5.0
const EYE := 1.45

var player: CharacterBody3D
var toon: Node3D
var cam_pivot: Node3D
var camera: Camera3D
var spring: SpringArm3D
var third := false
var yaw := 0.0
var pitch := -0.15
var tables: Array = []          # [{pos, game, name}]
var hint: Label
var status: Label
var options: PanelContainer


func _ready() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_environment()
	_room()
	_bar(Vector3(-ROOM.x / 2 + 1.2, 0, -3.0))
	_table_spot(Vector3(-3.5, 0, -1.5), "poker", "Poker Texas Hold'em")
	_table_spot(Vector3(3.5, 0, -1.5), "domino", "Dominó")
	_decor()
	_player()
	_hud()
	var args := OS.get_cmdline_user_args()
	var idx := args.find("--shot")
	if idx != -1 and idx + 1 < args.size():
		if args.has("--third"):
			_toggle_view()
		for _f in 30:
			await get_tree().process_frame
		get_viewport().get_texture().get_image().save_png(args[idx + 1])
		get_tree().quit()


# ---------------------------------------------------------------- ambiente e luz

func _environment() -> void:
	var we := WorldEnvironment.new()
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.02, 0.015, 0.02)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.55, 0.42, 0.38)
	env.ambient_light_energy = 0.9
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.volumetric_fog_enabled = true     # o "feixe" de luz em cima das mesas
	env.volumetric_fog_density = 0.025
	env.volumetric_fog_albedo = Color(1, 0.92, 0.8)
	env.volumetric_fog_length = 24.0
	env.ssao_enabled = true
	we.environment = env
	add_child(we)
	for p in [Vector3(-6, 3.6, 3), Vector3(6, 3.6, 3), Vector3(0, 3.6, -5), Vector3(0, 3.6, 5)]:   # luz geral fraca e quente
		var ol := OmniLight3D.new()
		ol.position = p
		ol.light_color = Color(1, 0.75, 0.55)
		ol.light_energy = 0.8
		ol.omni_range = 9.0
		ol.light_volumetric_fog_energy = 0.0
		add_child(ol)


func _mat(c: Color, rough := 0.8, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m


func _box(size: Vector3, pos: Vector3, m: Material, solid := false, rot := Vector3.ZERO) -> MeshInstance3D:
	var mesh := BoxMesh.new()
	mesh.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.position = pos
	mi.rotation_degrees = rot
	add_child(mi)
	if solid:
		_collider(size, pos, rot)
	return mi


func _cyl(r: float, h: float, pos: Vector3, m: Material, top := -1.0) -> MeshInstance3D:
	var mesh := CylinderMesh.new()
	mesh.top_radius = r if top < 0 else top
	mesh.bottom_radius = r
	mesh.height = h
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.position = pos
	add_child(mi)
	return mi


func _ball(r: float, pos: Vector3, m: Material, sc := Vector3.ONE) -> MeshInstance3D:
	var mesh := SphereMesh.new()
	mesh.radius = r
	mesh.height = r * 2
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = m
	mi.position = pos
	mi.scale = sc
	add_child(mi)
	return mi


func _collider(size: Vector3, pos: Vector3, rot := Vector3.ZERO) -> void:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = size
	cs.shape = sh
	body.add_child(cs)
	body.position = pos
	body.rotation_degrees = rot
	add_child(body)


## Piso de tacos em chevron (desenhado por código).
func _chevron_texture() -> ImageTexture:
	var n := 512
	var img := Image.create(n, n, true, Image.FORMAT_RGB8)
	var woods := [Color(0.42, 0.24, 0.12), Color(0.5, 0.3, 0.15), Color(0.36, 0.2, 0.1), Color(0.46, 0.27, 0.13)]
	var plank := 64.0
	for y in n:
		for x in n:
			var col := int(floor(x / plank))
			var lx := fmod(x, plank)
			var side := 1.0 if col % 2 == 0 else -1.0
			var v := y + lx * side * 0.9            # inclina os tacos em "V"
			var row := int(floor(v / 32.0))
			var c: Color = woods[posmod(row * 3 + col, woods.size())]
			var grain := sin((v + col * 13.0) * 0.9) * 0.025 + sin(x * 0.07 + row) * 0.02
			c = c.lightened(grain) if grain > 0 else c.darkened(-grain)
			if fmod(v, 32.0) < 1.5 or lx < 1.5:
				c = c.darkened(0.45)                # rejunte
			img.set_pixel(x, y, c)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _room() -> void:
	var floor_mat := StandardMaterial3D.new()
	floor_mat.albedo_texture = _chevron_texture()
	floor_mat.uv1_scale = Vector3(ROOM.x / 2.5, ROOM.y / 2.5, 1)
	floor_mat.roughness = 0.45
	floor_mat.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var plane := PlaneMesh.new()
	plane.size = ROOM
	var fl := MeshInstance3D.new()
	fl.mesh = plane
	fl.material_override = floor_mat
	add_child(fl)
	_collider(Vector3(ROOM.x, 0.2, ROOM.y), Vector3(0, -0.1, 0))
	# paredes escuras com cortinas vermelhas de veludo
	var wall := _mat(Color(0.12, 0.06, 0.06))
	var h := 4.2
	_box(Vector3(ROOM.x, h, 0.2), Vector3(0, h / 2, -ROOM.y / 2), wall, true)
	_box(Vector3(ROOM.x, h, 0.2), Vector3(0, h / 2, ROOM.y / 2), wall, true)
	_box(Vector3(0.2, h, ROOM.y), Vector3(-ROOM.x / 2, h / 2, 0), wall, true)
	_box(Vector3(0.2, h, ROOM.y), Vector3(ROOM.x / 2, h / 2, 0), wall, true)
	_box(Vector3(ROOM.x, 0.2, ROOM.y), Vector3(0, h, 0), _mat(Color(0.06, 0.03, 0.03)))
	var velvet := _mat(Color(0.5, 0.04, 0.06), 0.65)
	for k in int(ROOM.x / 0.5):   # pregas da cortina (cilindros lado a lado)
		var x := -ROOM.x / 2 + 0.25 + k * 0.5
		var c := _cyl(0.17, h - 0.3, Vector3(x, (h - 0.3) / 2, -ROOM.y / 2 + 0.25), velvet)
		c.scale = Vector3(1, 1, 0.6)
		var c2 := _cyl(0.17, h - 0.3, Vector3(x, (h - 0.3) / 2, ROOM.y / 2 - 0.25), velvet)
		c2.scale = Vector3(1, 1, 0.6)
	for k in int(ROOM.y / 0.5):
		var z := -ROOM.y / 2 + 0.25 + k * 0.5
		var c3 := _cyl(0.17, h - 0.3, Vector3(ROOM.x / 2 - 0.25, (h - 0.3) / 2, z), velvet)
		c3.scale = Vector3(0.6, 1, 1)
	# rodapé dourado
	var gold := _mat(Color(0.75, 0.55, 0.2), 0.35, 0.8)
	_box(Vector3(ROOM.x, 0.12, 0.05), Vector3(0, 0.06, -ROOM.y / 2 + 0.45), gold)
	_box(Vector3(ROOM.x, 0.12, 0.05), Vector3(0, 0.06, ROOM.y / 2 - 0.45), gold)


func _bar(at: Vector3) -> void:
	var wood := _mat(Color(0.28, 0.14, 0.07), 0.5)
	var top := _mat(Color(0.12, 0.08, 0.06), 0.25)
	# balcão comprido junto à parede esquerda
	_box(Vector3(0.9, 1.1, 6.0), at + Vector3(0.8, 0.55, 0), wood, true)
	_box(Vector3(1.1, 0.08, 6.2), at + Vector3(0.8, 1.12, 0), top)
	_box(Vector3(0.05, 0.1, 6.0), at + Vector3(1.28, 0.2, 0), _mat(Color(0.75, 0.55, 0.2), 0.3, 0.8))
	# prateleiras com garrafas e luz quente atrás
	for s in 3:
		_box(Vector3(0.35, 0.04, 6.0), at + Vector3(-0.35, 1.3 + s * 0.55, 0), wood)
		for b in 14:
			var hue := fmod(b * 0.137 + s * 0.31, 1.0)
			var glass := _mat(Color.from_hsv(hue, 0.6, 0.6), 0.1)
			glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			glass.albedo_color.a = 0.75
			glass.emission_enabled = true
			glass.emission = Color.from_hsv(hue, 0.7, 0.4)
			var z := -2.8 + b * 0.42
			_cyl(0.05, 0.28, at + Vector3(-0.35, 1.46 + s * 0.55, z), glass)
			_cyl(0.018, 0.1, at + Vector3(-0.35, 1.65 + s * 0.55, z), glass)
	var back := OmniLight3D.new()
	back.position = at + Vector3(0, 2.2, 0)
	back.light_color = Color(1.0, 0.6, 0.3)
	back.light_energy = 1.5
	back.omni_range = 4.0
	add_child(back)
	# banquinhos
	for k in 5:
		var z := -2.4 + k * 1.2
		_cyl(0.04, 0.75, at + Vector3(1.75, 0.38, z), _mat(Color(0.7, 0.7, 0.72), 0.3, 0.9))
		_cyl(0.2, 0.08, at + Vector3(1.75, 0.78, z), _mat(Color(0.45, 0.05, 0.06), 0.6))


## Mesa com cadeiras, lâmpada pendurada e o feixe de luz (volumétrico).
func _table_spot(pos: Vector3, game: String, title: String) -> void:
	var felt := StandardMaterial3D.new()
	var noise := NoiseTexture2D.new()   # textura de feltro (fibras finas)
	noise.width = 256
	noise.height = 256
	noise.noise = FastNoiseLite.new()
	noise.noise.frequency = 0.35
	noise.color_ramp = Gradient.new()
	noise.color_ramp.set_color(0, Color(0.06, 0.32, 0.14))
	noise.color_ramp.set_color(1, Color(0.1, 0.42, 0.18))
	felt.albedo_texture = noise
	felt.uv1_scale = Vector3(6, 6, 1)
	felt.roughness = 1.0
	var rail := _mat(Color(0.18, 0.1, 0.06), 0.4)
	if game == "domino":
		_box(Vector3(1.6, 0.1, 1.6), pos + Vector3(0, 0.78, 0), rail)
		_box(Vector3(1.45, 0.02, 1.45), pos + Vector3(0, 0.84, 0), felt)
		_box(Vector3(0.12, 0.75, 0.12), pos + Vector3(0, 0.38, 0), rail)
		_collider(Vector3(1.7, 0.9, 1.7), pos + Vector3(0, 0.45, 0))
	else:
		var t1 := _cyl(1.15, 0.1, pos + Vector3(0, 0.78, 0), rail)
		t1.scale = Vector3(1.3, 1, 1)
		var t2 := _cyl(1.02, 0.03, pos + Vector3(0, 0.84, 0), felt)
		t2.scale = Vector3(1.3, 1, 1)
		_cyl(0.18, 0.75, pos + Vector3(0, 0.38, 0), rail, 0.12)
		_collider(Vector3(2.9, 0.9, 2.3), pos + Vector3(0, 0.45, 0))
	# cadeiras ao redor
	var seats := 4 if game == "domino" else 6
	for k in seats:
		var a := TAU * k / seats
		var r := 1.35 if game == "domino" else 1.65
		var cp := pos + Vector3(cos(a) * r * (1.0 if game == "domino" else 1.2), 0, sin(a) * r)
		var chair := _mat(Color(0.35, 0.06, 0.08), 0.7)
		var seat := _box(Vector3(0.5, 0.1, 0.5), cp + Vector3(0, 0.48, 0), chair)
		seat.rotation.y = -a
		var back := _box(Vector3(0.5, 0.6, 0.08), cp + Vector3(cos(a) * 0.25, 0.8, sin(a) * 0.25), chair)
		back.rotation.y = -a + PI / 2
	# lâmpada pendurada + feixe
	_cyl(0.01, 1.6, pos + Vector3(0, 3.4, 0), _mat(Color(0.1, 0.1, 0.1)))
	var shade := _cyl(0.45, 0.25, pos + Vector3(0, 2.55, 0), _mat(Color(0.1, 0.25, 0.15), 0.4), 0.15)
	shade.material_override.cull_mode = BaseMaterial3D.CULL_DISABLED
	var bulb := _ball(0.08, pos + Vector3(0, 2.45, 0), _mat(Color(1, 0.9, 0.7)))
	(bulb.material_override as StandardMaterial3D).emission_enabled = true
	(bulb.material_override as StandardMaterial3D).emission = Color(1, 0.85, 0.6)
	(bulb.material_override as StandardMaterial3D).emission_energy_multiplier = 4.0
	var spot := SpotLight3D.new()
	spot.position = pos + Vector3(0, 2.45, 0)
	spot.rotation_degrees = Vector3(-90, 0, 0)
	spot.spot_angle = 42
	spot.spot_range = 4.0
	spot.light_energy = 6.0
	spot.light_color = Color(1, 0.88, 0.7)
	spot.light_volumetric_fog_energy = 3.0
	spot.shadow_enabled = true
	spot.shadow_blur = 2.5   # sombra suave
	add_child(spot)
	# placa com o nome
	var sign := Label3D.new()
	sign.text = title
	sign.font_size = 64
	sign.pixel_size = 0.004
	sign.modulate = Color(1, 0.85, 0.4)
	sign.outline_size = 12
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign.position = pos + Vector3(0, 1.9, 0)
	add_child(sign)
	tables.append({"pos": pos, "game": game, "name": title})


func _decor() -> void:
	# jukebox no fundo
	var jb := Jukebox.new()
	jb.position = Vector3(0, 0, -ROOM.y / 2 + 0.8)
	jb.scale = Vector3.ONE * 1.6
	add_child(jb)
	_collider(Vector3(1.4, 2.5, 0.9), Vector3(0, 1.25, -ROOM.y / 2 + 0.8))
	# poltronas de couro
	var leather := _mat(Color(0.3, 0.12, 0.06), 0.45)
	for p in [Vector3(7.5, 0, 4.5), Vector3(9.0, 0, 4.5), Vector3(7.5, 0, -5.5)]:
		_box(Vector3(0.9, 0.45, 0.85), p + Vector3(0, 0.25, 0), leather, true)
		_box(Vector3(0.9, 0.6, 0.2), p + Vector3(0, 0.75, 0.35), leather)
		_box(Vector3(0.18, 0.35, 0.85), p + Vector3(0.45, 0.6, 0), leather)
		_box(Vector3(0.18, 0.35, 0.85), p + Vector3(-0.45, 0.6, 0), leather)
	# luminárias de pé
	for p in [Vector3(6.3, 0, 5.4), Vector3(10.2, 0, -6.5), Vector3(-9.8, 0, 6.5)]:
		_cyl(0.18, 0.05, p + Vector3(0, 0.03, 0), _mat(Color(0.75, 0.55, 0.2), 0.3, 0.8))
		_cyl(0.02, 1.6, p + Vector3(0, 0.8, 0), _mat(Color(0.75, 0.55, 0.2), 0.3, 0.8))
		var lamp := _cyl(0.26, 0.35, p + Vector3(0, 1.75, 0), _mat(Color(0.95, 0.85, 0.65)), 0.18)
		(lamp.material_override as StandardMaterial3D).emission_enabled = true
		(lamp.material_override as StandardMaterial3D).emission = Color(1, 0.75, 0.45)
		var ol := OmniLight3D.new()
		ol.position = p + Vector3(0, 1.75, 0)
		ol.light_color = Color(1, 0.7, 0.45)
		ol.light_energy = 0.9
		ol.omni_range = 3.5
		add_child(ol)
	# estátua (busto abstrato num pedestal)
	var marble := _mat(Color(0.88, 0.86, 0.82), 0.3)
	var sp := Vector3(ROOM.x / 2 - 1.5, 0, ROOM.y / 2 - 1.5)
	_box(Vector3(0.7, 1.0, 0.7), sp + Vector3(0, 0.5, 0), marble, true)
	_ball(0.3, sp + Vector3(0, 1.35, 0), marble, Vector3(1.1, 0.9, 0.8))
	_ball(0.2, sp + Vector3(0, 1.8, 0), marble)
	_cyl(0.08, 0.2, sp + Vector3(0, 1.6, 0), marble)


# ---------------------------------------------------------------- jogador

func _player() -> void:
	player = CharacterBody3D.new()
	player.position = Vector3(0, 0.05, 2.8)
	add_child(player)
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.3
	cap.height = 1.5
	cs.shape = cap
	cs.position = Vector3(0, 0.75, 0)
	player.add_child(cs)
	toon = Toon.new()
	toon.standing = true
	toon.setup(Chars.by_id(Settings.look_key()), 2)
	toon.scale = Vector3.ONE * 1.25
	player.add_child(toon)
	if toon.face_quad != null:
		var m := StandardMaterial3D.new()
		m.albedo_texture = ImageTexture.create_from_image(Settings.load_face())
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		toon.face_quad.material_override = m
	_set_layer(toon, 2)
	cam_pivot = Node3D.new()
	cam_pivot.position = Vector3(0, EYE, 0)
	player.add_child(cam_pivot)
	spring = SpringArm3D.new()   # 3ª pessoa: a câmera não atravessa parede
	spring.spring_length = 0.0
	spring.margin = 0.2
	spring.add_excluded_object(player.get_rid())
	cam_pivot.add_child(spring)
	camera = Camera3D.new()
	camera.fov = 72
	camera.cull_mask = 0xFFFFF & ~2   # 1ª pessoa: não vê o próprio corpo
	spring.add_child(camera)
	camera.make_current()


func _set_layer(n: Node, layer: int) -> void:
	if n is VisualInstance3D:
		(n as VisualInstance3D).layers = layer
	for c in n.get_children():
		_set_layer(c, layer)


func _toggle_view() -> void:
	third = not third
	camera.cull_mask = 0xFFFFF if third else (0xFFFFF & ~2)
	spring.spring_length = 3.2 if third else 0.0
	spring.position = Vector3(0.45, 0.25, 0) if third else Vector3.ZERO


func _unhandled_input(event: InputEvent) -> void:
	if options != null and options.visible:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		yaw -= event.relative.x * 0.003
		pitch = clampf(pitch - event.relative.y * 0.003, -1.2, 1.0)
	elif event is InputEventMouseButton and event.pressed:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	elif event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_V: _toggle_view()
			KEY_E: _enter_table()
			KEY_ESCAPE:
				Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
				options.visible = true


func _physics_process(delta: float) -> void:
	if player == null:
		return
	var input := Vector2.ZERO
	if options == null or not options.visible:
		input = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
		if Input.is_key_pressed(KEY_A): input.x -= 1
		if Input.is_key_pressed(KEY_D): input.x += 1
		if Input.is_key_pressed(KEY_W): input.y -= 1
		if Input.is_key_pressed(KEY_S): input.y += 1
		input = input.limit_length(1.0)
	var basis := Basis(Vector3.UP, yaw)
	var dir := basis * Vector3(input.x, 0, input.y)
	var speed := RUN if Input.is_key_pressed(KEY_SHIFT) else WALK
	player.velocity.x = dir.x * speed
	player.velocity.z = dir.z * speed
	player.velocity.y = 0.0 if player.is_on_floor() else player.velocity.y - 9.8 * delta
	player.move_and_slide()
	cam_pivot.rotation = Vector3(pitch, yaw, 0)
	if dir.length() > 0.1:   # corpo vira para onde anda (com balancinho)
		toon.rotation.y = lerp_angle(toon.rotation.y, atan2(-dir.x, -dir.z), delta * 10.0)
		toon.position.y = absf(sin(Time.get_ticks_msec() * 0.012 * speed / WALK)) * 0.06
	else:
		toon.position.y = lerpf(toon.position.y, 0.0, delta * 8.0)
	# dica perto das mesas
	var near := _near_table()
	hint.text = ("[E] Jogar %s" % near.name) if not near.is_empty() else ""


func _near_table() -> Dictionary:
	for t in tables:
		var p: Vector3 = t.pos
		if Vector2(player.position.x - p.x, player.position.z - p.z).length() < 2.6:
			return t
	return {}


## Entra na mesa: hospeda a partida (os amigos entram pelo menu, como antes).
func _enter_table() -> void:
	var t := _near_table()
	if t.is_empty():
		return
	Net.game = t.game
	Net.room_max = 4 if t.game == "domino" else 8
	var err := Net.host()
	if err != "":
		status.text = "Não deu para abrir a mesa: " + err
		return
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file(DOMINO_SCENE if t.game == "domino" else GAME_SCENE)


# ---------------------------------------------------------------- HUD

func _hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	var title := Label.new()
	title.text = "LOBBY  •  WASD andar  •  Shift correr  •  V câmera  •  E jogar  •  Esc menu"
	title.position = Vector2(16, 12)
	title.add_theme_font_size_override("font_size", 16)
	title.modulate = Color(1, 1, 1, 0.75)
	layer.add_child(title)
	hint = Label.new()
	hint.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	hint.grow_horizontal = Control.GROW_DIRECTION_BOTH
	hint.position.y = -120
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hint.add_theme_font_size_override("font_size", 28)
	hint.add_theme_color_override("font_color", Color(1, 0.85, 0.4))
	hint.add_theme_constant_override("outline_size", 8)
	layer.add_child(hint)
	status = Label.new()
	status.position = Vector2(16, 40)
	status.add_theme_color_override("font_color", Color(1, 0.5, 0.4))
	layer.add_child(status)
	var cross := Label.new()   # mira
	cross.text = "·"
	cross.set_anchors_preset(Control.PRESET_CENTER)
	cross.add_theme_font_size_override("font_size", 28)
	layer.add_child(cross)
	options = OptionsMenu.new()
	options.visible = false
	options.closed.connect(func(): Input.mouse_mode = Input.MOUSE_MODE_CAPTURED)
	layer.add_child(options)
	var back := Button.new()
	back.text = "Voltar ao menu"
	back.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	back.position = Vector2(-150, 10)
	back.pressed.connect(func():
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		get_tree().change_scene_to_file("res://scenes/menu.tscn"))
	layer.add_child(back)
