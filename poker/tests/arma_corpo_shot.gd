## Revólver e escopeta na mão, visto de fora (lado, 3/4 e frente), para ver o braço. res://tests/arma_corpo_shot.tscn --teste -- <png> bichos, [arma|nada] [roupa]
extends Node3D
const Toon := preload("res://scripts/toon.gd")
const Chars := preload("res://scripts/characters.gd")
const ArmaMao := preload("res://scripts/arma_mao.gd")
const L := 400


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var ids := a[1].split(",", false)
	get_window().size = Vector2i(L * 3, L)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.45, 0.5, 0.62)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color.WHITE
	env.environment.ambient_light_energy = 0.6
	add_child(env)
	var sol := DirectionalLight3D.new()
	sol.rotation = Vector3(-0.8, -0.6, 0)
	add_child(sol)
	var cols := 3
	var folha := Image.create(L * cols, L * ids.size(), false, Image.FORMAT_RGB8)
	get_window().size = Vector2i(L, L)
	var cam := Camera3D.new()
	cam.fov = 22
	add_child(cam)
	cam.make_current()
	for r in ids.size():
		var t: Node3D = Toon.new()
		t.standing = true
		var look: Dictionary = Chars.by_id(ids[r]).duplicate()
		if a.size() > 3:
			look["roupa"] = a[3]
		t.setup(look, 1)
		t.scale = Vector3.ONE * Toon.EM_PE
		add_child(t)
		var g: Node3D = ArmaMao.nova(t, a[2]) if a.size() > 2 and a[2] != "nada" else Node3D.new()
		await get_tree().create_timer(1.3).timeout
		for v in cols:
			var de: Vector3 = [Vector3(3.6, 1.0, -0.25), Vector3(2.3, 1.1, -2.9), Vector3(0.0, 1.0, -3.7)][v]
			cam.look_at_from_position(de, Vector3(0, 0.8, -0.22 if v == 0 else 0.0))
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			im.resize(L, L)
			folha.blit_rect(im, Rect2i(0, 0, L, L), Vector2i(v * L, r * L))
		g.queue_free()
		t.queue_free()
	folha.save_png(a[0])
	get_tree().quit()
