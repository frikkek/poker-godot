## Sentados na cadeira do salão, de frente, 3/4 e lado. res://tests/senta_shot.tscn --teste -- <png> bichos, [movel]
extends Node3D
const Toon := preload("res://scripts/toon.gd")
const Chars := preload("res://scripts/characters.gd")
const Medidas := preload("res://scripts/medidas.gd")
const L := 300


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var ids := a[1].split(",", false)
	var movel := a[2] if a.size() > 2 else "cadeira"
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
	var m: Node3D = (load(Medidas.arquivo(movel)) as PackedScene).instantiate()
	m.rotation.y = PI
	add_child(m)
	var cam := Camera3D.new()
	cam.fov = 26
	add_child(cam)
	var giros := [0.25, 0.9, 1.57]
	var folha := Image.create(L * 6, L * ceili(ids.size() / 2.0), false, Image.FORMAT_RGB8)
	for r in ids.size():
		var t := Toon.new()
		t.standing = true
		t.setup(Chars.by_id(ids[r]), 1)
		t.scale = Vector3.ONE * 1.25
		t.position = Vector3(0, Medidas.ASSENTO - 0.4, -float(Medidas.FRENTE.get(movel, 0.0)))
		t.sitting = true
		add_child(t)
		await get_tree().create_timer(0.9).timeout
		for c in 3:
			var o := Vector3(0, 0.62, -0.15)
			cam.look_at_from_position(o + Vector3(sin(giros[c]) * 3.0, 0.5, -cos(giros[c]) * 3.0), o)
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			var q := mini(im.get_width(), im.get_height())
			im = im.get_region(Rect2i((im.get_width() - q) / 2, (im.get_height() - q) / 2, q, q))
			im.resize(L, L, Image.INTERPOLATE_LANCZOS)
			folha.blit_rect(im, Rect2i(0, 0, L, L), Vector2i((r % 2 * 3 + c) * L, r / 2 * L))
		t.queue_free()
	folha.save_png(a[0])
	get_tree().quit()
