## Testes do dominó: Godot_v4.8-stable_win64_console.exe --headless --path poker -s res://tests/run_domino_tests.gd
extends SceneTree

const Domino := preload("res://scripts/domino/domino_game.gd")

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
	for n in [2, 3, 4]:
		var names: Array = []
		for i in n:
			names.append("J%d" % i)
		var g := Domino.new(names)
		g.start_round(42)
		var total := g.boneyard.size()
		for p in g.players:
			total += p.hand.size()
		check(total == 28, "%d jogadores: 28 peças no total" % n)
		check(g.boneyard.size() == 28 - 7 * n, "%d jogadores: monte com %d" % [n, 28 - 7 * n])

	# encaixe nas pontas
	var g2 := Domino.new(["A", "B"])
	g2.start_round(1)
	g2.round_over = false
	g2.line = [[3, 5]]
	g2.to_act = 0
	g2.players[0].hand = [[5, 6], [1, 3], [2, 2]]
	check(g2.playable(0).size() == 2, "só 5|6 (direita) e 1|3 (esquerda) encaixam")
	check(g2.play(0, 0, "R") == "" and g2.right_end() == 6, "5|6 na direita deixa ponta 6")
	g2.to_act = 0
	check(g2.play(0, 0, "L") == "" and g2.left_end() == 1, "1|3 na esquerda vira e deixa ponta 1")
	g2.to_act = 0
	check(g2.play(0, 0, "L") != "", "2|2 não encaixa")

	# bater: soma dos pontos dos outros
	var g3 := Domino.new(["A", "B", "C"])
	g3.start_round(2)
	g3.line = [[4, 4]]
	g3.to_act = 0
	g3.players[0].hand = [[4, 1]]
	g3.players[1].hand = [[6, 6], [0, 1]]
	g3.players[2].hand = [[2, 3]]
	g3.play(0, 0, "R")
	check(g3.round_over and g3.players[0].score == 18, "bateu e fez 13 + 5 = 18 pontos")

	# trancar: ganha quem tem menos pontos
	var g4 := Domino.new(["A", "B"])
	g4.start_round(3)
	g4.line = [[0, 0]]
	g4.boneyard = []
	g4.to_act = 0
	g4.players[0].hand = [[1, 2]]
	g4.players[1].hand = [[5, 6]]
	g4.pass_turn(0)
	g4.pass_turn(1)
	check(g4.round_over and g4.last_result.winner == 0 and g4.players[0].score == 11, "trancou: A (3 pontos) ganha os 11 de B")

	# comprar
	var g5 := Domino.new(["A", "B"])
	g5.start_round(4)
	g5.line = [[0, 0]]
	g5.to_act = 0
	g5.players[0].hand = [[1, 2]]
	g5.boneyard = [[3, 3], [0, 5]]
	check(g5.pass_turn(0) != "", "não pode passar com monte")
	check(g5.draw(0) == "" and g5.players[0].hand.size() == 2, "comprou uma peça")
	check(g5.draw(0) != "", "não compra quando já tem peça que encaixa")

	# partidas inteiras com bots: nunca trava, peças sempre 28
	var stuck := 0
	for s in 300:
		var g := Domino.new(["A", "B", "C", "D"].slice(0, 2 + s % 3), 100)
		g.start_round(s + 10)
		var guard := 0
		while not g.match_over and guard < 5000:
			guard += 1
			if g.round_over:
				g.start_round()
				continue
			var i := g.to_act
			var m: Array = g.bot_move(i)
			var err := ""
			match m[0]:
				"play": err = g.play(i, m[1], m[2])
				"draw": err = g.draw(i)
				"pass": err = g.pass_turn(i)
			if err != "":
				stuck += 1
				break
			if not g.round_over:
				var total := g.boneyard.size() + g.line.size()
				for p in g.players:
					total += p.hand.size()
				if total != 28:
					stuck += 1
					break
		if not g.match_over:
			stuck += 1
	check(stuck == 0, "300 partidas com bots até o fim, sem erro e sem sumir peça")

	# saída da 1ª rodada: só a maior carroça; depois, qualquer peça
	var bad_open := 0
	for s in range(1, 200):
		var o := Domino.new(["A", "B", "C", "D"])
		o.start_round(s)
		var top := -1
		for p in o.players:
			for t in p.hand:
				if t[0] == t[1]:
					top = maxi(top, t[0])
		var pl: Array = o.playable(o.to_act)
		if top != 6 or pl.size() != 1 or o.players[o.to_act].hand[pl[0][0]] != [6, 6]:
			bad_open += 1
		var other: int = 1 if pl[0][0] == 0 else 0
		if o.play(o.to_act, other, "R") == "" or o.play(o.to_act, pl[0][0], "R") != "":
			bad_open += 1
	check(bad_open == 0, "1ª rodada: a saída é sempre com a maior carroça")
	var o2 := Domino.new(["A", "B"])
	o2._next_starter = 1
	o2.start_round(3)
	check(o2.to_act == 1 and o2.playable(1).size() == 7, "da 2ª em diante quem ganhou abre com a peça que quiser")

	print("%d passaram, %d falharam" % [ok, bad])
	quit()
