## Testes da roleta: godot --headless --path poker -s res://tests/run_roulette_tests.gd
extends SceneTree

const R := preload("res://scripts/roulette/roulette_game.gd")
var ok := 0
var bad := 0


func check(cond: bool, name: String) -> void:
	if cond:
		ok += 1
		print("  OK   ", name)
	else:
		bad += 1
		print("  FALHOU ", name)


func _init() -> void:
	check(R.WHEEL.size() == 37, "roda tem 37 casas")
	var seen := {}
	for n in R.WHEEL:
		seen[n] = true
	check(seen.size() == 37, "cada número aparece uma vez na roda")
	check(R.REDS.size() == 18, "18 vermelhos")
	check(R.color_of(0) == "green", "zero é verde")
	check(R.color_of(1) == "red" and R.color_of(2) == "black", "1 vermelho, 2 preto")
	check(R.payout("17", 17) == 35 and R.payout("17", 18) == 0, "número paga 35")
	check(R.payout("red", 0) == 0 and R.payout("even", 0) == 0, "zero perde nas apostas externas")
	check(R.payout("dozen2", 13) == 2 and R.payout("dozen2", 25) == 0, "dúzia paga 2")
	check(R.payout("col1", 34) == 2 and R.payout("col3", 36) == 2, "colunas certas")
	check(R.payout("low", 18) == 1 and R.payout("high", 19) == 1, "1-18 e 19-36")
	check(not R.valid_key("37") and not R.valid_key("azul") and R.valid_key("0"), "chaves válidas")

	var g := R.new(["A", "B"])
	check(g.place_bet(0, "red", 2) != "", "abaixo do mínimo recusa")
	check(g.place_bet(0, "red", 5000) != "", "mais que as fichas recusa")
	check(g.place_bet(0, "red", 100) == "" and g.players[0].chips == 900, "aposta tira fichas")
	g.place_bet(0, "red", 50)
	check(g.players[0].bets["red"] == 150, "apostas no mesmo lugar somam")
	g.clear_bets(0)
	check(g.players[0].chips == 1000 and g.players[0].bets.is_empty(), "limpar devolve")
	g.place_bet(0, "red", 100)
	g.place_bet(0, "7", 10)
	g.place_bet(1, "black", 100)
	g.set_ready(0)
	check(g.phase == "bet", "espera todos confirmarem")
	check(g.place_bet(0, "odd", 10) != "", "depois de pronto não aposta")
	g.players[1].ready = true
	g.spin(7)   # 7 é vermelho
	check(g.players[0].chips == 1000 - 110 + 200 + 360, "vermelho e número 7 pagos (A)")
	check(g.players[0].delta == 450, "lucro de A = 450")
	check(g.players[1].chips == 900 and g.players[1].delta == -100, "B perdeu 100")
	check(g.history[0] == 7, "histórico guarda o 7")
	g.new_round()
	check(g.phase == "bet" and g.players[0].bets.is_empty(), "rodada nova limpa")
	var total_ok := true
	for k in 300:
		for i in 2:
			g.bot_play(i)
		if g.phase != "done":
			total_ok = false
		g.new_round()
	check(total_ok, "300 rodadas de bichos sem travar")
	print("\n%d passaram, %d falharam" % [ok, bad])
	quit(1 if bad > 0 else 0)
