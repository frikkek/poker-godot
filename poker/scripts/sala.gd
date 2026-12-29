## Sala dos jogos de mesa: a mesma construção caprichada para os seis jogos, cada um com as suas cores.
## Piso de tábuas, tapete, lambri, papel de parede, sanca, vigas, arandelas de latão, cartazes, sofá, plantas,
## jukebox, luminária com feixe de luz e poeirinha no ar. Texturas: tools/gerar_sala.py.
extends RefCounted

const Mat := preload("res://scripts/materiais.gd")
const Moveis := preload("res://scripts/moveis.gd")
const DIR := "res://assets/sala/"
const H := 3.2
const FEIXE := "shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 cor : source_color = vec4(1.0, 0.85, 0.6, 1.0);
uniform float forca = 0.09;
void fragment() {
	float borda = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.6);   // some nas bordas do cone
	ALBEDO = cor.rgb;
	ALPHA = forca * borda * pow(1.0 - UV.y * 2.0 * 0.5, 1.5);
}"


## cfg: jogo (nome do cartaz), parede, destaque (cores), tapete ("redondo"/"reto"), tapete_tam (Vector2),
##      lampadas (posições em x), mesa_y, juke (Vector3), juke_giro, tamanho (Vector2)
static func build(world: Node3D, cfg: Dictionary) -> void:
	var size: Vector2 = cfg.get("tamanho", Vector2(10, 10))
	_shell(world, cfg, size)
	_decor(world, cfg, size)
	_light(world, cfg, size)


static func _box(world: Node3D, sz: Vector3, pos: Vector3, m: Material) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = sz
	var mi := MeshInstance3D.new()
	mi.mesh = b
	mi.material_override = m
	mi.position = pos
	world.add_child(mi)
	return mi


static func _plane(world: Node3D, sz: Vector2, xf: Transform3D, m: Material) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = sz
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.material_override = m
	mi.transform = xf
	world.add_child(mi)
	return mi


static func _tex(name: String, c: Color, rough: float, uv := Vector3.ONE) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.albedo_texture = load(DIR + name + ".png")
	m.roughness = rough
	m.uv1_scale = uv
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m


## As quatro paredes: [centro no chão, giro (a frente do plano aponta para dentro), comprimento].
static func _walls(size: Vector2) -> Array:
	return [[Vector3(0, 0, -size.y / 2), 0.0, size.x], [Vector3(0, 0, size.y / 2), PI, size.x],
		[Vector3(-size.x / 2, 0, 0), PI / 2, size.y], [Vector3(size.x / 2, 0, 0), -PI / 2, size.y]]


static func _shell(world: Node3D, cfg: Dictionary, size: Vector2) -> void:
	var wall: Color = cfg.parede
	var floor_m := _tex("piso", Color(0.55, 0.36, 0.23), 0.4, Vector3(size.x / 2.2, size.y / 2.2, 1))
	floor_m.clearcoat_enabled = true
	floor_m.clearcoat = 0.35
	_plane(world, size, Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3.ZERO), floor_m)
	_plane(world, size, Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, H, 0)), _tex("madeira", Color(0.2, 0.11, 0.07), 0.8, Vector3(3, 6, 1)))
	var panel := Mat.wood(Color(0.33, 0.15, 0.07))
	var trim := Mat.wood(Color(0.24, 0.1, 0.045))
	var gold := Mat.brass(Color(0.85, 0.62, 0.25))
	for w in _walls(size):
		var b := Basis(Vector3.UP, w[1])
		var len: float = w[2]
		var paper := _tex("papel", wall.lightened(0.12), 0.85, Vector3(len / 1.5, (H - 1.0) / 1.5, 1))
		_plane(world, Vector2(len, H - 1.0), Transform3D(b, w[0] + Vector3(0, 1.0 + (H - 1.0) / 2, 0)), paper)
		var root := Node3D.new()
		root.transform = Transform3D(b, w[0])
		world.add_child(root)
		_box(root, Vector3(len, 1.0, 0.05), Vector3(0, 0.5, 0.0), trim)          # lambri
		_box(root, Vector3(len, 0.14, 0.09), Vector3(0, 0.07, 0.02), trim)
		_box(root, Vector3(len, 0.06, 0.1), Vector3(0, 1.02, 0.02), panel)
		_box(root, Vector3(len, 0.012, 0.012), Vector3(0, 0.965, 0.045), gold)
		_box(root, Vector3(len, 0.14, 0.12), Vector3(0, H - 0.07, 0.03), panel)  # sanca
		_box(root, Vector3(len, 0.014, 0.014), Vector3(0, H - 0.16, 0.05), gold)
		var n := int(len / 0.85)
		for k in n:   # almofadas do lambri
			_box(root, Vector3(len / n - 0.14, 0.62, 0.035), Vector3((k + 0.5) * len / n - len / 2, 0.55, 0.03), panel)
	for k in 3:   # vigas
		_box(world, Vector3(0.2, 0.16, size.y), Vector3((k - 1) * size.x / 3.0, H - 0.08, 0), trim)


