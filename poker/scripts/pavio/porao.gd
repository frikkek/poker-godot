## O porão do Pavio Curto: tijolo com fuligem, caldeira mal-encarada, holofotes de teatro, fios pendurados e uma lâmpada que
## balança. Tem música e barulhos próprios e um filtro de imagem de fita velha (dá para desligar nas Opções).
## Modelos: tools/blender_porao.py. Texturas: tools/gerar_porao.py. Sons: tools/gerar_som_porao.py.
extends Node3D

const Moveis := preload("res://scripts/moveis.gd")
const Musica := preload("res://scripts/musica.gd")
const Sala := preload("res://scripts/sala.gd")
const LADO := 8.0
const H := 3.2
const FILTRO := "shader_type canvas_item;
uniform sampler2D tela : hint_screen_texture, repeat_disable, filter_nearest;
uniform float susto = 0.0;     // tiro: a imagem estoura e treme
uniform float agito = 0.0;     // adrenalina: cores vivas e pulsando
const mat4 B = mat4(vec4(0, 8, 2, 10), vec4(12, 4, 14, 6), vec4(3, 11, 1, 9), vec4(15, 7, 13, 5));
float h(vec2 p) { return fract(sin(dot(p, vec2(12.9898, 78.233))) * 43758.5453); }
void fragment() {
	vec2 res = 1.0 / SCREEN_PIXEL_SIZE;
	float s = max(1.0, round(res.y / 620.0));
	vec2 q = floor(SCREEN_UV * res / s);
	float faixa = smoothstep(0.985, 1.0, sin(SCREEN_UV.y * 2.2 - TIME * 0.35)) * 0.0016;   // dobra da fita passando
	vec2 uv = (q + 0.5) * s / res + vec2(faixa + susto * 0.006 * (h(vec2(q.y, floor(TIME * 30.0))) - 0.5), 0.0);
	vec2 fora = (SCREEN_UV - 0.5) * (0.0016 + agito * 0.004 + susto * 0.006);
	vec3 c = vec3(texture(tela, uv + fora).r, texture(tela, uv).g, texture(tela, uv - fora).b);
	float l = dot(c, vec3(0.3, 0.56, 0.14));
	vec3 tom = mix(vec3(0.95, 0.42, 0.34), vec3(1.0, 0.94, 0.74), smoothstep(0.02, 0.5, l)) * l;   // sombra vermelha, luz de osso
	c = mix(c, tom, 0.5 - agito * 0.4);
	c = (c - 0.5) * (1.16 + agito * 0.2) + 0.47 + susto * 0.12;
	float r = length((SCREEN_UV - 0.5) * vec2(1.0, 0.86));
	c *= 1.0 - smoothstep(0.36, 0.78, r) * 0.62;
	c += (h(q + fract(floor(TIME * 14.0) * 0.173) * 91.0) - 0.5) * 0.05;
	ivec2 b = ivec2(q) % 4;
	float n = 18.0;
	c = floor(clamp(c, 0.0, 1.0) * n + (B[b.x][b.y] + 0.5) / 16.0) / n;
	COLOR = vec4(c, 1.0);
}"

var filtro: ColorRect
var no_salao := false          # montado embaixo da casa: sem filtro nem ambiente próprios, com paredes que seguram e a boca da escada
var casa: Node3D
var _lampada: Node3D
var _spot: SpotLight3D
var _fogo: OmniLight3D
var _t := 0.0
var _pisca := 0.0
var _proximo := 6.0
var _luz := 1.0
var _susto := 0.0
var _agito := 0.0


func _ready() -> void:
	_casca()
	_moveis()
	_luzes()
	_som()
	if not no_salao:
		_filtro()
		Musica.pega().vai_para("porao")


