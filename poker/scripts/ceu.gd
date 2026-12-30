## O dia passando: um dia inteiro a cada DIA segundos, igual para todo mundo da mesa (sai do relógio do computador, sem gastar rede).
## Daqui saem as cores do céu (shaders/ceu.gdshaderinc), o sol, a lua e quanto cada lugar ao ar livre recebe de luz.
extends Node3D

const DIA := 1440.0                 # 24 minutos: um minuto por hora
## hora: [alto, meio, horizonte, cor do sol ou da lua, força, luz geral, força, nuvem na sombra, nuvem na luz, noite (0 a 1)]
const HORAS := {
	0.0: [Color(0.02, 0.03, 0.11), Color(0.06, 0.08, 0.24), Color(0.16, 0.15, 0.36), Color(0.6, 0.72, 1.0), 0.6, Color(0.52, 0.58, 1.0), 0.46, Color(0.05, 0.06, 0.16), Color(0.24, 0.27, 0.46), 1.0],
	4.6: [Color(0.03, 0.05, 0.15), Color(0.10, 0.11, 0.29), Color(0.26, 0.20, 0.40), Color(0.6, 0.72, 1.0), 0.5, Color(0.55, 0.58, 0.98), 0.46, Color(0.07, 0.07, 0.18), Color(0.28, 0.28, 0.46), 0.95],
	6.2: [Color(0.18, 0.30, 0.60), Color(0.62, 0.50, 0.64), Color(1.0, 0.66, 0.44), Color(1.0, 0.64, 0.42), 1.0, Color(0.86, 0.74, 0.88), 0.55, Color(0.46, 0.36, 0.52), Color(1.0, 0.72, 0.56), 0.2],
	8.0: [Color(0.17, 0.43, 0.84), Color(0.43, 0.67, 0.95), Color(0.86, 0.88, 0.90), Color(1.0, 0.89, 0.72), 1.6, Color(0.84, 0.89, 1.0), 0.66, Color(0.68, 0.75, 0.87), Color(1.0, 0.98, 0.94), 0.0],
	13.0: [Color(0.12, 0.38, 0.84), Color(0.34, 0.62, 0.96), Color(0.76, 0.88, 0.97), Color(1.0, 0.96, 0.88), 1.85, Color(0.86, 0.92, 1.0), 0.72, Color(0.70, 0.78, 0.90), Color(1.0, 1.0, 1.0), 0.0],
	16.4: [Color(0.20, 0.43, 0.78), Color(0.56, 0.71, 0.84), Color(1.0, 0.80, 0.55), Color(1.0, 0.83, 0.58), 1.75, Color(0.95, 0.87, 0.84), 0.66, Color(0.72, 0.64, 0.66), Color(1.0, 0.94, 0.82), 0.0],
	18.0: [Color(0.20, 0.23, 0.55), Color(0.80, 0.42, 0.48), Color(1.0, 0.52, 0.24), Color(1.0, 0.50, 0.24), 1.3, Color(0.92, 0.66, 0.74), 0.56, Color(0.40, 0.23, 0.42), Color(1.0, 0.56, 0.36), 0.12],
	19.3: [Color(0.07, 0.08, 0.27), Color(0.27, 0.16, 0.42), Color(0.58, 0.29, 0.42), Color(0.6, 0.66, 1.0), 0.35, Color(0.64, 0.54, 0.95), 0.48, Color(0.13, 0.10, 0.26), Color(0.48, 0.29, 0.46), 0.75],
	21.0: [Color(0.025, 0.035, 0.13), Color(0.08, 0.09, 0.27), Color(0.20, 0.17, 0.38), Color(0.6, 0.72, 1.0), 0.6, Color(0.53, 0.57, 1.0), 0.46, Color(0.06, 0.06, 0.17), Color(0.26, 0.28, 0.47), 1.0],
	24.0: [Color(0.02, 0.03, 0.11), Color(0.06, 0.08, 0.24), Color(0.16, 0.15, 0.36), Color(0.6, 0.72, 1.0), 0.6, Color(0.52, 0.58, 1.0), 0.46, Color(0.05, 0.06, 0.16), Color(0.24, 0.27, 0.46), 1.0]}

static var fixa := -1.0             # hora parada (fotos e testes: "--hora 13")
static var _lida := false

var sol: DirectionalLight3D
var env: Environment                # mapa ao ar livre: a luz geral e a neblina também acompanham a hora
var sondas: Array = []              # luz geral dos lugares abertos
var postes: Array = []              # [luz, força]: acendem ao escurecer
var ao_mudar: Array = []            # Callables(p) chamados a cada passo
var liga: Callable                  # devolve quanto do sol vale agora (0 = desligado, não gasta nada)
var forca := 1.0
var _t := 0.0


static func hora() -> float:
	if not _lida:
		_lida = true
		var a := OS.get_cmdline_args() + OS.get_cmdline_user_args()
		var i := a.find("--hora")
		if i >= 0 and i + 1 < a.size():
			fixa = a[i + 1].to_float()
	return fixa if fixa >= 0.0 else fmod(Time.get_unix_time_from_system(), DIA) / DIA * 24.0


