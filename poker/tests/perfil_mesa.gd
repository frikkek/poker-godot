## Altura real da mesa de cada jogo, do centro para fora, contra o que o boneco acha (toon.altura_mesa): res://tests/perfil_mesa.tscn --teste -- <jogo>
extends Node


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	reparent(get_tree().root)
	get_tree().current_scene = null
	var a := OS.get_cmdline_user_args()
	get_tree().change_scene_to_file("res://scenes/%s.tscn" % a[0])
	await get_tree().scene_changed
	var S := get_tree().current_scene
	await get_tree().create_timer(1.5).timeout
	var Toon := preload("res://scripts/toon.gd")
	var mesa := {}
	var bonecos: Array = S.find_children("*", "Node3D", true, false).filter(func(n): return n.get_script() == Toon)
	for b in bonecos:
		if not b.mesa.is_empty():
			mesa = b.mesa
	var tri: Array = []
	for m: MeshInstance3D in S.find_children("*", "MeshInstance3D", true, false):
		if m.mesh == null or not m.is_visible_in_tree() or bonecos.any(func(b): return b.is_ancestor_of(m)):
			continue
		var c: AABB = m.global_transform * m.get_aabb()
		if c.size.x > 0.9 and c.size.z > 0.9 and c.end.y > 0.5 and c.end.y < 1.0 and c.size.y < 1.0:
			var t := m.mesh.generate_triangle_mesh()
			if t != null:
				tri.append([m.global_transform.affine_inverse(), t, m.global_transform])
	print("PERFIL %s %s" % [a[0], mesa])
	for eixo: Vector3 in [Vector3.RIGHT, Vector3.BACK]:
		var linha := ""
		for i in range(20, 90):
			var p := eixo * i * 0.02
			var h := -1.0
			for k in tri:
				var r: Dictionary = k[1].intersect_ray(k[0] * Vector3(p.x, 0.95, p.z), ((k[0] as Transform3D).basis * Vector3.DOWN).normalized())
				if not r.is_empty():
					h = maxf(h, (k[2] * (r.position as Vector3)).y)
			var e: float = Toon.altura_mesa(mesa, p)
			if h > 0.5 and absf(h - e) > 0.006:
				linha += " %.2f:%.3f(%s)" % [i * 0.02, h, "%.3f" % e if e > 0 else "-"]
		print("PERFIL %s eixo %s:%s" % [a[0], "x" if eixo.x > 0 else "z", linha])
	get_tree().quit()
