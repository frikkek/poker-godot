## Donos da Praça online: regras do dono, ações dos amigos, leilão com lances de dois, pedido inválido recusado, queda e volta. Abra 3 vezes no mesmo PC.
## Uso: Godot --headless --path poker res://tests/online_donos.tscn -- host | Ana | Beto
extends "res://tests/online.gd"
const CENA := "res://scenes/donos.tscn"
const Jogo := preload("res://scripts/donos/donos_game.gd")


func _vai() -> void:   # enquanto net.gd não conhece o jogo, o teste abre a cena por conta própria
	Net.game = "donos"
	get_tree().change_scene_to_file(CENA)


func _host() -> void:
	if Net.SCENES.has("donos"):
		check(Net.start_group("donos") == "", "abriu o donos")
	else:
		check(Net.host() == "", "abriu a sala (net.gd ainda sem \"donos\")")
		_vai()
	check(await until(func(): return here() == "donos" and scene().peer_seat.size() == 2, 25.0), "dois amigos sentaram")
	var c := scene()
	await pause(1.5)
	c.regras = Jogo.limpa({"notas": 2500, "rodadas": 10, "vez": 30})
	c._after_change()
	await pause(0.5)
	c._start_match()
	var ana: int = c._gi(c.names.find("Ana"))
	var beto: int = c._gi(c.names.find("Beto"))
	c.game.turn = ana
	c._after_change()
	check(await until(func(): return c.game.evento.n >= 1, 15.0), "a Ana jogou os dados")
	c.game.players[ana].casa = 12   # daqui em diante, uma compra certa
	c.game.phase = "comprar"
	c.game._fila = []
	c.game._de_novo = false
	c.game.evento = {"n": int(c.game.evento.n) + 1, "lista": []}
	c._after_change()
	check(await until(func(): return c.game.phase == "leilao", 15.0), "a Ana recusou e abriu o leilão")
	check(await until(func(): return c.game.phase != "leilao", 25.0), "o leilão fechou sozinho")
	check(int(c.game.dono[12]) == beto, "a casa ficou com o Beto")
	check(await until(func(): return c.game.turn != ana, 15.0), "a Ana encerrou")
	await pause(3.0)
	var victim: int = c.peer_seat.find_key(c.names.find("Beto"))
	var s: int = c.names.find("Beto")
	Net.multiplayer.multiplayer_peer.disconnect_peer(victim)
	check(await until(func(): return c.peer_seat.values().has(s) and not c.peer_seat.has(victim), 15.0), "o Beto caiu e voltou para a mesma cadeira")
	await pause(5.0)


func _friend() -> void:
	await pause(2.0 if me == "Ana" else 3.0)
	Net.joined.connect(func(s):
		Net.my_seat = s
		_vai())
	Net.join_failed.connect(func(r): say("não entrou: " + r))
	Net.join("127.0.0.1")
	check(await until(func(): return here() == "donos" and not scene().state.get("lobby", true), 25.0), "partida começou")
	var c := scene()
	check(int(c.regras.notas) == 2500 and int(c.state.players[0].notas) == 2500, "recebi as regras do dono")
	var ana: int = c._gi(c.names.find("Ana"))
	if me == "Ana":
		check(await until(func(): return int(c.state.turn) == ana and not c._mostrando, 10.0), "minha vez")
		Net.request_action("donos:[[[", 0)   # lixo não derruba o host
		Net.request_action("donos:[\"propor\",{\"para\":99,\"da\":7}]", 0)
		c._mine("rolar")
		check(await until(func(): return c.state.phase == "comprar" and int(c.state.players[ana].casa) == 12 and not c._mostrando, 15.0), "parei na Loja de Chapéus")
		c._mine("recusar")
		check(await until(func(): return c.state.phase == "leilao", 8.0), "leilão aberto")
		c._mine("lance", 10)
		check(await until(func(): return c.state.phase == "leilao" and int(c.state.leilao.lance) >= 60, 8.0), "vi o lance do Beto")
		check(await until(func(): return c.state.phase == "acoes" and not c._mostrando, 15.0), "o leilão acabou")
		c._mine("encerrar")
	else:
		var n: int = c._ultimo_ev
		Net.request_action("donos:[\"rolar\",null]", 0)   # fora da vez: não vale
		check(await until(func(): return c.state.phase == "leilao" and int(c.state.leilao.lance) == 10, 40.0), "vi o lance da Ana")
		check(c._prazo > c._relogio, "vejo o tempo do leilão (%.1f s)" % (c._prazo - c._relogio))
		c._mine("lance", 60)
		check(await until(func(): return int(c.state.dono[12]) == c._gi(c.my_seat), 15.0), "comprei no leilão")
		check(c.tab._dono[12] == c._gi(c.my_seat) and c._ultimo_ev > n, "e a plaquinha é minha")
		check(c._pulos == 0, "nenhum evento perdido")
		await pause(5.0)   # o host me derruba e eu volto sozinho
		c = scene()
		if not Net.SCENES.has("donos"):
			say("PULADO  volta depois da queda: falta \"donos\" em Net.SCENES")
			return
		check(here() == "donos" and c.kinds[c.my_seat] == "peer" and c.names[c.my_seat] == "Beto" and int(c.state.dono[12]) == c._gi(c.my_seat) and c.tab._dono[12] == c._gi(c.my_seat), "caí, voltei e a casa é minha")
		return
	check(c._pulos == 0, "nenhum evento perdido")
	await pause(4.0)
