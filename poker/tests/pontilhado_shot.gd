## Os filtros de imagem (nenhum, cinema, TV, quadrinho, noir) com pontilhado leve, na mesma cena, e quanto a placa gasta. res://tests/pontilhado_shot.tscn --teste -- <png> <lobby|main|arena>
extends Node


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	reparent(get_tree().root)
	get_tree().current_scene = null
	var a := OS.get_cmdline_user_args()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	get_window().size = Vector2i(1920, 1080)
	get_tree().change_scene_to_file("res://scenes/%s.tscn" % a[1])
	await get_tree().scene_changed
	var c := get_tree().current_scene
	await get_tree().create_timer(1.0).timeout
	if a[1] == "main":
		await get_tree().create_timer(4.0).timeout
	var v := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(v, true)
	var folha := Image.create(1920, 1080 * 5, false, Image.FORMAT_RGB8)
	for volta in 2:
		for n in 5:
			Settings.filtro_imagem = n
			Settings._aplica_pontilhado()
			await get_tree().create_timer(0.4).timeout
			var g := 0.0
			for _i in 120:
				await get_tree().process_frame
				g += RenderingServer.viewport_get_measured_render_time_gpu(v)
			print("nivel %d: placa %.2f ms, quadro %.2f ms" % [n, g / 120, 1000.0 / maxf(Engine.get_frames_per_second(), 1)])
			if volta == 0:
				await RenderingServer.frame_post_draw
				var im := get_viewport().get_texture().get_image()
				im.convert(Image.FORMAT_RGB8)
				im.resize(1920, 1080)
				folha.blit_rect(im, Rect2i(0, 0, 1920, 1080), Vector2i(0, n * 1080))
	folha.save_png(a[0])
	get_tree().quit()
