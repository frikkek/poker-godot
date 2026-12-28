## Bebidas do bar: modelos (tools/blender_bar.py), estante cheia, quanto cada gole sobe e o efeito de bêbado na tela.
## O nível vale para a sessão toda (vai junto quando você senta numa mesa) e passa sozinho em uns minutos.
extends RefCounted

## [nome, quanto cada gole sobe (negativo = cura)]
const TIPOS := [
	["Vinho Sangue Bão", 0.13], ["Cerveja Porca Gelada", 0.08], ["Cachaça da Vó Cida", 0.24], ["Uísque Patinho Cego", 0.2],
	["Espumante Pluft", 0.12], ["Licor do Barão", 0.17], ["Molho Fogo no Rabo", 0.0], ["Água (juízo)", -0.3],
	["Café do Bento", -0.45], ["Coquetel Abacaxi", 0.14], ["Chope", 0.08]]
const PIMENTA := 6
const GOLES := 5
const PASSA := 0.006    # quanto passa por segundo, em garrafas (cheio → sóbrio em ~6 min)
## Por dentro a conta é em garrafas: 1 não dá nada, 2 dão a primeira tontura, com 3 está bêbado, com 4 trança as pernas.
const FIRME := 1.4       # até aqui ninguém sente nada
const CHEIO := 3.8       # daqui para cima é o máximo

static var _nivel := 0.0
static var _quando := 0.0
static var _meshes := {}


static func _now() -> float:
	return Time.get_ticks_msec() / 1000.0


static func nivel() -> float:
	return clampf((_dose() - FIRME) / (CHEIO - FIRME), 0.0, 1.0)


static func _dose() -> float:
	return maxf(0.0, _nivel - (_now() - _quando) * PASSA)


static func beber(k: int) -> void:
	var f := float(TIPOS[k][1])
	_nivel = clampf(_dose() + (0.15 + f * 0.44 if f > 0.0 else f), 0.0, CHEIO)
	_quando = _now()


static func definir(v: float) -> void:
	_nivel = lerpf(FIRME, CHEIO, clampf(v, 0.0, 1.0)) if v > 0.0 else 0.0
	_quando = _now()


# ---------------------------------------------------------------- modelos

## Malha da garrafa com os materiais do jogo (vidro transparente com brilho, líquido aceso de leve).
static func mesh(k: int) -> Mesh:
	if _meshes.has(k):
		return _meshes[k]
	var inst := (load("res://assets/models/garrafa_%d.glb" % k) as PackedScene).instantiate()
	var m := ((inst.find_children("*", "MeshInstance3D", true, false)[0]) as MeshInstance3D).mesh.duplicate() as Mesh
	inst.free()
	for i in m.get_surface_count():
		var src := m.surface_get_material(i) as BaseMaterial3D
		var key := src.resource_name
		var c := src.albedo_color
		var t := StandardMaterial3D.new()
		t.resource_name = key
		t.albedo_color = c
		t.roughness = 0.45
		if key.begins_with("vidro"):
			t.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			t.albedo_color = Color(c.r, c.g, c.b, 0.42 if c.v > 0.5 else 0.6)
			t.roughness = 0.04
			t.metallic_specular = 0.9
			t.rim_enabled = true
			t.rim = 0.6
			t.render_priority = 1
		elif key.begins_with("liquido"):
			t.roughness = 0.1
			t.emission_enabled = true
			t.emission = c
			t.emission_energy_multiplier = 0.25
		elif key == "ouro":
			t.metallic = 0.85
			t.roughness = 0.25
		m.surface_set_material(i, t)
	_meshes[k] = m
	return m


static func garrafa(k: int) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh(clampi(k, 0, TIPOS.size() - 1))
	mi.set_meta("tipo", k)
	return mi


## Material dos cacos (cor do vidro).
static func caco(k: int) -> Material:
	var m := mesh(k)
	for i in m.get_surface_count():
		if m.surface_get_material(i).resource_name.begins_with("vidro") or m.surface_get_material(i).resource_name == "caneca":
			return m.surface_get_material(i)
	return m.surface_get_material(0)


