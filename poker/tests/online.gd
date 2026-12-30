## Teste online de verdade: abra 3 vezes (host, amigo Ana, amigo Beto), no mesmo PC.
## Uso: Godot --headless --path poker res://tests/online.tscn -- host | Ana | Beto
## Confere: entrar no mundo, ver os outros andando, ir junto para a mesa sem cair, voltar
## para a mesma cadeira depois de uma queda, mesa cheia, voltar ao salão e o "xau" do host.
extends Node
const ChatTeste := preload("res://scripts/ui/chat.gd")
var me := ""
var t0 := 0.0


func _ready() -> void:
	me = OS.get_cmdline_user_args()[0]
	Settings.player_name = me
	Settings.bot_voice = 0
	t0 = Time.get_ticks_msec() / 1000.0
	_run.call_deferred()


var _antes := ""
func _process(_d: float) -> void:   # cada mudança de estado da rede vai para o registro
	var a := "sala %s modo %d aceito %s indo '%s' tentativa %d porta '%s'" % [here(), Net.mode, Net._welcomed, Net._regroup_game, Net._attempt, "" if Net.porta == null else Net.porta.indo.get_file()]
	if a != _antes:
		_antes = a
		say("   " + a)


func say(s: String) -> void:
	print("[%s %.1f] %s" % [me, Time.get_ticks_msec() / 1000.0 - t0, s])


func check(c: bool, s: String) -> void:
	say(("OK      " if c else "FALHOU  ") + s)


func until(c: Callable, secs: float) -> bool:
	var t := 0.0
	while t < secs:
		if c.call():
			return true
		await get_tree().create_timer(0.1).timeout
		t += 0.1
	return false


func scene() -> Node:
	return get_tree().current_scene


func here() -> String:
	return "" if scene() == null else scene().scene_file_path.get_file().get_basename()


