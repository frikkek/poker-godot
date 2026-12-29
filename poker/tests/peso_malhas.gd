## Malhas mais pesadas de uma tela (triângulos x cópias) e quem projeta sombra. Uso: --headless --path poker res://tests/peso_malhas.tscn --teste -- main|lobby|arena
extends Node


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var tela: String = a[0] if a.size() > 0 else "main"
	var sc: Node = (load("res://scenes/%s.tscn" % tela) as PackedScene).instantiate()
	add_child(sc)
	await get_tree().create_timer(1.5).timeout
	if sc.has_method("_fill_bots"):
		sc._fill_bots()
	await get_tree().create_timer(2.0).timeout
	var conta := {}
	var tot := [0, 0, 0, 0]
	for m: Node in sc.find_children("*", "GeometryInstance3D", true, false):
		if not m.is_visible_in_tree():
			continue
		var malha: Mesh = m.mesh if m is MeshInstance3D else m.multimesh.mesh if m is MultiMeshInstance3D and m.multimesh != null else null
		if malha == null:
			continue
		var vezes: int = m.multimesh.instance_count if m is MultiMeshInstance3D else 1
		var tri := 0
		for s in malha.get_surface_count():
			var n: int = malha.surface_get_array_index_len(s) if malha is ArrayMesh else malha.surface_get_arrays(s)[Mesh.ARRAY_INDEX].size()
			tri += (n if n > 0 else malha.surface_get_array_len(s) if malha is ArrayMesh else 0) / 3
		tri *= vezes
		var nome := malha.resource_path.get_file()
		if nome == "":
			nome = malha.get_class()
		if nome.contains("::"):
			nome = malha.resource_path.get_file().split("::")[0]
		var dono := m
		while dono.get_parent() != sc and dono.get_script() == null and dono.get_parent() != null:
			dono = dono.get_parent()
		var quem: String = (dono.get_script() as Script).resource_path.get_file() if dono.get_script() != null else str(dono.name)
		var k := "%s | %s | %s" % [quem, m.get_parent().name if nome.ends_with("Mesh") else "", nome]
		var c: Array = conta.get(k, [0, 0, 0, 0])
		var sombra := 1 if m.cast_shadow != GeometryInstance3D.SHADOW_CASTING_SETTING_OFF else 0
		c[0] += 1
		c[1] += tri
		c[2] += sombra
		c[3] += malha.get_surface_count()
		tot[0] += 1
		tot[1] += tri
		tot[2] += sombra
		tot[3] += malha.get_surface_count()
		conta[k] = c
	print("TOTAL malhas %d  triangulos %d  com sombra %d  superficies %d" % tot)
	for i in 2:
		var ks := conta.keys()
		ks.sort_custom(func(x: String, y: String) -> bool: return conta[x][1 if i == 0 else 3] > conta[y][1 if i == 0 else 3])
		print("--- por ", "triangulos" if i == 0 else "superficies")
		for k in ks.slice(0, 16):
			print("  n%-4d tri %-8d sombra %-4d sup %-4d %s" % (conta[k] + [k]))
	for l: Light3D in sc.find_children("*", "Light3D", true, false):
		if l.shadow_enabled and l.is_visible_in_tree():
			print("  luz com sombra ", l.get_class(), " ", l.get_path())
	get_tree().quit()
