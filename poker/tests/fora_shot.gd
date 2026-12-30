## A mesa de jogo vista de fora, com os bichos sentados: res://tests/fora_shot.tscn --teste -- <base.png> main|blackjack|roulette|cartada|domino|donos|pavio
## Quatro fotos numa folha: por cima do ombro, de lado na altura da cadeira, por trás de uma cadeira e do alto.
extends Node


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	reparent(get_tree().root)
	get_tree().current_scene = null
	var a := OS.get_cmdline_user_args()
	get_tree().change_scene_to_file("res://scenes/%s.tscn" % a[1])
	await get_tree().scene_changed
	var S := get_tree().current_scene
	await get_tree().create_timer(1.0).timeout
	for i in 7:
		if S.has_method("_add_bot"):
			S._add_bot()
	await get_tree().create_timer(2.0).timeout
	for q in S.find_children("*", "CanvasLayer", true, false):
		q.visible = false
	for q in S.get_children():
		if q is CanvasItem:
			q.visible = false
	var mundo: Node = S.world if "world" in S else S
	var cam := Camera3D.new()
	cam.fov = 50
	mundo.add_child(cam)
	var folha := Image.create(1920, 1080, false, Image.FORMAT_RGB8)
	var vistas := [[Vector3(2.3, 1.75, 2.0), Vector3(0, 0.55, 0)], [Vector3(2.9, 0.75, 0.4), Vector3(0.6, 0.6, -0.2)], [Vector3(-1.3, 1.0, 2.9), Vector3(-0.3, 0.6, 0)], [Vector3(0.01, 2.6, 0.9), Vector3(0, 0.6, 0)]]
	S.process_mode = Node.PROCESS_MODE_DISABLED
	for i in 4:
		cam.look_at_from_position(vistas[i][0], vistas[i][1])
		cam.make_current()
		await RenderingServer.frame_post_draw
		cam.make_current()
		await RenderingServer.frame_post_draw
		var im: Image = cam.get_viewport().get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		im.resize(960, 540, Image.INTERPOLATE_LANCZOS)
		folha.blit_rect(im, Rect2i(0, 0, 960, 540), Vector2i(i % 2 * 960, i / 2 * 540))
	folha.save_png(a[0])
	# de perto: as mãos de dois bichos, rente ao tampo (<base>_maos.png)
	var maos := Image.create(1920, 540, false, Image.FORMAT_RGB8)
	var quem: Array = S.find_children("*", "Node3D", true, false).filter(func(n): return n.get_script() == preload("res://scripts/toon.gd") and n.is_visible_in_tree() and not n.mesa.is_empty() and n.arm_pivots.size() > 1)
	cam.fov = 32
	for i in mini(2, quem.size()):
		var t: Node3D = quem[quem.size() - 1 - i]
		var c: Vector3 = (t.centro_mao(0) + t.centro_mao(1)) * 0.5
		var b := t.global_basis.orthonormalized()
		cam.look_at_from_position(c - b.z * 0.75 + b.x * 0.45 + Vector3.UP * 0.28, c)
		for k in 2:
			cam.make_current()
			await RenderingServer.frame_post_draw
		var im: Image = cam.get_viewport().get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		im.resize(960, 540, Image.INTERPOLATE_LANCZOS)
		maos.blit_rect(im, Rect2i(0, 0, 960, 540), Vector2i(i * 960, 0))
	maos.save_png(a[0].get_basename() + "_maos.png")
	get_tree().quit()
