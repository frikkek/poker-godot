## Costureira de trás em 5 tiros seguidos: a rodela tem de girar no próprio plano. res://tests/volante_shot.tscn --teste -- <png>
extends Node3D


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	get_window().size = Vector2i(420, 420)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.5, 0.52, 0.58)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.8, 0.8, 0.8)
	add_child(we)
	var m: Node3D = (load("res://assets/models/arma_costureira.glb") as PackedScene).instantiate()
	add_child(m)
	var cam := Camera3D.new()
	cam.fov = 28
	add_child(cam)
	cam.look_at_from_position(Vector3(0.12, 0.22, 0.55), Vector3(0, 0.09, 0.08))
	var folha := Image.create(2100, 420, false, Image.FORMAT_RGB8)
	var v := m.find_child("*Volante*", true, false) as Node3D
	print("volante: ", v, " ", v.rotation if v != null else null)
	for k in 5:
		await get_tree().create_timer(0.15).timeout
		await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		im.resize(420, 420)
		folha.blit_rect(im, Rect2i(0, 0, 420, 420), Vector2i(k * 420, 0))
		v.rotation.z -= 0.9
	folha.save_png(a[0])
	get_tree().quit()
