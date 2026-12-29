## Corpo inteiro de frente, de lado, de costas e em três quartos: res://tests/corpo_todo_shot.tscn -- <png> bicho[,bicho] [--grande]
extends Node3D
const Toon := preload("res://scripts/toon.gd")
const Chars := preload("res://scripts/characters.gd")


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var ids := Array(a[1].split(",", false))
	var L := 900 if "--grande" in a else 400
	get_window().size = Vector2i(L, L) if L > 400 else Vector2i(500, 500)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.45, 0.5, 0.6)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.65, 0.65, 0.65)
	add_child(we)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 1.35
	add_child(cam)
	var sol := DirectionalLight3D.new()
	cam.add_child(sol)
	sol.rotation_degrees = Vector3(-35, 25, 0)
	var folha := Image.create(4 * L, L * ids.size(), false, Image.FORMAT_RGB8)
	for r in ids.size():
		var t := Toon.new()
		t.standing = true
		t.setup(Chars.by_id(ids[r]), 1)
		add_child(t)
		for f in 110:   # tempo do rabo e da roupa assentarem
			await get_tree().process_frame
		for k in 4:
			var ang: float = [0.0, 1.35, PI, 0.6][k]
			var m := t.global_position + Vector3(0, t.ombro_mundo(0).y - t.global_position.y - 0.1, 0)
			cam.look_at_from_position(m + Vector3(sin(ang), 0.15, -cos(ang)) * 2.0, m)
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			var q := mini(im.get_width(), im.get_height())
			im = im.get_region(Rect2i((im.get_width() - q) / 2, (im.get_height() - q) / 2, q, q))
			im.resize(L, L, Image.INTERPOLATE_LANCZOS)
			folha.blit_rect(im, Rect2i(0, 0, L, L), Vector2i(k * L, r * L))
		t.queue_free()
	folha.save_png(a[0])
	get_tree().quit()
