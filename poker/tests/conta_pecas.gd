## Quantas peças (malhas) cada bicho desenha e quantas fazem sombra. headless res://tests/conta_pecas.tscn --teste -- [bichos,] [ver]
extends Node3D
const Toon := preload("res://scripts/toon.gd")
const Chars := preload("res://scripts/characters.gd")


func _ready() -> void:
	var a := Array(OS.get_cmdline_user_args()).filter(func(x): return x != "--teste")
	for id: String in (a[0].split(",", false) if a.size() > 0 else Chars.LIST.map(func(c): return c.id)):
		var t := Toon.new()
		t.standing = true
		t.setup(Chars.by_id(id), 1)
		add_child(t)
		for k in 60:
			await get_tree().process_frame
		var n := 0
		var sup := 0
		var som := 0
		var tam := {}
		for m: MeshInstance3D in t.find_children("*", "MeshInstance3D", true, false):
			if m.mesh == null or not m.is_visible_in_tree():
				continue
			n += 1
			sup += m.mesh.get_surface_count()
			som += m.mesh.get_surface_count() if m.cast_shadow != 0 else 0
			var d: float = (m.global_transform.basis.get_scale() * m.mesh.get_aabb().size).length()
			if a.size() > 1:
				print("   %.3f m  %d sup  sombra %d  %s" % [d, m.mesh.get_surface_count(), m.cast_shadow, t.get_path_to(m)])
			var f := "<4cm" if d < 0.04 else "<8cm" if d < 0.08 else "<14cm" if d < 0.14 else "maior"
			tam[f] = tam.get(f, 0) + m.mesh.get_surface_count()
		print("%-11s %3d peças, %3d superfícies, %3d com sombra  %s" % [id, n, sup, som, tam])
		t.queue_free()
	get_tree().quit()
