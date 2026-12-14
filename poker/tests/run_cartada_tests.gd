## Testes da Cartada Maluca: godot --headless --path poker -s res://tests/run_cartada_tests.gd
extends SceneTree

const C := preload("res://scripts/cartada/cartada_game.gd")
var ok := 0
var bad := 0


func check(cond: bool, name: String) -> void:
	if cond:
		ok += 1
		print("  OK   ", name)
	else:
		bad += 1
		print("  FALHOU ", name)


func _total_cards(g) -> int:
	var t: int = g.deck.size() + g.discard.size()
	for p in g.players:
		t += p.hand.size()
	return t


func _init() -> void:
	check(C.full_deck().size() == 108, "baralho com 108 cartas")
	check(C.points("w4") == 50 and C.points("o4") == 4 and not C.is_number("w4"), "+4 não é o número 4")
	var z := C.new(["a", "b"])
	z.discard = ["w4"]
	z.color = "t"
	check(not z.can_play("o4") and z.can_play("t1"), "depois do +4 vale a cor pedida, não o 4")
	var opens_ok := true
	for k in 300:
		if not C.is_number(C.new(["a", "b"]).top()):
			opens_ok = false
	check(opens_ok, "rodada nunca começa com curinga/especial (300 sorteios)")
	var g := C.new(["A", "B", "C"])
	check(g.players.all(func(p): return p.hand.size() == 7), "7 cartas para cada")
	check(C.card_value(g.top()).is_valid_int(), "primeira carta da mesa é número")
	check(_total_cards(g) == 108, "nenhuma carta some")

	# cenário controlado
	g.players[0].hand = ["o5", "p5", "t9", "wC", "oS"]
	g.players[1].hand = ["o1", "o2", "o3"]
	g.players[2].hand = ["r1", "r2", "r3"]
	g.discard = ["o7"]
	g.color = "o"
	g.turn = 0
	check(g.play(1, "o1") != "", "fora da vez recusa")
	check(g.play(0, "t9") != "", "cor e número diferentes recusa")
	check(g.play(0, "p5") != "", "5 roxo em 7 laranja recusa")
	check(g.play(0, "o5") == "" and g.turn == 1, "5 laranja aceito, vez do próximo")
	g.turn = 0
	check(g.play(0, "p5") == "" and g.color == "p", "mesmo número troca a cor")
	g.turn = 0
	check(g.play(0, "wC") != "", "curinga sem cor recusa")
	check(g.play(0, "wC", "t") == "" and g.color == "t", "curinga escolhe turquesa")
	# pula
	g.turn = 0
	g.color = "o"
	g.discard.append("o3")
	g.play(0, "oS")
	check(g.turn == 2, "pula: B perde a vez")
	# volta
	g.players[2].hand = ["oV", "r1", "r2"]
	g.play(2, "oV")
	check(g.direction == -1 and g.turn == 1, "volta: inverte o sentido")
	# +2
	g.players[1].hand = ["o+", "o4", "o6"]
	var before: int = g.players[0].hand.size()
	g.play(1, "o+")
	check(g.players[0].hand.size() == before + 2, "+2: o próximo compra 2")
	check(g.turn == 2, "+2: e perde a vez")
	# curinga +4
	g.players[2].hand = ["w4", "r9"]
	before = g.players[1].hand.size()
	g.play(2, "w4", "r")
	check(g.players[1].hand.size() == before + 4 and g.color == "r", "+4: compra 4 e cor muda")
	# comprar
	g.turn = 0
	g.drew = false
	g.color = "o"
	g.discard.append("o8")
	g.players[0].hand = ["t1"]
	g.deck.append("o9")   # a próxima compra serve
	check(g.draw(0) == "" and g.drew and g.turn == 0, "comprou carta que serve: continua na vez")
	check(g.play(0, "t1") != "", "depois de comprar só joga a comprada")
	check(g.play(0, "o9") == "", "joga a comprada")
	g.turn = 0
	g.drew = false
	g.deck.append("t2")
	g.draw(0)
	check(g.turn != 0 and not g.drew, "comprou e não serve: passa sozinho")
	# vitória da rodada
	var h := C.new(["X", "Y"])
	h.players[0].hand = ["o3"]
	h.players[1].hand = ["wC", "p9", "rS"]
	h.discard = ["o1"]
	h.color = "o"
	h.turn = 0
	h.play(0, "o3")
	check(h.phase == "round_over" and h.winner == 0, "sem cartas: ganhou a rodada")
	check(h.players[0].score == 50 + 9 + 20, "pontos = curinga 50 + 9 + especial 20")
	check(h.snapshot(1).players[0].hand.size() == 0, "")
	# esconder mãos
	var s := C.new(["A", "B"])
	var snap: Dictionary = s.snapshot(0)
	check(snap.players[0].hand.size() == 7 and snap.players[1].hand.is_empty() and snap.players[1].count == 7, "só vê a própria mão")
	# partidas inteiras de bichos
	var all_ok := true
	for m in 60:
		var b := C.new(["1", "2", "3", "4", "5", "6", "7", "8"].slice(0, 2 + m % 7))
		var guard := 0
		while b.phase == "play" and guard < 3000:
			guard += 1
			var mv: Array = b.bot_move(b.turn)
			var err := ""
			match mv[0]:
				"play": err = b.play(b.turn, mv[1], mv[2])
				"draw": err = b.draw(b.turn)
				"pass": err = b.pass_turn(b.turn)
			if err != "":
				all_ok = false
				print("    erro do bicho: ", err, " ", mv)
				break
			if _total_cards(b) != 108:
				all_ok = false
				print("    cartas sumiram")
				break
		if b.phase == "play":
			all_ok = false
	check(all_ok, "60 rodadas de 2 a 8 bichos terminam sem erro e sem perder cartas")
	print("\n%d passaram, %d falharam" % [ok, bad])
	quit(1 if bad > 0 else 0)
