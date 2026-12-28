## Pavio Curto: algema nos pulsos de todos os bichos, perder a vez, e a mira com a espingarda na mão.
## --position -4000,-4000 --audio-driver Dummy --path poker res://tests/algema_teste.tscn [-- <png base>]   (a foto junta todos os bichos)
extends Node
const Chars := preload("res://scripts/characters.gd")
var falhas := 0


func ok(c: bool, n: String) -> void:
	print("  OK  " if c else "FALHA ", n)
	falhas += 0 if c else 1


func _ready() -> void:
	_roda.call_deferred()


func _roda() -> void:
	var a := OS.get_cmdline_user_args()
	var m: Control = load("res://scenes/pavio.tscn").instantiate()
	add_child(m)
	await get_tree().create_timer(0.5).timeout
	m.regras = m.PG.limpa({})
	m._bots_running = true   # ninguém joga sozinho
	m._start_match()
	m.game.turn = 0
	for p in m.game.players:
		p.truques = ["algemas", "cerveja"]
	m._after_change()
	while m._mostrando:
		await get_tree().process_frame
	# a mira
	m.mira.liga("arma")
	var tela: Vector2 = get_viewport().get_visible_rect().size
	for q in m.mira.pontos():
		m.mira.teste = q[1]
		await get_tree().create_timer(0.5).timeout
		ok(m.mira.alvo == q[0] and m._apontando == [0, q[0]], "mira gruda no jogador %d e o host sabe" % q[0])
		var alvo: Vector3 = m.camera.global_position if q[0] == 0 else m.toons[m.order[q[0]]].olhos_mundo()
		var g: Transform3D = m.arma.global_transform
		ok((-g.basis.z).angle_to(alvo - g.origin) < 0.3, "o cano olha para ele (%.2f)" % (-g.basis.z).angle_to(alvo - g.origin))
	m.mira.desliga()
	await get_tree().create_timer(0.1).timeout
	ok(m._apontando.is_empty() and m._mira.is_empty(), "devolveu a espingarda")
	# algema pela mira
	m._pendente = "algemas"
	m._liga_mira_do_item()
	m.mira.teste = m.mira.pontos()[0][1]
	await get_tree().create_timer(0.4).timeout
	var preso: int = m.mira.alvo
	m.mira._confirma()
	await get_tree().create_timer(0.4).timeout
	m.refresh()   # a mesa redesenhou no meio da cena: não pode soltar
	while m._mostrando:
		await get_tree().process_frame
		if randf() < 0.05:
			m.refresh()
	ok(m.usos.presos.has(m.order[preso]) and m.state.players[preso].preso, "ficou preso")
	# quem foi preso perde a vez e a algema sai
	var antes: int = m.game.turn
	m._mine("atira", "", preso)
	while m._mostrando:
		await get_tree().process_frame
	ok(m.usos.presos.is_empty() and m.game.turn != preso and m.game.turn != antes, "perdeu a vez e soltou")
	# todos os bichos
	var ids: Array = Chars.LIST.map(func(c): return c.id)
	var folha: Image = null
	var pior := 0.0
	var k := 0
	for id in ids:
		m.looks[1] = id
		m.usos.presos.clear()
		m.game.players[1].preso = true
		m.game.players[1].vidas = 4
		m.state = m._snap_for(0)
		for s in m.world.get_children():
			if s.has_method("fecha"):
				s.queue_free()
		await get_tree().process_frame
		m.refresh()
		await get_tree().create_timer(0.45).timeout
		var al: Node3D = m.usos.presos.get(m.order[1])
		if al == null:
			ok(false, "%s sem algema" % id)
			continue
		var t: Node3D = m.toons[1]
		for i in 2:
			var pulso: Vector3 = t.body.global_transform * (t._mao_x[i] as Transform3D).origin
			pior = maxf(pior, al._aros[i].global_position.distance_to(pulso))
		if a.size() > 0:
			var c := Camera3D.new()
			m.world.add_child(c)
			var meio: Vector3 = al.global_position
			c.fov = 32
			c.global_position = meio + (m.seat_nodes[1].global_basis * Vector3(0.12, 0.5, -0.5))
			c.look_at(meio)
			c.make_current()
			await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image()
			im = im.get_region(Rect2i(im.get_width() / 2 - im.get_height() / 2, 0, im.get_height(), im.get_height()))
			im.resize(320, 320)
			im.convert(Image.FORMAT_RGB8)
			if folha == null:
				folha = Image.create(1920, 320 * ceili(ids.size() / 6.0), false, Image.FORMAT_RGB8)
			folha.blit_rect(im, Rect2i(0, 0, 320, 320), Vector2i(k % 6, k / 6) * 320)
			c.queue_free()
		k += 1
	ok(pior < 0.02, "aro no pulso de %d bichos (pior %.3f m)" % [k, pior])
	if folha != null:
		folha.save_png(a[0])
	print("RESULTADO algema: %d falhas" % falhas)
	get_tree().quit()
