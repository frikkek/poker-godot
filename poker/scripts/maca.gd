## Seu Maçã, o dealer do blackjack: maçã de cara entediada, luvas brancas e pernas finas. Dá as cartas com a mão,
## acompanha quem joga com o olhar e solta uma frase de vez em quando (falas gravadas em assets/vozes/maca).
extends Node3D

const Fala := preload("res://scripts/fala.gd")
const NOME := "Seu Maçã"
const FALAS := {
	"greet": ["Boa noite. Façam suas apostas. Ou não. Tanto faz.", "Sejam bem-vindos à minha mesa. Eu caí do pé hoje.", "Podem apostar. Eu não mordo. Vocês é que mordem."],
	"bust": ["Passou. Que pena. Que pena mesmo.", "Estourou. Eu vi chegando.", "Vinte e um. Era só isso que eu pedia."],
	"banca": ["A casa ganhou. Eu sou a casa.", "A banca leva. Nada pessoal.", "Mais uma para o pomar."],
	"dealer_bust": ["Estourei. Acontece com as melhores frutas.", "Passei do ponto. Fiquei madura demais.", "Vocês ganharam. Aproveitem o suco."],
	"blackjack": ["Blackjack. Paga três por dois. Impressionante.", "Vinte e um de primeira. Olha só."],
	"natural": ["Blackjack da casa. Eu nem precisei me mexer."],
	"idle": ["Eu tenho a noite toda. Eu não tenho cama.", "Uma por dia, dizem. Ninguém nunca voltou para a segunda.", "Não encosta no cabinho."]}
## Casca da foto: vinho riscado de vermelho, pintinhas claras espalhadas, roxo embaixo e no lado, amarelinho no fundo do cabo e um brilho pintado.
const PELE := """shader_type spatial;
render_mode diffuse_toon, specular_disabled;
varying vec3 p;
uniform vec3 desl = vec3(0.0);
uniform float tam = 1.0;     // tamanho e altura do modelo: a pintura é feita na medida do dealer
uniform float sobe = 0.0;
uniform vec3 cor : source_color = vec3(0.6, 0.05, 0.1);
float h(vec2 v) { return fract(sin(dot(v, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 v) { vec2 i = floor(v), f = fract(v); f = f * f * (3.0 - 2.0 * f); return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y); }
void vertex() { p = (VERTEX + desl - vec3(0.0, sobe, 0.0)) / tam; }
void fragment() {
	float a = atan(p.x, -p.z), r = length(p.xz);
	vec2 u = vec2(cos(a), sin(a)) * 9.0;
	float risco = n(vec2(a * 26.0, p.y * 2.5)) * 0.6 + n(vec2(a * 64.0, p.y * 5.0 + 7.0)) * 0.4;
	vec3 c = mix(cor * 0.52, cor * 1.12, risco);
	c = mix(c, cor * vec3(1.45, 1.9, 1.5), 0.5 * smoothstep(0.5, 0.85, n(u * 0.35 + 3.0) * 0.7 + risco * 0.35) * smoothstep(0.1, 0.35, p.y));
	c = mix(c, vec3(cor.r * 0.38, cor.g * 0.5, cor.b * 1.05), 0.6 * smoothstep(0.16, -0.05, p.y));
	c = mix(c, vec3(0.8, 0.6, 0.2), smoothstep(0.075, 0.012, r) * step(0.35, p.y));
	for (int k = 0; k < 2; k++) {   // pintinhas de dois tamanhos
		vec2 g = vec2(a * (k == 0 ? 11.0 : 19.0), p.y * (k == 0 ? 42.0 : 74.0) + float(k) * 5.0), q = floor(g);
		vec2 o = vec2(h(q), h(q + 9.0)) * 0.6 + 0.2;
		c = mix(c, mix(cor, vec3(1.0, 0.86, 0.74), 0.72), (k == 0 ? 0.8 : 0.6) * step(0.66, h(q + 3.0)) * smoothstep(0.12, 0.07, length(fract(g) - o)) * smoothstep(0.13, 0.2, r + max(0.0, 0.4 - p.y)));
	}
	vec2 b = vec2((a - 0.12) * 0.26, p.y - 0.318);   // brilho de janela na testa
	c = mix(c, vec3(0.98, 0.72, 0.82), 0.6 * smoothstep(1.0, 0.35, length(b / vec2(0.042, 0.03)) + 0.25 * (n(p.xy * 60.0) - 0.5)));
	ALBEDO = c; ROUGHNESS = 0.95; RIM = 0.25; RIM_TINT = 0.6;
}"""

