## Sinuca online: um amigo espera a vez andando, atira no outro e fala com o bicho. Abra 3 vezes no mesmo PC.
## Uso: Godot --headless --path poker res://tests/online_sinuca.tscn -- host | Ana | Beto
extends "res://tests/online.gd"


func _host() -> void:
	check(Net.start_group("sinuca") == "", "abriu a sinuca")
	check(await until(func(): return here() == "sinuca" and Net.members.size() == 2, 20.0), "dois amigos entraram")
	await pause(2.0)
	var c := scene()
	c._bot_busy = true
	c._add_bot()
	c._start_match()
	c.game.turn = c.order.find(c.my_seat)
	c._after_change()
	var ana: int = c.names.find("Ana")
	var beto: int = c.names.find("Beto")
	var bolas: Array = c.game.pos.duplicate()
	c.aim = 0.5
	var caiu := {}
	var andou := false
	var falou := {}
	for k in 90:
		await pause(0.1)
		if c.holders[ana].position.distance_to(Vector3(-2.6, 0, 2.2)) < 0.4:
			andou = true
		for s in [beto, c.my_seat]:
			if c.passeio.caido(s):
				caiu[s] = true
		for d in preload("res://scripts/fala.gd").ditas:
			falou[d[1]] = true
	check(andou, "o host vê a Ana andando")
	check(caiu.has(beto), "o host vê o Beto cair com o tiro da Ana")
	check(caiu.has(c.my_seat), "o host leva tiro na vez dele")
	check(c.game.phase == "aim" and c.game.pos == bolas and absf(c.aim - 0.5) < 0.001 and c._my_turn(), "a jogada do host não mudou nada")
	check(not falou.is_empty(), "o bicho respondeu à Ana: %s" % str(falou.keys()))
	await pause(2.0)


func _friend() -> void:
	await pause(2.0 if me == "Ana" else 3.0)
	Net.joined.connect(func(s):
		Net.my_seat = s
		get_tree().change_scene_to_file(Net.SCENES[Net.game]))
	Net.join_failed.connect(func(r): say("não entrou: " + r))
	Net.join("127.0.0.1")
	check(await until(func(): return here() == "sinuca" and scene().game != null and not scene().state.get("lobby", true), 20.0), "partida começou")
	var c := scene()
	await pause(1.0)
	var eu: int = c.my_seat
	check(c.passeio.ativo, "estou passeando enquanto o host joga")
	var ana: int = c.names.find("Ana")
	var beto: int = c.names.find("Beto")
	if me == "Ana":
		c.passeio.pos = Vector3(-2.6, 0, 2.2)
		await pause(1.5)
		Net.lobby_event_send("ouvi", ["piada", ""])
		for s in [beto, 0]:
			var d: Vector3 = c.holders[s].position + Vector3(0, 1.1, 0) - c.passeio.pos - Vector3(0, 1.52, 0)
			c.passeio.yaw = atan2(-d.x, -d.z)
			c.passeio.pitch = atan2(d.y, Vector2(d.x, d.z).length())
			await pause(0.4)
			if c.passeio.mirado()[0] != s:
				say("nomes %s, acertei %s, eu em %s, alvo em %s, todos %s" % [c.names, c.passeio.mirado(), c.passeio.pos, c.holders[s].position, c.holders.map(func(h): return h.position if h else null)])
			check(c.passeio.mirado()[0] == s, "mirei na cadeira %d" % s)
			c.passeio.atira()
			await pause(1.2)
		check(c.passeio.caido(0), "vejo o host no chão")
	else:
		check(await until(func(): return c.passeio.caido(eu), 8.0), "levei o tiro da Ana")
		check(c.holders[ana].position.distance_to(Vector3(-2.6, 0, 2.2)) < 0.4, "vejo a Ana onde ela está")
	await pause(3.0)