static func _decor(world: Node3D, cfg: Dictionary, size: Vector2) -> void:
	var gold := Mat.brass(Color(0.85, 0.62, 0.25))
	# tapete embaixo da mesa
	var rug_m := _tex("tapete_" + str(cfg.get("tapete", "redondo")), Color(0.95, 0.9, 0.88), 0.95)
	rug_m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	var rs: Vector2 = cfg.get("tapete_tam", Vector2(5.0, 5.0))
	_plane(world, rs, Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3(0, 0.006, 0)), rug_m)
	# cartazes: o do jogo no fundo, os outros pelas paredes
	var names := ["poker", "blackjack", "domino", "roleta", "cartada", "sinuca", "donos", "pavio"]
	names.erase(cfg.jogo)
	names.push_front(cfg.jogo)
	var spots := [[0, 0.3], [2, -0.22], [3, 0.22], [2, 0.24], [3, -0.24], [1, 0.0]]
	if cfg.get("juke", Vector3.ZERO).x < 0:
		spots[0] = [0, -0.02]
	var walls := _walls(size)
	for i in mini(names.size(), spots.size()):
		var w: Array = walls[spots[i][0]]
		var b := Basis(Vector3.UP, w[1])
		var off: float = float(spots[i][1]) * float(w[2])
		if i == 0:
			off = float(cfg.get("cartaz_x", 0.0))
		var at: Vector3 = w[0] + b * Vector3(off, 1.95, 0.03)
		var frame := Node3D.new()
		frame.transform = Transform3D(b, at)
		world.add_child(frame)
		_box(frame, Vector3(0.94, 1.27, 0.05), Vector3.ZERO, Mat.wood(Color(0.16, 0.07, 0.03)))
		_box(frame, Vector3(0.88, 1.21, 0.052), Vector3.ZERO, gold)
		_plane(frame, Vector2(0.84, 1.155), Transform3D(Basis.IDENTITY, Vector3(0, 0, 0.0275)), _tex("cartaz_" + str(names[i]), Color.WHITE, 0.6))
	# móveis nos cantos
	for p in [[-0.43, -0.42], [0.43, 0.42], [-0.43, 0.42]]:
		var plant := Moveis.model("vaso_planta")
		plant.position = Vector3(p[0] * size.x, 0, p[1] * size.y)
		plant.rotation.y = p[0] * 7.0
		plant.scale = Vector3.ONE * 1.1
		world.add_child(plant)
	var sofa := Moveis.model("sofa")
	sofa.position = Vector3(-size.x / 2 + 0.55, 0, 0)
	sofa.rotation.y = PI / 2
	world.add_child(sofa)
	var chair := Moveis.model("poltrona")
	chair.position = Vector3(size.x / 2 - 0.65, 0, -0.9)
	chair.rotation.y = -PI / 2 + 0.2
	world.add_child(chair)
	var lamp := Moveis.model("luminaria")
	lamp.position = Vector3(size.x / 2 - 0.55, 0, 0.2)
	world.add_child(lamp)
	var juke: Node3D = preload("res://scripts/jukebox.gd").new()
	juke.position = cfg.get("juke", Vector3(2.4, 0, -size.y / 2 + 0.45))
	juke.scale = Vector3.ONE * 1.4
	juke.rotation.y = cfg.get("juke_giro", -0.12)
	world.add_child(juke)


