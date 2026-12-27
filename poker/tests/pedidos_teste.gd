## Bichos obedecendo no salão: me segue, fica, vem, senta, dança, piano, pode ir; por outra sala e pelo mapa. Uso: --headless res://tests/pedidos_teste.tscn
extends Node
var falhas := 0


func ok(c: bool, n: String) -> void:
	print("  OK  " if c else "FALHOU ", n)
	falhas += 0 if c else 1


func _ready() -> void:
	Settings.bot_voice = 0
	Engine.time_scale = 3.0
	Engine.physics_ticks_per_second = 180
	var sc: Node = (load("res://scenes/lobby.tscn") as PackedScene).instantiate()
	add_child(sc)
	while sc.casa._grade == null:
		await get_tree().process_frame
	await get_tree().create_timer(1.0).timeout
	var pl: Node3D = sc.player
	pl.position = Vector3(0, 0.05, 2.8)
	var a: Node3D = sc.npcs[0]
	var b: Node3D = sc.npcs[1]
	for n in [a, b]:
		n._larga_tudo("parado", 60.0)
		n._leave_seat()
		n.global_position = sc.casa.solto(pl.position + Vector3(1.5 if n == a else -1.5, 0, 1.0))
		n.target = n.global_position
	# por voz: chamando pelo nome
	Settings.ouvido.ouvi.emit(str(preload("res://scripts/banco_falas.gd").NOMES[a.look][0]) + " me segue")
	await espera(1.2)
	ok(a.intent == "seguir", "por voz, “%s, me segue”" % a.look)
	sc.pede(b, "segue")
	ok(b.intent == "seguir", "pelo painel, segue")
	for p in [[Vector3(-7.5, 0.05, -7.6), "até a porta das salas"], [Vector3(-7.5, 0.05, -10.0), "corredor dos jogos"], [Vector3(-9, 0.05, -12.4), "sala do dominó"]]:
		await anda(pl, p[0])
		await espera(7.0)
		var d := maxf(plano(a, pl), plano(b, pl))
		ok(d < 3.6, "%s: os dois perto de mim (%.1f m)" % [p[1], d])
	sc.mapa.vai(Vector3(-20.0, 0.05, -10), PI / 2)
	await espera(5.0)
	ok(maxf(plano(a, pl), plano(b, pl)) < 4.0, "fui para o quintal pelo mapa e eles vieram (%.1f e %.1f)" % [plano(a, pl), plano(b, pl)])
	sc.pede(a, "fica")
	var onde: Vector3 = a.global_position
	await anda(pl, Vector3(-27, 0.05, -10.5))
	await espera(6.0)
	ok(a.intent == "parado" and a.global_position.distance_to(onde) < 0.6, "fica parado: ficou")
	ok(plano(b, pl) < 3.6, "o outro continuou comigo (%.1f)" % plano(b, pl))
	sc.pede(a, "vem")
	await espera(9.0)
	for k in 8:
		if plano(a, pl) >= 2.2:
			await espera(1.0)
	ok(plano(a, pl) < 2.2, "vem cá: veio (%.1f m)" % plano(a, pl))
	sc.pede(b, "senta")
	await espera(9.0)
	for k in 12:   # a cadeira livre pode estar longe
		if not b.toon.sitting:
			await espera(1.0)
	ok(b.toon.sitting, "senta aí: sentou (%s, a %.1f m da cadeira)" % [b.intent, -1.0 if b.seat.is_empty() else Vector2(b.global_position.x - b.seat.pos.x, b.global_position.z - b.seat.pos.z).length()])
	sc.pede(a, "danca")
	await espera(0.5)
	ok(a.toon.emote in a.Toon.DANCES, "dança: %s" % a.toon.emote)
	sc.pede(a, "solta")
	ok(a.intent != "parado" and a.lider == null, "pode ir: está livre")
	var livre: Array = sc.casa.programas.filter(func(g): return g.tipo == "piano")
	if is_instance_valid(livre[0].quem if livre[0].has("quem") else null):
		livre[0].quem._larga_tudo("parado", 60.0)
	b.global_position = Vector3(14, 0.05, 3)
	sc.pede(b, "toca")
	await espera(16.0)
	ok(b.prog.get("tipo", "") == "piano" or b.intent == "seguir", "toca piano: foi (%s)" % str(b.prog.get("tipo", "")))
	sc._assusta(b.global_position)
	a._larga_tudo("parado", 60.0)
	a._leave_seat()
	a.global_position = Vector3(-26, 0.05, -10)
	a.intent = "passear"
	sc._assusta(a.global_position + Vector3(1, 0, 0))
	ok(a.intent == "foge", "tiro perto: corre")
	sc._apontaram(b, pl)
	print("RESULTADO: %d falhas" % falhas)
	get_tree().quit()


func plano(a: Node3D, b: Node3D) -> float:
	return Vector2(a.global_position.x - b.global_position.x, a.global_position.z - b.global_position.z).length()


func espera(s: float) -> void:
	await get_tree().create_timer(s).timeout


func anda(pl: Node3D, p: Vector3) -> void:
	var de := pl.position
	var n := int(de.distance_to(p) / 0.08) + 1
	for k in n:
		pl.position = de.lerp(p, float(k + 1) / n)
		await get_tree().physics_frame
