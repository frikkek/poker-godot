## A Toca do Grave: a discoteca do porão. A escada desce da sala dos fundos (casa.gd: "descida") e a pista ocupa a sala "disco",
## 3,2 m abaixo do salão. As luzes seguem o grave da música que está tocando; a música é a mesma para todo mundo (musica.gd, lugar "disco").
## Modelos: tools/blender_disco.py. O estado das luzes, da música e da fumaça vai pela casa ("disco_l", "disco_m", "disco_f").
extends Node3D

const Sfx := preload("res://scripts/sfx.gd")
const Mat := preload("res://scripts/materiais.gd")
const Musica := preload("res://scripts/musica.gd")
const Toon := preload("res://scripts/toon.gd")
const Chars := preload("res://scripts/characters.gd")
const Bebida := preload("res://scripts/bebida.gd")
const UITema := preload("res://scripts/ui/ui_theme.gd")
const Idioma := preload("res://scripts/idioma.gd")
const H := 3.9                    # do chão da pista ao teto
const PISTA := Vector3(21.2, 0, 15.0)
const LADO := 6.0                 # pista quadrada
const CABINE := Vector3(25.35, 0.3, 15.0)
const PALCO := Rect2(24.5, 12.3, 2.5, 5.4)
const DEGRAU := 0.2               # estrado atrás da cabine: o DJ aparece por cima do computador
const MODOS := 4                  # arco-íris, dueto (rosa e azul), fogo, madrugada (lenta)
const CORES := [[], [Color(1, 0.1, 0.6), Color(0.1, 0.7, 1)], [Color(1, 0.25, 0.05), Color(1, 0.75, 0.1)], [Color(0.25, 0.2, 1), Color(0.55, 0.1, 0.9)]]
const PISO := """shader_type spatial;
uniform float batida = 0.0; uniform float passo = 0.0; uniform int modo = 0; uniform vec3 ca = vec3(1.0); uniform vec3 cb = vec3(1.0); uniform float n = 10.0;
float h(vec2 p) { return fract(sin(dot(p, vec2(12.99, 78.23))) * 43758.5453); }
vec3 cor(float k) { return modo == 0 ? 0.5 + 0.5 * cos(6.2832 * (k + vec3(0.0, 0.33, 0.67))) : mix(ca, cb, smoothstep(0.35, 0.65, k)); }
void fragment() {
	vec2 g = UV * n; vec2 c = floor(g); vec2 f = abs(fract(g) - 0.5);
	float p = floor(passo), t = smoothstep(0.0, 0.35, fract(passo));
	float d = length(c + 0.5 - n * 0.5) / n;
	float a0 = mod(p, 32.0) < 16.0 ? h(c + p - 1.0) : fract(d * 1.6 - (p - 1.0) * 0.13);
	float a1 = mod(p, 32.0) < 16.0 ? h(c + p) : fract(d * 1.6 - p * 0.13);
	float acesa = mix(step(0.45, h(c * 3.1 + p - 1.0)), step(0.45, h(c * 3.1 + p)), t);
	vec3 k = mix(cor(a0), cor(a1), t);
	float ladr = smoothstep(0.485, 0.455, max(f.x, f.y));
	float meio = 1.0 - 0.55 * dot(f, f) * 4.0;
	ALBEDO = mix(vec3(0.015), k * 0.18, ladr);
	EMISSION = k * ladr * meio * (0.14 + acesa * (0.5 + 1.1 * batida));
	ROUGHNESS = 0.14; SPECULAR = 0.6;
}"""
const TELAO := """shader_type spatial;
render_mode unshaded;
uniform float batida = 0.0; uniform float passo = 0.0; uniform int modo = 0; uniform vec3 ca = vec3(1.0); uniform vec3 cb = vec3(1.0);
uniform float faixa[12]; uniform vec2 pontos = vec2(96.0, 44.0); uniform bool local = false; uniform float forca = 1.0;
varying vec3 v;
void vertex() { v = VERTEX; }
vec3 cor(float k) { return modo == 0 ? 0.5 + 0.5 * cos(6.2832 * (k + vec3(0.0, 0.33, 0.67))) : mix(ca, cb, 0.5 + 0.5 * sin(6.2832 * k)); }
void fragment() {
	vec2 uv = local ? vec2(v.x * 0.38 + 0.5, 1.0 - (v.y - 0.17) / 0.68) : UV;
	vec2 g = floor(uv * pontos) / pontos;
	float bola = smoothstep(0.5, 0.34, length(fract(uv * pontos) - 0.5));
	vec3 c = vec3(0.0);
	int cena = int(mod(floor(passo / 24.0), 4.0));
	vec2 q = (g - 0.5) * vec2(pontos.x / pontos.y, 1.0);
	float r = length(q), an = atan(q.y, q.x);
	if (local || cena == 0) {   // barras do som, espelhadas no meio
		int i = int(clamp(abs(g.x - 0.5) * 23.9, 0.0, 11.0));
		float a = faixa[i];
		c = cor(g.y * 0.5 + 0.1) * step(1.0 - g.y, a * 0.95 + 0.03) * step(0.12, fract(g.x * 24.0));
		c += cor(0.8) * 0.12 * (1.0 - g.y);
	} else if (cena == 1) {   // argolas saindo do meio
		c = cor(r * 0.7 - passo * 0.06) * smoothstep(0.55, 0.95, sin(r * 26.0 - passo * 1.7)) * (0.6 + batida);
	} else if (cena == 2) {   // túnel
		float z = 0.35 / max(r, 0.04) + passo * 0.22;
		c = cor(z * 0.12) * step(0.5, fract(z)) * step(0.5, fract(an * 1.2732 + passo * 0.05)) * smoothstep(0.02, 0.35, r) * (0.7 + 0.6 * batida);
	} else {   // carinha dançando
		vec2 w = q * (2.3 - 0.35 * batida); w.x += 0.12 * sin(passo * 1.5708); w = mat2(vec2(cos(0.18 * sin(passo * 1.5708)), sin(0.18 * sin(passo * 1.5708))), vec2(-sin(0.18 * sin(passo * 1.5708)), cos(0.18 * sin(passo * 1.5708)))) * w;
		float rosto = step(length(w), 0.8);
		float olhos = step(length((abs(w) - vec2(0.3, 0.0)) * vec2(1.0, 0.0) + vec2(0.0, w.y + 0.2)), 0.12);
		float boca = step(abs(length(w - vec2(0.0, 0.02)) - 0.48), 0.07) * step(0.12, w.y);
		c = cor(passo * 0.03) * rosto * (1.0 - max(olhos, boca)) + cor(passo * 0.03 + 0.5) * 0.14 * step(0.86, r + 0.1 * sin(an * 8.0 + passo));
	}
	ALBEDO = c * bola * forca * (0.75 + 0.5 * batida);
}"""
const FEIXE := """shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec3 cor = vec3(1.0); uniform float forca = 1.0;
varying float k;
void vertex() { k = UV.y; }
void fragment() {
	float borda = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.6);
	ALBEDO = cor; ALPHA = forca * borda * pow(1.0 - k, 1.5) * 0.3;
}"""

