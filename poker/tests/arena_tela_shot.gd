## Telas da arena com dados inventados: res://tests/arena_tela_shot.tscn -- <base>  → <base>1.png (espera, jogo, luneta, queda)
## e <base>2.png (placar, fim em times, fim cada um por si, espera de quem não é anfitrião). Também confere cliques e mede o custo de jogo().
extends Control
const Tela := preload("res://scripts/arena/arena_tela.gd")
const P := preload("res://scripts/arena/arena_tela_pecas.gd")
const VIS := ["macaco", "gata", "capivara", "pato", "coruja", "jacare", "porco", "ovelha", "tucano", "burro", "coelho", "human"]
const NOMES := ["Frikke", "Ana", "Beto Comprido da Silva", "Pato", "Coruja", "Jacaré", "Porco", "Ovelha", "Tucano", "Burro", "Coelho", "Zé"]
var vps: Array[SubViewport] = []


func gente(times: Array) -> Array:
	var r := []
	for i in 12:
		r.append({"id": i + 1, "nome": NOMES[i], "visual": VIS[i], "time": times[i % times.size()], "arma": P.Armas.PRINCIPAIS[i % 4], "eu": i == 0,
			"bicho": i > 2 and i < 11, "abates": (i * 7 + 5) % 17, "quedas": (i * 5) % 9, "ajudas": i % 4, "ping": 20 + i * 3})
	return r


func tela() -> Tela:
	var vp := SubViewport.new()
	vp.size = Vector2i(1280, 720)
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	vps.append(vp)
	var g := TextureRect.new()
	var gt := GradientTexture2D.new()
	gt.gradient = Gradient.new()
	gt.gradient.colors = PackedColorArray([Color(0.5, 0.68, 0.85), Color(0.6, 0.47, 0.32)])
	gt.fill_to = Vector2(0, 1)
	g.texture = gt
	vp.add_child(g)
	g.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var t := Tela.new()
	vp.add_child(t)
	t.monta(self)
	return t


func dados(mais := {}) -> Dictionary:
	var d := {"vida": 64.0, "vida_max": 100, "arma": "fuzil", "pente": 5, "reserva": 96, "abacaxis": 2, "recarregando": 0.0, "mirando": false, "luneta": false,
		"abre": 16.0, "time": 0, "tempo": 272.4, "protegido": false,
		"placar": [{"nome": "Vermelho", "pontos": 14, "cor": P.cor(0), "eu": true, "time": 0}, {"nome": "Azul", "pontos": 17, "cor": P.cor(1), "eu": false, "time": 1}]}
	d.merge(mais, true)
	return d


func junta(base: String) -> void:
	for _f in 40:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var img := Image.create(2560, 1440, false, Image.FORMAT_RGBA8)
	for i in vps.size():
		var q := vps[i].get_texture().get_image()
		q.convert(Image.FORMAT_RGBA8)
		img.blit_rect(q, Rect2i(0, 0, 1280, 720), Vector2i(i % 2 * 1280, i / 2 * 720))
	img.save_png(base)
	for v in vps:
		v.queue_free()
	vps.clear()


func clica(vp: SubViewport, p: Vector2) -> void:
	for ap in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.position = p
		e.global_position = p
		e.pressed = ap
		vp.push_input(e, true)
		await get_tree().process_frame


