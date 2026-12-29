## Celular na mão, em 3ª pessoa (de frente e do lado) e na minha visão. res://tests/celular_shot.tscn --teste -- <png> bichos,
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
	var folha := Image.create(480 * 4, 480 * ids.size(), false, Image.FORMAT_RGB8)
	for r in ids.size():
		Settings.character = ids[r]
		L._equip("")
		L._veste()
		L._equip("celular")
		for v in [3, 0, 1, 2]:
			L._poe_vista(1 if v < 3 else 0)
			await get_tree().create_timer(0.7).timeout
			var t: Node3D = L.toon
			var g: Transform3D = t.global_transform.orthonormalized()
			if v < 3:
				var alvo: Vector3 = t.palm(1) if v > 0 else g * Vector3(0, 0.8, 0)
				cam.look_at_from_position(alvo + g.basis * [Vector3(0.7, 0.35, -2.6), Vector3(0.25, 0.4, -0.75), Vector3(-0.75, 0.25, -0.35)][v], alvo)
				cam.make_current()
			else:
				L.camera.make_current()
			await get_tree().create_timer(0.15).timeout
			await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			var q := mini(im.get_width(), im.get_height())
			im = im.get_region(Rect2i((im.get_width() - q) / 2, (im.get_height() - q) / 2, q, q))
			im.resize(480, 480)
			folha.blit_rect(im, Rect2i(0, 0, 480, 480), Vector2i(v * 480, r * 480))
	folha.save_png(a[0])
	get_tree().quit()
