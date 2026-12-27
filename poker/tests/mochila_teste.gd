extends "res://scripts/lobby.gd"
## Mochila (arrumar, guardar, tirar, números), música que muda com o lugar e balanço do quintal.
## Uso: --headless --path poker res://tests/mochila_teste.tscn   (com janela e "-- <png>" fotografa o balanço)
var falhas := 0


func ok(c: bool, t: String) -> void:
	print("  OK  " if c else "FALHOU ", t)
	falhas += 0 if c else 1


func _ready() -> void:
	Settings.barra = ["", "pistola", "escopeta", "celular", "instrumentos", "filmadora", "-", "-"]   # a ordem de fábrica, não a de quem joga
	Settings.bolsa = []
	await super()
	_roda.call_deferred()


func espera(s: float) -> void:
	await get_tree().create_timer(s).timeout


func tecla(k: int) -> void:
	for on in [true, false]:
		var e := InputEventKey.new()
		e.keycode = k as Key
		e.physical_keycode = k as Key
		e.pressed = on
		Input.parse_input_event(e)
		await get_tree().process_frame
		await get_tree().process_frame


func inteira() -> bool:   # nada sumiu e nada dobrou
	var l: Array = (Settings.barra + Settings.bolsa).filter(func(x): return x != "-")
	l.sort()
	var q: Array = inv_panel.itens.keys().filter(func(x): return not x in inv_panel.SOLTOS)
	q.sort()
	return l == q


func _roda() -> void:
	await espera(0.5)
	ok(inteira(), "cada coisa mora em um lugar só")
	await tecla(KEY_TAB)
	ok(inv_panel.visible, "Tab abre")
	inv_panel.troca(inv_panel.numeros[1], inv_panel.numeros[5])
	ok(Settings.barra[1] == "filmadora" and Settings.barra[5] == "pistola", "arrastar troca dois números")
	inv_panel.passa_lado(inv_panel.numeros[2])
	ok(Settings.barra[2] == "-" and "escopeta" in Settings.bolsa and inteira(), "botão direito guarda na mochila")
	inv_panel.aponta(inv_panel.vagas[0])
	var dela: String = Settings.bolsa[0]
	await tecla(KEY_8)
	ok(Settings.barra[7] == dela and inteira(), "apontar e apertar 8: %s foi para o 8" % dela)
	await tecla(KEY_TAB)
	ok(not inv_panel.visible, "Tab fecha")
	await tecla(KEY_6)
	ok(item == "pistola", "o 6 agora é a pistola")
	await tecla(KEY_6)
	ok(item == "", "o 6 de novo guarda")
	await tecla(KEY_3)
	ok(item == "", "número vazio = mãos livres")
	Settings.barra = ["pistola", "pistola", "coisa_velha", "", "-", "-", "-", "-"]
	Settings.bolsa = []
	inv_panel.barra = Settings.barra
	inv_panel.bolsa = Settings.bolsa
	inv_panel.confere()
	ok(inteira(), "arranjo salvo estragado se conserta")

	var m: AudioStreamPlayer = juke_tela.tocador
	Settings.jukebox_fonte = 1
	Settings.apply()
	m._opcoes()
	ok(m.lugar == "cassino" and m.faixas.size() == 12, "jukebox: %d músicas de cassino" % m.faixas.size())
	player.position = Vector3(15, 0.05, 4.5)
	await espera(3.5)
	ok(m.lugar == "sala" and m.faixas.size() == 7, "na sala de música toca o rádio (%s)" % m.titulo)
	m.escolhe(2)
	await espera(0.6)
	ok(m.playing and not m.radio and m.titulo == str(m.faixas[2]).get_file().get_basename(), "escolher na lista: %s" % m.titulo)
	player.position = Vector3(-30, 0.05, -5.5)
	await espera(3.0)
	ok(m.lugar == "" and not m.playing, "no quintal, silêncio")

	# balanço
	var b: Dictionary = casa.balancos.lista[0]
	player.position = b.seat.pos + Vector3(0.9, 0.05, 0)
	yaw = b.seat.yaw
	_toggle_sit()
	await espera(0.3)
	ok(my_seat == b.seat, "sentei no balanço")
	var maior := 0.0
	var e := InputEventKey.new()
	for k in 420:
		var quer: Key = KEY_W if b.v > 0.0 else KEY_S
		for t in [KEY_W, KEY_S]:
			if Input.is_key_pressed(t) != (t == quer):
				e = InputEventKey.new()
				e.keycode = t
				e.physical_keycode = t
				e.pressed = t == quer
				Input.parse_input_event(e)
		maior = maxf(maior, absf(b.a))
		await get_tree().physics_frame
		if k == 330 and not OS.get_cmdline_user_args().is_empty():
			_poe_vista(1)
		if k in [360, 375, 390, 405] and not OS.get_cmdline_user_args().is_empty():
			get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[0].replace(".png", "_%d.png" % k))
	ok(maior > 0.6, "embalando com W e S, o balanço vai longe (%.0f graus)" % rad_to_deg(maior))
	ok(toon.global_position.distance_to(player.global_position) < 2.5, "o corpo acompanha")
	_stand_up()
	await espera(0.4)
	ok(toon.position.length() < 0.2 and absf(toon.rotation.x) < 0.05, "levantou e o corpo voltou ao lugar")
	print("MOCHILA: %d falhas" % falhas)
	get_tree().quit()
