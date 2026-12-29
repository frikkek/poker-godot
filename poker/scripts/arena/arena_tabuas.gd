## Janelas do muro de fora (Noite dos Ossos): os esqueletos chegam por elas, arrancam as tábuas uma a uma e pulam para dentro; a gente prega de volta.
## Aqui fica só o que se vê e quais tábuas estão no lugar; quem decide é o host, em arena_ondas.gd. No mata-mata ficam todas pregadas.
## Referência: as barreiras dos jogos de zumbi. Seis tábuas tortas, duas em pé e quatro atravessadas; cada uma sobe do chão girando e bate no lugar.
extends Node3D

const Arma := preload("res://scripts/arena/arena_arma.gd")
const Pistola := preload("res://scripts/pistola.gd")
const QUANTAS := 6
const TODAS := 63
const PREGA := 0.55               # segundos do chão até bater no lugar
## Na medida da janela: x ao longo do muro, y para cima, z para dentro. [x, y, z, giro em graus, comprimento]
const LUGAR := [[-0.40, 1.44, 0.235, 94.0, 0.99], [0.42, 1.46, 0.235, 85.0, 0.97], [0.02, 0.98, 0.278, -5.0, 1.0], [-0.02, 1.90, 0.278, 6.0, 0.98], [0.0, 1.31, 0.282, 4.0, 1.02], [0.03, 1.61, 0.284, -4.0, 0.96]]

var mapa: Node3D
var tem: Array[int] = []          # cada janela: um bit por tábua
var _nos: Array = []              # [janela][tábua] → Node3D
var _indo: Array = []             # pregando: {k, i, t, de, giro}
var _treme: Array[float] = []


func monta(m: Node3D) -> void:
	mapa = m
	for k in mapa.janelas.size():
		var j: Array = mapa.janelas[k]
		tem.append(TODAS)
		_treme.append(0.0)
		var b := StaticBody3D.new()   # só gente bate: bala e esqueleto passam
		b.collision_layer = 32
		b.collision_mask = 0
		var cs := CollisionShape3D.new()
		var cx := BoxShape3D.new()
		cx.size = Vector3(1.5, 2.8, 0.4)
		cs.shape = cx
		cs.position.y = 1.4
		b.add_child(cs)
		b.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(j[2])), Vector3(j[0], 0, j[1]))
		add_child(b)
		var linha := []
		for i in QUANTAS:
			linha.append(_tabua(k, i))
		_nos.append(linha)


## Um ponto na medida da janela, no mundo.
func onde(k: int, p: Vector3) -> Vector3:
	var j: Array = mapa.janelas[k]
	return Basis(Vector3.UP, deg_to_rad(j[2])) * p + Vector3(j[0], 0, j[1])


func dentro(k: int) -> Vector3:
	return onde(k, Vector3(0, 0, 0.75))


func quantas(k: int) -> int:
	var n := 0
	for i in QUANTAS:
		n += tem[k] >> i & 1
	return n


## A próxima a sair (a última que entrou) e a próxima a pregar.
func de_cima(k: int) -> int:
	for i in range(QUANTAS - 1, -1, -1):
		if tem[k] >> i & 1:
			return i
	return -1


func vaga(k: int) -> int:
	for i in QUANTAS:
		if not (tem[k] >> i & 1):
			return i
	return -1


func poe(mascaras: Array) -> void:
	for d in _indo:
		_no_lugar(d.k, d.i)
	_indo.clear()
	for k in mini(mascaras.size(), tem.size()):
		tem[k] = int(mascaras[k]) & TODAS
		for i in QUANTAS:
			_nos[k][i].visible = tem[k] >> i & 1
			_no_lugar(k, i)


func enche() -> void:
	var m := []
	m.resize(tem.size())
	m.fill(TODAS)
	poe(m)


func _tabua(k: int, i: int) -> Node3D:
	var no: Node3D = (load("res://assets/models/arena_tabua.glb") as PackedScene).instantiate()
	for mi: MeshInstance3D in no.find_children("*", "MeshInstance3D", true, false):
		for s in mi.mesh.get_surface_count():
			mi.set_surface_override_material(s, mapa.material(mi.mesh.surface_get_material(s)))
	add_child(no)
	no.transform = _pose(k, i)
	return no


## Onde a tábua fica: cada janela com um torto só dela.
func _pose(k: int, i: int) -> Transform3D:
	var l: Array = LUGAR[i]
	var s := sin(k * 7.3 + i * 2.9)
	var vira := PI if (k + i) % 2 == 1 else 0.0   # de ponta-cabeça, para não parecerem iguais
	var b := Basis(Vector3.UP, deg_to_rad(mapa.janelas[k][2])) * Basis(Vector3.BACK, deg_to_rad(l[3] + s * 2.2) + vira)
	return Transform3D(b.scaled_local(Vector3(l[4], 1.0 + 0.12 * s, 1.0)), onde(k, Vector3(l[0], l[1] + s * 0.02, l[2])))


func _no_lugar(k: int, i: int) -> void:
	_nos[k][i].transform = _pose(k, i)


## Um esqueleto arrancou: racha, voa para dentro e cai no chão.
func arranca(k: int, i: int) -> void:
	tem[k] &= ~(1 << i)
	_indo = _indo.filter(func(d): return d.k != k or d.i != i)
	var no: Node3D = _nos[k][i]
	no.visible = false
	var t := _pose(k, i)
	_treme[k] = 1.0
	Arma.toca(mapa, "quebra_madeira", t.origin, -2.0, randf_range(0.95, 1.25), 7.0)
	if DisplayServer.get_name() == "headless" or Arma.longe(mapa, t.origin, 32.0):
		return
	var b := Basis(Vector3.UP, deg_to_rad(mapa.janelas[k][2]))
	_cai(no.duplicate(0), t, b * Vector3(randf_range(-0.8, 0.8), randf_range(1.0, 2.0), randf_range(1.3, 2.2)))
	_poeira(k, t.origin, 4)


