extends SceneTree
## Lista os nós de um modelo: -s res://tests/nos.gd -- piano item_sax ...
func _init() -> void:
	for a in OS.get_cmdline_user_args():
		var n: Node3D = (load("res://assets/models/%s.glb" % a) as PackedScene).instantiate()
		var cx := AABB()
		var txt := ""
		for m in n.find_children("*", "Node3D", true, false):
			if m is MeshInstance3D:
				var ab: AABB = (m as MeshInstance3D).transform * (m as MeshInstance3D).get_aabb()
				cx = ab if cx.size == Vector3.ZERO else cx.merge(ab)
			txt += "%s@%s " % [m.name, (m as Node3D).position.snapped(Vector3.ONE * 0.001)]
		print(a, " ", cx, "\n   ", txt.left(900))
	quit()
