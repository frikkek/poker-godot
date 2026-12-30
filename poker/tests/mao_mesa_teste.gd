## Quanto a mão e o antebraço entram na mesa do jogo (mm), na pose de descanso: res://tests/mao_mesa_teste.tscn --fixed-fps 60 --teste -- <jogo> [voltas]
## Cada ponto da pele contra a altura da mesa naquele lugar (pano, borda, madeira). Troca os bichos a cada volta para pegar corpos diferentes.
extends Node
const Pele := preload("res://tests/afunda_teste.gd")


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	reparent(get_tree().root)
	get_tree().current_scene = null
	var a := OS.get_cmdline_user_args()
	var pior := {}
	for volta in (int(a[1]) if a.size() > 1 else 2):
		get_tree().change_scene_to_file("res://scenes/%s.tscn" % a[0])
		await get_tree().scene_changed
		var S := get_tree().current_scene
		await get_tree().create_timer(0.6).timeout
		for i in 7:
			if S.has_method("_add_bot"):
				S._add_bot()
		await get_tree().create_timer(2.0).timeout
		var tri: Array = []
		var bonecos: Array = S.find_children("*", "Node3D", true, false).filter(func(n): return n.get_script() == preload("res://scripts/toon.gd"))
		for m: MeshInstance3D in S.find_children("*", "MeshInstance3D", true, false):
			if m.mesh == null or not m.is_visible_in_tree() or bonecos.any(func(b): return b.is_ancestor_of(m)):
				continue
			var c: AABB = m.global_transform * m.get_aabb()
			if c.size.x > 0.9 and c.size.z > 0.9 and c.end.y > 0.5 and c.end.y < 1.0 and c.size.y < 1.0:
				var t := m.mesh.generate_triangle_mesh()
				if t != null:
					tri.append([m.global_transform.affine_inverse(), t, m.global_transform])
		for t in bonecos:
			if t.arm_pivots.size() < 2 or not t.is_visible_in_tree() or t.mesa.is_empty():
				continue
			var d := [0.0, 0.0]
			var onde := ["", ""]
			for q: MeshInstance3D in t.find_children("*", "MeshInstance3D", true, false):
				if q.mesh == null or q.skin == null or not q.is_visible_in_tree() or q.get_node_or_null(q.skeleton) != t.esq:
					continue
				for v in _pele(q, t.esq):
					var p: Vector3 = v[0]
					if p.y < 0.45 or p.y > 0.85:
						continue
					for k in tri:
						var inv: Transform3D = k[0]
						var r: Dictionary = k[1].intersect_ray(inv * Vector3(p.x, 0.95, p.z), (inv.basis * Vector3.DOWN).normalized())
						if r.is_empty():
							continue
						var h: float = (k[2] * (r.position as Vector3)).y
						if h - p.y > d[v[2]] and h > 0.55:
							d[v[2]] = h - p.y
							onde[v[2]] = "%s a %.2f da borda" % [v[1], Vector2(p.x, p.z).length()]
			for s in 2:
				var n := "%s mão %d" % [t.look.get("id", "?"), s]
				if d[s] >= float(pior.get(n, [-1.0])[0]):
					pior[n] = [d[s], onde[s]]
	var ruim := 0
	for n in pior:
		if pior[n][0] > 0.012:
			ruim += 1
			print("MAO %-9s %-22s %3d mm  %s" % [a[0], n, pior[n][0] * 1000, pior[n][1]])
	print("MAO NA MESA %s: %d ruins de %d" % [a[0], ruim, pior.size()])
	get_tree().quit()


## Pontos da mão e do antebraço já dobrados: [ponto, osso, lado].
func _pele(m: MeshInstance3D, esq: Skeleton3D) -> Array:
	var sai: Array = []
	var x: Array = []
	var nome: Array = []
	for b in m.skin.get_bind_count():
		var i := m.skin.get_bind_bone(b)
		if i < 0:
			i = esq.find_bone(m.skin.get_bind_name(b))
		nome.append(esq.get_bone_name(i))
		x.append(esq.global_transform * esq.get_bone_global_pose(i) * m.skin.get_bind_pose(b))
	for s in m.mesh.get_surface_count():
		var a := m.mesh.surface_get_arrays(s)
		if a[Mesh.ARRAY_BONES] == null:
			continue
		var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var bo: PackedInt32Array = a[Mesh.ARRAY_BONES]
		var pe: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
		var n := bo.size() / vs.size()
		for i in range(0, vs.size(), 3):
			var p := Vector3.ZERO
			var mais := 0
			for k in n:
				p += (x[bo[i * n + k]] * vs[i]) * pe[i * n + k]
				if pe[i * n + k] > pe[i * n + mais]:
					mais = k
			var o: String = nome[bo[i * n + mais]]
			if o.begins_with("braco") or o.begins_with("perna") or o.begins_with("coxa") or o.begins_with("canela") or o.begins_with("pe_") or not (o.ends_with("_E") or o.ends_with("_D")):
				continue
			sai.append([p, o, 0 if o.ends_with("_E") else 1])
	return sai