var casa: Node3D
var _t := 0.0
var _mudo := 0.0                  # há quanto tempo não chega som
var _batida := 0.0
var _passo := 0.0
var _energia := 0.0
var _faixas := PackedFloat32Array()
var _espectro: AudioEffectSpectrumAnalyzerInstance
var _shaders: Array[ShaderMaterial] = []
var _neon := {}                   # nome do material → material animado (o mesmo em todas as peças)
var _globo: Node3D
var _brilhos: OmniLight3D
var _canhoes: Array = []          # {no, luz, feixe (material), fase}
var _dj: Node3D
var dj_id := ""
var _fumacas: Array = []
var _caixas: Array = []


## Tudo no espaço do mundo, com y = 0 no chão da pista (este nó fica no fundo).
func monta(c: Node3D) -> void:
	casa = c
	position.y = casa.FUNDO
	_faixas.resize(12)
	_neon = {"neon_a": _aceso(Color(1, 0.1, 0.6), 2.4), "neon_b": _aceso(Color(0.1, 0.75, 1), 2.4), "tela": _aceso(Color(0.2, 0.5, 1), 1.2)}
	_paredes()
	_escada()
	_pista()
	_palco()
	_luzes()
	_camarotes()
	_bar()
	_pontos()
	var bus := AudioServer.get_bus_index("Music")
	for i in AudioServer.get_bus_effect_count(bus) if bus != -1 else 0:
		if AudioServer.get_bus_effect(bus, i) is AudioEffectSpectrumAnalyzer:
			_espectro = AudioServer.get_bus_effect_instance(bus, i)


