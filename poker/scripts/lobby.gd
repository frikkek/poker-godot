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
		var at := args.find("--at")   # teste: --at x,z,yaw_graus
		if at != -1:
			var v := args[at + 1].split(",")
			player.position = Vector3(float(v[0]), 0.05, float(v[1]))
			yaw = deg_to_rad(float(v[2]))
			pitch = -0.1
			cam_pivot.rotation = Vector3(pitch, yaw, 0)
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
	# cortinas de veludo (modelo do Blender com dobras de pano), viradas para dentro do salão
	for k in 6:   # parede do fundo e da frente
		var x := -ROOM.x / 2 + 1.85 + k * 3.66
		_model("cortina", Vector3(x, 0, -ROOM.y / 2 + 0.2), PI).scale = Vector3(0.93, 1, 1)
		_model("cortina", Vector3(x, 0, ROOM.y / 2 - 0.2), 0.0).scale = Vector3(0.93, 1, 1)
	for k in 4:   # parede da direita
		var z := -ROOM.y / 2 + 2.0 + k * 4.0
		_model("cortina", Vector3(ROOM.x / 2 - 0.2, 0, z), PI / 2)	# rodapé dourado
	var gold := _mat(Color(0.75, 0.55, 0.2), 0.35, 0.8)
	_box(Vector3(ROOM.x, 0.12, 0.05), Vector3(0, 0.06, -ROOM.y / 2 + 0.45), gold)
	_box(Vector3(ROOM.x, 0.12, 0.05), Vector3(0, 0.06, ROOM.y / 2 - 0.45), gold)


## Modelo feito no Blender (tools/blender_modelos.py), com sombra.
func _model(name: String, pos: Vector3, rot_y := 0.0, sc := 1.0) -> Node3D:
	var path := "res://assets/models/%s.glb" % name
	if not ResourceLoader.exists(path):
		return Node3D.new()
	var n: Node3D = (load(path) as PackedScene).instantiate()
	n.position = pos
	n.rotation.y = rot_y
	n.scale = Vector3.ONE * sc
	add_child(n)
	return n


func _bar(at: Vector3) -> void:
	_model("balcao", at + Vector3(0.8, 0, 0))
	_collider(Vector3(1.1, 1.1, 6.2), at + Vector3(0.8, 0.55, 0))
	var wood := _mat(Color(0.28, 0.14, 0.07), 0.35)
	# estante com garrafas, espelho e luz quente atrás
	var mirror := _mat(Color(0.5, 0.45, 0.42), 0.05, 1.0)
	_box(Vector3(0.05, 1.7, 5.6), at + Vector3(-0.58, 2.05, 0), mirror)
	for s in 3:
		var shelf := _box(Vector3(0.38, 0.05, 5.8), at + Vector3(-0.38, 1.3 + s * 0.55, 0), wood)
		shelf.name = "Prateleira%d" % s
		for b in 14:
			var hue := fmod(b * 0.137 + s * 0.31, 1.0)
			var glass := _mat(Color.from_hsv(hue, 0.65, 0.55), 0.05)
			glass.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			glass.albedo_color.a = 0.8
			glass.emission_enabled = true
			glass.emission = Color.from_hsv(hue, 0.7, 0.35)
			glass.rim_enabled = true
			var z := -2.7 + b * 0.41
			var tall := 0.22 + fmod(b * 0.37, 0.12)
			_cyl(0.05, tall, at + Vector3(-0.38, 1.33 + s * 0.55 + tall / 2, z), glass)
			_cyl(0.016, 0.09, at + Vector3(-0.38, 1.38 + s * 0.55 + tall, z), glass)
	var strip := OmniLight3D.new()
	strip.position = at + Vector3(-0.1, 2.3, 0)
	strip.light_color = Color(1.0, 0.6, 0.3)
	strip.light_energy = 2.0
	strip.omni_range = 4.5
	add_child(strip)
	for k in 5:
		_model("banqueta", at + Vector3(1.75, 0, -2.4 + k * 1.2))


## Mesa com cadeiras, tapete redondo, pendente de vidro verde e feixe de luz volumétrico.
func _table_spot(pos: Vector3, game: String, title: String) -> void:
	_rug(pos, 2.6 if game == "poker" else 2.1)
	if game == "domino":
		_model("mesa_domino", pos)
		_collider(Vector3(1.6, 0.9, 1.6), pos + Vector3(0, 0.45, 0))
	else:
		_model("mesa_poker", pos)
		_collider(Vector3(2.8, 0.9, 2.2), pos + Vector3(0, 0.45, 0))
	var seats := 4 if game == "domino" else 6
	for k in seats:
		var a := TAU * k / seats + (PI / 4 if game == "domino" else 0.0)
		var rx := 1.25 if game == "domino" else 1.85
		var rz := 1.25 if game == "domino" else 1.45
		var cp := pos + Vector3(cos(a) * rx, 0, sin(a) * rz)
		# cadeira de frente para a mesa (o encosto do modelo fica no -Z)
		_model("cadeira", cp, atan2(cos(a), sin(a)) + PI)
	_model("luminaria_mesa", pos + Vector3(0, 2.35, 0))
	var spot := SpotLight3D.new()
	spot.position = pos + Vector3(0, 2.3, 0)
	spot.rotation_degrees = Vector3(-90, 0, 0)
	spot.spot_angle = 48
	spot.spot_angle_attenuation = 0.6
	spot.spot_range = 4.0
	spot.light_energy = 7.0
	spot.light_color = Color(1, 0.86, 0.66)
	spot.light_volumetric_fog_energy = 4.0
	spot.shadow_enabled = true
	spot.shadow_blur = 3.0   # sombra suave
	add_child(spot)
	# feixe: neblina só debaixo da lâmpada (cone)
	var fog := FogVolume.new()
	fog.shape = RenderingServer.FOG_VOLUME_SHAPE_CONE
	fog.size = Vector3(3.0, 2.3, 3.0)
	fog.position = pos + Vector3(0, 1.15, 0)
	var fm := FogMaterial.new()
	fm.density = 0.35
	fm.albedo = Color(1, 0.9, 0.75)
	fm.edge_fade = 0.6
	fog.material = fm
	add_child(fog)
	var sign := Label3D.new()
	sign.text = title
	sign.font_size = 48
	sign.pixel_size = 0.0035
	sign.modulate = Color(1, 0.85, 0.4)
	sign.outline_size = 10
	sign.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	sign.fixed_size = false
	sign.position = pos + Vector3(0, 2.0, 0)
	add_child(sign)
	tables.append({"pos": pos, "game": game, "name": title})


