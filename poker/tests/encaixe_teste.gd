extends "res://tests/segura_shot.gd"
## Mede quanto cada instrumento entra na cabeça, no corpo e nas mãos (cm no tamanho do jogo):
## res://tests/encaixe_teste.tscn -- <inst,inst...> bicho1 bicho2 ...
const DIRS := [Vector3(0.31, 0.9, 0.3), Vector3(-0.71, -0.4, 0.58), Vector3(0.6, -0.2, -0.77)]


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	camera = Camera3D.new()
	add_child(camera)
	var ins: Node3D = preload("res://scripts/instrumentos.gd").new()
	ins.process_priority = -10
	add_child(ins)
	instr = ins
	ins.lobby = self
	for v in ins.VOZES:
		ins._vozes.append({"p": AudioStreamPlayer3D.new(), "dono": -999, "nota": -1, "db": 0.0, "solta": 0.0, "t": 0.0})
		ins.add_child(ins._vozes[v].p)
	var cel: Node = preload("res://scripts/celular.gd").new()
	cel.process_priority = -9
	add_child(cel)
	cel.lobby = self
	var insts := a[0].split(",")
	var lista: Array = []
	for i in insts.size():
		for k in range(1, a.size()):
			var b := Node3D.new()
			add_child(b)
			b.position = Vector3(k * 3.0, 0, i * 3.0)
			player = b
			var t := Toon.new()
			t.standing = true
			t.setup(Chars.by_id(a[k]), 1)
			t.scale = Vector3.ONE * 1.25
			b.add_child(t)
			var dono := 100 + lista.size()
			remotes[dono] = {"node": b, "toon": t}
			if insts[i] == "celular":
				cel.pega(dono, "2f6fe0", false)
			else:
				ins.pega(dono, insts[i])
			lista.append([insts[i], a[k], t, dono])
	for _i in 50:
		await get_tree().process_frame
	for l in lista:
		_mede(l[0], l[1], l[2], (cel._na_mao if l[0] == "celular" else ins._na_mao)[l[3]].no)
	print("FIM encaixe")
	get_tree().quit()


func _mede(inst: String, bicho: String, t: Node3D, no: Node3D) -> void:
	var pts: Array = []
	for mi in no.find_children("*", "MeshInstance3D", true, false):
		if (mi as MeshInstance3D).is_visible_in_tree():
			_pontos(mi, (mi as MeshInstance3D).mesh, pts, 5)
	var sopro := inst in ["sax", "flauta", "ocarina", "escaleta"]
	var r := {"cabeca": [0.0, Vector3.ZERO], "corpo": [0.0, Vector3.ZERO], "mao": [0.0, Vector3.ZERO], "braco": [0.0, Vector3.ZERO]}
	for mi in t.head.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if no.is_ancestor_of(m) or not m.is_visible_in_tree() or m.mesh == null:
			continue
		_dentro(m, m.mesh, pts, no, r, t, sopro, true)
	for mi in t.esq.find_children("*", "MeshInstance3D", true, false):
		var m := mi as MeshInstance3D
		if m.is_visible_in_tree():
			_dentro(m, _pele(m, t.esq), pts, no, r, t, sopro, false)
	var prova := {"cabeca": [0.0, Vector3.ZERO], "corpo": [0.0, Vector3.ZERO], "mao": [0.0, Vector3.ZERO], "braco": [0.0, Vector3.ZERO]}   # controle: o meio da barriga TEM de dar "dentro"
	for mi in t.esq.find_children("*", "MeshInstance3D", true, false):
		if (mi as MeshInstance3D).is_visible_in_tree():
			_dentro(mi, _pele(mi, t.esq), [t.body.global_transform * Vector3(0, 0.15, 0)], no, prova, t, sopro, false)
	if float(prova.corpo[0]) + float(prova.braco[0]) + float(prova.mao[0]) < 0.02:
		print("CONTROLE FALHOU ", bicho, " ", prova)
	var s := "%-9s %-10s" % [inst, bicho]
	for k in r:
		s += "  %s %4.1f" % [k, float(r[k][0]) * 100.0]
		if float(r[k][0]) > 0.012:
			s += " @%s" % str((r[k][1] as Vector3).snapped(Vector3.ONE * 0.01))
	if inst != "celular":
		var alvo: Array = instr._dedos({"id": inst, "no": no}, 0)
		for i in 2:   # a palma chegou onde devia?
			var falta := (no.global_transform * (alvo[i][0] as Vector3)).distance_to(t.centro_mao(i))
			if falta > 0.035:
				s += "  LONGE%d %.1f @%s" % [i, falta * 100.0, str((no.global_transform.affine_inverse() * t.centro_mao(i)).snapped(Vector3.ONE * 0.01))]
	print(s)


