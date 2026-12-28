## Esconde-esconde só com bichos (e eu junto), acelerado: rodadas, disfarces, achados e fim.
## Uso: Godot --headless --path poker res://tests/esconde_partida.tscn -- [oeste|vegas|sombrio|casa] [bichos]
## Com janela: -- <mapa> --shot <base.png>
extends Node3D

var falhas := 0


func ok(c: bool, t: String) -> void:
	print("OK    " if c else "FALHA ", t)
	falhas += 0 if c else 1


func espera(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _ready() -> void:
	Settings.player_name = "Teste"
	Settings.bot_voice = 0
	var args := OS.get_cmdline_user_args()
	var qual: String = args[0] if not args.is_empty() else "oeste"
	var foto := "--shot" in args
	var m: Node3D = load("res://scenes/arena.tscn").instantiate()
	add_child(m)
	await get_tree().process_frame
	m._regra("modo", "esconde")
	m._regra("mapa", qual)
	m._regra("minutos", 2)
	m._regra("rodadas", 2)
	m._regra("nivel", 2)
	m._regra("bichos", int(args[1]) if args.size() > 1 and args[1].is_valid_int() else 7)
	ok(m.mapa_nome == qual, "mapa %s" % qual)
	if foto:
		var base: String = args[args.find("--shot") + 1]
		for _k in 60:
			await get_tree().process_frame
		await _foto(base.replace(".png", "_espera.png"))
		m.E._ja = {}
		m.comeca()
		await until(func(): return m.E.rodada == 1 and m.jogador.vivo, 20.0)
		print("falsos %d, eu sou time %d" % [m.E.falsos.size(), m.R.gente[1].time])
		if m.R.gente[1].time == 0:
			await _foto(base.replace(".png", "_cego.png"))
			for id in m.R.gente:
				if id != 1:
					m.R.gente[id].time = 0
					break
			m.R.gente[1].time = 1
			m.E._vira(1, 0)
		for k in m.E.tipos().size():
			var c: AABB = m.E.molde(k)[1]
			print("   %s %.2f x %.2f x %.2f" % [m.E.tipos()[k][0], c.size.x, c.size.y, c.size.z])
		for n in 3:   # eu como três coisas diferentes, encostado num canto
			m.E._vira(1, [0, 3, 7][n])
			var l: Dictionary = m.E.canto(m.E.molde([0, 3, 7][n])[1])
			if not l.is_empty():
				m.jogador.global_position = l.p + Vector3(0, 0.02, 0)
				m.jogador.giro_objeto = l.giro
				m.jogador.yaw = l.giro + 0.5
				m.jogador.pitch = -0.25
			await espera(0.8)
			await _foto(base.replace(".png", "_eu%d.png" % n))
		m.jogador.teste = {"anda": Vector2(0, -1)}
		await espera(0.5)
		await _foto(base.replace(".png", "_anda.png"))
		get_tree().quit()
		return
	Engine.time_scale = 4.0
	Engine.physics_ticks_per_second = 240
	Engine.max_physics_steps_per_frame = 32
	m.comeca()
	ok(await until(func(): return m.E.rodada == 1 and m.jogador.vivo, 30.0), "primeira rodada")
	ok(m.E.falsos.size() >= 28, "%d objetos de mentira" % m.E.falsos.size())
	var procura: Array = m.R.gente.keys().filter(func(i): return m.R.gente[i].time == 0)
	ok(procura.size() == roundi(m.R.gente.size() / 4.0), "%d procuram" % procura.size())
	await espera(2.0)
	for id in m.E.escondidos():
		ok(m.corpos[id].disfarce != null, "%d virou %s (vida %d)" % [id, m.E.tipos()[m.E.veste[id]][0], m.R.gente[id].vida])
	if m.R.gente[1].time == 1:   # eu: troco, ando e tento atirar
		var antes: int = m.E.veste[1]
		m.E.tecla(KEY_Q)
		ok(m.E.veste[1] != antes, "troquei de objeto")
		var p: Vector3 = m.jogador.global_position
		m.jogador.teste = {"anda": Vector2(0, -1)}
		await espera(1.0)
		m.jogador.teste = {}
		ok(m.jogador.global_position.distance_to(p) > 0.4, "objeto anda (%.1f m)" % m.jogador.global_position.distance_to(p))
		ok(not m.jogador.toon.visible, "o boneco sumiu")
	else:
		ok(m.E.cego() and m.jogador.travado, "procuro: olhos fechados")
	ok(await until(func(): return m.E.fase == "procura", 40.0), "valendo")
	await espera(1.0)
	var quietos := 0
	var total := 0
	var longe := 0.0
	for id in m.E.escondidos():
		if m.bichos.has(id):
			total += 1
			if m.corpos[id].andar.length() < 0.2:
				quietos += 1
			var q: Dictionary = m.E._mente.get(id, {})
			if q.has("para") and q.para != Vector3.INF:
				longe = maxf(longe, m.corpos[id].global_position.distance_to(q.para))
	ok(quietos >= total - 1, "%d de %d bichos escondidos e quietos (o mais longe do canto: %.1f m)" % [quietos, total, longe])
	# um procurador atira num objeto de mentira: perde vida
	var hid: int = m.R.gente.keys().filter(func(i): return m.R.gente[i].time == 0 and m.R.gente[i].vivo)[0]
	var vida: float = m.R.gente[hid].vida
	m.E.errou(hid, "escopeta")
	ok(m.R.gente[hid].vida < vida, "errar custa vida (%.0f para %.0f)" % [vida, m.R.gente[hid].vida])
	var achados := 0
	var n0: int = m.E.escondidos().size()
	await until(func(): return m.E.fase == "pausa", 160.0)
	achados = n0 - m.E.escondidos().size()
	print("primeira rodada: acharam %d de %d, sobrando %.0f s" % [achados, n0, m.R.tempo])
	ok(m.E.fase == "pausa", "a rodada acabou")
	ok(achados >= 1, "os bichos acharam alguém")
	ok(await until(func(): return m.E.rodada == 2 and m.E.fase == "esconde", 30.0), "segunda rodada")
	await espera(1.0)
	var agora: Array = m.R.gente.keys().filter(func(i): return m.R.gente[i].time == 0)
	ok(agora.all(func(i): return not procura.has(i)), "trocou quem procura: %s, era %s" % [agora, procura])
	m.R.tempo = 0.1
	await until(func(): return m.E.fase == "procura", 10.0)
	m.R.tempo = 0.1
	ok(await until(func(): return m.R.fase == "fim", 30.0), "acabou depois da última rodada")
	for l in m.R.placar():
		print("   %-14s %d" % [l.nome, l.pontos])
	m._fim_t = 0.05
	await espera(1.0)
	ok(m.R.fase == "espera" and not m.E.ativa and m.E.falsos.is_empty(), "voltou limpo para a espera")
	m._regra("modo", "mata")
	ok(m.mapa_nome != "casa", "mata-mata não usa a casa")
	m.comeca()
	await espera(1.5)
	ok(m.R.fase == "jogo" and m.jogador.vivo and m.jogador.disfarce == null and m.jogador.toon.visible, "o mata-mata continua funcionando")
	print("ESCONDE: %d falhas" % falhas)
	get_tree().quit(1 if falhas > 0 else 0)


func until(c: Callable, s: float) -> bool:
	var t := 0.0
	while t < s:
		if c.call():
			return true
		await get_tree().create_timer(0.1).timeout
		t += 0.1
	return c.call()


func _foto(nome: String) -> void:
	for _k in 3:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(nome)
