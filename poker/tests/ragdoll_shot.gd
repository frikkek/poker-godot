## Emote "Boneco mole": um bicho no salão e um sentado à mesa; confere que cai, levanta e volta. res://tests/ragdoll_shot.tscn -- <png>
extends Node3D
const Toon := preload("res://scripts/toon.gd")
const Chars := preload("res://scripts/characters.gd")


func _ready() -> void:
	get_window().size = Vector2i(640, 360)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.45, 0.5, 0.6)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color.WHITE
	add_child(we)
	var cam := Camera3D.new()
	add_child(cam)
	cam.look_at_from_position(Vector3(0.4, 1.3, -4.2), Vector3(0.4, 0.4, 0))
	var a := Toon.new()
	a.standing = true
	a.setup(Chars.by_id("guaxinim"), 1)
	add_child(a)
	var b := Toon.new()
	b.setup(Chars.by_id("jacare"), 1)
	add_child(b)
	b.position = Vector3(1.6, 0, 0)
	await get_tree().create_timer(0.5).timeout
	a.play_emote("ragdoll")
	b.emote_na_mesa("ragdoll")
	var folha := Image.create(1920, 720, false, Image.FORMAT_RGB8)
	var caiu := false
	var menor := 9.0
	for k in 6:
		await get_tree().create_timer(0.75).timeout
		caiu = caiu or a.mole != null
		menor = minf(menor, a.head.global_position.y)
		await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		im.resize(640, 360)
		folha.blit_rect(im, Rect2i(0, 0, 640, 360), Vector2i(k % 3 * 640, k / 3 * 360))
	folha.save_png(OS.get_cmdline_user_args()[0])
	var ok: bool = caiu and menor < 0.5 and a.mole == null and b.duble == null and b.body.visible
	print("OK  ragdoll" if ok else "FALHA ragdoll: caiu %s, cabeça %.2f, dublê %s" % [caiu, menor, b.duble])
	get_tree().quit(0 if ok else 1)
