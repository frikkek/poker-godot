## Restaurante e discoteca no salão de verdade: res://tests/restaurante_teste.tscn   (com janela: -- <base.png> tira fotos)
## Senta, pede pelo cardápio, o garçom serve, pega da mesa e come; um bicho pede chope; caminho até a pista; botões da cabine.
extends Node

var erros := 0


func ok(c: bool, t: String) -> void:
	print(("  ok " if c else "  ERRO ") + t)
	erros += 0 if c else 1


func espera(f: Callable, s: float) -> void:
	var t := 0.0
	while not f.call() and t < s:
		await get_tree().create_timer(0.1).timeout
		t += 0.1


func foto(base: String, nome: String) -> void:
	if base == "":
		return
	await get_tree().create_timer(0.25).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(base.replace(".png", "_%s.png" % nome))


func olha(l: Node3D, em: Vector3, para: Vector3) -> void:
	l.player.position = em
	var o := em + Vector3(0, l.EYE, 0)
	var d := para - o
	l.yaw = atan2(-d.x, -d.z)
	l.pitch = atan2(d.y, Vector2(d.x, d.z).length())


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var base: String = a[0] if a.size() > 0 and a[0].ends_with(".png") else ""
	var l: Node3D = (load("res://scenes/lobby.tscn") as PackedScene).instantiate()
	add_child(l)
	await espera(func(): return l.casa != null and l.casa._grade != null, 30.0)
	ok(l.garcons.garcons.size() == 2, "dois garçons contratados")
	for g in l.garcons.garcons:
		ok(l.casa.rota(g.n.global_position, g.posto).size() > 0 and not l.casa.apertado(l.casa.solto(g.posto)), "posto livre: %s" % l.casa.solto(g.posto))
	# assentos do restaurante
	var meus: Array = l.seats.filter(func(s): return not l.garcons.mesa_de(s.pos).is_empty() and s.pos.y > -1.0)
	ok(meus.size() >= 22, "%d lugares nas mesas" % meus.size())
	for s in meus:
		var q: Vector3 = l.garcons._lado(s.pos)
		if q.distance_to(s.pos) > 1.9:
			ok(false, "garçom fica longe de %s: %s" % [s.pos, q])
	AudioServer.set_bus_mute(AudioServer.get_bus_index("Music"), false)
	Engine.time_scale = 4.0
	for k in [6, 0, 10]:
		var s: Dictionary = meus.filter(func(x): return x.who == null and absf(x.pos.z) > 2.0).pick_random()
		l._toggle_sit(s)
		ok(not l.garcons.opcao().is_empty(), "sentado, o F abre o cardápio")
		l.garcons.pede(k)
		var tipo: String = l.garcons.MENU[k]
		var achou := func() -> String:
			for id in l.coisas.lista:
				if l.coisas.lista[id].tipo == tipo and id.begins_with("s") and l.coisas.lista[id].corpo.global_position.distance_to(s.pos) < 1.4:
					return id
			return ""
		await espera(func(): return l.garcons.garcons.any(func(g): return g.fase == "leva" and g.ped.get("npc") == null), 90.0)
		if base != "" and k == 6:
			var g: Dictionary = l.garcons.garcons.filter(func(x): return x.fase == "leva")[0]
			Engine.time_scale = 1.0
			await get_tree().create_timer(1.0).timeout
			var c := Camera3D.new()
			c.fov = 45
			l.add_child(c)
			c.global_position = g.n.global_position - g.n.toon.global_basis.z.normalized() * 1.9 + Vector3(0.3, 1.3, 0.3)
			c.look_at(g.n.global_position + Vector3(0, 0.95, 0))
			c.make_current()
			await foto(base, "garcom")
			c.queue_free()
			l.camera.make_current()
			Engine.time_scale = 4.0
		var perto := [INF]   # a bandeja não pode passar na minha cara
		await espera(func():
			for g in l.garcons.garcons:
				if g.fase == "leva" and g.ped.get("npc") == null and g.n._arrived and g.t > 0.0 and g.t < 0.4 and g.n.toon.carry != null:
					perto[0] = minf(perto[0], g.n.toon.carry.global_position.distance_to(l.camera.global_position))
			return achou.call() != "", 90.0)
		ok(perto[0] > 0.5, "a bandeja ficou a %.2f m dos meus olhos" % perto[0])
		var id: String = achou.call()
		ok(id != "", "%s chegou à mesa" % tipo)
		if id == "":
			l._stand_up()
			continue
		var d: Dictionary = l.coisas.lista[id]
		ok(absf(d.corpo.global_position.y + l.garcons.pe(tipo) - 0.695) < 0.02, "em cima da mesa (%.3f)" % d.corpo.global_position.y)
		var para: Vector3 = d.corpo.global_position - l.camera.global_position
		l.yaw = atan2(-para.x, -para.z)
		l.pitch = atan2(para.y, Vector2(para.x, para.z).length())
		await get_tree().create_timer(0.5).timeout
		await foto(base, "mesa_%s" % tipo)
		l.coisas.pega(id)
		ok(l.held != null, "peguei")
		await get_tree().create_timer(0.6).timeout
		await foto(base, "mao_%s" % tipo)
		for m in 3:
			l._drink()
			await get_tree().create_timer(1.6).timeout
		ok(l.held == null if k != 0 else l.held != null, "comi tudo" if k != 0 else "bebi")
		if l.held != null:
			l.coisas.joga()
		l._stand_up()
		await get_tree().create_timer(0.5).timeout
	# bicho sentado pede chope
	var n: Node3D = l.npcs[0]
	n.vai_sentar(meus.filter(func(x): return x.who == null and absf(x.pos.z) > 2.0)[0], 400.0)
	await espera(func(): return n.toon.sitting, 60.0)
	l.garcons._bichos = 0.0
	await espera(func(): return n.levando == 1, 90.0)
	print("bicho: levando %d sentado %s intent %s fila %s fases %s" % [n.levando, n.toon.sitting, n.intent, l.garcons.fila, l.garcons.garcons.map(func(g): return [g.fase, g.n.intent, g.n.down, g.n.global_position, g.alvo])])
	ok(n.levando == 1 or not n.toon.sitting, "o bicho sentado ganhou o chope")
	# discoteca
	var alvo: Vector3 = l.casa.solto(Vector3(21.2, -3.2, 15))
	ok(alvo.y < -3.0, "pista no fundo (%s)" % alvo)
	var r: Array = l.casa.rota(Vector3(0, 0, 3), alvo)
	var desce := r.filter(func(p): return Vector2(p.x, p.z).distance_to(Vector2(alvo.x, alvo.z)) < 0.6)
	ok(r.size() > 3 and not desce.is_empty(), "caminho do salão até a pista: %d quinas" % r.size())
	var b: Node3D = l.npcs[1]
	b.global_position = l.casa.solto(Vector3(8, 0, 12.5))
	b.vai_programa(l.casa.programas.filter(func(p): return p.sala == "disco")[0], 60.0)
	b._mandado = true
	await espera(func(): return b._arrived, 60.0)
	ok(b._arrived and b.global_position.y < -2.9, "o bicho desceu e dança (%s)" % b.global_position)
	Engine.time_scale = 1.0
	# eu desço a pé
	olha(l, Vector3(10.4, 0.05, 12.5), Vector3(16, 0, 12.5))
	var w := InputEventKey.new()
	w.keycode = KEY_W
	w.physical_keycode = KEY_W
	w.pressed = true
	Input.parse_input_event(w)
	await espera(func(): return l.player.position.x > 16.8, 9.0)
	var solta := w.duplicate()
	solta.pressed = false
	Input.parse_input_event(solta)
	ok(l.player.position.x > 16.5 and absf(l.player.position.y + 3.2) < 0.15, "desci a escada andando (%s)" % l.player.position)
	await get_tree().create_timer(3.0).timeout
	ok(l.casa.sala_de(l.player.global_position) == "disco", "estou na discoteca")
	var mus: Node = preload("res://scripts/musica.gd").pega()
	ok(mus.lugar == "disco" and mus.faixas.size() == 8, "música da pista: %s" % mus.titulo)
	var antes: String = mus.titulo
	olha(l, Vector3(24.1, -3.15, 14.4), Vector3(25.4, -2.2, 14.6))
	await get_tree().create_timer(0.3).timeout
	var op: Dictionary = l.casa.opcao(l.player.position)
	ok(str(op.get("hint", "")).contains("música"), "botão da música")
	op.act.call()
	await get_tree().create_timer(0.3).timeout
	ok(mus.titulo != antes, "trocou para %s" % mus.titulo)
	l.casa.muda("disco_f", 1)
	for q in [["entrada", Vector3(16.8, -3.15, 12.6), Vector3(24, -2.2, 15.4), 0], ["dj", Vector3(22.0, -3.15, 15.0), Vector3(25.6, -1.8, 15.0), 1], ["bar", Vector3(21.6, -3.15, 15.6), Vector3(19.4, -2.4, 20), 2], ["sofas", Vector3(20.6, -3.15, 16.0), Vector3(20.6, -2.6, 10), 3], ["escada", Vector3(11.7, 0.05, 12.5), Vector3(16, -1.9, 12.5), 0], ["porta", Vector3(7.6, 0.05, 11.2), Vector3(11, 1.2, 12.5), 0]]:
		if base != "":
			l.casa.muda("disco_l", q[3])
			olha(l, q[1], q[2])
			await get_tree().create_timer(1.6).timeout
			await foto(base, q[0])
	if base != "":
		olha(l, Vector3(-2.2, 0.05, -2.2), Vector3(-7, 0.6, -5.6))
		await get_tree().create_timer(1.5).timeout
		await foto(base, "restaurante")
		l._toggle_sit(meus.filter(func(x): return x.who == null)[0])
		l.garcons.abre()
		await get_tree().create_timer(1.0).timeout
		await foto(base, "cardapio")
	print("RESTAURANTE: %d erro(s)" % erros)
	get_tree().quit(erros)
