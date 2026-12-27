## Entrar com a partida rolando: abra 5 cópias. Uso: --headless --path poker res://tests/online_meio.tscn -- host|A1|A2|A3|A4 <jogo>
## Host começa cheio de bichos; os amigos pegam o lugar deles; quem sobra assiste e senta quando alguém sai (só cabe em mesa de 4).
extends Node
var me := ""
var t0 := 0.0


func _ready() -> void:
	me = OS.get_cmdline_user_args()[0]
	Settings.player_name = me
	Settings.bot_voice = 0
	t0 = Time.get_ticks_msec() / 1000.0
	_run.call_deferred()


func check(c: bool, s: String) -> void:
	print("[%s %.1f] %s%s" % [me, Time.get_ticks_msec() / 1000.0 - t0, "OK  " if c else "FALHOU ", s])


func until(c: Callable, secs: float) -> bool:
	var t := 0.0
	while t < secs:
		if c.call():
			return true
		await get_tree().create_timer(0.1).timeout
		t += 0.1
	return false


func _run() -> void:
	var jogo := OS.get_cmdline_user_args()[1]
	reparent(get_tree().root)
	get_tree().current_scene = null
	if me == "host":
		Net.start_group(jogo)
		await get_tree().scene_changed
		await get_tree().create_timer(0.5).timeout
		var d := get_tree().current_scene
		while d._free_seat() != -1:
			d._add_bot()
		if jogo == "poker":
			d.new_hand()
		else:
			d._start_match()
		check(true, "começou com %d bichos" % d.kinds.count("bot"))
		check(await until(func(): return d.peer_seat.size() == 3, 20.0), "3 amigos sentaram no lugar dos bichos")
		if jogo != "poker":
			check(d.peer_seat.values().all(func(s): return d.game.names[d.order.find(s)] == d.names[s] if jogo == "sinuca" else d.game.players[d.order.find(s)].name == d.names[s]), "nomes certos nas regras")
		if d.kinds.size() == 4:
			check(await until(func(): return d.get_meta("vendo").size() == 1, 12.0), "o 4º amigo está assistindo")
			await until(func(): return d.get_meta("vendo").is_empty() and d.peer_seat.size() == 3 and "A4" in d.names, 15.0)
			check("A4" in d.names, "A4 sentou quando o A1 saiu: %s" % str(d.names))
		else:
			check(await until(func(): return d.peer_seat.size() == 4, 12.0), "o 4º também sentou")
		await get_tree().create_timer(3.0).timeout
	else:
		await get_tree().create_timer(1.5 + int(me[1]) * (0.7 if me != "A4" else 1.2)).timeout
		var viu := []
		Net.joined.connect(func(s):
			Net.my_seat = s
			viu.append(s)
			get_tree().change_scene_to_file(Net.SCENES[Net.game]))
		Net.join_failed.connect(func(r): check(false, "não entrou: " + r))
		Net.join("127.0.0.1")
		check(await until(func(): return not viu.is_empty() and get_tree().current_scene != null and not get_tree().current_scene.state.is_empty(), 15.0), "entrei, cadeira %s" % str(viu))
		var c := get_tree().current_scene
		await get_tree().create_timer(1.0).timeout
		if me == "A1":
			await get_tree().create_timer(9.0 if jogo in ["domino", "sinuca", "pavio"] else 4.0).timeout
			Net.leave()
		elif me == "A4" and c.kinds.size() == 4:
			check(c.my_seat == -1, "estou assistindo")
			if jogo == "domino":
				check(c.state.players.all(func(p): return p.hand.is_empty() or c.state.round_over), "não vejo as peças de ninguém")
			check(await until(func(): return get_tree().current_scene != null and is_instance_valid(get_tree().current_scene) and "my_seat" in get_tree().current_scene and get_tree().current_scene.my_seat >= 0, 20.0), "ganhei a cadeira que vagou")
			await get_tree().create_timer(1.0).timeout
		else:
			await until(func(): return Net.mode == Net.Mode.SOLO, 22.0)
	Net.leave()
	get_tree().quit()
