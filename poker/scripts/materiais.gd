## Materiais com textura (gerada por ruído, tudo nosso): feltro, madeira, veludo, couro, latão, mármore, chão.
## Os modelos do Blender saem com materiais lisos; apply_to() troca pelo nome do material
## (feltro, madeira, veludo...), mantendo a cor original como tom.
## Usa mapeamento triplanar: funciona mesmo em peças sem UV (pés torneados, bordas).
extends RefCounted

static var _cache := {}
static var _noise_cache := {}


## Textura de ruído (normal map ou cor em tons de cinza), sem emendas.
static func noise(kind: String, freq: float, normal := false, stretch := Vector2.ONE, ramp: Gradient = null, size := 512) -> NoiseTexture2D:
	var key := "%s_%s_%s_%s_%s_%d" % [kind, freq, normal, stretch, ramp != null, size]
	if _noise_cache.has(key) and ramp == null:
		return _noise_cache[key]
	var n := FastNoiseLite.new()
	n.seed = hash(kind) % 1000
	n.frequency = freq
	match kind:
		"cellular":
			n.noise_type = FastNoiseLite.TYPE_CELLULAR
		"veias":
			n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
			n.fractal_type = FastNoiseLite.FRACTAL_RIDGED
			n.fractal_octaves = 4
			n.domain_warp_enabled = true
			n.domain_warp_amplitude = 40.0
		_:
			n.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
			n.fractal_octaves = 4
	var t := NoiseTexture2D.new()
	t.width = int(size * stretch.x)
	t.height = int(size * stretch.y)
	t.seamless = true
	t.noise = n
	t.as_normal_map = normal
	if normal:
		t.bump_strength = 6.0
	if ramp != null:
		t.color_ramp = ramp
	if ramp == null:
		_noise_cache[key] = t
	return t


static func _ramp(a: Color, b: Color) -> Gradient:
	var g := Gradient.new()
	g.set_color(0, a)
	g.set_color(1, b)
	return g


static func felt(color: Color) -> StandardMaterial3D:
	var key := "feltro_%s" % color.to_html()
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.albedo_texture = noise("fibra", 0.35, false, Vector2.ONE, _ramp(Color(0.82, 0.82, 0.82), Color(1.08, 1.08, 1.08)), 256)
	m.normal_enabled = true
	m.normal_texture = noise("fibra", 0.5, true, Vector2.ONE, null, 256)
	m.normal_scale = 0.35
	m.roughness = 0.97
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(5, 5, 5)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_cache[key] = m
	return m


static func wood(color: Color) -> StandardMaterial3D:
	var key := "madeira_%s" % color.to_html()
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color.lightened(0.15)
	m.albedo_texture = load("res://assets/sala/madeira.png")   # veio desenhado (tools/gerar_sala.py)
	m.roughness = 0.38
	m.clearcoat_enabled = true
	m.clearcoat = 0.3
	m.clearcoat_roughness = 0.3
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(0.9, 1.8, 0.9)
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	_cache[key] = m
	return m


static func velvet(color: Color) -> StandardMaterial3D:
	var key := "veludo_%s" % color.to_html()
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.albedo_texture = noise("pelo", 0.08, false, Vector2.ONE, _ramp(Color(0.75, 0.75, 0.75), Color(1.1, 1.1, 1.1)), 256)
	m.normal_enabled = true
	m.normal_texture = noise("pelo", 0.4, true, Vector2.ONE, null, 256)
	m.normal_scale = 0.3
	m.roughness = 0.82
	m.rim_enabled = true      # brilho aveludado nas bordas das dobras
	m.rim = 0.7
	m.rim_tint = 0.6
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(3, 3, 3)
	_cache[key] = m
	return m


static func leather(color: Color) -> StandardMaterial3D:
	var key := "couro_%s" % color.to_html()
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.albedo_texture = noise("cellular", 0.12, false, Vector2.ONE, _ramp(Color(0.8, 0.8, 0.8), Color(1.1, 1.1, 1.1)), 256)
	m.normal_enabled = true
	m.normal_texture = noise("cellular", 0.25, true, Vector2.ONE, null, 256)
	m.normal_scale = 0.4
	m.roughness = 0.5
	m.clearcoat_enabled = true
	m.clearcoat = 0.35
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(4, 4, 4)
	_cache[key] = m
	return m