func _mat(nome: String, cor: Color, vezes: Vector3, fundo := 1.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/sala/porao_%s.png" % nome)
	m.albedo_color = cor
	m.normal_enabled = true
	m.normal_texture = load("res://assets/sala/porao_%s_n.png" % nome)
	m.normal_scale = fundo
	m.roughness = 0.92
	m.uv1_scale = vezes
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	return m


func _casca() -> void:
	var t := Vector2(LADO, LADO)
	var piso := _mat("piso", Color(0.62, 0.55, 0.5), Vector3(3, 3, 1))
	piso.roughness = 0.6   # úmido
	Sala._plane(self, t, Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3.ZERO), piso)
	Sala._plane(self, t, Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(0, H, 0)), _mat("piso", Color(0.2, 0.17, 0.16), Vector3(3, 3, 1)))
	var tijolo := _mat("tijolo", Color(0.72, 0.62, 0.58), Vector3(LADO / 1.35, H / 1.35, 1), 1.4)
	for w in Sala._walls(t):
		if no_salao and w[0].z > 1.0:   # a escada chega por aqui: vão de 1,5 m
			for q in [[-LADO / 2, -0.75, 0.0], [0.75, LADO / 2, 0.0], [-0.75, 0.75, 2.3]]:
				var larg: float = q[1] - q[0]
				var m := _mat("tijolo", Color(0.72, 0.62, 0.58), Vector3(larg / 1.35, (H - q[2]) / 1.35, 1), 1.4)
				var onde := Vector3((q[0] + q[1]) / 2, (q[2] + H) / 2, w[0].z)
				Sala._plane(self, Vector2(larg, H - q[2]), Transform3D(Basis(Vector3.UP, w[1]), onde), m)
				casa.parede_fis(self, Vector3(larg, H - q[2], 0.2), onde + Vector3(0, 0, 0.1))
			for x in [-0.81, 0.81]:
				Sala._box(self, Vector3(0.14, 2.4, 0.2), Vector3(x, 1.2, w[0].z - 0.04), Moveis.Mat.wood(Color(0.13, 0.07, 0.045)))
			Sala._box(self, Vector3(1.76, 0.16, 0.22), Vector3(0, 2.38, w[0].z - 0.04), Moveis.Mat.wood(Color(0.13, 0.07, 0.045)))
			continue
		if no_salao:
			casa.parede_fis(self, Vector3(LADO, H, 0.2), w[0] * 1.025 + Vector3(0, H / 2, 0), w[1])
		Sala._plane(self, Vector2(LADO, H), Transform3D(Basis(Vector3.UP, w[1]), w[0] + Vector3(0, H / 2, 0)), tijolo)
	if no_salao:
		casa.parede_fis(self, Vector3(LADO, 0.2, LADO), Vector3(0, -0.1, 0))
	var viga := Moveis.Mat.wood(Color(0.13, 0.07, 0.045))
	for k in 4:
		Sala._box(self, Vector3(LADO, 0.24, 0.2), Vector3(0, H - 0.12, -3.0 + k * 2.0), viga)
	for x in [-LADO / 2 + 0.12, LADO / 2 - 0.12]:   # escoras encostadas na parede
		for z in [-3.0, 1.0]:
			Sala._box(self, Vector3(0.2, H, 0.2), Vector3(x, H / 2, z), viga)


func _poe(nome: String, em: Vector3, giro := 0.0, tam := 1.0) -> Node3D:
	var n := Moveis.model("porao_" + nome)
	n.position = em
	n.rotation.y = giro
	n.scale = Vector3.ONE * tam
	add_child(n)
	if no_salao and nome in ["caldeira", "caixotes", "amplificador", "barris"]:
		var cx := AABB()
		for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			var a := mi.transform * mi.get_aabb()
			cx = a if cx.size == Vector3.ZERO else cx.merge(a)
		casa.parede_fis(self, cx.size * tam * Vector3(0.9, 1, 0.9), em + Basis(Vector3.UP, giro) * cx.get_center() * tam, giro)
	return n


func _moveis() -> void:
	_poe("caldeira", Vector3(-1.75, 0, -3.25), PI - 0.42, 0.94)
	_poe("canos", Vector3(1.5, 0, -LADO / 2 + 0.02), PI)
	_poe("caixotes", Vector3(2.2, 0, -3.0), PI + 0.35)
	_poe("amplificador", Vector3(3.45, 0, -1.55), PI / 2 + 0.35)
	_poe("barris", Vector3(-3.3, 0, -1.2), 1.1)
	_poe("caixotes", Vector3(-3.2, 0, 2.2), 0.7)
	_poe("barris", Vector3(3.1, 0, 2.6), 3.0)
	_poe("canos", Vector3(LADO / 2 - 0.02, 0, 1.2), PI / 2)
	_poe("cabos", Vector3.ZERO)
	for s in [-1, 1]:
		_poe("holofote", Vector3(s * 1.75, 2.95, -2.0), PI - s * 0.72, 1.15)
	_poe("holofote", Vector3(2.4, 2.95, 2.0), 0.85, 1.15)


func _ambiente() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.52, 0.44, 0.42)
	env.ambient_light_energy = 0.42
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.ssao_enabled = true
	env.ssao_intensity = 2.4
	env.glow_enabled = true
	env.glow_intensity = 0.5
	env.glow_hdr_threshold = 1.3
	env.fog_enabled = true
	env.fog_light_color = Color(0.16, 0.06, 0.045)
	env.fog_density = 0.03
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)


