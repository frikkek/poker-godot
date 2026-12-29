## Com "gestos" depois do png: cada bicho fazendo os gestos da mesa, com a cara que combina.
## Folha das mãos: uma linha por bicho, uma coluna por pose. Uso: res://tests/mao_shot.tscn -- <png> [bicho ...]
extends Node3D
const Toon := preload("res://scripts/toon.gd")
const Chars := preload("res://scripts/characters.gd")
const POSES := ["aberta", "solta", "punho", "paz", "joinha", "segura", "cartas", "mesa"]


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var ids: Array = Array(args.slice(1)).filter(func(q): return not str(q).begins_with("--")) if args.size() > 2 else ["guaxinim", "gata", "jonento", "coaxo", "galinha", "jacare", "preguica", "porco"]
	if "gestos" in ids:
		ids.erase("gestos")
		await _gestos(args[0], ids)
		return
	get_window().size = Vector2i(240 * POSES.size(), 240 * ids.size())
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
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 0.3
	add_child(cam)
	var folha := Image.create(240 * POSES.size(), 240 * ids.size(), false, Image.FORMAT_RGB8)
	for r in ids.size():
		for c in POSES.size():
			var t := Toon.new()
			t.standing = true
			t.setup(Chars.by_id(ids[r]), 1)
			add_child(t)
			var costas := c in [1, 7]
			for _f in 24:
				if POSES[c] == "joinha":   # como no jogo: o polegar para cima
					t.agarra(1, Vector3(0.45, 0.75, -0.3), Vector3(-0.57, 0, -0.82), Vector3(-0.82, 0, 0.57), POSES[c])
					await get_tree().process_frame
					continue
				t.agarra(1, Vector3(0.45, 0.75, -0.3), Vector3.UP if c != 7 else Vector3(0, 0.25, -1), Vector3.FORWARD if not costas else (Vector3.BACK if c == 1 else Vector3.DOWN), POSES[c])
				await get_tree().process_frame
			var m: Vector3 = t.palm(1)
			cam.look_at_from_position(m + Vector3(0.35, 0.3, -1.6) + Vector3.UP * 0.05, m + Vector3.UP * 0.05)
			if c == 7:
				cam.look_at_from_position(m + Vector3(0.3, 1.2, -1.0), m + Vector3.FORWARD * 0.04)
			await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			var q := mini(im.get_width(), im.get_height())
			im = im.get_region(Rect2i((im.get_width() - q) / 2, (im.get_height() - q) / 2, q, q))
			im.resize(240, 240, Image.INTERPOLATE_LANCZOS)
			folha.blit_rect(im, Rect2i(0, 0, 240, 240), Vector2i(c * 240, r * 240))
			t.queue_free()
	folha.save_png(args[0])
	get_tree().quit()


func _gestos(png: String, ids: Array) -> void:
	get_window().size = Vector2i(400, 400)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.45, 0.5, 0.6)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.7, 0.7, 0.75)
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 160, 0)
	add_child(sun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 0.95
	add_child(cam)
	var folha := Image.create(300 * 14, 300 * ids.size(), false, Image.FORMAT_RGB8)
	for r in ids.size():
		for c in 14:
			var t := Toon.new()
			t.standing = true
			t.setup(Chars.by_id(ids[r]), 1)
			add_child(t)
			for _f in 6:
				await get_tree().process_frame
			t.gesto(Toon.GESTOS_MAO[c], 9.0, t.global_position + Vector3(0.5, 1.1, -3))
			while t._gest_t < 0.95:
				await get_tree().process_frame
			var m: Vector3 = t.head.global_position + Vector3(0, 0.06, 0)
			cam.look_at_from_position(m + Vector3(0.5, 0.15, -1.6), m)
			await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			var q := mini(im.get_width(), im.get_height())
			im = im.get_region(Rect2i((im.get_width() - q) / 2, (im.get_height() - q) / 2, q, q))
			im.resize(300, 300, Image.INTERPOLATE_LANCZOS)
			folha.blit_rect(im, Rect2i(0, 0, 300, 300), Vector2i(c * 300, r * 300))
			t.queue_free()
	folha.save_png(png)
	get_tree().quit()
