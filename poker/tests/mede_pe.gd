## Caixa do pé e raio do tornozelo de cada corpo, no espaço do osso do pé (mm): res://tests/mede_pe.tscn --headless --teste
extends Node


func _ready() -> void:
	for f in DirAccess.get_files_at("res://assets/models"):
		if not (f.begins_with("chibi_") and f.ends_with(".glb")):
			continue
		var n := (load("res://assets/models/" + f) as PackedScene).instantiate()
		var esq: Skeleton3D = n.find_children("*", "Skeleton3D", true, false)[0]
		var o := esq.get_bone_global_rest(esq.find_bone("pe_E")).origin
		var a := Vector3.INF
		var b := -Vector3.INF
		var r := 0.0
		var k := 0
		for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			for s in m.mesh.get_surface_count():
				for v: Vector3 in m.mesh.surface_get_arrays(s)[Mesh.ARRAY_VERTEX]:
					if v.x > 0.0:
						continue
					var p := v - o
					if p.y < 0.0:
						a = a.min(p)
						b = b.max(p)
					elif p.y > 0.03 and p.y < 0.05 and Vector2(p.x, p.z).length() < 0.09:
						r += Vector2(p.x, p.z).length()
						k += 1
		print("PE %-14s de %s a %s  tornozelo %.0f mm  osso %s" % [f.get_basename().substr(6), (a * 1000).round(), (b * 1000).round(), r / maxi(k, 1) * 1000, o])
		n.free()
	get_tree().quit()
