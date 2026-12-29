## Janelas da Noite dos Ossos: esqueleto arranca as seis tábuas, pula e vira esqueleto comum; a gente prega de volta e ganha dentes.
## Uso: Godot [--headless] --path poker res://tests/tabuas_teste.tscn -- [<base.png>] --teste   (com janela, fotografa cada momento)
extends Node3D

const Osso := preload("res://scripts/arena/arena_osso.gd")
var falhas := 0
var base := ""
var m: Node3D


func ok(c: bool, t: String) -> void:
	print("OK    " if c else "FALHA ", t)
	falhas += 0 if c else 1


func espera(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _foto(n: String) -> void:
	if base == "":
		return
	for _k in 2:
		await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(base.replace(".png", "_%s.png" % n))


func _ready() -> void:
	for a in OS.get_cmdline_user_args():
		if a.ends_with(".png"):
			base = a
	Settings.player_name = "Teste"
	Settings.bot_voice = 0
	m = load("res://scenes/arena.tscn").instantiate()
	add_child(m)
	await get_tree().process_frame
	m._regra("modo", "ondas")
	m._regra("mapa", "ossos")
	m._regra("bichos", 0)
	m.comeca()
	await espera(1.2)
	m.O._pausa = 9999.0
	m.O.onda = 3
	var t: Node3D = m.mapa.tabuas
	ok(t.tem.size() == m.mapa.janelas.size() and t.tem.all(func(x): return x == 63), "%d janelas, todas pregadas" % t.tem.size())
	for k in t.tem.size():
		var d: Vector3 = t.dentro(k) + Vector3(0, 1.1, 0)
		ok(m.livre(d, t.onde(k, Vector3(0, 1.4, -1.2))), "janela %d: o vão está aberto para a bala" % k)
		ok(not m.livre(d, t.onde(k, Vector3(1.6, 0.5, -1.2))), "janela %d: do lado é muro" % k)
		var perto: Array = m.O.postos.filter(func(p): return p.p.distance_to(t.onde(k, Vector3(0, 0, 0.5))) < 1.6)
		ok(perto.is_empty(), "janela %d: nenhuma barraca na frente" % k)
	var viva: Array = m.O._gente_viva()
	var so_patio := true
	for _i in 60:
		var k: int = m.O._janela(viva)
		so_patio = so_patio and k in [0, 1]
	ok(so_patio, "com as portas fechadas, só entram pelas janelas do pátio")
	var eu: Node3D = m.jogador
	eu.global_position = t.onde(0, Vector3(0.0, 0.02, 1.9))
	var o_: Vector3 = t.onde(0, Vector3(0, 1.0, 0)) - eu.global_position
	eu.yaw = atan2(-o_.x, -o_.z)
	eu.pitch = -0.06
	await espera(0.3)
	eu.global_position = t.onde(0, Vector3(0.0, 0.02, 1.9))
	await _foto("a_pregada")
	var ids := []
	for i in 3:
		m.O._n -= 1
		m._conta("ar_z_nasce", [m.O._n, 0, t.onde(0, Vector3(-0.6 + i * 0.6, 0, -2.6)), 0.0])
		m.O.ossos[m.O._n].janela = 0
		ids.append(m.O._n)
	m.R.gente[1].protegido = 0.0
	var vida0: float = m.R.gente[1].vida
	var t0 := Time.get_ticks_msec()
	var n := 0
	var trepou := 0
	while t.tem[0] != 0 and Time.get_ticks_msec() - t0 < 40000:
		await get_tree().process_frame
		m.R.gente[1].vida = vida0
		if 6 - t.quantas(0) > n:
			n = 6 - t.quantas(0)
			await espera(0.12)
			await _foto("b_arranca%d" % n)
	print("   abriram em %.1f s" % ((Time.get_ticks_msec() - t0) / 1000.0))
	ok(t.tem[0] == 0, "arrancaram as seis")
	eu.global_position = t.onde(0, Vector3(1.6, 0.02, 2.6))
	o_ = t.onde(0, Vector3(0, 1.0, 0)) - eu.global_position
	eu.yaw = atan2(-o_.x, -o_.z)
	t0 = Time.get_ticks_msec()
	var alto := 0.0
	while m.O.ossos[ids[0]].janela >= 0 and Time.get_ticks_msec() - t0 < 8000:
		await get_tree().process_frame
		var o: Node3D = m.O.ossos[ids[0]]
		alto = maxf(alto, o.global_position.y)
		if o.trepa > 0.0 and base != "":
			for u in [0.85, 0.6, 0.42, 0.2]:
				if trepou < 4 and o.trepa < Osso.TREPA * [0.85, 0.6, 0.42, 0.2][trepou]:
					trepou += 1
					await _foto("c_pula%d" % trepou)
	ok(m.O.ossos[ids[0]].janela < 0 and alto > 0.5, "o primeiro pulou (subiu %.2f m)" % alto)
	var de: Vector3 = m.O.ossos[ids[0]].global_position
	await espera(1.0)
	ok(m.O.ossos[ids[0]].global_position.distance_to(de) > 0.4 or m.O.ossos[ids[0]].bate > 0.0, "e veio atrás de mim")
	for id in ids:
		if m.O.ossos.has(id):
			m.O._quebra(m.O.ossos[id], 0, "", false, Vector3.UP)
	ok(m.O.ossos.is_empty(), "limpei os três")
	# ninguém sai do mapa pela janela aberta
	eu.global_position = t.onde(0, Vector3(0, 0.02, 1.0))
	for _k in 60:
		eu.velocity = (t.onde(0, Vector3(0, 0, -1)) - t.onde(0, Vector3.ZERO)) * 5.0 + Vector3(0, 3.0, 0)
		eu.move_and_slide()
		await get_tree().physics_frame
	ok((t.onde(0, Vector3(0, 0, 1)) - t.onde(0, Vector3.ZERO)).dot(eu.global_position - t.onde(0, Vector3.ZERO)) > 0.2, "eu não saio do mapa pela janela")
	# pregar de volta
	eu.global_position = t.onde(0, Vector3(0.0, 0.02, 1.35))
	o_ = t.onde(0, Vector3(0, 1.0, 0)) - eu.global_position
	eu.yaw = atan2(-o_.x, -o_.z)
	eu.pitch = 0.0
	await espera(0.3)
	ok(m.O.perto.has("janela"), "o aviso de pregar aparece")
	await _foto("d_vazia")
	var saldo: int = m.R.gente[1].dentes
	m.pede("z_prega", [0])
	m.pede("z_prega", [0])
	ok(t.quantas(0) == 1, "dois pedidos colados pregam uma só")
	for p in [[99], [-1], ["x"], []]:
		m.O.pedido(1, "z_prega", p)
	for i in 3:
		await espera(0.18 if i == 0 else 0.13)
		await _foto("e_prega%d" % i)
	for i in 5:
		await espera(0.62)
		m.pede("z_prega", [0])
		if i == 3:
			await espera(0.3)
			await _foto("e_prega9")
	await espera(0.8)
	ok(t.tem[0] == 63, "as seis de volta")
	ok(int(m.R.gente[1].dentes) - saldo == 60, "ganhei %d dentes" % (int(m.R.gente[1].dentes) - saldo))
	m.O.pedido(1, "z_prega", [0])
	ok(int(m.R.gente[1].dentes) - saldo == 60, "janela cheia não paga")
	m.O.pedido(1, "z_prega", [3])
	await _foto("f_fim")
	t.arranca(0, 5)
	var pac: Dictionary = m.O.pacote()
	ok(pac.tabuas[0] == 31, "quem chega no meio recebe as tábuas certas")
	print("TABUAS: %d falhas" % falhas)
	get_tree().quit(1 if falhas > 0 else 0)
