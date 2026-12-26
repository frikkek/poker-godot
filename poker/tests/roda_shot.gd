## Foto da roda de perto em vários momentos do giro. Uso: Godot --path poker res://tests/roda_shot.tscn -- <png> [numero]
extends Node3D


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var roda: Node3D = preload("res://scripts/roulette/roda.gd").new()
	add_child(roda)
	var l := DirectionalLight3D.new()
	l.rotation = Vector3(-1.0, 0.5, 0)
	l.shadow_enabled = true
	add_child(l)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.1, 0.3, 0.15)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE
	env.environment.ambient_light_energy = 0.5
	add_child(env)
	var cam := Camera3D.new()
	add_child(cam)
	cam.fov = 40
	cam.look_at_from_position(Vector3(0, 1.1, 0.75), Vector3(0, 0.03, 0.02))
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED)
	DisplayServer.window_set_size(Vector2i(700, 560))
	await get_tree().create_timer(0.3).timeout
	roda.spin_to(int(args[1]) if args.size() > 1 else 17)
	var sheet := Image.create(1400, 1120, false, Image.FORMAT_RGB8)
	var times := [2.0, 4.3, 4.75, 7.0]
	for k in 4:
		while roda.t < minf(times[k], 6.1):
			await get_tree().process_frame
		if k == 3:
			cam.global_position = roda.ball.global_position * Vector3(1.9, 0, 1.9) + Vector3(0, 0.42, 0)
			cam.look_at(roda.ball.global_position)
			for _f in 4:
				await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		im.resize(700, 560)
		sheet.blit_rect(im, Rect2i(0, 0, 700, 560), Vector2i(k % 2 * 700, k / 2 * 560))
	sheet.save_png(args[0])
	get_tree().quit()