func _luzes() -> void:
	if not no_salao:
		_ambiente()
	_lampada = Node3D.new()   # pendurada no teto: gira pelo fio
	_lampada.position = Vector3(0, H, 0)
	add_child(_lampada)
	var cupula := Moveis.model("luminaria_mesa")
	cupula.position = Vector3(0, -0.82, 0)
	cupula.scale = Vector3(0.62, 0.82 / 1.72, 0.62)
	_lampada.add_child(cupula)
	for mi in cupula.find_children("*", "GeometryInstance3D", true, false):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_spot = SpotLight3D.new()
	_spot.position = Vector3(0, -0.86, 0)
	_spot.rotation_degrees = Vector3(-90, 0, 0)
	_spot.light_color = Color(1.0, 0.86, 0.62)
	_spot.light_energy = 5.0
	_spot.spot_range = 4.6
	_spot.spot_angle = 60.0
	_spot.spot_angle_attenuation = 1.1
	_spot.light_size = 0.02   # sombra dura
	_spot.light_specular = 0.25
	_spot.shadow_enabled = true
	_spot.shadow_opacity = 0.92
	_lampada.add_child(_spot)
	for s in [-1, 1]:   # os holofotes pegam os rostos de lado
		var h := SpotLight3D.new()
		h.position = Vector3(s * 1.6, 2.5, -1.8)
		add_child(h)
		h.look_at(Vector3(-s * 0.2, 0.95, 0.75))
		h.light_color = Color(1.0, 0.62, 0.42) if s < 0 else Color(0.72, 0.85, 0.62)
		h.light_energy = 2.3
		h.spot_range = 5.5
		h.spot_angle = 30.0
		h.light_specular = 0.15
	var frente := SpotLight3D.new()   # sem ela, quem está de frente para você vira silhueta
	frente.position = Vector3(2.3, 2.5, 1.9)
	add_child(frente)
	frente.look_at(Vector3(-0.2, 1.1, -1.1))
	frente.light_color = Color(1.0, 0.8, 0.62)
	frente.light_energy = 2.6
	frente.spot_range = 6.0
	frente.spot_angle = 34.0
	frente.light_specular = 0.1
	_fogo = OmniLight3D.new()
	_fogo.position = Vector3(-1.45, 0.75, -2.35)
	_fogo.light_color = Color(1.0, 0.33, 0.08)
	_fogo.omni_range = 3.2
	add_child(_fogo)
	var brasa := OmniLight3D.new()   # os lampiões em cima dos caixotes
	brasa.position = Vector3(1.6, 1.0, -2.7)
	brasa.light_color = Color(1.0, 0.5, 0.18)
	brasa.light_energy = 0.8
	brasa.omni_range = 2.2
	add_child(brasa)
	Sala._dust(self, 0.76)


## Zumbido da caldeira e, de vez em quando, um pingo, um rangido ou um baque lá em cima.
func _som() -> void:
	var z := AudioStreamPlayer3D.new()
	z.stream = load("res://assets/sons/porao_zumbido_0.ogg")
	z.stream.loop = true
	z.bus = "SFX"
	z.volume_db = -10.0
	z.unit_size = 4.0
	z.position = Vector3(-1.7, 1.0, -3.0)
	z.max_distance = 16.0
	z.add_to_group("abafa")
	add_child(z)
	z.play()


func _filtro() -> void:
	var camada := CanvasLayer.new()
	camada.layer = 0   # por cima da mesa, por baixo dos botões
	add_child(camada)
	filtro = ColorRect.new()
	filtro.set_anchors_preset(Control.PRESET_FULL_RECT)
	filtro.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sh := Shader.new()
	sh.code = FILTRO
	var m := ShaderMaterial.new()
	m.shader = sh
	filtro.material = m
	filtro.visible = Settings.filtro_pavio
	camada.add_child(filtro)
	Net.hook(self, Settings.changed, func(): filtro.visible = Settings.filtro_pavio)


## Tiro: a luz falha, a lâmpada balança e a imagem estoura.
func susto(forca := 1.0) -> void:
	_susto = forca
	_pisca = 0.5 * forca


## Adrenalina: por uns segundos tudo fica vivo e pulsando.
func agita() -> void:
	_agito = 1.0


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_t += delta
	_susto = move_toward(_susto, 0.0, delta * 1.4)
	_agito = move_toward(_agito, 0.0, delta * 0.28)
	_pisca -= delta
	_proximo -= delta
	if _proximo <= 0.0:
		_proximo = randf_range(9.0, 22.0)
		if randf() < 0.45:
			_pisca = randf_range(0.12, 0.45)
		else:
			var p := Vector3(randf_range(-3.5, 3.5), randf_range(1.5, 3.0), randf_range(-3.6, -1.0))
			preload("res://scripts/pistola.gd").toca(self, preload("res://scripts/sfx.gd").get_sound("porao_ruido"), p, 0.0, -9.0)
	var bal := 0.035 + _susto * 0.2
	_lampada.rotation = Vector3(sin(_t * 0.93) * bal, 0, cos(_t * 0.71) * bal * 0.8)
	var quer := 1.0
	if _pisca > 0.0:
		quer = 0.25 if fmod(_t * 17.0, 1.0) < 0.55 else 0.95
	_luz = lerpf(_luz, quer, minf(1.0, delta * 40.0))
	_spot.light_energy = 5.0 * _luz * (1.0 + 0.45 * _agito * absf(sin(_t * 7.0)))
	_fogo.light_energy = 1.7 + 0.35 * sin(_t * 9.1) + 0.3 * sin(_t * 14.7 + 1.0)
	if filtro == null:
		return
	var m: ShaderMaterial = filtro.material
	m.set_shader_parameter("susto", _susto)
	m.set_shader_parameter("agito", _agito * (0.75 + 0.25 * sin(_t * 7.0)))
