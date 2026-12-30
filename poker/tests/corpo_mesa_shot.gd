## O mesmo bicho sentado no salão (esquerda) e na mesa (direita), na mesma escala, de frente e de lado. res://tests/corpo_mesa_shot.tscn --teste -- <png> bichos, [gesto da mesa]
extends Node3D
const Toon := preload("res://scripts/toon.gd")
const Chars := preload("res://scripts/characters.gd")
const Medidas := preload("res://scripts/medidas.gd")
const L := 400


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var ids := a[1].split(",", false)
	get_window().size = Vector2i(L, L)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.45, 0.5, 0.6)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.6, 0.6, 0.65)
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 150, 0)
	add_child(sun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 1.7
	add_child(cam)
	var folha := Image.create(L * 4, L * ids.size(), false, Image.FORMAT_RGB8)
	for r in ids.size():
		for m in 2:
			var t := Toon.new()
			t.standing = m == 0
			t.setup(Chars.by_id(ids[r]), 1)
			if m == 0:
				t.scale = Vector3.ONE * Toon.EM_PE
				t.sitting = true
			add_child(t)
			if m == 1 and a.size() > 2:
				t.gesto(a[2], 9.0)
			await get_tree().create_timer(0.8).timeout
			var q: Vector3 = t.body.global_position
			if r == 0:
				print("corpo ", m, " quadril ", q, " ombro ", t.ombro_mundo(1), " cabeca ", t.head.global_position)
			for v in 2:
				var o := Vector3(0, q.y + 0.35, -0.1)
				cam.look_at_from_position(o + (Vector3(0.6, 0.2, -3) if v == 0 else Vector3(3, 0.2, -0.3)), o)
				await RenderingServer.frame_post_draw
				await RenderingServer.frame_post_draw
				var im := get_viewport().get_texture().get_image()
				im.convert(Image.FORMAT_RGB8)
				im.resize(L, L, Image.INTERPOLATE_LANCZOS)
				folha.blit_rect(im, Rect2i(0, 0, L, L), Vector2i((v * 2 + m) * L, r * L))
			t.queue_free()
	folha.save_png(a[0])
	get_tree().quit()
