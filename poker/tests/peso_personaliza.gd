## Quanto pesa a tela de personalizar em cada aba (ms por quadro), com janela e sozinho: res://tests/peso_personaliza.tscn --teste -- [png] [bicho]
extends Node


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	Settings.character = a[1] if a.size() > 1 else "gata"
	Settings.quality = 2
	var l: Node = (load("res://scenes/lobby.tscn") as PackedScene).instantiate()
	add_child(l)
	await get_tree().create_timer(4.0).timeout
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	print("PESO salao so: %.2f ms" % await _mede())
	l.abre_armario()
	var ed: Control = l.armario
	await get_tree().create_timer(1.0).timeout
	var pior := 0.0
	for aba in ["Boneco", "Cabeça", "Roupa"]:
		var t := Time.get_ticks_usec()
		ed._open_tab(aba)
		var abre := (Time.get_ticks_usec() - t) / 1000.0
		await get_tree().create_timer(1.2).timeout
		var ms: float = await _mede()
		pior = maxf(pior, ms)
		print("PESO aba %s: %.2f ms por quadro, abriu em %.0f ms" % [aba, ms, abre])
		if a.size() > 0 and a[0].ends_with(".png"):
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(a[0].replace(".png", "_%s.png" % aba.left(3)))
	get_tree().quit()


func _mede() -> float:
	var t := Time.get_ticks_usec()
	for i in 120:
		await get_tree().process_frame
	return (Time.get_ticks_usec() - t) / 120000.0
