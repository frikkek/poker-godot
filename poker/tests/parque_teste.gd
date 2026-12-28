extends "res://scripts/lobby.gd"
## Maquininhas: jogar as quatro, ganhar tíquete e trocar no balcão.
## Uso: --headless --path poker res://tests/parque_teste.tscn   (com janela e "-- <base.png>": fotos)
var falhas := 0


func ok(c: bool, t: String) -> void:
	print("  OK  " if c else "FALHOU ", t)
	falhas += 0 if c else 1


func _ready() -> void:
	await super()
	_roda.call_deferred()


func espera(s: float) -> void:
	await get_tree().create_timer(s).timeout


func foto(n: String) -> void:
	var a := OS.get_cmdline_user_args()
	if a.size() > 0 and DisplayServer.get_name() != "headless":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(a[0].replace(".png", "_%s.png" % n))


func clique(on: bool) -> void:
	var e := InputEventMouseButton.new()
	e.button_index = MOUSE_BUTTON_LEFT
	e.pressed = on
	parque.clica(e)


func _roda() -> void:
	Settings.fichas = 1000
	Settings.tiquetes = 0
	await espera(0.6)
	for n in npcs:   # ninguém no caminho
		n.global_position = Vector3(8, 0.05, -5)
		n.target = n.global_position
		n._stay = 200.0
	player.global_position = Vector3(0.2, 0.05, 3.2)
	yaw = PI
	pitch = -0.05
	await espera(0.6)
	await foto("tudo")
	for f in [0.05, 0.2, 0.31, 0.42, 0.55, 0.7, 0.85, 1.0]:
		print("    força ", f, " -> ", parque.cai_em(0.0, f)[2], " torto ", parque.cai_em(0.1, f)[2])
	# bolinhas
	player.global_position = parque._pe(parque.maqs.bolas1) + Vector3(0.1, 0.05, 0)
	var o: Dictionary = parque.opcao()
	ok(str(o.get("hint", "")).contains("Bolinhas"), "dica das bolinhas: " + str(o.get("hint", "")))
	o.act.call()
	ok(Settings.fichas == 980 and parque.jogando(), "pagou e entrou")
	await espera(0.7)
	await foto("bolas")
	for k in 9:
		clique(true)
		parque._forca = [0.36, 0.45, 0.6, 0.78, 0.78, 0.45, 0.45, 0.6, 0.3][k]
		clique(false)
		if k == 1:
			await espera(0.35)
			await foto("bolas2")
			await espera(0.45)
		else:
			await espera(0.8)
	await espera(1.8)
	ok(not parque.jogando() and Settings.tiquetes > 3, "acabou as bolas e deu tíquetes: %d" % Settings.tiquetes)
	# toupeiras
	var antes: int = Settings.tiquetes
	parque.entra("toupeira0")
	await espera(0.3)
	var m: Dictionary = parque.maqs.toupeira0
	var tirou := false
	for k in 700:
		if not parque.jogando():
			break
		for a in m.agenda:
			if m.t > a[0] + 0.15 and m.t < a[0] + 0.6 and a[3] < 0.0 and parque._cd <= 0.0:
				var alvo: Vector3 = m.no.global_transform * Vector3(parque.FUROS[a[1]].x, 0.95, parque.FUROS[a[1]].y)
				var d: Vector3 = alvo - camera.global_position
				yaw = atan2(-d.x, -d.z)
				pitch = asin(d.normalized().y)
				await get_tree().physics_frame
				await get_tree().process_frame
				if not tirou and m.t > 3.0:
					await foto("toupeira")
				clique(true)
				if not tirou and m.t > 3.0:
					tirou = true
					m.golpe_t = 0.6
					await espera(0.4)
					await foto("toupeira2")
				break
		if m.t > 9.0 and m.t < 24.0:
			m.t = 24.5   # não precisa jogar até o fim
		await espera(0.04)
	ok(parque.pontos >= 3 and Settings.tiquetes > antes, "bateu em %d toupeiras" % parque.pontos)
	# garra
	parque.entra("garra1")
	m = parque.maqs.garra1
	var b: Dictionary = m.bichos[4]
	m.g = Vector3(b.no.position.x, 1.52, b.no.position.z)
	await espera(0.5)
	await foto("garra")
	seed(3)
	parque._garra_vai(m, m.g, 4, 0.0)
	await espera(2.4)
	await foto("garra2")
	await espera(2.9)
	ok(held != null and held.has_meta("coisa"), "o bicho da garra veio para a mão")
	await foto("garra3")
	coisas.joga()
	await espera(0.5)
	# força
	antes = Settings.tiquetes
	parque.entra("forca0")
	await espera(0.5)
	parque._t = PI / 4.6
	await foto("forca")
	clique(true)
	await espera(0.44)
	await foto("forca2")
	await espera(1.6)
	ok(Settings.tiquetes >= antes + 18, "tocou o sino")
	ok(not parque.jogando(), "saiu sozinho")
	# balcão
	Settings.tiquetes = 200
	player.global_position = Vector3(0, 0.05, 6.85)
	yaw = PI
	pitch = 0.0
	await espera(0.5)
	await foto("balcao")
	parque.troca(4)
	ok(Settings.tiquetes == 100 and held != null, "trocou tíquetes por pelúcia")
	parque.troca(7)
	ok(Settings.tiquetes == 50, "trocou por fichas")
	# rede: lixo e jogada de outro
	parque.evento(["bola", "bolas0", "x", 1], 9)
	parque.evento(["garra", "garra0", 0.0, 0.0, 99, 0.0], 9)
	parque.evento(["entra", "bolas0"], 9)
	ok(int(parque.maqs.bolas0.dono) == 9, "amigo ocupa a máquina")
	parque.esquece(9)
	ok(int(parque.maqs.bolas0.dono) == 0, "caiu da rede: livre")
	await espera(0.4)
	print("RESULTADO: %d falhas" % falhas)
	get_tree().quit()
