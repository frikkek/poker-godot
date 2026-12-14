## Testes do cérebro dos bichos: godot --headless --path poker -s res://tests/run_bot_tests.gd
extends SceneTree

const Bot := preload("res://scripts/poker/bot.gd")
const HE := preload("res://scripts/poker/hand_evaluator.gd")
const Cards := preload("res://scripts/poker/cards.gd")
const Table := preload("res://scripts/poker/table.gd")
var ok := 0
var bad := 0


func check(cond: bool, name: String) -> void:
	if cond:
		ok += 1
		print("  OK   ", name)
	else:
		bad += 1
		print("  FALHOU ", name)


func ints(codes: Array) -> Array:
	var out: Array = []
	for c in codes:
		out.append(Bot.code_to_int(c))
	return out


func _init() -> void:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	# 1) avaliador rápido concorda com o avaliador oficial
	var deck := Cards.full_deck()
	var agree := true
	for k in 1500:
		var d := deck.duplicate()
		for i in range(d.size() - 1, 0, -1):
			var j := rng.randi_range(0, i)
			var tmp = d[i]
			d[i] = d[j]
			d[j] = tmp
		var a: Array = d.slice(0, 7)
		var b: Array = d.slice(7, 14)
		var official := HE.compare(HE.best_value(a), HE.best_value(b))
		var fast := signi(Bot.score(ints(a)) - Bot.score(ints(b)))
		if official != fast:
			agree = false
			print("    diferente: ", a, " x ", b)
			break
	check(agree, "avaliador rápido = avaliador oficial (1500 duelos)")
	check(Bot.score(ints(["Ah", "2d", "3c", "4s", "5h", "Kd", "Kc"])) > Bot.score(ints(["Ks", "Kh", "Qd", "Qc", "2s", "3d", "7h"])), "sequência baixa (A-5) ganha de dois pares")
	check(Bot.score(ints(["9h", "9d", "9c", "4s", "4h", "4d", "2c"])) == Bot._pack(7, [9, 4]), "duas trincas viram full house")

	# 2) mãos iniciais
	var aa := Bot.preflop_score(Bot.code_to_int("As"), Bot.code_to_int("Ah"))
	var kk := Bot.preflop_score(Bot.code_to_int("Ks"), Bot.code_to_int("Kh"))
	var aks := Bot.preflop_score(Bot.code_to_int("As"), Bot.code_to_int("Ks"))
	var trash := Bot.preflop_score(Bot.code_to_int("7s"), Bot.code_to_int("2h"))
	check(aa > kk and kk > aks and aks > trash, "AA > KK > AKs > 72")

	# 3) projetos
	check(Bot.draw_outs(ints(["Ah", "Kh"]), ints(["2h", "7h", "Qc"])) == 9, "projeto de flush = 9 outs")
	check(Bot.draw_outs(ints(["8c", "9d"]), ints(["Th", "Js", "2c"])) == 8, "sequência aberta = 8 outs")
	check(Bot.draw_outs(ints(["8c", "9d"]), ints(["Th", "Qs", "2c"])) == 4, "sequência de barriga = 4 outs")
	check(Bot.draw_outs(ints(["8c", "9d"]), ints(["Th", "Js", "Qc"])) == 0, "sequência feita não é projeto")
	check(Bot.draw_outs(ints(["2c", "3d"]), ints(["Th", "Jh", "Qh"])) == 0, "flush só da mesa não conta")

	# 4) chance de ganhar
	var bot := Bot.new()
	bot.rng.seed = 11
	var e_aa := bot.equity(ints(["As", "Ah"]), [], 1, 0, 2000)
	var e_72 := bot.equity(ints(["7s", "2h"]), [], 1, 0, 2000)
	print("    AA x 1: %.3f   72 x 1: %.3f" % [e_aa, e_72])
	check(absf(e_aa - 0.85) < 0.04, "AA contra 1 ganha ~85%")
	check(absf(e_72 - 0.35) < 0.05, "72 contra 1 ganha ~35%")
	var e_aa4 := bot.equity(ints(["As", "Ah"]), [], 4, 0, 1500)
	check(e_aa4 < e_aa - 0.15, "contra 4 a chance cai")
	var e_r := bot.equity(ints(["Js", "Th"]), [], 1, 1, 2000)
	var e_n := bot.equity(ints(["Js", "Th"]), [], 1, 0, 2000)
	check(e_r < e_n, "contra quem aumentou a mão vale menos")
	check(bot.equity(ints(["As", "Ks"]), ints(["Qs", "Js", "Ts", "2d", "3c"]), 3, 0, 200) == 1.0, "royal flush sempre ganha")

	# 5) decisões típicas
	var t := Table.new(["A", "B"], 1000, 5, 10, 3)
	t.start_hand()
	var i: int = t.to_act
	t.players[i].hole = ["As", "Ad"]
	bot.sims_override = 400
	var d := bot.decide(t, i, {"skill": 0.9})
	check(d[0] == "raise" or d[0] == "call", "AA não larga antes do flop (%s: %s)" % [d[0], bot.last_reason])
	var folds := 0
	for k in 20:
		t = Table.new(["A", "B"], 1000, 5, 10, 100 + k)
		t.start_hand()
		var s: int = t.to_act
		t.act(s, "raise", 1000)   # all-in
		var o: int = t.to_act
		t.players[o].hole = ["7c", "2d"]
		if bot.decide(t, o, {"skill": 0.9})[0] == "fold":
			folds += 1
	check(folds >= 18, "72 larga contra all-in (%d/20)" % folds)

	# 6) partidas inteiras: nunca ação ilegal, fichas conservadas
	bot.sims_override = 40
	var styles := [{"skill": 0.9, "aggr": 0.3}, {"skill": 0.3, "aggr": 0.6, "bluff": 0.3}, {"skill": 0.6}, {"skill": 0.5, "loose": 0.2}, {"skill": 0.8, "tight": 0.1}, {"skill": 0.4, "aggr": 0.8}]
	var illegal := 0
	var acts := {}
	var reasons := {}
	var conserved := true
	var hands := 0
	for game in 4:
		t = Table.new(["a", "b", "c", "d", "e", "f"], 1000, 5, 10, 500 + game)
		while t.can_start_hand() and hands < 60 * (game + 1):
			t.start_hand()
			hands += 1
			var guard := 0
			while not t.hand_over and guard < 300:
				guard += 1
				var s: int = t.to_act
				var dd := bot.decide(t, s, styles[s])
				bot.observe(t, s, dd[0])
				acts[dd[0]] = acts.get(dd[0], 0) + 1
				var rk: String = bot.last_reason.split(" (")[0]
				reasons[rk] = reasons.get(rk, 0) + 1
				if t.act(s, dd[0], dd[1]) != "":
					illegal += 1
					t.act(s, "fold")
			var won := {}
			for r in t.results:
				for w in r.winners:
					won[w] = true
			bot.hand_finished(t, won)
			var total := 0
			for p in t.players:
				total += p.stack
			if total != 6000:
				conserved = false
	print("    ações: ", acts)
	print("    motivos: ", reasons)
	check(acts.get("fold", 0) > 0 and acts.get("raise", 0) > 0 and acts.get("call", 0) > 0, "bichos largam, pagam e aumentam")
	check(illegal == 0, "nenhuma ação ilegal em %d mãos" % hands)
	check(conserved, "fichas conservadas")
	var moods := {}
	for k in bot.minds:
		moods[bot.minds[k].mood] = true
	print("    humores vistos: ", moods.keys())
	check(bot.observe != null and bot.stats.size() > 0, "anotações dos adversários existem")

	# 7) humor: perdeu feio com pouca habilidade → tilt ou travado
	var b2 := Bot.new()
	t = Table.new(["x", "y"], 1000, 5, 10, 9)
	t.start_hand()
	var m := b2.mind(0, {"skill": 0.1}, "x")
	t.players[0].stack = 100
	t.players[0].total = 600
	t.players[0].in_hand = true
	b2.hand_finished(t, {1: true})
	check(m.mood == "tiltado" or m.mood == "travado", "depois de perder feio: %s" % m.mood)

	print("\n%d passaram, %d falharam" % [ok, bad])
	quit(1 if bad > 0 else 0)
