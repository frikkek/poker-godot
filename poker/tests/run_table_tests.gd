## Testes do fluxo da mão (seções 3 a 8 do PDF).
## Rodar: Godot_v4.8-stable_win64_console.exe --headless --path poker -s res://tests/run_table_tests.gd
extends SceneTree

const Table := preload("res://scripts/poker/table.gd")

var passed := 0
var failed := 0


func _init() -> void:
	run()
	print("\n%d passaram, %d falharam" % [passed, failed])
	quit(1 if failed > 0 else 0)


func check(name: String, cond: bool, detail := "") -> void:
	if cond:
		passed += 1
		print("  OK   ", name)
	else:
		failed += 1
		print("  FALHA ", name, "  ", detail)


func table(n: int, stacks: Array = []) -> RefCounted:
	var names: Array = []
	for i in n:
		names.append("J%d" % i)
	var t := Table.new(names, 1000, 5, 10, 777)
	for i in stacks.size():
		t.players[i].stack = stacks[i]
	return t


func chips(t) -> int:
	var s := 0
	for p in t.players:
		s += p.stack + p.total * (0 if t.hand_over else 1)
	return s


func run() -> void:
	print("Posições e blinds (seção 3):")
	var t := table(4)
	t.start_hand()
	check("button na cadeira 0, SB 1, BB 2", t.button == 0 and t.sb_seat == 1 and t.bb_seat == 2,
		"%d %d %d" % [t.button, t.sb_seat, t.bb_seat])
	check("blinds pagos (5 e 10)", t.players[1].bet == 5 and t.players[2].bet == 10)
	check("pré-flop começa à esquerda do BB", t.to_act == 3)
	check("cada um recebeu 2 cartas", t.players.all(func(p): return p.hole.size() == 2))
	check("SB recebe a 1ª carta (esquerda do button)", t.players[1].hole[0] != "" )

	var h := table(2)
	h.start_hand()
	check("heads-up: button paga SB", h.sb_seat == h.button)
	check("heads-up: button age primeiro no pré-flop", h.to_act == h.button)
	h.act(h.button, "call")
	h.act(h.bb_seat, "check")
	check("heads-up: depois do flop, BB age primeiro", h.to_act == h.bb_seat and h.board.size() == 3)

	print("\nAções (seção 6):")
	t = table(4)
	t.start_hand()
	check("não pode dar check devendo", t.act(3, "check") != "")
	check("não pode agir fora da vez", t.act(1, "call") != "")
	var la: Dictionary = t.legal_actions(3)
	check("aumento mínimo = 20 (BB + BB)", la.min_to == 20, str(la))
	check("aumento abaixo do mínimo é recusado", t.act(3, "raise", 15) != "")
	check("raise para 30 aceito", t.act(3, "raise", 30) == "")
	la = t.legal_actions(0)
	check("próximo aumento mínimo = 50 (30 + 20)", la.min_to == 50, str(la))
	t.act(0, "fold")
	t.act(1, "call")
	t.act(2, "call")
	check("rodada termina quando apostas igualam → flop", t.street == Table.Street.FLOP and t.board.size() == 3)
	check("1 carta queimada antes do flop", t.deck.burned.size() == 1)
	check("pote = 30 x 3", t.pot_total() == 90)
	check("no flop começa o 1º ativo à esquerda do button", t.to_act == 1)
	t.act(1, "check"); t.act(2, "check"); t.act(3, "check")
	check("todos deram mesa → turn", t.street == Table.Street.TURN and t.board.size() == 4)
	t.act(1, "raise", 40)
	check("no turn: aposta (bet) de 40", t.current_bet == 40)
	t.act(2, "fold"); t.act(3, "fold")
	check("todos desistem → último ganha o pote", t.hand_over and t.players[1].stack == 1000 - 30 - 40 + 130,
		str(t.players[1].stack))
	check("fichas totais preservadas", chips(t) == 4000, str(chips(t)))

	print("\nBB tem opção no pré-flop:")
	t = table(3)
	t.start_hand()   # button 0, SB 1, BB 2, começa no 0
	t.act(0, "call"); t.act(1, "call")
	check("BB ainda pode agir depois que todos pagaram", t.to_act == 2 and t.street == Table.Street.PREFLOP)
	check("BB pode aumentar", t.legal_actions(2).raise)

	print("\nAll-in curto não reabre aposta:")
	t = table(3, [1000, 1000, 1000])
	t.start_hand()       # button 0, SB 1, BB 2
	t.players[1].stack = 125  # SB tem 5 apostado + 125 = 130 no total
	t.act(0, "raise", 100)
	t.act(1, "allin")    # 130: aumento de 30, menor que o mínimo (90) → curto
	check("all-in curto aceito (130)", t.players[1].all_in and t.current_bet == 130)
	t.act(2, "call")
	check("button precisa responder aos 30", t.to_act == 0 and t.to_call(0) == 30)
	check("mas não pode aumentar (aposta não reabriu)", not t.legal_actions(0).raise)
	t.act(0, "call")
	check("depois de pagar, vai para o flop", t.street == Table.Street.FLOP)

	print("\nAll-ins curtos somados, sobra e quem não tem o que decidir:")
	var c := table(4, [1000, 160, 190, 1000])
	c.start_hand()                     # button 0, SB 1 (160), BB 2 (190), começa o 3
	c.act(3, "raise", 100)             # aumento de 90
	c.act(0, "call")
	c.act(1, "allin")                  # 160: curto (+60)
	check("um all-in curto sozinho não reabre", not c.players[3].can_raise and not c.players[0].can_raise)
	c.act(2, "allin")                  # 190: curto (+30), mas os dois somam 90
	check("dois all-ins curtos que somam um aumento reabrem", c.legal_actions(3).raise)
	var u := table(2, [1000, 300])
	u.start_hand()
	u.act(u.to_act, "allin")
	u.act(u.to_act, "allin")
	check("sobra não paga volta e não vira pote", u.hand_over and u.results.size() == 1 and u.results[0].amount == 600 and chips(u) == 1300, str(u.results))
	var w := table(3, [6, 1000, 5])     # button 0 com 6 fichas; o BB (2) só tem 5
	w.start_hand()
	w.act(0, "allin")
	check("SB ainda decide o que falta pagar", w.hand_over or w.to_act == 1)
	if not w.hand_over:
		w.act(1, "call")
	check("sem adversário com fichas, a mão corre até o fim", w.hand_over and chips(w) == 1011)

	print("\nSide pots e showdown (seções 6 e 8):")
	t = table(3, [100, 300, 1000])
	t.start_hand()       # button 0 (100), SB 1 (300), BB 2 (1000)
	t.act(0, "allin")    # 100
	t.act(1, "allin")    # 300
	t.act(2, "call")     # 300
	check("todos all-in → mesa abre até o river", t.hand_over and t.board.size() == 5, str(t.board))
	check("pote principal 300 + paralelo 400", t.results.size() >= 2 and t.results[0].amount == 300 and t.results[1].amount == 400,
		str(t.results))
	check("fichas totais preservadas", chips(t) == 1400, str(chips(t)))

	print("\nPotes montados à mão:")
	t = table(3)
	t.hand_over = false
	for p in t.players:
		p.in_hand = true
	t.players[0].total = 50
	t.players[1].total = 200
	t.players[2].total = 200
	t.players[2].folded = true
	var pots: Array = t.build_pots()
	check("pote principal 150 (3x50) com J0 e J1", pots[0].amount == 150 and pots[0].eligible == [0, 1], str(pots))
	check("paralelo 300 só para J1", pots[1].amount == 300 and pots[1].eligible == [1], str(pots))

	print("\nEmpate divide o pote (split):")
	t = table(3)
	t.start_hand()
	for p in t.players:
		p.hole = []
	t.players[0].hole = ["2c", "3d"]
	t.players[1].hole = ["2h", "3s"]
	t.players[2].hole = ["4c", "4d"]
	t.act(0, "call"); t.act(1, "call"); t.act(2, "check")
	t.board = ["Td", "Jh", "Qc", "Ks", "Ad"]
	t.street = Table.Street.RIVER
	t.to_act = 1
	for p in t.players:
		p.acted = false
	t.act(1, "check"); t.act(2, "check"); t.act(0, "check")
	check("sequência real na mesa → todos dividem 30", t.results.size() == 1 and t.results[0].winners.size() == 3,
		str(t.results))
	check("cada um volta a ter 1000", t.players.all(func(p): return p.stack == 1000))

	print("\nButton avança:")
	t = table(4)
	t.start_hand()
	var b1: int = t.button
	t.act(3, "fold"); t.act(0, "fold"); t.act(1, "fold")
	t.start_hand()
	check("button anda uma cadeira no sentido horário", t.button == (b1 + 1) % 4)

	print("\nMuitas mãos aleatórias (ninguém trapaceia as fichas):")
	t = table(6)
	var rng := RandomNumberGenerator.new()
	rng.seed = 42
	var ok := true
	var hands := 0
	while hands < 2000:
		if not t.can_start_hand():
			for p in t.players:   # alguém ganhou tudo: reinicia as fichas
				p.stack = 1000
		t.start_hand()
		var guard := 0
		while not t.hand_over and guard < 200:
			guard += 1
			var i: int = t.to_act
			var la2: Dictionary = t.legal_actions(i)
			var r := rng.randf()
			var err := ""
			if r < 0.15:
				err = t.act(i, "fold")
			elif r < 0.6:
				err = t.act(i, "check" if la2.check else "call")
			elif la2.raise:
				err = t.act(i, "raise", rng.randi_range(la2.min_to, la2.max_to))
			else:
				err = t.act(i, "check" if la2.check else "call")
			if err != "":
				ok = false
				print("    erro: ", err)
		if guard >= 200 or chips(t) != 6000:
			ok = false
		hands += 1
	check("%d mãos sem erro e fichas sempre 6000" % hands, ok)
