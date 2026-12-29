extends Node3D
## Folha dos pés e da barra da calça: uma linha por bicho; parado, andando (4 momentos) e no pulo. Uso: pe_shot.tscn -- <png> bicho bicho ...
const Toon := preload("res://scripts/toon.gd")
const Chars := preload("res://scripts/characters.gd")
const L := 270

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var ids: Array = Array(args.slice(1)).filter(func(q): return not str(q).begins_with("--"))
	get_window().size = Vector2i(L, L)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.45, 0.5, 0.6)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.65, 0.65, 0.7)
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 150, 0)
	add_child(sun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 0.52
	add_child(cam)
	var folha := Image.create(L * 7, L * ids.size(), false, Image.FORMAT_RGB8)
	for r in ids.size():
		var t := Toon.new()
		t.standing = true
		t.setup(Chars.by_id(ids[r]), 1)
		add_child(t)
		for f in 30:
			await get_tree().process_frame
		for c in 7:
			if c >= 2:
				for f in 11:
					t.position.z -= 0.03
					if c == 6:
						t.position.y = 0.4 * (f + 1) / 11.0
					await get_tree().process_frame
			var o := t.position + Vector3(0, 0.19, 0)
			cam.look_at_from_position(o + (Vector3(0.7, 0.35, -2) if c == 0 else Vector3(2, 0.35, -0.5 if c % 2 == 1 else 0.9)), o)
			await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			im.resize(L, L, Image.INTERPOLATE_LANCZOS)
			folha.blit_rect(im, Rect2i(0, 0, L, L), Vector2i(c * L, r * L))
		t.queue_free()
	folha.save_png(args[0])
	get_tree().quit()
