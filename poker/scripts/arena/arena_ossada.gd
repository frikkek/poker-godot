## Desenha todos os esqueletos de uma vez (um MultiMesh por osso) e os ossos que se espalham quando alguém cai.
extends Node3D

const Osso := preload("res://scripts/arena/arena_osso.gd")
const LUGARES := {"cranio": 1, "queixo": 1, "tronco": 1, "bacia": 1, "braco": 2, "antebraco": 2, "coxa": 2, "canela": 2}
const DE_PE := 26
const SOLTOS := 90                # ossos no chão por peça, no máximo
const DURA := 5.0

const OLHO := "shader_type spatial;\nrender_mode unshaded;\nvarying vec3 c;\nvoid vertex(){c=INSTANCE_CUSTOM.rgb;}\nvoid fragment(){ALBEDO=c*1.6;EMISSION=c*1.4;}"

var _mm := {}                     # peça → MultiMesh
var _soltos: Array = []           # {peca, t, v, w, vida, cor, olho, chao}
var _chapeus := {}


func _ready() -> void:
	for p: String in LUGARES:
		var mi := MultiMeshInstance3D.new()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_colors = true
		mm.use_custom_data = true
		mm.mesh = _malha("res://assets/models/arena_osso_%s.glb" % p)
		mm.instance_count = DE_PE * int(LUGARES[p]) + SOLTOS
		mm.visible_instance_count = 0
		mi.multimesh = mm
		mi.custom_aabb = AABB(Vector3(-60, -20, -60), Vector3(120, 60, 120))
		add_child(mi)
		_mm[p] = mm


static func _malha(c: String) -> Mesh:
	var n: Node = (load(c) as PackedScene).instantiate()
	var m: Mesh = (n.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh.duplicate()
	n.free()
	var contorno := StandardMaterial3D.new()
	contorno.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	contorno.albedo_color = Color(0.09, 0.05, 0.06)
	contorno.cull_mode = BaseMaterial3D.CULL_FRONT
	contorno.grow = true
	contorno.grow_amount = 0.006
	for k in m.get_surface_count():
		var velho: BaseMaterial3D = m.surface_get_material(k)
		if velho.resource_name.begins_with("acende"):
			var s := ShaderMaterial.new()
			s.shader = Shader.new()
			s.shader.code = OLHO
			m.surface_set_material(k, s)
			continue
		var novo := velho.duplicate() as BaseMaterial3D
		novo.vertex_color_use_as_albedo = true
		novo.roughness = 0.8
		novo.rim_enabled = true
		novo.rim = 0.35
		novo.next_pass = contorno
		m.surface_set_material(k, novo)
	return m


func desenha(ossos: Array, delta: float) -> void:
	var n := {}
	for p in _mm:
		n[p] = 0
	for o in ossos:
		if not o.vivo or o.pecas[0].basis.x == Vector3.ZERO:
			continue
		var c: Color = (o.d.cor as Color).lerp(Color(2.2, 1.6, 1.4), o.quente)
		var ol: Color = o.d.olho
		if o.aceso > 0.0:   # pavio aceso: pisca cada vez mais depressa
			var q := absf(sin(o.aceso * o.aceso * 14.0))
			c = c.lerp(Color(2.4, 0.5, 0.2), q * 0.8)
		for k in Osso.PECAS.size():
			_poe(Osso.PECAS[k], o.pecas[k], c, ol, n)
		if o.chapeu != null:
			o.chapeu.global_transform = o.pecas[0] * Transform3D(Basis.IDENTITY, o.chapeu.get_meta("em"))
	for s in _soltos:
		s.vida -= delta
		s.v.y -= 9.8 * delta
		s.t.origin += s.v * delta
		if s.t.origin.y < s.chao + 0.04 and s.v.y < 0.0:
			s.t.origin.y = s.chao + 0.04
			s.v = Vector3(s.v.x * 0.5, -s.v.y * 0.35 if s.v.y < -0.8 else 0.0, s.v.z * 0.5)
			s.w *= 0.45
		if s.w.length() > 0.05:
			s.t.basis = Basis(s.w.normalized(), s.w.length() * delta) * s.t.basis
		var t: Transform3D = s.t
		if s.vida < 0.5:
			t.basis = t.basis.scaled(Vector3.ONE * maxf(s.vida / 0.5, 0.001))
		_poe(s.peca, t, s.cor, s.olho, n)
	_soltos = _soltos.filter(func(s): return s.vida > 0.0)
	for p in _mm:
		_mm[p].visible_instance_count = n[p]


func _poe(p: String, t: Transform3D, c: Color, olho: Color, n: Dictionary) -> void:
	var mm: MultiMesh = _mm[p]
	var k: int = n[p]
	if k >= mm.instance_count:
		return
	mm.set_instance_transform(k, t)
	mm.set_instance_color(k, c)
	mm.set_instance_custom_data(k, olho)
	n[p] = k + 1


## Desmontou: cada osso sai voando de onde estava.
func desmonta(o: Node3D, golpe: Vector3, chao: float) -> void:
	if o.pecas[0].basis.x == Vector3.ZERO:
		return
	for k in Osso.PECAS.size():
		if o.pecas[k].basis.x.length() < 0.01:
			continue
		if _soltos.size() > SOLTOS * 4:
			_soltos.pop_front()
		var v := golpe * randf_range(0.35, 0.8) + Vector3(randfn(0, 0.9), randf_range(1.0, 3.2), randfn(0, 0.9))
		_soltos.append({"peca": Osso.PECAS[k], "t": o.pecas[k], "v": v, "w": Vector3(randfn(0, 8), randfn(0, 6), randfn(0, 8)), "vida": DURA * randf_range(0.7, 1.1), "cor": o.d.cor, "olho": Color(0.04, 0.03, 0.03), "chao": chao})
	if o.chapeu != null:
		var c: Node3D = o.chapeu
		o.chapeu = null
		c.reparent(self)
		var est := {"v": golpe * 0.4 + Vector3(randfn(0, 0.5), 3.4, randfn(0, 0.5))}
		var tw := c.create_tween()
		tw.tween_method(func(_u: float):
			var dt := minf(c.get_process_delta_time(), 0.05)
			est.v.y -= 7.0 * dt
			c.global_position += est.v * dt
			if c.global_position.y < chao + 0.05 and est.v.y < 0.0:
				c.global_position.y = chao + 0.05
				est.v = Vector3(est.v.x * 0.4, -est.v.y * 0.3, est.v.z * 0.4)
			else:
				c.rotate_y(dt * 5.0), 0.0, 1.0, 3.6)
		tw.tween_property(c, "scale", Vector3.ONE * 0.001, 0.4)
		tw.tween_callback(c.queue_free)


## Um chapéu do guarda-roupa do jogo na cabeça dele.
func poe_chapeu(o: Node3D, qual: String) -> void:
	if qual == "" or DisplayServer.get_name() == "headless":
		return
	var c := "res://assets/models/chapeu_%s.glb" % qual
	if not ResourceLoader.exists(c):
		return
	var no := Node3D.new()
	var m: Node3D = (load(c) as PackedScene).instantiate()
	m.scale = Vector3.ONE * 0.92
	no.add_child(m)
	no.set_meta("em", Vector3(0, 0.36, 0.0))
	add_child(no)
	o.chapeu = no


func limpa() -> void:
	_soltos.clear()
	for c in get_children():
		if not c is MultiMeshInstance3D:
			c.queue_free()
	for p in _mm:
		_mm[p].visible_instance_count = 0