func _aceso(c: Color, forca: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c.darkened(0.5)
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = forca
	return m


func _shader(codigo: String) -> ShaderMaterial:
	var s := Shader.new()
	s.code = codigo
	var m := ShaderMaterial.new()
	m.shader = s
	return m


func _escuro(textura: String, metros: float, cor: Color, rugoso := 0.8) -> StandardMaterial3D:
	var m: StandardMaterial3D = casa._papel(textura, metros).duplicate()
	m.albedo_color = cor
	m.roughness = rugoso
	return m


## Peça da discoteca: troca os neons e as telas pelos materiais que acompanham a música.
func _poe(nome: String, em: Vector3, giro := 0.0, tam := 1.0, solido := false, pai: Node3D = self) -> Node3D:
	var n: Node3D = casa._peca(pai, "disco_" + nome, em, giro, tam)
	var cx := AABB()
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		var a := mi.transform * mi.get_aabb()
		cx = a if cx.size == Vector3.ZERO else cx.merge(a)
		for i in mi.mesh.get_surface_count():
			var m := mi.get_active_material(i)
			var q := m.resource_name if m != null else ""
			if q == "painel":
				var s := _shader(TELAO)
				s.set_shader_parameter("local", true)
				s.set_shader_parameter("pontos", Vector2(110, 34))
				_shaders.append(s)
				mi.set_surface_override_material(i, s)
			elif _neon.has(q):
				mi.set_surface_override_material(i, _neon[q])
	if solido:
		casa.parede_fis(pai, cx.size * n.scale * Vector3(0.95, 1, 0.95), em + Basis(Vector3.UP, giro) * (cx.get_center() * n.scale), giro)
	return n


# ---------------------------------------------------------------- paredes e escada

func _paredes() -> void:
	var r: Rect2 = casa.SALAS["disco"][0]
	var c := r.get_center()
	var tij := _escuro("tijolo", 1.8, Color(0.24, 0.17, 0.3))
	casa.caixa(self, Vector3(r.size.x, 0.2, r.size.y), Vector3(c.x, -0.1, c.y), _escuro("granilite", 2.4, Color(0.9, 0.85, 1.0), 0.22), true)
	var teto: Node3D = casa.caixa(self, Vector3(r.size.x, 0.1, r.size.y), Vector3(c.x, H + 0.05, c.y), casa._cor(Color(0.03, 0.025, 0.045)))
	teto.name = "Teto"
	var meio: float = casa.DESCIDA.get_center().y
	for w in [[Vector3(r.size.x, H, 0.14), Vector3(c.x, H / 2, r.position.y + 0.07)], [Vector3(r.size.x, H, 0.14), Vector3(c.x, H / 2, r.end.y - 0.07)],
			[Vector3(0.14, H, r.size.y), Vector3(r.end.x - 0.07, H / 2, c.y)],
			[Vector3(0.14, H, meio - 0.9 - r.position.y), Vector3(r.position.x + 0.07, H / 2, (r.position.y + meio - 0.9) / 2)],
			[Vector3(0.14, H, r.end.y - meio - 0.9), Vector3(r.position.x + 0.07, H / 2, (r.end.y + meio + 0.9) / 2)]]:
		casa.caixa(self, w[0], w[1], tij, true)
	casa.caixa(self, Vector3(0.14, H - 2.4, 1.8), Vector3(r.position.x + 0.07, 2.4 + (H - 2.4) / 2, meio), tij)
	# colunas de luz e rodapé aceso em volta
	for q in [[r.position.x + 0.16, false], [r.end.x - 0.16, false], [r.position.y + 0.16, true], [r.end.y - 0.16, true]]:
		var n := 5
		for k in n + 1:
			var p: float = lerpf(0.5, r.size.y - 0.5, float(k) / n)
			if not q[1] and is_equal_approx(q[0], r.position.x + 0.16) and absf(r.position.y + p - meio) < 1.3:
				continue
			if not q[1] and q[0] > c.x and PALCO.position.y - 0.1 < r.position.y + p and r.position.y + p < PALCO.end.y + 0.1:   # o telão
				continue
			var em := Vector3(r.position.x + p, 0, q[0]) if q[1] else Vector3(q[0], 0, r.position.y + p)
			casa.caixa(self, Vector3(0.16, H, 0.16), em + Vector3(0, H / 2, 0), casa._cor(Color(0.05, 0.045, 0.07), 0.0, 0.4))
			var fora := (Vector3(0, 0, 0.09 if q[0] < c.y else -0.09)) if q[1] else Vector3(0.09 if q[0] < c.x else -0.09, 0, 0)
			casa.caixa(self, Vector3(0.03, H - 0.4, 0.03), em + fora + Vector3(0, H / 2, 0), _neon["neon_a" if k % 2 else "neon_b"])


## Degraus com filete de luz, dentro da sala "descida"; o letreiro fica no fim, de frente para quem desce.
func _escada() -> void:
	var pai: Node3D = casa.salas["descida"]
	var d: Rect2 = casa.DESCIDA
	var r: Rect2 = casa.SALAS["descida"][0]
	var f: float = casa.FUNDO
	var tij := _escuro("tijolo", 1.8, Color(0.3, 0.2, 0.34))
	var deg := _escuro("tabuas", 2.0, Color(0.2, 0.15, 0.22), 0.5)
	var patamar: float = d.position.x - r.position.x
	casa.caixa(pai, Vector3(patamar, 0.2, r.size.y), Vector3(r.position.x + patamar / 2, -0.1, r.get_center().y), deg, true)
	var alto: float = casa.ALTURA - f
	for s in [-1.0, 1.0]:
		var z: float = r.get_center().y + s * (r.size.y / 2 + 0.07)
		casa.caixa(pai, Vector3(r.size.x, alto, 0.14), Vector3(r.get_center().x, f + alto / 2, z), tij, true)
		var corr: MeshInstance3D = casa.caixa(pai, Vector3(Vector2(d.size.x, f).length(), 0.05, 0.05), Vector3(d.get_center().x, f / 2 + 0.92, z - s * 0.13), casa._cor(Color(0.7, 0.72, 0.8), 0.0, 0.25))
		corr.rotation.z = atan2(f, d.size.x)
		# parede da porta, dos dois lados do vão
		casa.caixa(pai, Vector3(0.12, casa.ALTURA, (r.size.y - 1.3) / 2), Vector3(r.position.x + 0.16, casa.ALTURA / 2, r.get_center().y + s * (0.65 + (r.size.y - 1.3) / 4)), tij, true)
	casa.caixa(pai, Vector3(0.12, casa.ALTURA - casa.PORTA_H, 1.3), Vector3(r.position.x + 0.16, (casa.ALTURA + casa.PORTA_H) / 2, r.get_center().y), tij)
	casa.caixa(pai, Vector3(r.size.x, 0.1, r.size.y), Vector3(r.get_center().x, casa.ALTURA + 0.05, r.get_center().y), casa._cor(Color(0.05, 0.04, 0.07)))
	casa.caixa(pai, Vector3(0.12, casa.ALTURA - f - H, r.size.y), Vector3(r.end.x + 0.06, f + H + (casa.ALTURA - f - H) / 2, r.get_center().y), tij)
	var n := 14
	for k in n:
		var x: float = d.position.x + d.size.x * (k + 0.5) / n
		var y: float = f * (k + 1.0) / n
		casa.caixa(pai, Vector3(d.size.x / n + 0.02, 0.24, r.size.y), Vector3(x, y - 0.12 + 0.02, r.get_center().y), deg)
		casa.caixa(pai, Vector3(0.02, 0.02, r.size.y - 0.1), Vector3(x + d.size.x / n / 2 - 0.005, y + 0.005, r.get_center().y), _neon["neon_a" if k % 2 else "neon_b"])
	var ramp: StaticBody3D = casa.parede_fis(pai, Vector3(Vector2(d.size.x, f).length() + 0.1, 0.2, r.size.y), Vector3(d.get_center().x, f / 2 - 0.09, r.get_center().y))
	ramp.rotation.z = atan2(f, d.size.x)
	var nome := _letreiro("TOCA DO\nGRAVE", 0.44, _neon["neon_a"])
	nome.position = Vector3(r.end.x - 0.04, 0.02, r.get_center().y)
	nome.rotation.y = -PI / 2
	pai.add_child(nome)
	casa._luzinha(pai, Vector3(12.2, 2.1, r.get_center().y), Color(1, 0.45, 0.8), 1.0, 4.0)
	casa._luzinha(pai, Vector3(14.9, -0.7, r.get_center().y), Color(0.3, 0.7, 1), 1.3, 4.0)
	# do lado de cá da porta, na sala dos fundos
	var placa := _letreiro("DISCOTECA", 0.21, _neon["neon_b"])
	placa.position = Vector3(10.83, 2.24, r.get_center().y)
	placa.rotation.y = -PI / 2
	casa.salas["fundos"].add_child(placa)
	casa._luzinha(casa.salas["fundos"], Vector3(10.4, 1.9, r.get_center().y), Color(0.3, 0.75, 1), 0.7, 2.4)


func _letreiro(texto: String, letra: float, m: Material) -> MeshInstance3D:
	var t := TextMesh.new()
	t.text = Idioma.t(texto)
	t.font = UITema.title_font()
	t.font_size = 64
	t.pixel_size = letra / 64.0
	t.depth = 0.05
	var mi := MeshInstance3D.new()
	mi.mesh = t
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return mi


# ---------------------------------------------------------------- pista, palco e luzes

func _pista() -> void:
	var q := QuadMesh.new()
	q.size = Vector2(LADO, LADO)
	q.orientation = PlaneMesh.FACE_Y
	var mi := MeshInstance3D.new()
	mi.mesh = q
	var m := _shader(PISO)
	_shaders.append(m)
	mi.material_override = m
	mi.position = PISTA + Vector3(0, 0.012, 0)
	add_child(mi)
	for s in [-1.0, 1.0]:
		casa.caixa(self, Vector3(LADO + 0.12, 0.02, 0.06), PISTA + Vector3(0, 0.01, s * (LADO / 2 + 0.03)), casa._cor(Color(0.7, 0.72, 0.8), 0.0, 0.25))
		casa.caixa(self, Vector3(0.06, 0.02, LADO + 0.12), PISTA + Vector3(s * (LADO / 2 + 0.03), 0.01, 0), casa._cor(Color(0.7, 0.72, 0.8), 0.0, 0.25))
	_globo = _poe("globo", PISTA + Vector3(0, 2.75, 0))
	casa.caixa(self, Vector3(0.025, 0.72, 0.025), PISTA + Vector3(0, H - 0.34, 0), casa._cor(Color(0.6, 0.6, 0.65), 0.0, 0.3))
	for p in [Vector3(17.05, 0, 16.6), Vector3(17.05, 0, 19.4)]:   # queijos para subir e dançar
		_poe("queijo", p, PI / 2)
		var b := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var cil := CylinderShape3D.new()
		cil.radius = 0.74
		cil.height = 0.3
		cs.shape = cil
		cs.position = p + Vector3(0, 0.15, 0)
		b.add_child(cs)
		add_child(b)
	for q2 in [[-1.8, -1.6], [0.2, -2.1], [1.7, -0.8], [-0.7, -0.2], [1.2, 1.1], [-2.0, 0.9], [0.1, 1.9], [-1.2, 2.3], [2.2, 2.2]]:
		casa.programa("disco", PISTA + Vector3(q2[0], casa.FUNDO, q2[1]), CABINE + Vector3(0, casa.FUNDO, 0), "danca")


func _palco() -> void:
	var c := PALCO.get_center()
	casa.caixa(self, Vector3(PALCO.size.x, 0.3, PALCO.size.y), Vector3(c.x, 0.15, c.y), casa._cor(Color(0.05, 0.045, 0.06), 0.0, 0.25), true)
	casa.caixa(self, Vector3(0.03, 0.03, PALCO.size.y), Vector3(PALCO.position.x - 0.01, 0.27, c.y), _neon["neon_a"])
	for s in [-1.0, 1.0]:
		casa.caixa(self, Vector3(PALCO.size.x, 0.03, 0.03), Vector3(c.x, 0.27, c.y + s * (PALCO.size.y / 2 + 0.01)), _neon["neon_a"])
		_caixas.append(_poe("caixa_som", Vector3(26.3, 0, 15.0 + s * 3.62), -PI / 2 + s * 0.22, 1.0, true))
		_poe("fumaca", Vector3(24.95, 0.3, 15.0 + s * 2.35), -PI / 2 + s * 0.3)
		var fu: GPUParticles3D = casa._gotas(26, 4.5, Vector3(0.05, 0.03, 0.05), Vector3(-1, 0.06, -s * 0.25), 0.5, 1.3, Vector3(0, 0.02, 0), 0.24, _nevoa(), 14.0, true)
		fu.one_shot = true
		fu.explosiveness = 0.35
		fu.emitting = false
		fu.position = Vector3(24.7, 0.44, 15.0 + s * 2.3)
		fu.visibility_aabb = AABB(Vector3(-7, -1, -5), Vector3(9, 4, 10))
		add_child(fu)
		_fumacas.append(fu)
	_poe("cabine", CABINE, -PI / 2, 0.8, true)
	# telão atrás do DJ
	casa.caixa(self, Vector3(0.1, 2.5, 5.3), Vector3(26.86, 2.3, 15.0), casa._cor(Color(0.02, 0.02, 0.03), 0.0, 0.4))
	var q := QuadMesh.new()
	q.size = Vector2(5.12, 2.35)
	var mi := MeshInstance3D.new()
	mi.mesh = q
	var m := _shader(TELAO)
	_shaders.append(m)
	mi.material_override = m
	mi.position = Vector3(26.8, 2.3, 15.0)
	mi.rotation.y = -PI / 2
	add_child(mi)
	_poe_dj("coaxo")   # o DJ da casa: mora na cabine
	casa.caixa(self, Vector3(0.6, DEGRAU, 1.5), CABINE + Vector3(0.78, DEGRAU / 2, 0), casa._cor(Color(0.08, 0.07, 0.1), 0.0, 0.4), true)


func _poe_dj(id: String) -> void:
	if _dj != null:
		if dj_id == id:
			return
		remove_child(_dj)
		_dj.queue_free()
	dj_id = id
	_dj = Toon.new()
	_dj.standing = true
	_dj.setup(Chars.by_id(id), 1)
	_dj.scale = Vector3.ONE * 1.25
	_dj.position = CABINE + Vector3(0.58, DEGRAU, 0)
	_dj.rotation.y = PI / 2
	add_child(_dj)


func _nevoa() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.8, 0.8, 0.95, 0.07)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 1.0
	return m


