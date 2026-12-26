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


## Mesa montada na mão: mãos escolhidas, carta e cor da mesa, vez do 0.
func _setup(hands: Array, top: String, color := "") -> RefCounted:
	var g := C.new(["A", "B", "C", "D"].slice(0, hands.size()))
	for i in hands.size():
		g.players[i].hand = hands[i].duplicate()
	g.discard = [top]
	g.color = color if color != "" else C.card_color(top)
	g.turn = 0
	g.direction = 1
	g.drew = false
	g.pending = {}
	g.vulnerable = -1
	g.called = -1
	return g


## Aplica o efeito de abrir a rodada com esta carta (3 na mesa, começaria o 0).
func _open(top: String) -> RefCounted:
	var g := _setup([["r1", "r2"], ["r3", "r4"], ["r5", "r6"]], top)
	g._apply_first()
	return g


func _init() -> void:
	var d := C.full_deck()
	check(d.size() == 108 and d.count("r0") == 1 and d.count("r7") == 2 and d.count("w4") == 4 and d.count("b+") == 2, "baralho de 108: um 0, dois de cada, 4+4 curingas")
	check(C.points("w4") == 50 and C.points("r4") == 4 and C.points("gS") == 20 and not C.is_number("w4"), "pontos: número, 20 e 50")
	var opens_ok := true
	var specials := 0
	for k in 400:
		var n := C.new(["a", "b", "c"])
		if n.top() == "w4":
			opens_ok = false
		if not C.is_number(n.top()):
			specials += 1
	check(opens_ok and specials > 0, "a rodada nunca abre com +4, mas pode abrir com especial")

	# primeira carta especial
	var o := _open("rS")
	check(o.turn == 1, "abriu com Pula: o primeiro perde a vez")
	o = _open("r+")
	check(o.turn == 1 and o.players[0].hand.size() == 4, "abriu com +2: o primeiro compra 2 e perde a vez")
	o = _open("rV")
	check(o.turn == 2 and o.direction == -1, "abriu com Volta: quem deu as cartas joga e o sentido inverte")
	o = _open("wC")
	check(o.turn == 0 and o.can_play("g3") and o.can_play("b9"), "abriu com Curinga: começa com qualquer cor")

	# básico
	var g := _setup([["r5", "y5", "g9", "wC", "rS"], ["r1", "r2", "r3"], ["b1", "b2", "b3"]], "r7")
	check(g.play(1, "r1") != "", "fora da vez recusa")
	check(g.play(0, "g9") != "" and g.play(0, "y5") != "", "cor e número diferentes recusa")
	check(g.play(0, "r5") == "" and g.turn == 1, "mesma cor aceita, vez do próximo")
	g.turn = 0
	check(g.play(0, "y5") == "" and g.color == "y", "mesmo número troca a cor")
	g.turn = 0
	check(g.play(0, "wC") != "" and g.play(0, "wC", "g") == "" and g.color == "g", "curinga exige cor e muda a cor")
	check(g.pending.is_empty() and g.turn == 1, "curinga simples não faz ninguém comprar")
	g = _setup([["rS", "r1", "r2"], ["r3"], ["rV", "b1", "b2"]], "r7")
	g.play(0, "rS")
	check(g.turn == 2, "pula: o próximo perde a vez")
	g.play(2, "rV")
	check(g.direction == -1 and g.turn == 1, "volta: inverte o sentido")
	g = _setup([["rV", "r1", "r2"], ["r3", "r4"]], "r7")
	g.play(0, "rV")
	check(g.turn == 0, "volta com 2 jogadores vale como pula")
	g = _setup([["r+", "r1", "r2"], ["r3"], ["r4"]], "r7")
	g.play(0, "r+")
	check(g.players[1].hand.size() == 3 and g.turn == 2, "+2: o próximo compra 2 e perde a vez")

	# +4: aceitar, duvidar certo, duvidar errado
	g = _setup([["w4", "b9", "b8"], ["r3"], ["r4"]], "r7")
	g.play(0, "w4", "b")
	check(g.turn == 1 and g.play(1, "r3") != "" and g.draw(1) != "", "+4: o próximo tem que responder antes")
	check(g.answer(2, true) != "", "só quem está na vez responde ao +4")
	g.answer(1, false)
	check(g.players[1].hand.size() == 5 and g.turn == 2 and g.color == "b", "+4 aceito: compra 4 e perde a vez")
	g = _setup([["w4", "r9", "b8"], ["b3"], ["r4"]], "r7")
	g.play(0, "w4", "b")
	g.answer(1, true)
	check(g.players[0].hand.size() == 6 and g.players[1].hand.size() == 1 and g.turn == 1, "era blefe: quem jogou compra 4 e o outro joga normal")
	check(g.play(1, "b3") == "", "e a cor pedida continua valendo")
	g = _setup([["w4", "b9", "g8"], ["b3"], ["r4"]], "r7")
	g.play(0, "w4", "b")
	g.answer(1, true)
	check(g.players[1].hand.size() == 7 and g.turn == 2, "duvidou à toa: compra 6 e perde a vez")

	# ÚLTIMA!
	g = _setup([["r5", "r6"], ["r1", "r2", "r3"], ["b1", "b2"]], "r7")
	g.play(0, "r5")
	check(g.vulnerable == 0 and g.catch_last(2) == "" and g.players[0].hand.size() == 3, "não avisou e foi pego: compra 2")
	g = _setup([["r5", "r6"], ["r1", "r2", "r3"], ["b1", "b2"]], "r7")
	check(g.call_last(0) == "", "avisa antes de jogar a penúltima")
	g.play(0, "r5")
	check(g.vulnerable == -1 and g.catch_last(1) != "", "avisou: não dá para pegar")
	g = _setup([["r5", "r6"], ["r1", "r2", "r3"], ["b1", "b2"]], "r7")
	g.play(0, "r5")
	check(g.call_last(0) == "" and g.catch_last(1) != "", "avisar logo depois também salva")
	g = _setup([["r5", "r6"], ["r1", "r2", "r3"], ["b1", "b2"]], "r7")
	g.play(0, "r5")
	g.play(1, "r1")
	check(g.catch_last(1) != "" and g.players[0].hand.size() == 1, "o próximo jogou: passou a hora de pegar")
	check(g.call_last(1) != "", "avisar com 3 cartas não vale")

	# comprar
	g = _setup([["g1", "b2"], ["r1"], ["r2"]], "r8")
	g.deck.append("r9")
	check(g.draw(0) == "" and g.drew and g.turn == 0, "comprou carta que serve: continua na vez")
	check(g.play(0, "g1") != "" and g.play(0, "r9") == "", "depois de comprar só joga a comprada")
	g = _setup([["g1", "b2"], ["r1"], ["r2"]], "r8")
	g.deck.append("g2")
	g.draw(0)
	check(g.turn == 1 and not g.drew, "comprou e não serve: passa sozinho")

	# vitória
	g = _setup([["r3"], ["wC", "y9", "bS"]], "r1")
	g.play(0, "r3")
	check(g.phase == "round_over" and g.winner == 0 and g.players[0].score == 50 + 9 + 20, "ganhou a rodada: 50 + 9 + 20 pontos")
	g = _setup([["r+"], ["y1"], ["y1"]], "r1")
	g.deck.append_array(["g3", "g4"])
	g.play(0, "r+")
	check(g.players[0].score == 1 + 1 + 3 + 4, "bateu com +2: o próximo compra antes de contar")
	g = _setup([["w4"], ["y1"]], "r1")
	g.play(0, "w4", "r")
	check(g.phase == "play", "bateu com +4: espera a resposta")
	g.answer(1, false)
	check(g.phase == "round_over" and g.players[1].hand.size() == 5, "e o próximo compra 4 antes de contar")
	check(C.TARGET == 500, "partida até 500")

	var s := C.new(["A", "B"])
	var snap: Dictionary = s.snapshot(0)
	check(snap.players[1].hand.is_empty() and snap.players[1].count >= 7, "só vê a própria mão")

	# partidas inteiras de bichos
	var all_ok := true
	var doubts := 0
	for m in 120:
		var b := C.new(["1", "2", "3", "4", "5", "6", "7", "8"].slice(0, 2 + m % 7))
		var guard := 0
		while b.phase == "play" and guard < 3000:
			guard += 1
			if b.can_call(b.turn) and randf() < 0.8:
				b.call_last(b.turn)
			if b.vulnerable != -1 and randf() < 0.5:
				b.catch_last((b.vulnerable + 1) % b.players.size())
			var mv: Array = b.bot_move(b.turn)
			var err := ""
			match mv[0]:
				"play": err = b.play(b.turn, mv[1], mv[2])
				"draw": err = b.draw(b.turn)
				"pass": err = b.pass_turn(b.turn)
				"accept": err = b.answer(b.turn, false)
				"doubt":
					err = b.answer(b.turn, true)
					doubts += 1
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
	check(all_ok and doubts > 0, "120 rodadas de 2 a 8 bichos terminam sem erro e sem perder cartas")
	print("\n%d passaram, %d falharam" % [ok, bad])
	quit(1 if bad > 0 else 0)
