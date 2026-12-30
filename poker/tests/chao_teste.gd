## Caído no chão até apertar Espaço, boca própria mexendo e fumaça do cigarro. res://tests/chao_teste.tscn --teste -- [host|Ana] [png base]
## Sem host/Ana roda sozinho. Com os dois juntos: a Ana cai, o host vê ela caída e depois de pé.
extends Node


func _ready() -> void:
	_run.call_deferred()


func ok(b: bool, s: String) -> void:
	print("OK      " if b else "FALHOU  ", s)


func tecla(k: Key) -> void:
	for p in [true, false]:
		var e := InputEventKey.new()
		e.keycode = k
		e.physical_keycode = k
		e.pressed = p
		Input.parse_input_event(e)
		await get_tree().process_frame


func seg(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _run() -> void:
	reparent(get_tree().root)
	get_tree().current_scene = null
	var a := OS.get_cmdline_user_args()
	var papel := a[0] if a.size() > 0 else ""
	Settings.character = "jubisco"
	if papel == "Ana":
		await seg(4.0)
		Settings.player_name = "Ana"
		Net.joined.connect(func(st):
			Net.my_seat = st
			get_tree().change_scene_to_file(Net.SCENES[Net.game]))
		Net.join("127.0.0.1")
		var t1 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t1 < 25000 and (get_tree().current_scene == null or not "remotes" in get_tree().current_scene):
			await seg(0.2)
		await seg(4.0)
	else:
		if papel == "host":
			Net.start_group("lobby")
		else:
			get_tree().change_scene_to_file("res://scenes/lobby.tscn")
		await get_tree().scene_changed
		await seg(2.0)
	var L := get_tree().current_scene
	if papel == "host":
		var caiu := false
		var ficou := 0.0
		var t0 := Time.get_ticks_msec()
		while Time.get_ticks_msec() - t0 < 45000:
			await get_tree().process_frame
			for r in L.remotes.values():
				if r.toon.mole != null:
					caiu = true
					ficou += get_process_delta_time()
				elif caiu and ficou > 4.0:
					ok(true, "o host viu a Ana caída por %.1f s e depois de pé" % ficou)
					get_tree().quit()
					return
		ok(false, "o host não viu: caiu %s por %.1f s" % [caiu, ficou])
		get_tree().quit()
		return
	L._knock_me(Vector3(2, 2, 0))
	await seg(5.0)
	ok(L.stunned and L.toon.mole != null, "5 s depois continua no chão")
	ok(L.hint.text != "", "dica na tela: " + L.hint.text)
	await tecla(KEY_SPACE)
	await get_tree().physics_frame
	ok(L.player.velocity.y < 1.0, "Espaço não pulou junto")
	await seg(2.5)
	ok(not L.stunned and L.toon.mole == null, "de pé e livre")
	await tecla(KEY_SPACE)
	await get_tree().physics_frame
	await get_tree().physics_frame
	ok(L.player.velocity.y > 1.0, "Espaço volta a pular")
	Settings.mic_level = 0.8
	Settings.set_process(false)
	await seg(0.3)
	ok(L.toon.mic_level > 0.5, "minha boca recebe a minha voz")
	if a.size() > 1:
		L._poe_vista(1)
		for c in L.find_children("*", "CanvasLayer", true, false):
			c.visible = false
		var cam := Camera3D.new()
		cam.fov = 30
		L.add_child(cam)
		for v in 3:
			await seg(2.2)
			var g: Transform3D = L.toon.global_transform.orthonormalized()
			cam.look_at_from_position(g * [Vector3(0.5, 1.2, -1.9), Vector3(1.9, 1.25, -0.4), Vector3(0.8, 1.3, -3.2)][v], g * Vector3(0, 1.15, -0.1))
			cam.make_current()
			await seg(0.2)
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s%d.png" % [a[1], v])
	print("FIM")
	get_tree().quit()
