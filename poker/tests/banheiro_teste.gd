## Mede a travada ao entrar num lugar da casa pela primeira vez (com janela): res://tests/banheiro_teste.tscn -- [sala,sala...]
extends Node


func _ready() -> void:
	_run.call_deferred()


func _comp() -> int:
	var n := 0.0
	for k in [Performance.PIPELINE_COMPILATIONS_MESH, Performance.PIPELINE_COMPILATIONS_SURFACE, Performance.PIPELINE_COMPILATIONS_DRAW, Performance.PIPELINE_COMPILATIONS_SPECIALIZATION, Performance.PIPELINE_COMPILATIONS_CANVAS]:
		n += Performance.get_monitor(k)
	return int(n)


func _run() -> void:
	reparent(get_tree().root)
	get_tree().current_scene = null
	get_tree().change_scene_to_file("res://scenes/lobby.tscn")
	await get_tree().scene_changed
	var l := get_tree().current_scene
	await get_tree().create_timer(8.0).timeout
	var a := OS.get_cmdline_user_args()
	for s in (a[0].split(",") if a.size() > 0 else PackedStringArray(["banheiro", "cozinha", "quarto1"])):
		if not l.casa.SALAS.has(s):
			print("sem sala ", s, " em ", l.casa.SALAS.keys())
			continue
		var c := _comp()
		var r: Rect2 = l.casa.SALAS[s][0]
		l.player.global_position = Vector3(r.get_center().x, 0.05, r.get_center().y)
		l.yaw = PI / 2
		var pior := 0.0
		var soma := 0.0
		var t := Time.get_ticks_usec()
		for k in 60:
			await get_tree().process_frame
			var n := Time.get_ticks_usec()
			pior = maxf(pior, (n - t) / 1000.0)
			if n - t > 25000:
				soma += (n - t) / 1000.0
			t = n
			l.yaw += TAU / 60
		print("SALA %-10s pior quadro %5.0f ms, travado %5.0f ms, sombreadores +%d" % [s, pior, soma, _comp() - c])
	get_tree().quit()