func pause(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _run() -> void:
	reparent(get_tree().root)
	get_tree().current_scene = null   # senão a troca de cena apaga este teste
	Net.disconnected.connect(func(r): say("desconectado: " + r))
	if me == "host":
		await _host()
	else:
		await _friend()
	say("FIM")
	Net.leave()
	get_tree().quit()


func _host() -> void:
	check(Net.start_group("lobby") == "", "abriu o mundo")
	check(await until(func(): return Net.members.size() == 2, 25.0), "dois amigos entraram")
	# espera de verdade os amigos carregarem o salão e saírem do lugar (PC ocupado demora mais)
	await until(func(): return scene().remotes.size() == 2 and scene().remotes.values().all(func(r): return r.target.x > 2.5), 25.0)
	var walked := 0
	for r in scene().remotes.values():
		say("amigo %s em (%.2f, %.2f)" % [r.name, r.target.x, r.target.z])
		# saiu do ponto de chegada (0; 2,8) e está perto de (4; 0 ou 1): um bicho pode ter esbarrado nele
		if r.target.x > 2.5 and r.target.x < 5.5 and r.toon.sitting == false:
			walked += 1
	check(walked == 2, "o host vê os 2 amigos andando (%d)" % walked)
	check(await until(func(): return ChatTeste.linhas.has(["Ana", "Teste do salão", true]), 8.0), "chat da Ana chegou ao host")
	var ids := Net.members.keys()
	Net.start_group("domino")
	check(await until(func(): return here() == "domino" and Net.members.size() == 2, 15.0), "os amigos vieram para o dominó")
	check(Net.multiplayer.get_peers().size() == 2 and ids.all(func(i): return Net.multiplayer.get_peers().has(i)), "ninguém precisou reconectar")
	var d := scene()
	d._start_match()
	await pause(1.0)
	var victim: int = d.peer_seat.keys()[0]
	var seat: int = d.peer_seat[victim]
	var pecas: Array = d.game.players[d._gi(seat)].hand.duplicate()
	var hand := pecas.size()
	var gone := {}
	Net.peer_left.connect(func(id: int): gone[id] = d.kinds[seat], CONNECT_ONE_SHOT)   # (no mesmo PC ele volta em menos de 0,1 s)
	Net.multiplayer.multiplayer_peer.disconnect_peer(victim)   # simula a conexão caindo
	await until(func(): return gone.has(victim), 5.0)
	check(gone.get(victim, "") == "bot", "um bicho assumiu o lugar de quem caiu")
	check(await until(func(): return d.kinds[seat] == "peer", 15.0), "quem caiu voltou para a mesma cadeira (com %d peças)" % hand)
	check(d.game.players[d._gi(seat)].hand == pecas, "mesmas peças")
	await pause(2.0)
	Net.start_group("lobby")
	check(await until(func(): return here() == "lobby" and Net.members.size() == 2, 15.0), "todos voltaram ao salão")
	Net.start_group("poker")
	check(await until(func(): return here() == "main" and Net.members.size() == 2, 15.0), "todos no poker")
	await pause(1.0)
	scene().new_hand()
	await pause(0.7)
	var mesa := scene()
	var caiu: int = mesa.peer_seat.keys()[0]
	var cadeira: int = mesa.peer_seat[caiu]
	var cartas: Array = mesa.table.players[cadeira].hole.duplicate()
	var fichas: int = mesa.table.players[cadeira].stack
	var saiu := {}
	Net.peer_left.connect(func(id): saiu[id] = true)
	Net.multiplayer.multiplayer_peer.disconnect_peer(caiu)
	check(await until(func(): return saiu.has(caiu) and mesa.kinds[cadeira] == "peer", 10.0), "voltou ao poker")
	check(cartas.size() == 2 and mesa.table.players[cadeira].hole == cartas and mesa.table.players[cadeira].stack == fichas, "mesmas cartas e fichas")
	Net.uids[-8] = "testeA"
	Net.uids[-9] = "testeB"
	Net.keep_seat(-8, "Igual", 3)
	check(Net.take_seat(-9, "Igual") == null and Net.take_seat(-8, "Outro") == 3, "nome igual não toma cadeira")
	Net.uids.erase(-8)
	Net.uids.erase(-9)
	await pause(3.0)
	Net.leave()


func _friend() -> void:
	await pause(3.0)
	Net.joined.connect(func(s):
		Net.my_seat = s
		get_tree().change_scene_to_file(Net.SCENES[Net.game]))
	Net.join_failed.connect(func(r): say("não entrou: " + r))
	Net.join("127.0.0.1")
	check(await until(func(): return here() == "lobby" and scene().remotes.size() >= 2, 20.0), "entrou no mundo e vê os outros")
	if me == "Ana":
		ChatTeste.eu.so_gente = true
		ChatTeste.eu.texto = "Teste do salão"
		ChatTeste.eu._manda()
	else:
		check(await until(func(): return ChatTeste.linhas.has(["Ana", "Teste do salão", true]), 6.0), "chat da Ana chegou ao Beto")
	scene().player.position = Vector3(4.0, 0.05, 0.0 if me == "Ana" else 1.0)
	await pause(2.0)
	if here() == "lobby":
		var other := 0
		for r in scene().remotes.values():
			if absf(r.target.x - 4.0) < 0.3:
				other += 1
		check(other == 1, "vê o outro amigo andando")
		check(Net.ping_ms() >= 0, "ping %d ms" % Net.ping_ms())
	check(await until(func(): return here() == "domino", 20.0), "foi junto para o dominó")
	check(await until(func(): return here() == "domino" and not scene().state.get("lobby", true) and scene().state.players[scene().order.find(scene().my_seat)].hand.size() > 0, 15.0), "recebeu as próprias peças")
	check(await until(func(): return here() == "lobby", 40.0), "voltou ao salão com o host")
	check(await until(func(): return here() == "main" and not scene().state.is_empty() and scene().state.hand_number > 0, 25.0), "recebeu cartas no poker")
	check(await until(func(): return Net.mode == Net.Mode.SOLO, 12.0), "soube que o host fechou")
