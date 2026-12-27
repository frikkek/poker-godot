## Emote andando (as pernas dão os passos) e gesto ou emote na selfie. res://tests/emote_anda_shot.tscn -- anda|selfie <png>
extends Node3D
const Toon := preload("res://scripts/toon.gd")
const Chars := preload("res://scripts/characters.gd")


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	if a[0] == "selfie":
		_selfie.call_deferred(a[1])
		return
	get_window().size = Vector2i(1600, 900)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.45, 0.5, 0.6)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color.WHITE
	add_child(we)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 4.7
	add_child(cam)
	cam.look_at_from_position(Vector3(-4, 1.2, -2.6), Vector3(0, 0.62, 0))
	var ts: Array = []
	var em := ["samba", "macarena", "palmas", "galinha", "robo", "acenar", "twist"]
	for k in em.size():
		var t := Toon.new()
		t.standing = true
		t.setup(Chars.by_id(["guaxinim", "gata", "porco", "jacare", "coelho", "pato", "bruna"][k]), 1)
		add_child(t)
		t.position = cam.global_basis.x * (k - 3) * 1.12
		t.play_emote(em[k])
		t.walk_speed = 2.6
		ts.append(t)
	var folha := Image.create(1600, 1020, false, Image.FORMAT_RGB8)
	for k in 3:
		await get_tree().create_timer(0.55).timeout
		await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		im.resize(1600, 900)
		folha.blit_rect(im, Rect2i(0, 280, 1600, 340), Vector2i(0, k * 340))
	folha.save_png(a[1])
	print("dançando ainda: ", ts.map(func(t): return t.emote))
	get_tree().quit()


func _selfie(png: String) -> void:
	reparent(get_tree().root)
	get_tree().current_scene = null
	get_tree().change_scene_to_file("res://scenes/lobby.tscn")
	await get_tree().scene_changed
	var l := get_tree().current_scene
	await get_tree().create_timer(1.0).timeout
	l.player.global_position = Vector3(3, 0.1, 4)
	l._equip("celular")
	l.cel._vai("camera")
	l.cel.foto.selfie = true
	await get_tree().create_timer(1.0).timeout
	var folha := Image.create(480 * 4, 532, false, Image.FORMAT_RGB8)
	for k in 4:
		var g: String = ["paz", "joinha", "samba", "comemorar"][k]
		if k < 2:
			l._gesto_mao(l.toon, g)
		else:
			l.toon.play_emote(g)
		await get_tree().create_timer(0.9).timeout
		await RenderingServer.frame_post_draw
		var im: Image = l.cel.foto.vp.get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		folha.blit_rect(im, Rect2i(0, 0, 480, 532), Vector2i(k * 480, 0))
	folha.save_png(png)
	get_tree().quit()