static var _sh: Shader

## A casca pintada, para o dealer (tam 1) e para o personagem (0,8 e 5,5 cm mais alto, como em blender_cabecas.maca).
static func casca(cor: Color, tam := 1.0, sobe := 0.0) -> ShaderMaterial:
	if _sh == null:
		_sh = Shader.new()
		_sh.code = PELE
	var m := ShaderMaterial.new()
	m.shader = _sh
	m.set_shader_parameter("cor", cor)
	m.set_shader_parameter("tam", tam)
	m.set_shader_parameter("sobe", sobe)
	return m

const COR := Color(0.6, 0.06, 0.12)
const ESC := 1.16
const ALTO := 1.07          # altura da maçã (as mãos ficam logo embaixo, acima da mesa)
const PISO := 0.5           # em cima do caixote
const BRACO := 0.2
const ANTE := 0.21
const REPOUSO := Vector3(0, 0.945, -0.275)      # centro das mãos cruzadas
const PUNHOS := [Vector3(-0.156, 0.074, 0.002), Vector3(0.172, 0.122, 0.018)]   # onde cada braço chega nelas
const LUVA := 0.92

var cab: Node3D
var malha: MeshInstance3D
var olhos: Array = []           # [olho, pupila, posição da pupila]
var olha := Vector3.INF         # ponto do mundo para onde olha
var _forma := -1
var _abre := 0.0
var _fala_t := 0.0
var _boca := PackedByteArray()
var _dur := 1.0
var _t := 0.0
var _pisca := 2.0
var _cartas: Array = []         # [hora, destino] das cartas que a mão ainda vai dar
var _bracos: Array = []         # [ombro, pivô do cotovelo, luva, lado]
var _maos: Array = []
var _juntas: Node3D


## Caixote de madeira para um dealer baixinho subir (alto = altura do topo).
static func caixote(pai: Node3D, em: Vector3, alto: float) -> void:
	var cx := (load("res://assets/models/casa_caixote.glb") as PackedScene).instantiate() as Node3D
	preload("res://scripts/materiais.gd").apply_to(cx)
	pai.add_child(cx)
	var topo := 0.0
	for mi: MeshInstance3D in cx.find_children("*", "MeshInstance3D", true, false):
		topo = maxf(topo, mi.get_aabb().end.y)
	cx.scale = Vector3(1.2, alto / maxf(topo, 0.1), 1.1)
	cx.position = em


