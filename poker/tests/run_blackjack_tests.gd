## Testes do blackjack: Godot_v4.8-stable_win64_console.exe --headless --path poker -s res://tests/run_blackjack_tests.gd
extends SceneTree

const BJ := preload("res://scripts/blackjack/blackjack_game.gd")

var ok := 0
var bad := 0


func check(cond: bool, what: String) -> void:
	if cond:
		ok += 1
		print("  OK   ", what)
	else:
		bad += 1
		print("  FALHOU ", what)


func _init() -> void:
	# valores das mãos
	check(BJ.value(["As", "Kd"])[0] == 21, "A + K = 21")
	check(BJ.is_blackjack(["As", "Kd"]), "A + K é blackjack")
	check(not BJ.is_blackjack(["7s", "7d", "7h"]), "7+7+7 = 21 mas não é blackjack")
	check(BJ.value(["As", "Ad"])[0] == 12, "A + A = 12")
	check(BJ.value(["As", "6d"]) == [17, true], "A + 6 = 17 mole")
	check(BJ.value(["As", "6d", "Tc"]) == [17, false], "A + 6 + 10 = 17 duro")
	check(BJ.value(["Ks", "Qd", "2c"])[0] == 22, "K + Q + 2 = 22 (estoura)")
	check(BJ.value(["As", "As", "As", "As", "7c"])[0] == 21, "4 ases + 7 = 21")

	# todas as cartas do baralho e mãos sorteadas, contra uma conta feita de outro jeito (experimenta cada Ás como 1 e como 11)
	var real := {"A": 1, "2": 2, "3": 3, "4": 4, "5": 5, "6": 6, "7": 7, "8": 8, "9": 9, "T": 10, "J": 10, "Q": 10, "K": 10}
	var certas := 0
	var todas := []
	for rk in real:
		for np in "shdc":
			todas.append(rk + np)
			certas += int(BJ.value([rk + np])[0] == (11 if rk == "A" else real[rk]))
	check(certas == 52, "as 52 cartas valem o que mostram")
	var rng := RandomNumberGenerator.new()
	rng.seed = 21
	var erros := 0
	for _q in 20000:
		var h := []
		for _k in rng.randi_range(1, 8):
			h.append(todas[rng.randi() % 52])
		var ases := h.filter(func(x): return x[0] == "A").size()
		var soma := 0
		for x in h:
			soma += real[x[0]]
		var melhor := soma
		for q in ases + 1:
			if soma + q * 10 <= 21:
				melhor = soma + q * 10
		erros += int(BJ.value(h)[0] != melhor)
	check(erros == 0, "20 mil mãos sorteadas com o total certo")
	check(BJ.escrito(["As", "5d"]) == "6 ou 16" and BJ.escrito(["As", "5d"], false) == "16" and BJ.escrito(["As", "Kd"]) == "21", "Ás mostra os dois valores")
	check(BJ.as_virou(["As", "5d", "8c"]) and not BJ.as_virou(["As", "5d", "2c"]) and not BJ.as_virou(["As", "5d", "8c", "2h"]) and not BJ.as_virou(["9s", "5d", "8c"]), "avisa só quando o Ás passa a valer 1")

	# apostas
	var g := BJ.new(["Ana", "Bicho"], 7)
	check(g.phase == "bet", "começa apostando")
	check(g.place_bet(0, 5) != "", "aposta abaixo do mínimo é recusada")
	check(g.place_bet(0, 5000) != "", "aposta maior que as fichas é recusada")
	check(g.place_bet(0, 100) == "" and g.players[0].chips == 900, "aposta de 100 tira 100 fichas")
	check(g.phase == "bet", "ainda espera o outro apostar")
	g.place_bet(1, 50)
	check(g.phase != "bet", "todos apostaram: distribui")
	check(g.players[0].hand.size() == 2 and g.dealer.size() == 2, "2 cartas para cada e para a banca")
	var snap := g.snapshot()
	if g.phase == "play":
		check(snap.dealer[1] == "", "2ª carta da banca escondida durante a jogada")

	# rodadas completas com bichos: fichas nunca negativas e a mesa sempre termina
	var g2 := BJ.new(["A", "B", "C", "D", "E"], 3)
	var rounds_done := 0
	for r in 200:
		for i in g2.players.size():
			g2.place_bet(i, g2.bot_bet(i))
		var guard := 0
		while g2.phase == "play" and guard < 50:
			guard += 1
			g2.act(g2.to_act, g2.bot_action(g2.to_act))
		if g2.phase == "done":
			rounds_done += 1
		for p in g2.players:
			if p.chips < 0:
				check(false, "fichas negativas")
		g2.new_round()
	check(rounds_done == 200, "200 rodadas jogadas até o fim")
	check(g2.dealer.is_empty(), "rodada nova limpa a banca")

	# pagamentos
	var g3 := BJ.new(["P"], 1)
	g3.place_bet(0, 100)
	g3.phase = "play"
	g3.players[0].hand = ["As", "Kd"]
	g3.players[0].state = "blackjack"
	g3.players[0].chips = 900
	g3.dealer = ["9c", "8d"]
	g3._finish()
	check(g3.players[0].chips == 1150, "blackjack paga 3:2 (100 → +150)")
	var g4 := BJ.new(["P"], 1)
	g4.place_bet(0, 100)
	g4.phase = "play"
	g4.players[0].hand = ["Ts", "8d"]
	g4.players[0].state = "stood"
	g4.players[0].chips = 900
	g4.dealer = ["Tc", "8h"]
	g4._finish()
	check(g4.players[0].chips == 1000 and g4.players[0].result == "PUSH", "empate devolve a aposta")
	var g5 := BJ.new(["P"], 1)
	g5.place_bet(0, 100)
	g5.phase = "play"
	g5.players[0].hand = ["Ts", "9d"]
	g5.players[0].state = "stood"
	g5.players[0].chips = 900
	g5.dealer = ["Tc", "6h", "9s"]
	g5._finish()
	check(g5.players[0].chips == 1100, "banca estourou: ganha 1:1")
	# dobrar
	var g6 := BJ.new(["P"], 2)
	g6.place_bet(0, 100)
	if g6.phase == "play" and g6.to_act == 0:
		g6.players[0].hand = ["5s", "6d"]
		check(g6.act(0, "double") == "" and g6.players[0].bet == 200 and g6.players[0].hand.size() == 3, "dobrar: aposta x2 e só 1 carta")

	# o sapato só é trocado entre as rodadas
	var g7 := BJ.new(["A", "B", "C", "D", "E"], 5)
	var mid := 0
	var swaps := 0
	for r in 60:
		for i in 5:
			g7.place_bet(i, 10)
		var left: int = g7.shoe.size()
		while g7.phase == "play":
			g7.act(g7.to_act, g7.bot_action(g7.to_act))
			if g7.shoe.size() > left:
				mid += 1
			left = g7.shoe.size()
		g7.new_round()
		if g7.shoe.size() > left:
			swaps += 1
	check(mid == 0 and swaps >= 5, "baralho nunca é trocado no meio da mão (trocou %d vezes entre rodadas)" % swaps)
	# só naturais na mesa: a banca não compra carta à toa
	var g8 := BJ.new(["P"], 3)
	g8.players[0].bet = 100
	g8.players[0].hand = ["As", "Kd"]
	g8.players[0].state = "blackjack"
	g8.dealer = ["5c", "6h"]
	g8._finish()
	check(g8.dealer.size() == 2 and g8.players[0].result == "BLACKJACK!", "só blackjack na mesa: banca não compra")

	print("\n%d passaram, %d falharam" % [ok, bad])
	quit(1 if bad > 0 else 0)
