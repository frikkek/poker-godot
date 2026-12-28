## Peso de cada canto do salão e das mesas: ms de CPU e de placa por quadro, desenhos e triângulos. Uso (com janela): res://tests/fps_teste.tscn -- [lobby,main,...]
extends Node


func _ready() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var a := OS.get_cmdline_user_args()
	for tela in (a[0] if a.size() > 0 else "lobby").split(","):
		var sc: Node = (load("res://scenes/%s.tscn" % tela) as PackedScene).instantiate()
		add_child(sc)
		await get_tree().create_timer(3.0).timeout
		if tela == "lobby":
			var cantos := {"cassino": [Vector3(0, 0.05, 6), 0.0], "canto": [Vector3(-10, 0.05, -7), -2.4], "musica": [Vector3(14, 0.05, 2), -2.3], "cozinha": [Vector3(22, 0.05, 1), -2.3], "banheiro": [Vector3(23, 0.05, -3), -0.6], "faroeste": [Vector3(-6, 0.05, 10), PI], "fundos": [Vector3(3, 0.05, 10), -2.3], "disco": [Vector3(16.9, -3.15, 12.6), -1.9], "corredor": [Vector3(-7.5, 0.05, -10), -1.57], "sala_roleta": [Vector3(3, 0.05, -12.3), 0.0], "quintal": [Vector3(-20.5, 0.05, -10), 1.57], "quintal_volta": [Vector3(-34, 0.05, -14), -1.9]}
			for p in cantos:
				sc.player.global_position = cantos[p][0]
				sc.yaw = cantos[p][1]
				await get_tree().create_timer(0.7).timeout
				await _mede("lobby/" + str(p))
		else:
			if sc.has_method("_fill_bots"):
				sc._fill_bots()
			await get_tree().create_timer(1.0).timeout
			await _mede(tela)
		sc.queue_free()
		await get_tree().process_frame
	get_tree().quit()


func _mede(nome: String) -> void:
	var v := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(v, true)
	var t0 := Time.get_ticks_usec()
	var n := 0
	var gpu := 0.0
	var cpu := 0.0
	var proc := 0.0
	while Time.get_ticks_usec() - t0 < 1500000:
		await get_tree().process_frame
		n += 1
		gpu += RenderingServer.viewport_get_measured_render_time_gpu(v)
		cpu += RenderingServer.viewport_get_measured_render_time_cpu(v)
		proc += Performance.get_monitor(Performance.TIME_PROCESS) * 1000.0
	var q := (Time.get_ticks_usec() - t0) / 1000.0 / n
	print("%-16s %5.1f ms/quadro (%4d fps)  placa %5.1f  desenho-cpu %4.1f  scripts %4.1f  desenhos %5d  tri %7d" % [nome, q, 1000.0 / q, gpu / n, cpu / n, proc / n,
		Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)])
