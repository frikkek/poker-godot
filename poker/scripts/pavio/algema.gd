## Algema fechada nos pulsos de um boneco: um aro em volta de cada pulso (acompanha o braço) e uma corrente de elos entre eles.
extends Node3D

const Moveis := preload("res://scripts/moveis.gd")
const ELOS := 7
const ABRE := 0.115              # meia distância entre os pulsos (mesa)
const FOLGA := 0.012             # quanto a corrente cai quando está frouxa

var m: Control                   # pavio_main.gd
var t: Node3D                    # o preso
var seat := 0
var _aros: Array = []
var _elos: Array = []
var _fecha := [0.0, 0.0]         # 0 = aberto e largo, 1 = no pulso
var _puxa := 0.0                 # tentando se soltar
var _espera := 2.0


func _init() -> void:
	process_priority = 60        # depois do boneco: o aro não fica um quadro atrás do braço
	top_level = true


func setup(dono: Control, cadeira: int, ja := false) -> void:
	m = dono
	seat = cadeira
	t = m.toons[seat]
	var peca := Moveis.model("pavio_algemas")
	for i in 2:
		var a := peca.find_child("Aro%d" % i, true, false) as Node3D
		a.get_parent().remove_child(a)
		a.owner = null
		add_child(a)
		_aros.append(a)
	var aco: Material = null
	for q in _aros[0].find_children("*", "MeshInstance3D", true, false) + [_aros[0]]:
		if q is MeshInstance3D and aco == null:
			aco = (q as MeshInstance3D).get_active_material(0)
	peca.free()
	var malha := TorusMesh.new()
	malha.inner_radius = 0.0062
	malha.outer_radius = 0.0104
	malha.rings = 14
	malha.ring_segments = 8
	for k in ELOS:
		var e := MeshInstance3D.new()
		e.mesh = malha
		e.material_override = aco
		add_child(e)
		_elos.append(e)
	if ja:
		_fecha = [1.0, 1.0]


## Os dois aros fecham, um de cada vez, com o estalo.
func fecha() -> void:
	for i in 2:
		var tw := create_tween()
		tw.tween_interval(0.16 * i)
		tw.tween_callback(func(): m._som("algema", global_position, 5.0 - 2.0 * i))
		tw.tween_method(func(k: float): _fecha[i] = k, 0.0, 1.0, 0.14).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Mãos na frente do corpo, juntas; de vez em quando ele tenta arrebentar a corrente.
func _process(delta: float) -> void:
	if not is_instance_valid(t) or t.is_queued_for_deletion():
		t = m.toons[seat]
		if t == null:
			return
	visible = t.duble == null   # caiu da cadeira: ela volta junto com ele
	if not visible:
		return
	_espera -= delta
	if _espera <= 0.0:
		_espera = randf_range(3.5, 6.5)
		var tw := create_tween()
		for k in 2:
			tw.tween_property(self, "_puxa", 1.0, 0.09).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
			tw.tween_callback(func(): m._som("tinido", global_position, -13.0))
			tw.tween_property(self, "_puxa", 0.15 if k == 0 else 0.0, 0.2)
	var s: Node3D = m.seat_nodes[seat]
	var sb := s.global_basis.orthonormalized()
	for i in 2:
		var l := -1.0 if i == 0 else 1.0
		var p: Vector3 = s.global_transform * Vector3((ABRE + 0.02 * _puxa) * l, m.TABLE_Y + 0.105 + 0.035 * _puxa, -0.44 + 0.03 * _puxa)
		t._pousada[i] = false
		t.agarra(i, p, sb * Vector3(-0.12 * l, 0.1, -1), sb * Vector3(-0.75 * l, -0.7, 0), "solta" if _puxa < 0.4 else "punho")
	_poe_aros()


func _poe_aros() -> void:
	var esc: float = t.body.global_basis.get_scale().x
	var pulsos := []
	var eixos := []
	for i in 2:
		var x: Transform3D = t.body.global_transform * (t._mao_x[i] as Transform3D)
		eixos.append((-x.basis.y).normalized())
		pulsos.append(x.origin - x.basis.y.normalized() * -0.004 * esc)
	global_position = (pulsos[0] + pulsos[1]) * 0.5
	var pontas := []
	for i in 2:
		var y: Vector3 = eixos[i]
		var x: Vector3 = (pulsos[1 - i] - pulsos[i])
		x = (x - y * x.dot(y)).normalized()   # o fecho olha para o outro pulso
		var k: float = _fecha[i]
		var r := lerpf(2.1, RAIO, k) * esc * float(t._mao_e[i])
		var fora := x if i == 0 else -x       # no modelo o fecho do aro 0 fica em +X e o do aro 1 em -X
		_aros[i].global_transform = Transform3D(Basis(fora, y, fora.cross(y)).orthonormalized().scaled_local(Vector3(r, r * 1.25, r)), pulsos[i])
		_aros[i].visible = k > 0.0
		pontas.append(pulsos[i] + x * 0.04 * r)
	var vao: Vector3 = pontas[1] - pontas[0]
	var solta := maxf(0.0, 1.0 - _puxa) * FOLGA * 4.0
	for k in ELOS:
		var u := (k + 0.5) / ELOS
		var p: Vector3 = pontas[0] + vao * u + Vector3.DOWN * solta * 4.0 * u * (1.0 - u) * 0.5
		var dir := (vao + Vector3.DOWN * solta * 2.0 * (1.0 - 2.0 * u)).normalized()
		var lado := dir.cross(Vector3.UP).normalized()
		var b := Basis(dir, lado.cross(dir), lado)
		if k % 2 == 1:
			b = b * Basis(Vector3.RIGHT, PI / 2)
		var c := vao.length() / ELOS / 0.0146   # os elos se alcançam sempre, esticada ou frouxa
		_elos[k].global_transform = Transform3D(b.scaled_local(Vector3(clampf(c, 0.7, 2.2), 1.0, 0.9)), p)
		_elos[k].visible = _fecha[1] > 0.5


const RAIO := 1.28


## Perdeu a vez: os aros abrem, a algema cai na mesa e some.
func solta() -> void:
	set_process(false)
	m._som("algema", global_position, -2.0)
	if is_instance_valid(t):
		t.hold = [null, null]
	for e in _elos:
		var tq := (e as Node3D).create_tween()
		tq.tween_property(e, "global_position:y", m.TABLE_Y + 0.008, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	for a in _aros:
		var tw := (a as Node3D).create_tween()
		tw.tween_property(a, "scale", (a as Node3D).scale * 1.35, 0.08)
		tw.tween_property(a, "global_position:y", m.TABLE_Y + 0.012, 0.18).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	var fim := create_tween()
	fim.tween_interval(0.28)
	fim.tween_callback(func(): m._som("tinido", global_position, -4.0))
	fim.tween_interval(0.9)
	fim.tween_callback(queue_free)