func _luzes() -> void:
	var alto := H - 0.42
	for s in [-1.0, 1.0]:
		for k in 3:
			_poe("trelica", PISTA + Vector3(-2.0 + k * 2.0, alto, s * 3.1))
			_poe("trelica", PISTA + Vector3(s * 3.1, alto, -2.0 + k * 2.0), PI / 2)
	for k in 8:
		var a := TAU * (k + 0.5) / 8.0
		var p := Vector3(clampf(cos(a) * 4.0, -3.1, 3.1), alto - 0.47, clampf(sin(a) * 4.0, -3.1, 3.1)) + PISTA
		var giro := Node3D.new()   # o garfo roda, a cabeça inclina
		giro.position = p
		add_child(giro)
		_poe("canhao_base", Vector3.ZERO, 0.0, 1.0, false, giro)
		var cab := Node3D.new()
		giro.add_child(cab)
		var corpo := _poe("canhao", Vector3.ZERO, 0.0, 1.0, false, cab)
		var lente := _aceso(Color.WHITE, 4.0)
		for mi: MeshInstance3D in corpo.find_children("*", "MeshInstance3D", true, false):
			for i in mi.mesh.get_surface_count():
				if mi.get_active_material(i) != null and mi.get_active_material(i).resource_name == "lente":
					mi.set_surface_override_material(i, lente)
		var cone := CylinderMesh.new()   # o feixe na fumaça
		cone.top_radius = 0.07
		cone.bottom_radius = 0.5
		cone.height = 3.6
		cone.cap_top = false
		cone.cap_bottom = false
		cone.radial_segments = 28
		cone.rings = 1
		var fx := MeshInstance3D.new()
		fx.mesh = cone
		fx.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var fm := _shader(FEIXE)
		fx.material_override = fm
		fx.position = Vector3(0, 0, 0.12 + 1.8)
		fx.rotation.x = -PI / 2
		cab.add_child(fx)
		var luz: SpotLight3D = null
		if k % 2 == 0:
			luz = SpotLight3D.new()
			luz.rotation.y = PI
			luz.position.z = 0.15
			luz.spot_range = 6.5
			luz.spot_angle = 17.0
			luz.spot_angle_attenuation = 0.8
			luz.light_energy = 5.0
			luz.light_specular = 0.3
			cab.add_child(luz)
		_canhoes.append({"giro": giro, "cab": cab, "luz": luz, "feixe": fm, "lente": lente, "k": k})
	# pintinhas do globo rodando pelas paredes
	_brilhos = OmniLight3D.new()
	_brilhos.position = PISTA + Vector3(0, 2.75, 0)
	_brilhos.omni_range = 9.0
	_brilhos.omni_attenuation = 0.35
	_brilhos.light_energy = 1.6
	_brilhos.light_specular = 0.0
	_brilhos.shadow_enabled = true
	_brilhos.light_projector = _pintinhas()
	_brilhos.light_cull_mask = 0xFFFFF & ~(1 << 10)
	add_child(_brilhos)
	for mi in _globo.find_children("*", "MeshInstance3D", true, false):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for p in [Vector3(18.0, 2.4, 11.6), Vector3(18.2, 2.4, 18.6), Vector3(24.6, 2.6, 15.0), Vector3(23.4, 2.2, 11.4), Vector3(23.4, 2.2, 18.8)]:
		var l: OmniLight3D = casa._luzinha(self, p, Color(0.9, 0.4, 1), 0.9, 4.6)
		l.light_specular = 0.3
		_canhoes.append({"giro": null, "luz": l, "k": _canhoes.size()})


