## Partida de verdade nas cenas (cartada, blackjack, roleta, sinuca): bichos + um "humano" automático.
## Serve para achar erro de script no meio do jogo. Uso: Godot --headless --path poker res://tests/partida.tscn -- cartada [segundos]
extends Node


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var which := args[0]
	var secs := float(args[1]) if args.size() > 1 else 50.0
	reparent(get_tree().root)
	get_tree().current_scene = null
	Net.leave()
	get_tree().change_scene_to_file("res://scenes/%s.tscn" % which)
	await get_tree().scene_changed
	var sc := get_tree().current_scene
	for k in (1 if which == "sinuca" else 3):
		sc._add_bot()
	sc._start_match()
	var mine := 0
	var t := 0.0
	var antes := ""
	var trocas := 0
	while t < secs:
		await get_tree().create_timer(1.0).timeout
		t += 1.0
		if sc.game == null:
			continue
		var g: RefCounted = sc.game
		var me: int = sc._gi(sc.my_seat)
		if which == "sinuca" and "%s %d" % [g.phase, g.turn] != antes:   # ritmo da partida
			antes = "%s %d" % [g.phase, g.turn]
			trocas += 1
			print("  %2d s: %s" % [int(t), antes])
		match which:
			"cartada":
				var acting: int = g.turn if g.pending.is_empty() else me
				if g.phase == "play" and acting == me and (g.pending.is_empty() or g.turn == me):
					var m: Array = g.bot_move(me)
					sc._mine(m[0], m[1], m[2])
					mine += 1
			"blackjack":
				if g.phase == "bet" and g.players[me].state == "bet":
					sc._mine("bet", 10)
					mine += 1
				elif g.phase == "play" and g.to_act == me:
					sc._mine(g.bot_action(me))
					mine += 1
			"roulette":
				if g.phase == "bet" and not g.players[me].ready:
					sc._mine("ready")
					mine += 1
			"pavio":
				if g.phase == "play" and g.turn == me and not sc._mostrando:
					var m: Array = g.bot_move(me)
					sc._mine(m[0], m[1], m[2])
					mine += 1
			"sinuca":
				if g.phase == "aim" and g.turn == me:
					if g.ball_in_hand:
						g.pos[0] = g.bot_place(me)
						sc._place_mine()
					var s: Array = g.bot_shot(me)
					sc.aim = float(s[0])
					sc.power = float(s[1])
					sc._shoot_mine()
					mine += 1
	print("%s: %d s, humano jogou %d vezes, a mesa andou %d -> %s" % [which, int(secs), mine, trocas if which != "pavio" else int(sc.game.evento.n), "OK" if mine >= 2 or (mine == 1 and trocas >= 8) or which == "pavio" and int(sc.game.evento.n) >= 7 else "FALHOU"])
	get_tree().quit()
