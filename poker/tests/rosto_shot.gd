## Só a cabeça, grande: frente, 3/4, lado, olhando de cima e boca aberta. res://tests/rosto_shot.tscn --teste -- <png> bichos,
extends Node3D
const Toon := preload("res://scripts/toon.gd")
const Chars := preload("res://scripts/characters.gd")
const L := 480


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var ids := a[1].split(",", false)
	get_window().size = Vector2i(L, L)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.45, 0.5, 0.6)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.65, 0.65, 0.7)
	add_child(we)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-35, 200, 0)
	add_child(sol)
	var cam := Camera3D.new()
	cam.fov = 20
	add_child(cam)
	var folha := Image.create(L * 5, L * ids.size(), false, Image.FORMAT_RGB8)
	for r in ids.size():
		var t: Node3D = Toon.new()
		t.standing = true
		t.setup(Chars.by_id(ids[r]), 1)
		add_child(t)
		for v in 5:
			for q in 25:
				await get_tree().process_frame
			if v == 4:
				t.set_process(false)
				t._abre = 1.0
				t._aplica_boca()
			var c: Vector3 = t.head.global_transform * Vector3(0, 0.24, -0.04)
			cam.look_at_from_position(c + [Vector3(0, 0.02, -1.75), Vector3(1.1, 0.08, -1.35), Vector3(1.75, 0.02, 0), Vector3(-0.7, 0.9, -1.3), Vector3(0.6, -0.1, -1.6)][v], c)
			await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			var q := mini(im.get_width(), im.get_height())   # a janela pode não ficar quadrada: corta em vez de espremer
			im = im.get_region(Rect2i((im.get_width() - q) / 2, (im.get_height() - q) / 2, q, q))
			im.resize(L, L)
			folha.blit_rect(im, Rect2i(0, 0, L, L), Vector2i(v * L, r * L))
		t.queue_free()
	folha.save_png(a[0])
	get_tree().quit()