## Tapete redondo com borda e desenho (textura por código).
func _rug(pos: Vector3, r: float) -> void:
	var n := 512
	var img := Image.create(n, n, true, Image.FORMAT_RGBA8)
	for y in n:
		for x in n:
			var d := Vector2(x - n / 2.0, y - n / 2.0).length() / (n / 2.0)
			var a := atan2(y - n / 2.0, x - n / 2.0)
			var c := Color(0, 0, 0, 0)
			if d < 1.0:
				c = Color(0.35, 0.06, 0.08)
				if d > 0.86:
					c = Color(0.75, 0.55, 0.25)
				elif d > 0.8:
					c = Color(0.18, 0.04, 0.05)
				elif absf(sin(a * 8.0)) * 0.12 + 0.55 < d and d < 0.72:
					c = Color(0.85, 0.65, 0.3)
				elif d < 0.25:
					c = Color(0.2, 0.05, 0.06)
				c.a = 1.0
			img.set_pixel(x, y, c)
	img.generate_mipmaps()
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(img)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 1.0
	var plane := PlaneMesh.new()
	plane.size = Vector2(r * 2, r * 2)
	var mi := MeshInstance3D.new()
	mi.mesh = plane
	mi.material_override = m
	mi.position = pos + Vector3(0, 0.01, 0)
	add_child(mi)


func _decor() -> void:
	# jukebox no fundo, num nicho com luz própria
	var jb := Jukebox.new()
	jb.position = Vector3(0, 0, -ROOM.y / 2 + 0.8)
	jb.scale = Vector3.ONE * 1.4
	add_child(jb)
	_collider(Vector3(1.6, 2.6, 0.9), Vector3(0, 1.3, -ROOM.y / 2 + 0.8))
	# lustre de cristal no meio do salão
	_model("lustre", Vector3(0, 3.1, 1.5))
	var chand := OmniLight3D.new()
	chand.position = Vector3(0, 2.9, 1.5)
	chand.light_color = Color(1, 0.82, 0.6)
	chand.light_energy = 1.6
	chand.omni_range = 8.0
	chand.shadow_enabled = true
	add_child(chand)
	# canto de estar: poltronas, mesinha e luminária
	for p in [[Vector3(7.6, 0, 4.6), PI * 0.8], [Vector3(9.4, 0, 3.6), PI * 1.2], [Vector3(7.8, 0, -5.4), PI * 0.1]]:
		_model("poltrona", p[0], p[1])
		_collider(Vector3(0.9, 0.9, 0.9), p[0] + Vector3(0, 0.45, 0))
	_model("luminaria", Vector3(10.2, 0, 5.4))
	_model("luminaria", Vector3(10.2, 0, -6.6))
	_model("luminaria", Vector3(-9.9, 0, 6.6))
	for p in [Vector3(10.2, 1.7, 5.4), Vector3(10.2, 1.7, -6.6), Vector3(-9.9, 1.7, 6.6)]:
		var ol := OmniLight3D.new()
		ol.position = p
		ol.light_color = Color(1, 0.7, 0.45)
		ol.light_energy = 1.0
		ol.omni_range = 4.0
		add_child(ol)
	# plantas nos cantos
	for p in [Vector3(-ROOM.x / 2 + 0.8, 0, ROOM.y / 2 - 0.8), Vector3(ROOM.x / 2 - 0.8, 0, -ROOM.y / 2 + 0.8), Vector3(-2.0, 0, -ROOM.y / 2 + 0.8), Vector3(2.0, 0, -ROOM.y / 2 + 0.8)]:
		_model("vaso_planta", p, randf() * TAU, 1.3)
	# estátua de leão de mármore com luz de baixo
	var sp := Vector3(ROOM.x / 2 - 1.6, 0, ROOM.y / 2 - 1.6)
	_model("estatua", sp, -PI * 0.75)
	_collider(Vector3(0.9, 2.0, 0.9), sp + Vector3(0, 1.0, 0))
	var up := SpotLight3D.new()
	up.position = sp + Vector3(0.8, 0.1, -0.8)
	up.look_at_from_position(up.position, sp + Vector3(0, 1.5, 0))
	up.light_energy = 3.0
	up.spot_range = 4.0
	up.light_color = Color(1, 0.85, 0.65)
	add_child(up)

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
