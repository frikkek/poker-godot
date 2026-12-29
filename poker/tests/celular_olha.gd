## Celular na minha visão com a câmera descendo e subindo (5 inclinações). res://tests/celular_olha.tscn --teste -- <png> bichos,
## Base: celular_shot. Em 3ª pessoa (de frente e do lado) e na minha visão. res://tests/celular_shot.tscn --teste -- <png> bichos,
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
	for r in ids.size():
		Settings.character = ids[r]
		L._equip("")
		L._veste()
		L._equip("celular")
		L._poe_vista(0)
		L.camera.make_current()
		for v in 5:
			for q in 40:
				L.pitch = [-1.3, -0.7, -0.15, 0.4, 0.95][v]
				if q > 30:   # e girando enquanto olha: a mão não pode ficar para trás
					L.yaw += 0.05
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			im.resize(480, 480)
			folha.blit_rect(im, Rect2i(0, 0, 480, 480), Vector2i(v * 480, r * 480))
	folha.save_png(a[0])
	get_tree().quit()
