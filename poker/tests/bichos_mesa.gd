## Teste com a cena de verdade: deixa os bichos jogarem e confere que
##  1) nenhum bicho joga no lugar do humano; 2) eles não jogam em dobro (tempo mínimo entre jogadas).
## Uso: Godot --headless --path poker res://tests/bichos_mesa.tscn -- main|domino [segundos]
extends Node


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var which := args[0]
	var secs := float(args[1]) if args.size() > 1 else 60.0
	reparent(get_tree().root)
	get_tree().current_scene = null   # senão a troca de cena apaga este teste
	Net.leave()
	get_tree().change_scene_to_file("res://scenes/%s.tscn" % which)
	await get_tree().scene_changed
	var sc := get_tree().current_scene
	if which == "domino":
		sc._add_bot()
		sc._add_bot()
		sc._start_match()
	var intruder := 0
	var plays := 0
	var fast := 0
	var last_t := 0.0
	var prev := _who(sc, which)
	var prev_n := _count(sc, which)
	var my_turn_t := 0.0
	var t := 0.0
	while t < secs:
		await get_tree().process_frame
		var dt := get_process_delta_time()
		t += dt
		var who := _who(sc, which)
		var n := _count(sc, which)
		if n != prev_n:
			if prev == "you":
				intruder += 1
				print("  jogaram no lugar do humano! t=%.1f" % t)
			elif prev == "bot":
				plays += 1
				if last_t > 0.0 and t - last_t < 1.3:
					fast += 1
			last_t = t
			my_turn_t = 0.0
		elif who == "you":   # o humano "pensa" 4 s e joga
			my_turn_t += dt
			if my_turn_t > 4.0:
				my_turn_t = 0.0
				_human(sc, which)
				n = _count(sc, which)
				last_t = t
				who = _who(sc, which)
		prev = who
		prev_n = n
	print("%s: %d jogadas de bicho em %.0f s, %d rápidas demais, %d no lugar do humano -> %s" % [which, plays, secs, fast, intruder, "OK" if fast == 0 and intruder == 0 and plays > 2 else "FALHOU"])
	get_tree().quit()


func _who(sc: Node, which: String) -> String:
	if which == "main":
		return "" if sc.table.hand_over else str(sc.kinds[sc.table.to_act])
	return "" if sc.game == null or sc.game.round_over else str(sc.kinds[sc.order[sc.game.to_act]])


func _count(sc: Node, which: String) -> int:
	if which == "main":
		var n: int = sc.table.hand_number * 1000
		for h in sc.table.history:
			if h.contains(": Fold") or h.contains(": Check") or h.contains(": Call") or h.contains(": Raise") or h.contains(": Bet") or h.contains(": All-in"):
				n += 1
		return n
	var c: int = 0
	for h in sc.game.history:
		if h.contains(" jogou ") or h.contains(" comprou") or h.contains(" passou"):
			c += 1
	return c


func _human(sc: Node, which: String) -> void:
	if which == "main":
		sc._human("check" if sc.table.legal_actions(sc.my_seat).check else "call")
		return
	var m: Array = sc.game.bot_move(sc.game.to_act)
	sc._mine(m[0], m[1] if m.size() > 1 else 0, m[2] if m.size() > 2 else "R")
