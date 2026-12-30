## Altura do estofado em cada assento do salão contra a altura em que o jogo senta: res://tests/altura_assentos.tscn --teste
## "falta" positivo = o corpo está dentro do estofado; o certo é o assento do jogo FOLGA acima do topo (medidas.gd).
extends Node


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	reparent(get_tree().root)
	get_tree().current_scene = null
	get_tree().change_scene_to_file("res://scenes/lobby.tscn")
	await get_tree().scene_changed
	var L := get_tree().current_scene
	await get_tree().create_timer(1.0).timeout
	for n in L.npcs:
		n._leave_seat()
		n._larga_programa()
		n.set_physics_process(false)
		n.global_position = Vector3(0, 0.05, 60.0)
	L.player.global_position = Vector3(0, 0.05, 62.0)
	await get_tree().create_timer(0.3).timeout
	var pecas: Array = []
	for m: MeshInstance3D in L.find_children("*", "MeshInstance3D", true, false):
		if m.mesh != null and m.visible and not L.player.is_ancestor_of(m) and not L.npcs.any(func(n): return n.is_ancestor_of(m)):
			pecas.append([m, m.global_transform * m.get_aabb()])
	var malhas := {}
	var grupos := {}
	for i in L.seats.size():
		var s: Dictionary = L.seats[i]
		if s.has("deita"):
			continue
		var h := -INF
		var quem := ""
		for x in [-0.09, 0.0, 0.09]:
			for z in [0.05, 0.0, -0.06]:
				var p: Vector3 = Transform3D(Basis(Vector3.UP, s.yaw), s.pos) * Vector3(x, 0.4 + 0.15, z)
				for q in pecas:
					var c: AABB = q[1]
					if p.x < c.position.x or p.x > c.end.x or p.z < c.position.z or p.z > c.end.z or c.end.y < s.pos.y + 0.2 or c.position.y > p.y:
						continue
					var malha: Mesh = q[0].mesh
					if not malhas.has(malha):
						malhas[malha] = malha.generate_triangle_mesh()
					if malhas[malha] == null:
						continue
					var inv: Transform3D = (q[0] as Node3D).global_transform.affine_inverse()
					var r: Dictionary = malhas[malha].intersect_ray(inv * p, (inv.basis * Vector3.DOWN).normalized())
					if not r.is_empty():
						var y: float = (q[0].global_transform * (r.position as Vector3)).y
						if y > h and y > s.pos.y + 0.2:
							h = y
							quem = str(L.get_path_to(q[0])).right(46)
		var k := "topo %+.3f do assento do jogo" % (h - (s.pos.y + 0.4))
		if not grupos.has(k):
			grupos[k] = []
		grupos[k].append("%d(%.1f,%.1f,%.1f %s)" % [i, s.pos.x, s.pos.y + 0.4, s.pos.z, quem])
	var ks := grupos.keys()
	ks.sort()
	for k in ks:
		print("ALTURA ", k, " n=", grupos[k].size(), " ", ", ".join(grupos[k].slice(0, 3)))
	get_tree().quit()