func _pintinhas() -> Texture2D:
	var img := Image.create(1024, 512, false, Image.FORMAT_RGB8)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	for i in 20:
		var f := PI * (i + 0.5) / 20.0
		var n := maxi(3, int(38.0 * sin(f)))
		for k in n:
			var x := (k + rng.randf_range(0.25, 0.75)) / n * 1024.0
			var y := (i + rng.randf_range(0.3, 0.7)) / 20.0 * 512.0
			var r := 5.0
			var rx := r / maxf(sin(f), 0.2)
			for dy in range(-int(r), int(r) + 1):
				for dx in range(-int(rx), int(rx) + 1):
					var d := sqrt(pow(dx / rx, 2) + pow(dy / r, 2))
					if d < 1.0:
						var yy := int(y) + dy
						if yy >= 0 and yy < 512:
							img.set_pixel(posmod(int(x) + dx, 1024), yy, Color.WHITE * smoothstep(1.0, 0.6, d))
	return ImageTexture.create_from_image(img)


# ---------------------------------------------------------------- camarotes, balcão e o que dá para mexer

func _camarotes() -> void:
	for d in [[Vector3(18.95, 0, 11.05), 0.0], [Vector3(22.35, 0, 11.05), 0.0], [Vector3(23.3, 0, 19.0), PI]]:
		var em: Vector3 = d[0]
		var giro: float = d[1]
		_poe("sofa", em, giro, 0.96)
		_poe("mesa_alta", em + Basis(Vector3.UP, giro) * Vector3(0, 0, 0.05), 0.0, 0.8, true)
		for k in 5:
			var a := deg_to_rad(15.0 + 150.0 * (k + 0.5) / 5.0)
			var fora := Basis(Vector3.UP, giro) * Vector3(cos(a), 0, -sin(a))
			var g := atan2(-fora.x, -fora.z)
			casa.parede_fis(self, Vector3(0.72, 0.26, 0.6), em + fora * 1.26 + Vector3(0, 0.13, 0), g)
			casa.parede_fis(self, Vector3(0.84, 0.7, 0.12), em + fora * 1.56 + Vector3(0, 0.35, 0), g)
			casa.assento(em + fora * 1.17 + Vector3(0, casa.FUNDO, 0), g, casa.Medidas.ASSENTO, {}, "disco_sofa")
			var s: Dictionary = casa.lobby.seats[-1]   # sai pela boca do sofá, sem atravessar a mesinha
			var saida := em + Basis(Vector3.UP, giro) * Vector3(cos(a) * 1.0, 0, 0.62)
			s.out = Vector3(saida.x, casa.FUNDO + 0.05, saida.z)