func _ready() -> void:
	var args := Array(OS.get_cmdline_user_args()).filter(func(a: String) -> bool: return not a.begins_with("--"))
	var base: String = args[0] if not args.is_empty() else "user://arena_tela"
	var regras := {"alvo": 20, "minutos": 5, "bichos": 8, "nivel": 1, "fogo_amigo": false}
	var g := gente([0, 1, -1, 1, 0])
	var a := tela()
	a.espera({"jogadores": g, "regras": regras, "anfitriao": true})
	var b := tela()
	b.jogo(dados({"recarregando": 0.6}))
	var img := Image.create(240, 176, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.45, 0.4, 0.3))
	for r in [Rect2i(20, 20, 50, 40), Rect2i(100, 60, 40, 60), Rect2i(170, 20, 40, 30), Rect2i(150, 130, 60, 20)]:
		img.fill_rect(r, Color(0.75, 0.68, 0.55))
	b.radar(ImageTexture.create_from_image(img), Rect2(-30, -22, 60, 44), [{"p": Vector3(-22, 0, 4), "eu": true, "giro": 0.6}, {"p": Vector3(-18, 0, -4), "cor": P.cor(0)}, {"p": Vector3(-26, 0, 9), "cor": P.cor(1)}, {"p": Vector3(20, 0, 9), "cor": P.cor(1)}])
	b.morte(g[3], "frigideira", g[4], false, false)
	b.morte(g[0], "olheiro", g[1], true, true)
	b.morte(g[5], "abacaxi", g[2], false, false)
	b.morte({}, "abacaxi", g[6], false, false)
	b.morte(g[7], "pistola", g[8], false, false)
	b.aviso("Faltam %s pontos" % 3)
	var c := tela()
	c.jogo(dados({"arma": "olheiro", "luneta": true, "mirando": true, "vida": 22.0, "tempo": 24.0, "pente": 0, "protegido": false}))
	var d := tela()
	d.espera({"jogadores": g, "regras": regras, "anfitriao": true})
	d.jogo(dados({"vida": 0.0}))
	d.morri(g[1], "escopeta", 4.0)
	# efeitos rápidos parados no ponto, para a foto
	for _f in 34:
		await get_tree().process_frame
	b.acertei(true, false)
	b.levei(PI / 2, 40)
	b.levei(PI, 10)
	c.acertei(false, true)
	c._hud.mira.set_process(false)
	for m in [b, c]:
		m._hud.mira.set_process(false)
		m._hud.mira.queue_redraw()
	# cliques e teclas
	var ouvi := []
	a.escolheu_time.connect(func(t: int): ouvi.append(["time", t]))
	a.escolheu_arma.connect(func(n: String): ouvi.append(["arma", n]))
	a.regra.connect(func(n: String, v: Variant): ouvi.append([n, v]))
	a.bicho.connect(func(n: int): ouvi.append(["bichos", n]))
	a.comeca.connect(func(): ouvi.append(["comeca"]))
	a.equilibra.connect(func(): ouvi.append(["equilibra"]))
	for p: PanelContainer in a.find_children("*", "PanelContainer", true, false):
		if p.has_meta("time"):
			await clica(vps[0], p.get_global_rect().get_center())
	for bt: Button in a.find_children("*", "Button", true, false):
		if bt.icon == null or bt.icon.resource_path.get_file() != "sign-out.svg":
			await clica(vps[0], bt.get_global_rect().get_center())
	print("CLIQUES ", ouvi)
	d.escolheu_arma.connect(func(n: String): print("TECLA ", n))
	var k := InputEventKey.new()
	k.physical_keycode = KEY_3
	k.pressed = true
	vps[3].push_input(k)
	var t0 := Time.get_ticks_usec()
	for i in 2000:
		b.jogo(dados())
	var t1 := Time.get_ticks_usec()
	for i in 2000:
		dados()
	print("CUSTO jogo() parado: %.4f ms" % ((t1 - t0 - (Time.get_ticks_usec() - t1)) / 2000000.0))
	b.jogo(dados({"recarregando": 0.6}))
	await junta(base + "1.png")
	var e := tela()
	e.jogo(dados({"protegido": true, "arma": "frigideira"}))
	e.placar(true, gente([0, 1, 2, -1]))
	var f := tela()
	f.fim({"placar": dados().placar + [{"nome": "Verde", "pontos": 6, "cor": P.cor(2), "eu": false, "time": 2}], "linhas": gente([0, 1, 2]), "anfitriao": true})
	var s := tela()
	var todos := gente([-1])
	s.fim({"placar": todos.map(func(j: Dictionary) -> Dictionary: return {"id": j.id, "nome": j.nome, "pontos": j.abates, "cor": P.SEM, "eu": j.eu}), "linhas": todos, "anfitriao": false})
	var z := tela()
	z.espera({"jogadores": todos, "regras": regras, "anfitriao": false})
	await junta(base + "2.png")
	get_tree().quit()
