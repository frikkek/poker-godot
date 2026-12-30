## Acha faces de peças diferentes no mesmo plano (a textura treme). Uso: --headless --path poker res://tests/faces_coladas.tscn --teste -- [x0 z0 x1 z1] [y0 y1]
extends Node


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var x := PackedFloat32Array([-17, -40, 17, -9, -5, 6])
	for i in mini(a.size(), 6):
		x[i] = float(a[i])
	var sc: Node = (load("res://scenes/lobby.tscn") as PackedScene).instantiate()
	add_child(sc)
	await get_tree().create_timer(1.5).timeout
	var planos := {}
	for m: MeshInstance3D in sc.casa.find_children("*", "MeshInstance3D", true, false):
		if m.mesh == null or m.get_parent() is CharacterBody3D or m.skin != null:
			continue
		var t := m.global_transform
		var bb: AABB = t * m.mesh.get_aabb()
		if bb.end.x < x[0] or bb.position.x > x[2] or bb.end.z < x[1] or bb.position.z > x[3] or bb.end.y < x[4] or bb.position.y > x[5]:
			continue
		var f := m.mesh.get_faces()
		for i in range(0, f.size(), 3):
			var p := [t * f[i], t * f[i + 1], t * f[i + 2]]
			var n: Vector3 = (p[2] - p[0]).cross(p[1] - p[0])
			if n.length() < 0.03:
				continue
			n = n.normalized()
			var k := "%d %d %d %d" % [roundi(n.x * 100), roundi(n.y * 100), roundi(n.z * 100), roundi(n.dot(p[0]) * 400)]
			if not planos.has(k):
				planos[k] = []
			planos[k].append([m, p, n])
	var achou := {}
	for k in planos:
		var l: Array = planos[k]
		if l.size() < 2 or l.size() > 900:
			continue
		for i in l.size():
			for j in l.size():
				if l[i][0] == l[j][0]:
					continue
				var p: Array = l[i][1]
				var par := "%s | %s" % [_nome(l[i][0]), _nome(l[j][0])]
				for b in [Vector3(0.34, 0.33, 0.33), Vector3(0.7, 0.15, 0.15), Vector3(0.15, 0.7, 0.15), Vector3(0.15, 0.15, 0.7)]:
					var q: Vector3 = p[0] * b.x + p[1] * b.y + p[2] * b.z
					if _dentro(q, l[j][1], l[i][2]):
						if not achou.has(par):
							achou[par] = [0, q, l[i][2]]
						achou[par][0] += 1
						break
	for par in achou:
		print("COLADA %d× %s em %s normal %s" % [achou[par][0], par, achou[par][1].snapped(Vector3.ONE * 0.01), achou[par][2].snapped(Vector3.ONE * 0.1)])
	print("FIM faces: ", achou.size())
	get_tree().quit()


func _dentro(q: Vector3, t: Array, n: Vector3) -> bool:
	for i in 3:
		if (t[(i + 1) % 3] - t[i]).cross(q - t[i]).dot(n) > -1e-4:
			return false
	return true


func _nome(m: MeshInstance3D) -> String:
	var r: String = m.mesh.resource_path.get_file()
	var pai := m.get_parent()
	return "%s/%s%s %s" % [pai.name if not str(pai.name).begins_with("@") else "", m.name if not str(m.name).begins_with("@") else m.mesh.get_class(), r.left(30), str(m.mesh.get_aabb().size.snapped(Vector3.ONE * 0.01))]