func _bar() -> void:
	var em := Vector3(19.9, 0, 19.0)
	_poe("balcao", em, PI, 1.0, true)
	var prat := _poe("prateleira", Vector3(19.9, 0.95, 20.42), PI)
	casa._luzinha(self, em + Vector3(0, 1.9, 0.5), Color(0.4, 0.75, 1), 1.0, 3.2)
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	for andar in 3:
		for k in 9:
			var tipo: int = [0, 4, 5, 1, 3, 2, 9, 7, 6][(k + andar * 4) % 9]
			_garrafa(tipo, Vector3(19.9 - 1.0 + k * 0.25, 0.95 + [0.131, 0.591, 1.051][andar], 20.31), rng.randf_range(-0.4, 0.4))
	for q in [[9, -0.8], [10, -0.55], [9, 0.3], [10, 0.7]]:
		_garrafa(q[0], em + Vector3(q[1], 0.975 * casa.Medidas.fator("disco_balcao"), -0.12), PI)
	prat.set_meta("bar", true)
	for x in [-0.75, 0.0, 0.75]:
		var p := em + Vector3(x, 0, -0.95)
		casa._peca(self, "banqueta", p, 0.0, 0.8)
		casa.parede_fis(self, Vector3(0.3, 0.44, 0.3), p + Vector3(0, 0.22, 0))
		casa.assento(p + Vector3(0, casa.FUNDO, 0), 0.0, casa.Medidas.BANQUETA, {}, "banqueta")
		casa.lobby.seats[-1].out = Vector3(p.x, casa.FUNDO + 0.05, p.z - 0.5)


