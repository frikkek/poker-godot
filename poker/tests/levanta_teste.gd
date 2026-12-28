## Levantar da cadeira em cada jogo de mesa: anda, pega garrafa, bebe, senta com ela no porta-copo e bebe sentado.
## Uso: --headless --path poker res://tests/levanta_teste.tscn -- main|blackjack|roulette|cartada|domino|donos [--fotos <base.png>]
extends Node

var falhas := 0


func ok(c: bool, t: String) -> void:
	print("OK    " if c else "FALHA ", t)
	falhas += 0 if c else 1


func _ready() -> void:
	_run.call_deferred()


func espera(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var qual := args[0]
	var base := args[args.find("--fotos") + 1] if "--fotos" in args else ""
	reparent(get_tree().root)
	get_tree().current_scene = null
	Net.leave()
	get_tree().change_scene_to_file("res://scenes/%s.tscn" % qual)
	await get_tree().scene_changed
	var sc := get_tree().current_scene
	if qual == "main":
		sc.start_bots(4) if sc.has_method("start_bots") else sc.new_hand()
	else:
		for k in 3:
			sc._add_bot()
		sc._start_match()
	await espera(4.0)
	var L: Node = sc.find_children("*", "Node", true, false).filter(func(n): return n.get_script() != null and str(n.get_script().resource_path).ends_with("levanta.gd"))[0]
	L.levanta()
	await espera(0.4)
	ok(L.de_pe and L.cam.current, "levantei")
	ok(not L._sentado(sc.my_seat).visible and L.boneco != null, "a cadeira ficou vazia")
	var de: Vector3 = L.pos
	ok(L.livre(de).distance_to(de) < 0.05, "de pé num lugar livre (%s)" % de)
	if base != "":
		L.yaw = L._lugar(sc.my_seat).global_rotation.y
		L.pitch = -0.35
		await _foto(base.replace(".png", "_pe.png"))
	# anda até o carrinho pela borda da sala
	var meta: Vector3 = L.CARRINHO + Vector3(-1.0, 0, 0)
	var t := 0.0
	while t < 14.0 and L.pos.distance_to(meta) > 0.35:
		var r: Vector3 = meta - L.pos
		L.yaw = atan2(-r.x, -r.z) + (0.7 if fmod(t, 4.0) > 2.6 else 0.0)
		L.teste = {"anda": Vector2(0, -1)}
		await espera(0.1)
		t += 0.1
	L.teste = {}
	ok(L.pos.distance_to(meta) < 0.6, "cheguei no carrinho em %.1f s (%s)" % [t, L.pos])
	L.pos = meta
	L.yaw = -PI / 2
	L.pitch = -0.5
	await espera(0.5)
	if base != "":
		await _foto(base.replace(".png", "_carrinho.png"))
	var g: Node3D = L.garrafas[2]
	var d: Vector3 = g.global_position + Vector3(0, 0.12, 0) - L.cam.global_position
	L.yaw = atan2(-d.x, -d.z)
	L.pitch = asin(d.normalized().y)
	await espera(0.2)
	ok(L.mirada() == g, "mirei numa garrafa: %s" % L._dica.text)
	L.usa()
	await espera(0.5)
	ok(L.na_mao == int(g.get_meta("tipo")) and L.boneco.carry != null, "peguei")
	L.gole()
	ok(L.goles == 4, "dei um gole em pé")
	await espera(0.6)
	if base != "":
		L.terceira = true
		await espera(0.15)
		await _foto(base.replace(".png", "_gole.png"))
		L.terceira = false
	await espera(1.4)
	L.pos = L.livre(L._lugar(sc.my_seat).global_transform * Vector3(0.62, 0, 0.35))
	await espera(0.2)
	ok(L.perto_da_cadeira(), "perto da cadeira")
	L.usa()
	await espera(0.6)
	ok(not L.de_pe and L.copos.has(sc.my_seat) and L._sentado(sc.my_seat).visible, "sentei e a garrafa foi para o porta-copo")
	ok(sc.camera.current, "a câmera voltou para os olhos")
	if base != "":
		await _foto(base.replace(".png", "_mesa.png"))
	L.gole()
	await espera(0.65)
	if base != "":
		await _foto(base.replace(".png", "_sentado.png"))
	await espera(1.4)
	ok(L.goles == 3 and L.copos[sc.my_seat].no.visible and L._sentado(sc.my_seat).carry == null, "bebi sentado e devolvi")
	# um amigo de pé (pacote da rede)
	var s2 := 1
	while s2 < sc.kinds.size() and str(sc.kinds[s2]) == "empty":
		s2 += 1
	L._chegou_lugar(s2, PackedFloat32Array([2.6, 2.6, 0.5, 1.0, 3, 1.0]))
	await espera(0.3)
	ok(L.outros.has(s2) and not L._sentado(s2).visible, "vejo o amigo de pé")
	if base != "":
		sc._toggle_view()
		await espera(0.4)
		L._chegou_lugar(s2, PackedFloat32Array([1.9, 2.1, 0.5, 0.0, 3, 1.0]))
		await espera(0.4)
		await _foto(base.replace(".png", "_amigo.png"))
	await espera(3.4)
	ok(not L.outros.has(s2) and L._sentado(s2).visible, "sem notícia dele: volta para a cadeira")
	var vez := false
	for k in 40:
		vez = vez or L.minha_vez()
		await espera(0.2)
	print("     minha vez apareceu: %s" % vez)
	print("LEVANTA %s: %d falhas" % [qual, falhas])
	get_tree().quit(1 if falhas else 0)


func _foto(nome: String) -> void:
	for _k in 3:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(nome)