func _ready() -> void:
	cab = (load("res://assets/models/cabeca_maca_dealer.glb") as PackedScene).instantiate()
	cab.scale = Vector3.ONE * ESC
	cab.position.y = ALTO
	add_child(cab)
	var pele := casca(COR)
	for mi: MeshInstance3D in cab.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i)
			if m != null and m.resource_name == "maca":
				var mt := pele
				if mi.name.begins_with("Olho"):   # a pálpebra continua a casca
					mt = pele.duplicate()
					mt.set_shader_parameter("desl", mi.position)
				mi.set_surface_override_material(i, mt)
	malha = cab.find_child("Cabeca", true, false)
	_forma = malha.find_blend_shape_by_name("abre")
	for l in ["E", "D"]:
		var o := cab.find_child("Olho_" + l, true, false) as Node3D
		var p := cab.find_child("Pupila_" + l, true, false) as Node3D
		if o != null and p != null:
			olhos.append([o, p, p.position])
	var bege := _mat(Color(0.84, 0.74, 0.57), 0.5)
	var cx := (load("res://assets/models/casa_caixote.glb") as PackedScene).instantiate() as Node3D
	preload("res://scripts/materiais.gd").apply_to(cx)
	add_child(cx)
	var alto_cx := 0.0
	for mi: MeshInstance3D in cx.find_children("*", "MeshInstance3D", true, false):
		alto_cx = maxf(alto_cx, mi.get_aabb().end.y)
	cx.scale = Vector3(1.35, PISO / maxf(alto_cx, 0.1), 1.2)
	for s in [-1.0, 1.0]:
		_tubo(self, Vector3(0.1 * s, 1.1, 0), Vector3(0.125 * s, PISO + 0.13, 0.02), 0.04, bege)
		var b := (load("res://assets/models/item_sapato.glb") as PackedScene).instantiate() as Node3D
		b.scale = Vector3(s, 1, 1) * 1.12
		b.position = Vector3(0.125 * s, PISO, 0.03)
		b.rotation.y = -0.5 * s
		add_child(b)
		var omb := Node3D.new()
		omb.position = Vector3(0.272 * s, 1.215, -0.02)
		add_child(omb)
		_tubo(omb, Vector3.ZERO, Vector3(0, 0, -BRACO), 0.036, bege)
		var cot := Node3D.new()
		cot.position.z = -BRACO
		omb.add_child(cot)
		_tubo(cot, Vector3.ZERO, Vector3(0, 0, -ANTE), 0.034, bege)
		var lv := (load("res://assets/models/item_luva.glb") as PackedScene).instantiate() as Node3D
		lv.position.z = -ANTE
		lv.scale = Vector3(s, 1, 1) * 1.15
		cot.add_child(lv)
		_bracos.append([omb, cot, lv, s])
		_maos.append(_pouso(s))
	_juntas = (load("res://assets/models/item_luvas_juntas.glb") as PackedScene).instantiate()
	_juntas.scale = Vector3.ONE * LUVA
	add_child(_juntas)
	# o mesmo traço e a mesma sombra de desenho dos outros bichos
	var traco := ShaderMaterial.new()
	traco.shader = preload("res://shaders/contorno.gdshader")
	traco.next_pass = preload("res://scripts/toon.gd")._cel()
	for mi: MeshInstance3D in find_children("*", "MeshInstance3D", true, false):
		if cx.is_ancestor_of(mi) or str(mi.name).begins_with("Pupila"):
			continue
		if mi.material_override != null:
			mi.material_override.next_pass = traco
			continue
		for i in mi.mesh.get_surface_count():
			var m := mi.get_active_material(i)
			if m != null:
				m = m.duplicate()
				m.next_pass = traco
				mi.set_surface_override_material(i, m)