# ---------------------------------------------------------------- estante

## Estante cheia: devolve [{pos (no espaço do pai), tipo, mm, i}] para dar para escolher a garrafa olhando para ela.
static func estante(parent: Node3D, at: Transform3D, escala := 1.0) -> Array:
	var out: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var spots := {}
	for row in 3:
		var x := -2.72
		while x < 2.72:
			var near_col := false
			for c in 6:
				if absf(x - (-2.95 + c * 1.18)) < 0.12:
					near_col = true
			if not near_col:
				var group := rng.randi_range(0, 9)
				for n in rng.randi_range(2, 4):   # garrafas iguais em grupinhos, como num bar de verdade
					if x > 2.72 or absf(fposmod(x + 2.95 + 0.59, 1.18) - 0.59) < 0.1:
						break
					if not spots.has(group):
						spots[group] = []
					var tr := Transform3D(Basis(Vector3.UP, PI + rng.randf_range(-0.35, 0.35)).scaled(Vector3.ONE * 1.25 / escala), Vector3(x, [1.445, 1.965, 2.485][row], -0.02 + rng.randf_range(-0.02, 0.02)))
					spots[group].append(tr)
					x += 0.17 if group == 5 else 0.125
			x += 0.055
	for k in spots:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh(k)
		mm.instance_count = spots[k].size()
		for i in spots[k].size():
			var t: Transform3D = at * (spots[k][i] as Transform3D)
			mm.set_instance_transform(i, t)
			out.append({"pos": t.origin, "tipo": k, "mm": mm, "i": i, "t": t})
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		parent.add_child(mmi)
	return out


# ---------------------------------------------------------------- efeito na tela

const SHADER := "shader_type canvas_item;
uniform sampler2D tela : hint_screen_texture, repeat_disable, filter_linear_mipmap;
uniform float forca = 0.0;
void fragment() {
	vec2 uv = SCREEN_UV;
	float t = TIME;
	uv += vec2(sin(uv.y * 6.0 + t * 1.3), cos(uv.x * 5.0 + t * 1.1)) * 0.011 * forca;
	uv = (uv - 0.5) * (1.0 - 0.035 * forca * (1.0 + sin(t * 0.9))) + 0.5;
	vec2 d = vec2(cos(t * 0.7), sin(t * 0.9) * 0.5) * 0.02 * forca * forca;
	float lod = max(0.0, forca - 0.35) * 1.5;
	vec3 a = textureLod(tela, uv + d, lod).rgb;
	vec3 b = textureLod(tela, uv - d, lod).rgb;
	vec3 c = mix(a, b, 0.5);
	c.r = mix(c.r, textureLod(tela, uv + d * 1.7, lod).r, 0.5);
	float g = dot(c, vec3(0.3, 0.59, 0.11));
	c = mix(vec3(g), c, 1.0 + 0.35 * forca) * mix(vec3(1.0), vec3(1.08, 1.0, 0.9), forca);
	c *= 1.0 - forca * 0.55 * smoothstep(0.35, 0.8, distance(SCREEN_UV, vec2(0.5)));
	COLOR = vec4(c, 1.0);
}"


## Camada do efeito: fica atrás dos botões e textos (só o mundo entorta). peso = quanto do efeito usar.
class Tela extends CanvasLayer:
	var rect: ColorRect
	var peso := 1.0

	func _init() -> void:
		layer = 0

	func _ready() -> void:
		rect = ColorRect.new()
		rect.set_anchors_preset(Control.PRESET_FULL_RECT)
		rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var sh := Shader.new()
		sh.code = SHADER
		var m := ShaderMaterial.new()
		m.shader = sh
		rect.material = m
		add_child(rect)
		rect.visible = false

	func _process(_delta: float) -> void:
		var f := smoothstep(0.08, 1.0, load("res://scripts/bebida.gd").nivel()) * peso
		rect.visible = f > 0.01
		if rect.visible:
			(rect.material as ShaderMaterial).set_shader_parameter("forca", f)


static func tela(parent: Node, peso := 1.0) -> void:
	var t := Tela.new()
	t.peso = peso
	parent.add_child(t)
