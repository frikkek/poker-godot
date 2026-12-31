## Pavio Curto: clique de verdade (evento de mouse) pega o revólver e atira em cada bicho; e o botão "Em mim mesmo".
## Uso: res://tests/clique_pavio.tscn -- [<base.png>]   (com janela, para as fotos)
extends Node

var falhas := 0


func ok(c: bool, q: String) -> void:
	print("  OK  " if c else "  FALHA ", q)
	if not c:
		falhas += 1


func clica(p: Vector2) -> void:
	for aperta in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = aperta
		e.position = p
		e.global_position = p
		get_viewport().push_input(e, true)
		await get_tree().process_frame


func livre(m: Control) -> void:
	var t := 0.0
	while (m._mostrando or not m._cena.is_empty()) and t < 15.0:
		await get_tree().process_frame
		t += get_process_delta_time()


func _ready() -> void:
	await get_tree().process_frame
	var m: Control = (load("res://scenes/pavio.tscn") as PackedScene).instantiate()
	add_child(m)
	await get_tree().process_frame
	m._add_bot()
	m._bots_running = true   # bicho não joga sozinho
	m._start_match()
	var eu: int = m._gi(m.my_seat)
	await livre(m)
	var outro: int = (eu + 1) % m.order.size()
	m.game.turn = eu
	m.game.players[eu].truques = ["lupa", "adrenalina", "serra"]
	m.game.players[eu].vagas = [0, 1, 7]
	m.game.players[outro].truques = ["inversor"]
	m.game.players[outro].vagas = [3]
	m._after_change()
	await livre(m)
	for par in [[eu, 0], [eu, 0], [outro, 0]]:
		await get_tree().create_timer(0.25).timeout
		var pos: Vector3 = m.lugar_item(par[0], par[1]).origin
		m.mira.teste = m._cam().unproject_position(pos)
		await get_tree().process_frame
		await clica(m.mira.teste)
		await livre(m)
	ok(m.game.players[eu].truques == ["serra"] and m.game.players[eu].vagas == [7], "lupa e adrenalina por clique preservam a posição da serra")
	ok(m.game.players[outro].truques.is_empty() and m.game.invertido, "adrenalina por clique no inversor do outro")
	for alvo in m.order.size():
		if alvo == eu:
			continue
		m.game.turn = eu
		m.game.fila.assign([true, true, true])
		for p in m.game.players:
			p.vidas = 5
		m._after_change()
		await get_tree().create_timer(0.3).timeout
		await livre(m)
		await clica(m._cam().unproject_position(m.arma.global_position))
		ok(m.mira.modo == "arma", "pegou clicando no revólver")
		m.options.visible = true
		await get_tree().process_frame
		await get_tree().process_frame
		ok(m.mira.modo == "arma", "opções mantêm a arma na mão")
		m.options.visible = false
		for q in m.mira.pontos():
			if q[0] == alvo:
				m.mira.teste = q[1]
		await get_tree().create_timer(0.6).timeout
		ok(m.mira.alvo == alvo, "mira no jogador %d" % alvo)
		await clica(m.mira.teste)
		await get_tree().process_frame
		ok(int(m.game.players[alvo].vidas) == 4, "o clique atirou no jogador %d (vidas %d)" % [alvo, m.game.players[alvo].vidas])
		m.mira.desliga()
		await livre(m)
	# em mim: ninguém vê, e a última vida deixa caído até a rodada seguinte
	var a := OS.get_cmdline_user_args()
	var base := a[0] if a.size() > 0 and a[0].ends_with(".png") else ""
	for alvo in [eu, (eu + 1) % m.order.size()]:
		m.game.turn = eu
		m.game.fila.assign([true, true, true])
		for p in m.game.players:
			p.vidas = 5
		m.game.players[alvo].vidas = 1
		m._after_change()
		await get_tree().create_timer(0.3).timeout
		await livre(m)
		m.mira.liga("arma")
		await get_tree().create_timer(0.5).timeout
		if alvo == eu:
			ok(m.mira.pontos().all(func(q): return q[0] != eu), "a mira não aponta para mim")
			var bt: Button = null
			for b in m.alvos_box.get_children():
				if b is Button and b.text == "Em mim mesmo":
					bt = b
			ok(bt != null, "tem o botão Em mim mesmo")
			m.aponta(eu, eu)
			ok(m._apontando == [eu, -1], "os outros não ficam sabendo")
			bt.pressed.emit()
		else:
			m._mine("atira", "", alvo)
			m.mira.modo = ""
		for k in (17 if alvo == eu else 8):
			await get_tree().create_timer(0.42).timeout
			if base != "":
				get_viewport().get_texture().get_image().save_png(base.replace(".png", "_%d_%d.png" % [0 if alvo == eu else 1, k]))
		await livre(m)
		await get_tree().create_timer(0.6).timeout
		var s: int = m.order[alvo]
		ok(m.toons[s].duble != null and m.toons[s].duble.mole != null and not m.toons[s].body.visible, "quem perdeu a última vida continua no chão")
		m.game.players[alvo].vidas = 5
		m._after_change()
		await get_tree().create_timer(1.0).timeout
		ok(m.toons[s].duble == null and m.toons[s].body.visible and m._caidos.is_empty(), "vida nova: voltou para a cadeira")
	print("FALHAS ", falhas)
	get_tree().quit(falhas)
