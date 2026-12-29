## Gola e pescoço de perto, de frente, de lado, de costas e olhando para cima: res://tests/pescoco_shot.tscn -- <png> bicho[,bicho] [cabeca] --teste (cabeca = cabeça e chapéu inteiros)
extends Node3D
const Toon := preload("res://scripts/toon.gd")
const Chars := preload("res://scripts/characters.gd")


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var ids := Array(a[1].split(","))
	get_window().size = Vector2i(500, 500)
	get_viewport().mesh_lod_threshold = 0.0
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.45, 0.5, 0.6)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.65, 0.65, 0.65)
	add_child(we)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	var alto := a.size() > 2 and a[2] == "cabeca"
	cam.size = 0.92 if alto else 0.55
	add_child(cam)
	var sol := DirectionalLight3D.new()
	cam.add_child(sol)
	sol.rotation_degrees = Vector3(-35, 25, 0)
	var folha := Image.create(1600, 400 * ids.size(), false, Image.FORMAT_RGB8)
	for r in ids.size():
		var t := Toon.new()
		t.standing = true
		t.setup(Chars.by_id(ids[r]), 1)
		add_child(t)
		for f in 45:
			await get_tree().process_frame
		for k in 4:
			var ang: float = [0.0, 1.1, PI, 0.4][k]
			var m := t.ombro_mundo(0).lerp(t.ombro_mundo(1), 0.5) + Vector3(0, 0.3 if alto else 0.06, 0)
			cam.look_at_from_position(m + Vector3(sin(ang), -0.25 if k == 3 else 0.12, -cos(ang)) * 2.0, m)
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			var q := mini(im.get_width(), im.get_height())
			im = im.get_region(Rect2i((im.get_width() - q) / 2, (im.get_height() - q) / 2, q, q))
			im.resize(400, 400, Image.INTERPOLATE_LANCZOS)
			folha.blit_rect(im, Rect2i(0, 0, 400, 400), Vector2i(k * 400, r * 400))
		t.queue_free()
	folha.save_png(a[0])
	get_tree().quit()
