## Fumaça do cigarro, do charuto e do cachimbo de perto: res://tests/fumaca_shot.tscn --teste -- <png> [bicho]
extends Node3D


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	get_window().size = Vector2i(600, 600)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.17, 0.1, 0.09)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.75, 0.7, 0.7)
	add_child(we)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-35, 150, 0)
	add_child(sol)
	var cam := Camera3D.new()
	cam.fov = 26
	add_child(cam)
	cam.look_at_from_position(Vector3(1.15, 1.1, -1.75), Vector3(0.0, 1.06, -0.16))
	var folha := Image.create(1800, 600, false, Image.FORMAT_RGB8)
	var k := 0
	for boca in ["cigarro", "charuto", "cachimbo"]:
		var t: Node3D = preload("res://scripts/toon.gd").new()
		t.standing = true
		var c := preload("res://scripts/characters.gd")
		t.setup(c.by_id(c.key_of({"id": a[1] if a.size() > 1 else "guaxinim", "hat": "nada", "boca": boca})), 1)
		add_child(t)
		await get_tree().create_timer(5.0).timeout
		await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		im.resize(600, 600)
		folha.blit_rect(im, Rect2i(0, 0, 600, 600), Vector2i(k * 600, 0))
		k += 1
		t.queue_free()
	folha.save_png(a[0])
	get_tree().quit()