func _mat(c: Color, r: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = r
	return m


func _tubo(pai: Node3D, a: Vector3, b: Vector3, r: float, m: Material) -> void:
	var c := CapsuleMesh.new()
	c.radius = r
	c.height = a.distance_to(b) + r * 2.0
	c.radial_segments = 20
	var mi := MeshInstance3D.new()
	mi.mesh = c
	mi.material_override = m
	mi.position = (a + b) / 2.0
	var y := (b - a).normalized()
	var x := y.cross(Vector3(0.3, 0.2, 1).normalized()).normalized()
	mi.basis = Basis(x, y, x.cross(y))
	pai.add_child(mi)


## Mãos cruzadas na frente, uma por cima da outra.
func _pouso(s: float) -> Vector3:
	return REPOUSO + (PUNHOS[0 if s < 0.0 else 1] as Vector3) * LUVA


func diz(texto: String) -> void:
	if texto == "":
		return
	_boca = Fala.volume_da_fala("maca", texto)
	var st := Fala.recorded("maca", texto)
	_dur = (st.get_length() if st != null else 0.06 * texto.length() + 0.6)
	_fala_t = _dur
	Fala.speak(self, texto, 1.0, _dur, "maca", cab)


## Uma carta sai do sapato na hora t e vai até "para" (mundo).
func carta(t: float, de: Vector3, para: Vector3) -> void:
	_cartas.append([t, de, para])


func _process(delta: float) -> void:
	_t += delta
	_pisca -= delta
	var fecha := 0.0
	if _pisca < 0.0:
		fecha = sin(clampf(-_pisca / 0.2, 0.0, 1.0) * PI)
		if _pisca < -0.2:
			_pisca = randf_range(2.5, 6.0)
	var alvo := Vector3.ZERO   # olhar: a cabeça vira um pouco e as pupilas completam
	if olha != Vector3.INF:
		var l := to_local(olha) - Vector3(0, 1.25, 0)
		alvo = Vector3(atan2(l.y, Vector2(l.x, l.z).length()), atan2(-l.x, -l.z), 0)
	var k := clampf(delta * 5.0, 0.0, 1.0)
	cab.rotation.y = lerp_angle(cab.rotation.y, clampf(alvo.y * 0.55, -0.6, 0.6), k)
	cab.rotation.z = sin(_t * 0.7) * 0.02
	cab.position.y = ALTO + sin(_t * 1.5) * 0.006
	for o in olhos:
		o[0].scale.y = lerpf(1.0, 0.08, fecha)
		o[1].position = o[1].position.lerp(o[2] + Vector3(-clampf(alvo.y - cab.rotation.y, -0.7, 0.7) * 0.03, clampf(alvo.x, -0.4, 0.4) * 0.012, 0), k)
	var abre := 0.0
	if _fala_t > 0.0:
		_fala_t -= delta
		var u := 1.0 - _fala_t / _dur
		abre = float(_boca[clampi(int(u * _boca.size()), 0, _boca.size() - 1)]) / 255.0 if _boca.size() > 0 else absf(sin(_t * 11.0)) * 0.6
	_abre = lerpf(_abre, abre, clampf(delta * 22.0, 0.0, 1.0))
	if _forma >= 0:
		malha.set_blend_shape_value(_forma, _abre)
	# mãos
	var paradas := true
	var agora := Time.get_ticks_msec() / 1000.0
	while not _cartas.is_empty() and agora > float(_cartas[0][0]) + 0.3:
		_cartas.pop_front()
	for i in 2:
		var b: Array = _bracos[i]
		var meta := _pouso(b[3]) + Vector3(0, sin(_t * 1.5) * 0.005, 0)
		var rapido := 9.0
		if not _cartas.is_empty() and agora > float(_cartas[0][0]) - 0.35:
			var de := to_local(_cartas[0][1])
			if signf(de.x) == b[3]:   # a mão do lado do sapato puxa e lança
				var u := clampf((agora - float(_cartas[0][0])) / 0.2, 0.0, 1.0)
				var para := to_local(_cartas[0][2])
				meta = de.lerp(de + (para - de).limit_length(0.36), u) + Vector3(0, 0.05 + 0.05 * sin(u * PI), 0.06)
				rapido = 26.0
		elif _fala_t > 0.0 and b[3] > 0.0:   # gesto de explicar
			meta += Vector3(0.12, 0.05 + 0.03 * sin(_t * 6.0), 0.0)
		_maos[i] = (_maos[i] as Vector3).lerp(meta, clampf(delta * rapido, 0.0, 1.0))
		_dobra(b, _maos[i])
		paradas = paradas and (_maos[i] as Vector3).distance_to(meta) < 0.03 and meta.distance_to(_pouso(b[3])) < 0.02
	_juntas.visible = paradas
	_juntas.position = REPOUSO + Vector3(0, sin(_t * 1.5) * 0.005, 0)
	for b in _bracos:
		b[2].visible = not paradas


## Braço de dois ossos até "p" (espaço da maçã); o cotovelo abre para fora.
func _dobra(b: Array, p: Vector3) -> void:
	var o: Vector3 = b[0].position
	var d := p - o
	var dist := maxf(d.length(), 0.06)
	var estica := maxf(1.0, dist / (BRACO + ANTE - 0.004))   # braço de borracha: estica para alcançar o sapato das cartas
	var l1 := BRACO * estica
	var l2 := ANTE * estica
	var dir := d.normalized()
	var fora := Vector3(b[3], -0.25, 0.15)
	fora = (fora - dir * fora.dot(dir)).normalized()
	var ca := clampf((l1 * l1 + dist * dist - l2 * l2) / (2.0 * l1 * dist), -1.0, 1.0)
	var cot: Vector3 = o + dir * l1 * ca + fora * l1 * sqrt(maxf(0.0, 1.0 - ca * ca))
	var alonga := Basis.from_scale(Vector3(1, 1, estica))
	b[0].basis = Basis.looking_at(cot - o, Vector3.UP) * alonga
	b[1].global_basis = (global_basis * Basis.looking_at(o + dir * dist - cot, Vector3.UP)).orthonormalized() * alonga
	b[2].scale = Vector3(b[3], 1, 1.0 / estica) * 1.15