func _garrafa(tipo: int, em: Vector3, giro: float) -> void:
	var g := Bebida.garrafa(tipo)
	g.position = em
	g.rotation.y = giro
	add_child(g)
	casa.lobby.bottles.append({"pos": em + Vector3(0, casa.FUNDO, 0), "tipo": tipo, "node": g})


func _pontos() -> void:
	casa.ponto("disco", Vector3(24.4, 0, 14.4), 1.25, "[F] Trocar a música", func(): casa.muda("disco_m", (int(casa.estado.get("disco_m", 0)) + 1) % 64))
	casa.ponto("disco", Vector3(24.4, 0, 15.6), 1.25, "[F] Mudar as luzes", func(): casa.muda("disco_l", (int(casa.estado.get("disco_l", 0)) + 1) % MODOS))
	for z in [12.5, 17.5]:
		casa.ponto("disco", Vector3(24.4, 0, z), 1.1, "[F] Soltar fumaça", func(): casa.muda("disco_f", 1))


## Chamado pelo casa.gd quando o estado muda (aqui ou no PC de um amigo).
func aplica(nome: String, v: int, calado: bool) -> void:
	match nome:
		"disco_m":
			Musica.pega().pula_disco(v)
			if not calado:
				casa.lobby._play_at(Sfx.get_sound("clique"), CABINE + Vector3(0, casa.FUNDO + 1, 0), 0.0, -4.0)
		"disco_f":
			if not calado:
				for f in _fumacas:
					f.restart()
				casa.lobby._play_at(Sfx.cartoon("guardar"), Vector3(24.7, casa.FUNDO + 0.5, 15.0), 0.2, -6.0)


# ---------------------------------------------------------------- a música manda nas luzes

func _escuta(delta: float) -> void:
	var tocando: bool = Musica.pega().playing and _espectro != null
	if tocando:   # música no mudo não chega ao medidor
		var q := _espectro.get_magnitude_for_frequency_range(30.0, 9000.0)
		_mudo = 0.0 if maxf(q.x, q.y) > 0.00002 else _mudo + delta
		tocando = _mudo < 0.6
	var grave := 0.0
	for i in 12:
		var v := 0.0
		if tocando:
			var f0 := 40.0 * pow(1.62, i)
			var m := _espectro.get_magnitude_for_frequency_range(f0, f0 * 1.62)
			v = clampf((linear_to_db(maxf(m.x, m.y)) + 58.0 + i * 1.5) / 46.0, 0.0, 1.0)
		else:   # som desligado: as luzes dançam sozinhas
			v = 0.25 + 0.3 * absf(sin(_t * (1.7 + i * 0.31) + i))
		_faixas[i] = maxf(v, _faixas[i] - delta * 1.6)
		if i < 3:
			grave = maxf(grave, v)
	if not tocando:
		grave = 0.75 if fmod(_t, 0.5) < 0.08 else 0.3
	_energia = lerpf(_energia, grave, clampf(delta * 1.2, 0.0, 1.0))
	if grave > _energia * 1.12 + 0.03 and _batida < 0.45:   # bateu
		_batida = 1.0
	_batida = maxf(0.0, _batida - delta * 3.2)


