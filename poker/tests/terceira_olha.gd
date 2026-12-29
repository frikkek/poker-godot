## Item na mão em 3ª pessoa com a câmera em volta: o braço não pode seguir a câmera. res://tests/terceira_olha.tscn --teste -- <png> itens, [bicho]
extends Node



func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	reparent(get_tree().root)
	get_tree().current_scene = null
	var a := OS.get_cmdline_user_args()
	get_window().size = Vector2i(480, 480)
	get_tree().change_scene_to_file("res://scenes/lobby.tscn")
	await get_tree().scene_changed
	var L := get_tree().current_scene
	await get_tree().create_timer(1.0).timeout
	for n in L.npcs:
		n.set_physics_process(false)
		n.global_position = Vector3(0, 0.05, 60.0)
	for c in L.find_children("*", "CanvasLayer", true, false):
		c.visible = false
	var cam := Camera3D.new()
	cam.fov = 30
	L.add_child(cam)
	var ids := a[1].split(",", false)
	var folha := Image.create(480 * 5, 480 * ids.size(), false, Image.FORMAT_RGB8)
	cam.make_current()
	Settings.character = a[2] if a.size() > 2 else "guaxinim"
	L._veste()
	L._poe_vista(1)
	for r in ids.size():
		if ids[r] == "garrafa":
			L._equip("")
			L._hold(load("res://scripts/brinquedos.gd").model("dardo"))
		else:
			L._equip(ids[r])
		for v in 5:
			L.yaw = L.toon.rotation.y + [0.0, 1.4, 3.0, -1.4, 0.4][v]
			L.pitch = [0.0, -0.8, 0.0, 0.6, -1.0][v]
			await get_tree().create_timer(0.8).timeout
			var g: Transform3D = L.toon.global_transform.orthonormalized()
			cam.look_at_from_position(g * Vector3(1.0, 0.9, -2.2), g * Vector3(0, 0.6, 0))
			await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			im.resize(480, 480)
			folha.blit_rect(im, Rect2i(0, 0, 480, 480), Vector2i(v * 480, r * 480))
	folha.save_png(a[0])
	get_tree().quit()
