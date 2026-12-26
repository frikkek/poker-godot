## Folha dos corpos: todos os bichos em pé e sentados, de frente, 3/4 e de lado.
## Uso: Godot --path poker res://tests/corpo_shot.tscn -- <arquivo.png>
extends Node3D
const Toon := preload("res://scripts/toon.gd")
const Chars := preload("res://scripts/characters.gd")


func _ready() -> void:
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.45, 0.5, 0.6)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.55, 0.55, 0.6)
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 30, 0)
	add_child(sun)
	var ids: Array = Chars.LIST.map(func(c): return c.id)
	for i in ids.size():
		for r in 3:
			var t := Toon.new()
			t.standing = r < 2
			t.setup(Chars.by_id(ids[i]), 1)
			add_child(t)
			t.position = Vector3((i - (ids.size() - 1) / 2.0) * 0.72, -r * 1.36 + (0.0 if r < 2 else -0.05), 0)
			t.rotation.y = [PI, PI - 1.0, PI - 0.35][r]
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 4.3
	cam.position = Vector3(0, -0.95, 6)
	add_child(cam)
	for _f in 30:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
	get_tree().quit()
