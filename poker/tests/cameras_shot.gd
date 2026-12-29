## As três câmeras do salão (linhas: olhos, ombro, centralizada) em seis situações: reto, para baixo, para cima, de costas na parede, de cara na parede, sentado no sofá.
## res://tests/cameras_shot.tscn --teste -- <png> [bicho]
extends Node


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	reparent(get_tree().root)
	get_tree().current_scene = null
	var a := OS.get_cmdline_user_args()
	get_window().size = Vector2i(640, 360)
	Settings.character = a[1] if a.size() > 1 else "guaxinim"
	get_tree().change_scene_to_file("res://scenes/lobby.tscn")
	await get_tree().scene_changed
	var L := get_tree().current_scene
	await get_tree().create_timer(1.0).timeout
	var aqui: Vector3 = L.player.global_position
	var folha := Image.create(480 * 6, 270 * 3, false, Image.FORMAT_RGB8)
	# acha uma parede reta à volta
	var q := PhysicsRayQueryParameters3D.create(aqui + Vector3(0, 1, 0), aqui + Vector3(-60, 1, 0))
	q.exclude = [L.player.get_rid()]
	var r: Dictionary = L.get_world_3d().direct_space_state.intersect_ray(q)
	var parede: Vector3 = r.position + Vector3(0.45, -1, 0) if not r.is_empty() else aqui
	print("parede ", r.get("position"), " ", r.get("collider"))
	for c in 6:
		if c == 5:
			for s in L.seats:
				if not s.table and s.who == null and not s.has("piano") and not s.has("deita"):
					L._toggle_sit(s)
					break
		for v in 3:
			L._poe_vista(v)
			if c != 5:
				L.player.global_position = parede if c in [3, 4] else aqui
				L.yaw = {3: -PI / 2, 4: PI / 2}.get(c, 0.0)
			L.pitch = [0.0, -1.1, 0.9, 0.0, 0.0, -0.2][c]
			await get_tree().create_timer(1.0).timeout
			print(c, " ", v, " cabe %.2f" % [L.spring.get_hit_length()], " pivo ", L.cam_pivot.global_position, " cam ", L.camera.global_position)
			await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			im.resize(480, 270)
			folha.blit_rect(im, Rect2i(0, 0, 480, 270), Vector2i(c * 480, v * 270))
	folha.save_png(a[0])
	get_tree().quit()