## Voa tombando e termina deitada no chão, de lado qualquer; some depois de um tempo.
func _cai(no: Node3D, de: Transform3D, v: Vector3) -> void:
	mapa.add_child(no)
	no.visible = true
	no.global_transform = de
	var esc := de.basis.get_scale()
	var q0 := de.basis.get_rotation_quaternion()
	var q1 := (Basis(Vector3.UP, randf() * TAU) * Basis(Vector3.RIGHT, -PI / 2.0)).get_rotation_quaternion()   # a face larga para cima
	var chao := 0.03
	var t1 := (v.y + sqrt(v.y * v.y + 2.0 * 9.8 * maxf(0.0, de.origin.y - chao))) / 9.8
	var t2 := 0.28   # um pulinho só
	var bateu := [false]
	var tw := no.create_tween()
	tw.tween_method(func(t: float):
		var p := de.origin + Vector3(v.x, 0, v.z) * (minf(t, t1) + maxf(0.0, t - t1) * 0.35)
		p.y = de.origin.y + v.y * t - 4.9 * t * t if t < t1 else chao + 4.0 * 0.09 * ((t - t1) / t2) * (1.0 - (t - t1) / t2)
		if t >= t1 and not bateu[0]:
			bateu[0] = true
			Arma.toca(mapa, "bate_madeira", p, -9.0, randf_range(1.0, 1.2), 4.0)
		var gira := Quaternion(Vector3.UP, 0.5 * maxf(0.0, t1 + t2 - t))
		no.global_transform = Transform3D(Basis(gira * q0.slerp(q1, smoothstep(0.0, 1.0, t / t1))).scaled_local(esc), p), 0.0, t1 + t2, t1 + t2)
	tw.tween_interval(6.0)
	tw.tween_property(no, "scale", Vector3.ONE * 0.001, 0.35)
	tw.tween_callback(no.queue_free)


func prega(k: int, i: int) -> void:
	tem[k] |= 1 << i
	_indo.append({"k": k, "i": i, "t": 0.0, "x": randf_range(-0.5, 0.5), "giro": randf_range(1.2, 2.4) * (1.0 if randf() < 0.5 else -1.0)})
	_nos[k][i].visible = true
	_anda(_indo[-1], 0.0)
	Arma.toca(mapa, "ar", dentro(k), -9.0, randf_range(1.1, 1.3), 4.0)


func _poeira(k: int, em: Vector3, n: int) -> void:
	var b := Basis(Vector3.UP, deg_to_rad(mapa.janelas[k][2]))
	for _q in n:
		Pistola.fumaca(mapa, em + b * Vector3(randf_range(-0.6, 0.6), randf_range(-0.05, 0.05), 0.04), 0.035, Color(0.62, 0.52, 0.38, 0.4), b * Vector3(randf_range(-0.3, 0.3), randf_range(-0.1, 0.25), 0.35), 0.6)


## Sobe do chão girando, para um instante na frente do vão e bate com força.
func _anda(d: Dictionary, delta: float) -> bool:
	d.t += delta / PREGA
	var fim := _pose(d.k, d.i)
	var u: float = d.t
	if u >= 1.0:
		_nos[d.k][d.i].transform = fim
		_treme[d.k] = 1.0
		Arma.toca(mapa, "bate_madeira", fim.origin, 1.0, randf_range(0.75, 0.9), 7.0)
		Arma.toca(mapa, "bate_metal", fim.origin, -13.0, randf_range(1.5, 1.8), 4.0)
		if DisplayServer.get_name() != "headless" and not Arma.longe(mapa, fim.origin, 20.0):
			_poeira(d.k, fim.origin, 5)
		return false
	var chao := onde(d.k, Vector3(d.x, 0.06, 0.95))
	var frente: Vector3 = fim.origin + (dentro(d.k) - onde(d.k, Vector3.ZERO)) * 0.55
	var sobe := 1.0 - pow(1.0 - clampf(u / 0.62, 0.0, 1.0), 3.0)
	var bate := pow(clampf((u - 0.76) / 0.24, 0.0, 1.0), 2.0)
	var falta := 1.0 - sobe
	var b := fim.basis * Basis.from_euler(Vector3(falta * 1.4, 0.16 * (1.0 - bate), falta * d.giro))
	_nos[d.k][d.i].transform = Transform3D(b, chao.lerp(frente, sobe).lerp(fim.origin, bate))
	return true


func _process(delta: float) -> void:
	if not _indo.is_empty():
		_indo = _indo.filter(func(d): return _anda(d, delta))
	for k in _treme.size():
		if _treme[k] <= 0.0:
			continue
		_treme[k] = maxf(0.0, _treme[k] - delta * 5.0)
		for i in QUANTAS:   # a pancada passa para as outras tábuas
			if tem[k] >> i & 1 and not _indo.any(func(d): return d.k == k and d.i == i):
				var t := _pose(k, i)
				t.origin += Vector3(randf_range(-1, 1), randf_range(-1, 1), randf_range(-1, 1)) * 0.012 * _treme[k]
				_nos[k][i].transform = t