func _process(delta: float) -> void:
	if casa == null or not is_visible_in_tree():
		return
	_t += delta
	_escuta(delta)
	var modo := clampi(int(casa.estado.get("disco_l", 0)), 0, MODOS - 1)
	_passo += delta * (2.0 if modo != 3 else 0.9)
	var ca: Color = CORES[modo][0] if modo > 0 else Color.from_hsv(fmod(_t * 0.05, 1.0), 0.85, 1.0)
	var cb: Color = CORES[modo][1] if modo > 0 else Color.from_hsv(fmod(_t * 0.05 + 0.45, 1.0), 0.85, 1.0)
	for s in _shaders:
		s.set_shader_parameter("batida", _batida)
		s.set_shader_parameter("passo", _passo)
		s.set_shader_parameter("modo", modo)
		s.set_shader_parameter("ca", Vector3(ca.r, ca.g, ca.b))
		s.set_shader_parameter("cb", Vector3(cb.r, cb.g, cb.b))
		s.set_shader_parameter("faixa", _faixas)
	for q in [["neon_a", ca], ["neon_b", cb]]:
		_neon[q[0]].emission = q[1]
		_neon[q[0]].albedo_color = (q[1] as Color).darkened(0.5)
		_neon[q[0]].emission_energy_multiplier = 1.5 + 1.5 * _batida
	_globo.rotation.y += delta * 0.5
	_brilhos.rotation.y = _globo.rotation.y
	_brilhos.light_color = Color.WHITE.lerp(ca, 0.35)
	var vel := 0.25 if modo == 3 else 0.6
	for c in _canhoes:
		var k: int = c.k
		var cor: Color = Color.from_hsv(fmod(k * 0.13 + floorf(_passo / 4.0) * 0.21, 1.0), 0.8, 1.0) if modo == 0 else (ca if (k + int(_passo / 4.0)) % 2 == 0 else cb)
		if c.giro == null:
			c.luz.light_color = (c.luz.light_color as Color).lerp(cor, clampf(delta * 4.0, 0.0, 1.0))
			c.luz.light_energy = 0.8 + 0.7 * _batida
			continue
		var para: Vector3 = PISTA + Vector3(sin(_t * vel + k * 0.9) * 2.4, 0, cos(_t * vel * 1.3 + k * 1.7) * 2.4) - (c.giro as Node3D).position
		c.giro.rotation.y = lerp_angle(c.giro.rotation.y, atan2(para.x, para.z), clampf(delta * 5.0, 0.0, 1.0))
		c.cab.rotation.x = atan2(-para.y, Vector2(para.x, para.z).length())
		c.lente.emission = cor
		c.lente.albedo_color = cor
		(c.feixe as ShaderMaterial).set_shader_parameter("cor", Vector3(cor.r, cor.g, cor.b))
		c.feixe.set_shader_parameter("forca", 0.55 + 0.6 * _batida)
		if c.luz != null:
			c.luz.light_color = cor
			c.luz.light_energy = 3.5 + 3.5 * _batida
	for q in _caixas:   # a caixa treme um fio com o grave
		q.scale = Vector3.ONE * (1.0 + 0.006 * _batida)
	_toca_dj()


## O DJ: uma mão no disco (indo e voltando), a outra no mixer ou para o alto na virada.
func _toca_dj() -> void:
	var b := Basis(Vector3.UP, -PI / 2) * 0.8
	var em := global_position + CABINE
	var prato := em + b * Vector3(0.448, 1.108, -0.166)
	var arranha := fmod(_passo, 16.0) > 12.0
	var g := sin(_t * (9.0 if arranha else 1.4)) * 0.6
	var frente := -_dj.global_basis.z.normalized()
	_dj.agarra(1, prato + b * (Vector3(cos(g + 1.5), 0, -sin(g + 1.5)) * 0.085), frente, Vector3.DOWN, "mesa")
	if fmod(_passo, 32.0) > 27.0:
		_dj.agarra(0, _dj.global_position + _dj.global_basis * Vector3(-0.3, 1.02 + 0.05 * _batida, -0.12), Vector3.UP, frente, "aberta")
	else:
		_dj.agarra(0, em + b * Vector3(-0.02 + 0.06 * sin(_t * 1.1), 1.1, -0.215), frente, Vector3.DOWN, "mesa")
	_dj.position.y = CABINE.y + DEGRAU - 0.018 * absf(sin(_passo * PI))
	_dj.rotation.z = 0.035 * sin(_passo * PI)
