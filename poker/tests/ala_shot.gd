## Fotos do praça dos jogos: res://tests/ala_shot.tscn -- <base.png>   (4 cantos numa foto só) e o peso de cada vista
extends Node


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var l: Node3D = (load("res://scenes/lobby.tscn") as PackedScene).instantiate()
	add_child(l)
	await get_tree().create_timer(1.0).timeout
	var c := Camera3D.new()
	c.fov = 78
	add_child(c)
	c.make_current()
	for ui in l.find_children("*", "CanvasLayer", true, false):
		ui.visible = false
	l.player.position = Vector3(0.6, 0.05, -15.5)
	var folha := Image.create(1920, 1620, false, Image.FORMAT_RGB8)
	var k := 0
	for v in [[Vector3(0, 1.7, -6.5), Vector3(0, 2.0, -20)], [Vector3(0, 1.7, -14.5), Vector3(-9, 1.6, -22)], [Vector3(2.6, 1.7, -17.5), Vector3(11, 2.0, -21)],
			[Vector3(1.5, 1.7, -26.5), Vector3(-1.5, 2.0, -10)], [Vector3(13.2, 1.5, -15.4), Vector3(14.4, 1.5, -10)], [Vector3(-1.5, 1.7, -27), Vector3(-3.6, 1.3, -33)]]:
		c.look_at_from_position(v[0], v[1])
		await get_tree().create_timer(0.9).timeout
		await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image()
		im.resize(960, 540)
		im.convert(Image.FORMAT_RGB8)
		folha.blit_rect(im, Rect2i(0, 0, 960, 540), Vector2i(k % 2 * 960, k / 2 * 540))
		print("vista %d: %d fps, %d desenhos, %.2f mi de triângulos" % [k, Engine.get_frames_per_second(), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1e6])
		k += 1
	folha.save_png(a[0])
	get_tree().quit()
