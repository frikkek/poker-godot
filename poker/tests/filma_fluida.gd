extends "res://scripts/lobby.gd"
## Filmadora sem engasgo: mede o peso de cada quadro (sem ela, no visor e gravando) e se a mão fica grudada nela ao virar a câmera.
## Com janela: --position -4000,-4000 --audio-driver Dummy --disable-vsync --path poker res://tests/filma_fluida.tscn
func _ready() -> void:
	await super()
	Engine.max_fps = 0
	_roda.call_deferred()


func _mede(nome: String, secs: float) -> void:
	var rid := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	var t0 := Time.get_ticks_usec()
	var ant := t0
	var l: Array = []
	var desv := PackedVector3Array()
	var k := 0
	while Time.get_ticks_usec() - t0 < secs * 1e6:
		k += 1
		var t := (Time.get_ticks_usec() - t0) / 1e6
		yaw = sin(t * 3.0) * 1.3
		pitch = -0.05 + sin(t * 1.7) * 0.15
		await RenderingServer.frame_post_draw
		var a := Time.get_ticks_usec()
		l.append((a - ant) / 1000.0)
		ant = a
		var no: Node3D = filma.vista if item == "filmadora" else null
		if no != null and k > 60:
			desv.append(no.global_transform.affine_inverse() * toon.centro_mao(1))
	l.sort()
	var soma := 0.0
	for x in l:
		soma += x
	var esp := ""
	if desv.size() > 5:
		var m := Vector3.ZERO
		for d in desv:
			m += d / desv.size()
		var pior := 0.0
		var pulo := 0.0
		for i in desv.size():
			pior = maxf(pior, (desv[i] - m).length())
			if i > 0:
				pulo = maxf(pulo, (desv[i] - desv[i - 1]).length())
		esp = "   mão: foge até %.1f mm, pulo de quadro para quadro até %.1f mm" % [pior * 1000, pulo * 1000]
	printerr("%-22s média %.2f ms   metade %.2f   95%% %.2f   pior %.2f%s" % [nome, soma / l.size(), l[l.size() / 2], l[int(l.size() * 0.95)], l[-1], esp])


## A telinha muda em todo quadro enquanto a câmera vira?
func _lisa(nome: String) -> void:
	var antes := PackedByteArray()
	var novas := 0
	for k in 60:
		yaw += 0.03
		await RenderingServer.frame_post_draw
		var b: PackedByteArray = filma.olho.get_texture().get_image().get_data()
		novas += int(b != antes)
		antes = b
	printerr("%-22s telinha nova em %d de 60 quadros%s" % [nome, novas, "" if novas >= 59 else "   FALHOU"])


func _roda() -> void:
	player.position = Vector3(0, 0.05, 2.8)
	await get_tree().create_timer(3.0).timeout
	await _mede("sem nada", 4.0)
	_equip("filmadora")
	await get_tree().create_timer(1.0).timeout
	await _mede("filmadora na mão", 5.0)
	await _lisa("filmadora na mão")
	filma.grava()
	await get_tree().create_timer(0.4).timeout
	await _mede("gravando", 5.0)
	await _lisa("gravando")
	var v := OS.get_cmdline_user_args()
	if v.size() > 0:
		get_viewport().get_texture().get_image().save_png(v[0])
	filma.para()
	await get_tree().create_timer(2.0).timeout
	if filma.ultimo != "":
		DirAccess.remove_absolute(filma.ultimo)
	get_tree().quit()
