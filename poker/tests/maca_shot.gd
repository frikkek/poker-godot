## Foto do dealer maçã de perto. Uso: Godot --path poker res://tests/maca_shot.tscn -- <arquivo.png> [fala]
extends Node3D


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.9, 0.9, 0.92)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.7, 0.7, 0.75)
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 25, 0)
	add_child(sun)
	for i in 2:
		var m: Node3D = load("res://scripts/maca.gd").new()
		add_child(m)
		m.position.x = i * 1.15 - 0.55
		m.rotation.y = PI - 0.55 * i
		m.olha = Vector3(i * 1.15 - 0.55, 1.3, 6)
		if args.size() > 1:
			m._abre = 1.0
			m._fala_t = 99.0
			m._dur = 99.0
			m._boca = PackedByteArray([255])
	var cam := Camera3D.new()
	cam.fov = 28
	add_child(cam)
	cam.position = Vector3(0, 1.0, 3.3)
	await get_tree().create_timer(1.5).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(args[0])
	get_tree().quit()
