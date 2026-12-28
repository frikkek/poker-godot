## Pavio Curto online: regras do dono chegam a todos, a mira de um aparece para os outros, e o tempo da vez vale. Abra 3 vezes no mesmo PC.
## Uso: Godot --headless --path poker res://tests/online_pavio.tscn -- host | Ana | Beto
extends "res://tests/online.gd"
const PG := preload("res://scripts/pavio/pavio_game.gd")


func _host() -> void:
	check(Net.start_group("pavio") == "", "abriu o pavio")
	check(await until(func(): return here() == "pavio" and Net.members.size() == 2, 20.0), "dois amigos entraram")
	var c := scene()
	await pause(2.0)
	c._bots_running = true
	c.regras = PG.limpa({"vidas": 3, "tempo": 12, "conta": false})
	c._after_change()
	await pause(1.0)
	c._start_match()
	var ana: int = c._gi(c.names.find("Ana"))
	var beto: int = c._gi(c.names.find("Beto"))
	c.game.turn = ana
	c.game.fila = [false, true, false, false, true]
	c._after_change()
	check(await until(func(): return c._apontando == [ana, beto], 15.0), "o host sabe que a Ana mira no Beto")
	await pause(0.6)
	check(c._mira.get("em", -1) == c.names.find("Beto"), "e desenha")
	check(await until(func(): return c.game.fila.size() == 4, 15.0), "a Ana atirou")
	var vez: int = c.game.turn
	var n: int = c.game.fila.size()
	check(c._apontando.is_empty() and vez != ana, "a vez passou e a mira acabou")
	check(await until(func(): return c.game.turn != vez or c.game.fila.size() < n, 25.0), "o tempo de quem ficou parado acabou e a mesa andou")
	await pause(6.0)


func _friend() -> void:
	await pause(2.0 if me == "Ana" else 3.0)
	Net.joined.connect(func(s):
		Net.my_seat = s
		get_tree().change_scene_to_file(Net.SCENES[Net.game]))
	Net.join_failed.connect(func(r): say("não entrou: " + r))
	Net.join("127.0.0.1")
	check(await until(func(): return here() == "pavio" and not scene().state.get("lobby", true), 25.0), "partida começou")
	var c := scene()
	check(int(c.regras.vidas) == 3 and int(c.regras.tempo) == 12 and int(c.state.vidas_max) == 3, "recebi as regras do dono")
	var ana: int = c._gi(c.names.find("Ana"))
	var beto: int = c._gi(c.names.find("Beto"))
	if me == "Ana":
		check(await until(func(): return c.minha_vez(), 15.0), "minha vez")
		c.mira.liga("arma")
		check(c.mira.modo == "arma", "peguei a espingarda")
		for q in c.mira.pontos():
			if q[0] == beto:
				c.mira.teste = q[1]
		check(await until(func(): return c.mira.alvo == beto, 3.0), "grudei no Beto")
		await pause(2.5)
		check(c.mira.modo == "arma" and c._mira.get("em", -1) == c.names.find("Beto"), "continuo apontando")
		c.mira._confirma()
	else:
		check(await until(func(): return c._mira.get("em", -1) == c.my_seat, 20.0), "vejo a Ana me mirar")
		Net.request_action("mira::%d" % ana, 0)   # fora da vez: não vale
		await pause(0.5)
		check(c._mira.get("de", -1) == c.names.find("Ana"), "mira fora da vez é recusada")
	check(await until(func(): return int(c.state.turn) != ana and not c._mostrando and c._mira.is_empty(), 20.0), "depois do tiro a vez passou")
	if c.minha_vez():
		check(c._prazo > c._relogio, "vejo o tempo correndo (%.1f s)" % (c._prazo - c._relogio))
	await pause(3.0)
