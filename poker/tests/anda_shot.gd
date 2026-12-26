## Folha do passo: cada linha um bicho andando (de lado), 10 momentos do passo. Uso: res://tests/anda_shot.tscn -- <png>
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
	var linhas := [["jacare", 3.0], ["gata", 1.6], ["jonento", 3.0], ["preguica", 1.6]]
	for r in 4:
		for c in 10:
			var t := Toon.new()
			t.standing = true
			t.setup(Chars.by_id(linhas[r][0]), 1)
			add_child(t)
			t.position = Vector3(c * 0.82 - 3.7, -r * 1.15, 0)
			t.rotation.y = -PI / 2 if r % 2 == 0 else PI - 0.6
			t.walk_speed = linhas[r][1]
			t.set_process(false)
			t._phase = 0.0
			var w: float = 5.0 + t.walk_speed * 2.6
			for f in int((2.0 + c / 10.0) * TAU / w * 120.0):
				t._process(1.0 / 120.0)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 4.75
	cam.position = Vector3(0, -1.2, 6)
	add_child(cam)
	for _f in 6:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
	get_tree().quit()
