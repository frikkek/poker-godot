## Tamanho de verdade (cm no mundo) de cada modelo do mapa, contra a altura do boneco: res://tests/tabela_moveis.tscn --headless --teste
extends Node


func _ready() -> void:
	var l: Node3D = (load("res://scenes/lobby.tscn") as PackedScene).instantiate()
	add_child(l)
	await get_tree().create_timer(2.0).timeout
	var vistos := {}
	for m: MeshInstance3D in l.find_children("*", "MeshInstance3D", true, false):
		var p: Node = m
		while p != l and p.scene_file_path == "":
			p = p.get_parent()
		if p == l or not p.scene_file_path.ends_with(".glb") or m.mesh == null:
			continue
		var c: AABB = m.global_transform * m.get_aabb()
		var k := p.get_instance_id()
		vistos[k] = [p.scene_file_path.get_file().get_basename(), c.merge(vistos[k][1]) if vistos.has(k) else c]
	var linhas := {}
	for k in vistos:
		var c: AABB = vistos[k][1]
		linhas["%s %d alt %d larg %d fundo" % [vistos[k][0], roundi(c.size.y * 100), roundi(maxf(c.size.x, c.size.z) * 100), roundi(minf(c.size.x, c.size.z) * 100)]] = true
	var o: Array = linhas.keys()
	o.sort()
	print("TAB " + " | ".join(o))
	for t in l.find_children("*", "Node3D", true, false):
		if t.get_script() == preload("res://scripts/toon.gd"):
			var alto := 0.0
			for q: MeshInstance3D in t.find_children("*", "MeshInstance3D", true, false):
				if q.is_visible_in_tree():
					alto = maxf(alto, (q.global_transform * q.get_aabb()).end.y - t.global_position.y)
			print("TAB boneco %s %d (sentado %s)" % [t.look.get("id", "?"), roundi(alto * 100), t.sitting])
	get_tree().quit()