static func _light(world: Node3D, cfg: Dictionary, size: Vector2) -> void:
	var accent: Color = cfg.get("destaque", Color(1, 0.62, 0.36))
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	preload("res://scripts/luz.gd").ambiente(env, Color(0.95, 0.86, 0.77), Color(0.52, 0.44, 0.4), Color(0.42, 0.33, 0.28), 0.62)   # a lâmpada em cima da mesa é que manda; as paredes ficam na penumbra
	preload("res://scripts/luz.gd").cantos(env, 2.2)
	env.glow_hdr_threshold = 1.7   # de perto, manga clara embaixo da lâmpada não pode estourar
	var we := WorldEnvironment.new()
	we.environment = env
	world.add_child(we)
	# arandelas: placa de latão, braço e cúpula acesa
	var glass := StandardMaterial3D.new()
	glass.albedo_color = accent.lightened(0.4)
	glass.emission_enabled = true
	glass.emission = accent.lightened(0.15)
	glass.emission_energy_multiplier = 1.0
	var gold := Mat.brass(Color(0.85, 0.62, 0.25))
	var walls := _walls(size)
	for s in [[0, -0.36], [0, 0.42], [2, 0.0], [3, 0.0], [1, -0.28], [1, 0.28]]:
		var w: Array = walls[s[0]]
		var root := Node3D.new()
		root.transform = Transform3D(Basis(Vector3.UP, w[1]), w[0] + Basis(Vector3.UP, w[1]) * Vector3(float(s[1]) * float(w[2]), 2.05, 0.02))
		world.add_child(root)
		_box(root, Vector3(0.1, 0.24, 0.03), Vector3.ZERO, gold)
		_box(root, Vector3(0.025, 0.025, 0.14), Vector3(0, -0.04, 0.07), gold)
		var cup := CylinderMesh.new()
		cup.top_radius = 0.1
		cup.bottom_radius = 0.055
		cup.height = 0.18
		var mi := MeshInstance3D.new()
		mi.mesh = cup
		mi.material_override = glass
		mi.position = Vector3(0, 0.08, 0.15)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		root.add_child(mi)
		var ol := OmniLight3D.new()
		ol.position = Vector3(0, 0.15, 0.4)
		ol.light_color = accent
		ol.light_energy = 0.95
		ol.omni_range = 4.2
		ol.light_specular = 0.2
		root.add_child(ol)
		preload("res://scripts/luz.gd").halo(root, Vector3(0, 0.12, 0.17), accent, 1.1, 0.26)
	# luminária(s) da mesa
	var xs: Array = cfg.get("lampadas", [0.0])
	var ty: float = cfg.get("mesa_y", 0.76)
	for x in xs:
		var shade := Moveis.model("luminaria_mesa")
		shade.position = Vector3(x, 2.42, 0)
		shade.scale = Vector3(0.9, (H - 2.42) / 1.72, 0.9)   # o cabo vai até o teto
		if xs.size() > 1:
			shade.scale = Vector3(0.75, (H - 2.42) / 1.72, 0.75)
		world.add_child(shade)
		for mi in shade.find_children("*", "GeometryInstance3D", true, false):
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var spot := SpotLight3D.new()
		spot.position = Vector3(x, 2.38, 0)
		spot.rotation_degrees = Vector3(-90, 0, 0)
		spot.light_color = Color(1.0, 0.9, 0.72)
		spot.light_energy = 2.9 if xs.size() == 1 else 2.1
		spot.spot_range = 5.0
		spot.spot_angle = 62.0
		spot.spot_angle_attenuation = 1.6
		spot.light_size = 0.3
		spot.light_specular = 0.0   # senão a lâmpada vira uma elipse branca na borda da mesa
		spot.shadow_enabled = true
		spot.shadow_opacity = 0.65
		world.add_child(spot)
		var cone := CylinderMesh.new()   # feixe de luz
		cone.top_radius = 0.3
		cone.bottom_radius = 1.25 if xs.size() == 1 else 0.8
		cone.height = 2.36 - ty
		cone.cap_top = false
		cone.cap_bottom = false
		var sh := Shader.new()
		sh.code = FEIXE
		var sm := ShaderMaterial.new()
		sm.shader = sh
		var beam := MeshInstance3D.new()
		beam.mesh = cone
		beam.material_override = sm
		beam.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		beam.position = Vector3(x, ty + (2.36 - ty) / 2, 0)
		world.add_child(beam)
	var fill := OmniLight3D.new()   # luz fraca para os rostos não sumirem
	fill.position = Vector3(0, 1.7, 0.6)
	fill.light_color = Color(1.0, 0.84, 0.68)
	fill.light_energy = 0.8
	fill.omni_range = 5.0
	fill.light_specular = 0.1
	world.add_child(fill)
	_dust(world, ty)


## Poeirinha dourada flutuando na luz.
static func _dust(world: Node3D, ty: float) -> void:
	var p := CPUParticles3D.new()
	p.amount = 36
	p.lifetime = 9.0
	p.preprocess = 9.0
	p.emission_shape = CPUParticles3D.EMISSION_SHAPE_BOX
	p.emission_box_extents = Vector3(1.1, 0.6, 0.8)
	p.gravity = Vector3.ZERO
	p.direction = Vector3(0.3, 1, 0.1)
	p.spread = 180.0
	p.initial_velocity_min = 0.01
	p.initial_velocity_max = 0.04
	var q := QuadMesh.new()
	q.size = Vector2(0.006, 0.006)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_color = Color(1, 0.88, 0.62, 0.4)
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	q.material = m
	p.mesh = q
	p.position = Vector3(0, ty + 0.85, 0)
	world.add_child(p)