static func brass(color: Color) -> StandardMaterial3D:
	var key := "latao_%s" % color.to_html()
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = 1.0
	m.roughness = 0.28
	m.roughness_texture = noise("escovado", 0.05, false, Vector2(1, 1), _ramp(Color(0.6, 0.6, 0.6), Color(1.2, 1.2, 1.2)), 256)
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(2, 8, 2)
	_cache[key] = m
	return m


static func marble(color: Color) -> StandardMaterial3D:
	var key := "marmore_%s" % color.to_html()
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.albedo_texture = noise("veias", 0.004, false, Vector2.ONE, _ramp(Color(0.55, 0.53, 0.52), Color(1.05, 1.05, 1.05)), 512)
	m.roughness = 0.18
	m.clearcoat_enabled = true
	m.clearcoat = 0.8
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(0.7, 0.7, 0.7)
	_cache[key] = m
	return m


## Pano comum (colchas, almofadas, toalhas): trama miudinha, sem brilho.
static func cloth(color: Color) -> StandardMaterial3D:
	var key := "tecido_%s" % color.to_html()
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.albedo_texture = noise("fibra", 0.25, false, Vector2.ONE, _ramp(Color(0.88, 0.88, 0.88), Color(1.05, 1.05, 1.05)), 256)
	m.normal_enabled = true
	m.normal_texture = noise("trama", 0.3, true, Vector2.ONE, null, 256)
	m.normal_scale = 0.3
	m.roughness = 0.92
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(4, 4, 4)
	_cache[key] = m
	return m


## Pedra (escala 2, manchada) e casca de árvore (esticada para cima).
static func rough(color: Color, casca := false) -> StandardMaterial3D:
	var key := "%s_%s" % ["casca" if casca else "pedra", color.to_html()]
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.albedo_texture = noise("casca" if casca else "pedra", 0.03, false, Vector2.ONE, _ramp(Color(0.55, 0.53, 0.5), Color(1.2, 1.2, 1.18)), 256)
	m.normal_enabled = true
	m.normal_texture = noise("casca" if casca else "pedra", 0.05, true, Vector2.ONE, null, 256)
	m.normal_scale = 0.9 if casca else 0.6
	m.roughness = 0.95
	m.uv1_triplanar = true
	m.uv1_scale = Vector3(4, 1.1, 4) if casca else Vector3(2.4, 2.4, 2.4)
	_cache[key] = m
	return m


## Metal cromado de torneiras, puxadores e frisos.
static func chrome(color: Color) -> StandardMaterial3D:
	var key := "cromado_%s" % color.to_html()
	if _cache.has(key):
		return _cache[key]
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = 0.85
	m.roughness = 0.2
	_cache[key] = m
	return m


## Pinta o pano da mesa com a cor escolhida nas Opções.
static func felt_of(root: Node, color: Color) -> void:
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		for s in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(s)
			if m != null and m.resource_name.begins_with("feltro"):
				mi.set_surface_override_material(s, felt(color))


## Troca os materiais lisos de um modelo do Blender pelos com textura (pelo nome do material).
static func apply_to(root: Node) -> void:
	for mi in root.find_children("*", "MeshInstance3D", true, false):
		var mesh: Mesh = (mi as MeshInstance3D).mesh
		if mesh == null:
			continue
		for s in mesh.get_surface_count():
			var old := mesh.surface_get_material(s)
			if not (old is BaseMaterial3D):
				continue
			var nm: String = old.resource_name.to_lower()
			var c: Color = (old as BaseMaterial3D).albedo_color
			var nu: Material = null
			if nm.begins_with("feltro"):
				nu = felt(c)
			elif nm.begins_with("madeira") or nm.begins_with("tampo") or nm == "sapato":
				nu = wood(c)
			elif nm.begins_with("veludo"):
				nu = velvet(c)
			elif nm.begins_with("couro"):
				nu = leather(c)
			elif nm.begins_with("latao"):
				nu = brass(c)
			elif nm.begins_with("marmore"):
				nu = marble(c)
			elif nm.begins_with("tecido"):
				nu = cloth(c)
			elif nm.begins_with("pedra") or nm.begins_with("argamassa"):
				nu = rough(c)
			elif nm.begins_with("casca"):
				nu = rough(c, true)
			elif nm == "cromado":
				nu = chrome(c)
			elif nm.begins_with("tabela"):
				nu = felt(c)
			if nu != null:
				(mi as MeshInstance3D).set_surface_override_material(s, nu)