## A malha do corpo com os ossos na pose de agora (feita na mão: sem placa de vídeo o Godot não assa).
func _pele(m: MeshInstance3D, sk: Skeleton3D) -> ArrayMesh:
	var xs: Array = []
	for i in m.skin.get_bind_count():
		var b := m.skin.get_bind_bone(i)
		if b < 0:
			b = sk.find_bone(m.skin.get_bind_name(i))
		xs.append(m.global_transform.affine_inverse() * sk.global_transform * sk.get_bone_global_pose(b) * m.skin.get_bind_pose(i))
	var out := ArrayMesh.new()
	for s in m.mesh.get_surface_count():
		var a := m.mesh.surface_get_arrays(s)
		var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var bs: PackedInt32Array = a[Mesh.ARRAY_BONES]
		var ws: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
		var n := bs.size() / v.size()
		for q in v.size():
			var p := Vector3.ZERO
			for k in n:
				if ws[q * n + k] > 0.0:
					p += ((xs[bs[q * n + k]] as Transform3D) * v[q]) * ws[q * n + k]
			v[q] = p
		var novo := []
		novo.resize(Mesh.ARRAY_MAX)
		novo[Mesh.ARRAY_VERTEX] = v
		novo[Mesh.ARRAY_INDEX] = a[Mesh.ARRAY_INDEX]
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, novo)
	return out


func _pontos(mi: MeshInstance3D, mesh: Mesh, out: Array, passo: int) -> void:
	for s in mesh.get_surface_count():
		var v: PackedVector3Array = mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]
		for q in range(0, v.size(), passo):
			out.append(mi.global_transform * v[q])


## Ponto dentro da malha, com os três raios de acordo.
func _dentro(m: MeshInstance3D, mesh: Mesh, pts: Array, no: Node3D, r: Dictionary, t: Node3D, sopro: bool, cabeca: bool) -> void:
	var tm := mesh.generate_triangle_mesh()
	if tm == null:
		print("SEM MALHA ", m.name)
		return
	var fs := tm.get_faces()
	var inv := m.global_transform.affine_inverse()
	var esc := m.global_transform.basis.get_scale().x
	var cx := mesh.get_aabb().grow(0.001)
	for p in pts:
		var l := inv * (p as Vector3)
		if not cx.has_point(l):
			continue
		var bico := no.global_transform.affine_inverse() * (p as Vector3)
		if cabeca and sopro and bico.length() < 0.05:   # o bico entra na boca mesmo
			continue
		var perto := INF
		var votos := 0
		for d0 in DIRS:   # saídas menos entradas: aguenta peças que se atravessam (dedo na palma)
			var d := (d0 as Vector3).normalized()
			var o := l
			var saldo := 0
			for _q in 24:
				var h: Dictionary = tm.intersect_ray(o, d)
				if h.is_empty():
					break
				saldo += 1 if _fora(fs, h.face_index).dot(d) > 0.0 else -1
				o = (h.position as Vector3) + d * 0.0004
			if saldo > 0:
				votos += 1
		if votos < 3:
			continue
		for q in 14:   # fundura: a saída mais próxima
			var a := q * 2.4
			var y := 1.0 - 2.0 * (q + 0.5) / 14.0
			var dd := Vector3(cos(a) * sqrt(1.0 - y * y), y, sin(a) * sqrt(1.0 - y * y))
			var h: Dictionary = tm.intersect_ray(l, dd)
			if not h.is_empty():
				perto = minf(perto, (h.position as Vector3).distance_to(l))
		perto *= esc
		var qual := "cabeca"
		if not cabeca:
			qual = "corpo"
			for i in 2:
				if (p as Vector3).distance_to(t.centro_mao(i)) < 0.13:
					qual = "mao"
				elif qual == "corpo" and _reta(p, t.palm(i), t.elbow_pivots[i].global_position) < 0.09:
					qual = "braco"
		if perto > float(r[qual][0]):
			r[qual] = [perto, bico]


## Lado de fora da face (o Godot enrola no sentido do relógio).
func _fora(fs: PackedVector3Array, i: int) -> Vector3:
	return (fs[i * 3 + 2] - fs[i * 3]).cross(fs[i * 3 + 1] - fs[i * 3])


func _reta(p: Vector3, a: Vector3, b: Vector3) -> float:
	return p.distance_to(Geometry3D.get_closest_point_to_segment(p, a, b))