## As cores daquela hora, misturadas entre as duas linhas vizinhas da tabela.
static func agora(h := hora()) -> Dictionary:
	var ks: Array = HORAS.keys()
	var i := 0
	while i < ks.size() - 2 and h >= ks[i + 1]:
		i += 1
	var k := smoothstep(ks[i], ks[i + 1], h)
	var r: Array = []
	for j in 10:
		r.append(lerp(HORAS[ks[i]][j], HORAS[ks[i + 1]][j], k))
	var a := (h - 6.0) / 12.0 * PI
	var sv := Vector3(-cos(a) * 0.86, sin(a), 0.42).normalized()      # nasce em -X e se põe em +X, um pouco de lado
	var lv := Vector3(cos(a) * 0.8, -sin(a) * 0.8, -0.5).normalized()
	var dia := sv.y > 0.0
	var v := sv if dia else lv
	return {"h": h, "alto": r[0], "meio": r[1], "baixo": r[2], "cor": r[3], "forca": r[4] * smoothstep(0.0, 0.14, v.y), "geral": r[5], "geral_f": r[6],
		"nuvem0": r[7], "nuvem1": r[8], "noite": r[9], "sol": sv, "lua": lv, "chave": Vector3(v.x, maxf(v.y, 0.2), v.z).normalized()}


static func _vec(c: Color) -> Vector3:
	var l := c.srgb_to_linear()
	return Vector3(l.r, l.g, l.b)


## O que aparece lá longe (tools/blender_horizonte.py): "cidade", "vegas", "deserto" ou "castelo".
static func longe(m: ShaderMaterial, qual: String, sobe := 0.0) -> ShaderMaterial:
	if Settings.teste() and "--sem-cenario" in OS.get_cmdline_user_args():
		m.set_shader_parameter("hz_sobe", -180.0)
		return m
	m.set_shader_parameter("hz_sobe", sobe)
	m.set_shader_parameter("hz_cor", load("res://assets/horizonte/%s_cor.webp" % qual))
	m.set_shader_parameter("hz_luz", load("res://assets/horizonte/%s_luz.webp" % qual))
	return m


## Céu com cores próprias, para os mapas e o estande.
static func fixo(cores: Dictionary, qual: String, ciclo := false, tem_lua := false) -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/ceu_mapa.gdshader")
	for k: String in cores:
		m.set_shader_parameter(k, cores[k])
	m.set_shader_parameter("ciclo", 1.0 if ciclo else 0.0)
	m.set_shader_parameter("tem_lua", 1.0 if tem_lua else 0.0)
	return longe(m, qual)


static func pinta(p: Dictionary) -> void:
	for q in [["ceu_alto", p.alto], ["ceu_meio", p.meio], ["ceu_baixo", p.baixo], ["ceu_sol_cor", p.cor if p.sol.y > -0.12 else Color.BLACK], ["ceu_nuvem0", p.nuvem0], ["ceu_nuvem1", p.nuvem1]]:
		RenderingServer.global_shader_parameter_set(q[0], _vec(q[1]))
	RenderingServer.global_shader_parameter_set("ceu_sol", p.sol)
	RenderingServer.global_shader_parameter_set("ceu_lua", p.lua)
	RenderingServer.global_shader_parameter_set("ceu_noite", p.noite)


func _init() -> void:
	sol = DirectionalLight3D.new()
	sol.name = "Sol"
	sol.shadow_enabled = true
	sol.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	sol.directional_shadow_max_distance = 44.0
	sol.directional_shadow_split_1 = 0.24
	sol.shadow_blur = 1.3
	sol.shadow_normal_bias = 1.4
	sol.light_specular = 0.3
	sol.light_volumetric_fog_energy = 0.0
	add_child(sol)


func _ready() -> void:
	passo()


func _process(delta: float) -> void:
	_t -= delta
	if _t <= 0.0:
		_t = 0.1
		passo()


func passo() -> void:
	var p := agora()
	pinta(p)
	var k0: float = liga.call() if liga.is_valid() else 1.0
	sol.visible = p.forca * k0 > 0.02
	sol.light_color = p.cor
	sol.light_energy = p.forca * forca * k0
	sol.look_at_from_position(Vector3.ZERO, -p.chave)
	for s: ReflectionProbe in sondas:
		s.ambient_color = p.geral
		s.ambient_color_energy = p.geral_f
	var k := smoothstep(0.1, 0.55, p.noite)
	for l in postes:
		if l[0] is Light3D:
			l[0].light_energy = float(l[1]) * k
		l[0].visible = k > 0.01
	if env != null:
		var sm: ProceduralSkyMaterial = env.sky.sky_material
		var chao := Color(0.62, 0.45, 0.32).lerp(Color(0.2, 0.2, 0.32), p.noite)
		if not sm.sky_top_color.is_equal_approx(p.geral):
			sm.sky_top_color = p.geral
			sm.sky_horizon_color = p.geral.lerp(p.baixo, 0.45)
			sm.ground_horizon_color = sm.sky_horizon_color
			sm.ground_bottom_color = chao
		env.ambient_light_energy = p.geral_f * 1.05
		env.background_color = p.baixo
		env.fog_light_color = p.baixo.lerp(p.meio, 0.4)
	for f: Callable in ao_mudar:
		f.call(p)
