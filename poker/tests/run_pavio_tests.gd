## Regras do Pavio Curto. Uso: --headless --path poker -s res://tests/run_pavio_tests.gd
extends SceneTree

const PG := preload("res://scripts/pavio/pavio_game.gd")
var ok := 0
var ruim := 0


func check(c: bool, nome: String) -> void:
	if c:
		ok += 1
	else:
		ruim += 1
		print("FALHOU: ", nome)


func novo(n: int, fila: Array, s := 7) -> RefCounted:
	var g := PG.new(["Ana", "Beto", "Caio", "Duda"].slice(0, n), s)
	g.turn = 0
	g.fila = fila.duplicate()
	g.cheios = fila.count(true)
	g.secos = fila.count(false)
	g.gastos = []
	for p in g.players:
		p.truques = []
	return g


func _init() -> void:
	for s in 200:   # toda carga tem pelo menos um de cada
		var g := PG.new(["a", "b"], s)
		if not (g.fila.has(true) and g.fila.has(false) and g.fila.size() == g.cheios + g.secos and g.players[0].truques.size() == 3):
			check(false, "carga com a semente %d" % s)
			break
	var g := novo(3, [false, true, true, false])
	check(g.atira(1, 0) != "", "fora da vez não atira")
	check(g.atira(0, 0) == "" and g.turn == 0, "seco em si mesmo: joga de novo")
	check(g.atira(0, 1) == "" and g.players[1].vidas == 3 and g.turn == 1, "cheio tira uma ferradura e passa a vez")
	check(g.atira(1, 1) == "" and g.players[1].vidas == 2 and g.turn == 2, "cheio em si mesmo passa a vez")
	var carga: int = g.carga
	check(g.atira(2, 0) == "" and g.carga == carga + 1 and not g.fila.is_empty() and g.turn == 0, "acabou a fila: carrega de novo")
	check(g.evento.tipo == "tiro" and g.players[0].truques.size() == 2, "a mesa anima o tiro e todos ganham truques")

	g = novo(2, [true, false, true])
	g.players[0].truques = ["pimenta", "olho"]
	check(g.usa(0, "bolo") != "", "não usa o que não tem")
	check(g.usa(0, "olho") == "" and g.players[0].sabe.size() == 1 and g.snapshot(1).sabe.is_empty(), "o olho só conta para quem usou")
	check(not g.snapshot(0).has("fila") and not g.snapshot(1).has("fila"), "ninguém recebe a ordem da fila")
	g.usa(0, "pimenta")
	g.atira(0, 1)
	check(g.players[1].vidas == 2 and not g.pimenta, "pimenta tira duas e acaba")

	g = novo(2, [true, true, true])
	g.players[1].panela = true
	g.atira(0, 1)
	check(g.players[1].vidas == 4 and not g.players[1].panela, "panela segura um tiro")
	g.players[0].espelho = true
	g.atira(1, 0)
	check(g.players[0].vidas == 4 and g.players[1].vidas == 3 and not g.players[0].espelho, "espelho devolve o tiro")
	g.players[0].espelho = true
	g.atira(0, 0)
	check(g.players[0].vidas == 3 and g.players[0].espelho, "espelho não vale contra você mesmo")

	g = novo(3, [false, false, true, true])
	g.players[0].truques = ["sineta", "ima", "manivela", "bolo"]
	g.players[2].truques = ["pimenta"]
	check(g.usa(0, "sineta") != "" and g.usa(0, "sineta", 0) != "", "sineta precisa de outra pessoa")
	check(g.usa(0, "sineta", 1) == "" and g.usa(0, "ima", 2) == "" and g.players[0].truques.has("pimenta") and g.players[2].truques.is_empty(), "ímã puxa o truque")
	check(g.usa(0, "ima", 2) != "" and g.usa(0, "bolo") != "", "sem ímã e com vida cheia não usa")
	g.players[0].sabe = {0: false}
	g.usa(0, "manivela")
	check(g.players[0].sabe.is_empty() and g.fila.count(true) == 2, "manivela mistura sem mudar a conta")
	g.fila = [false, true, true]
	g.atira(0, 1)
	check(g.turn == 2 and not g.players[1].cochila, "quem cochila perde a vez")

	g = novo(2, [true, false, true])
	check(absf(g.chance(0) - 2.0 / 3.0) < 0.01, "chance pela conta")
	g.players[0].sabe = {0: false}
	check(g.chance(0) == 0.0 and g.bot_move(0) == ["atira", "", 0], "bicho que sabe que é seco atira em si")
	g.players[0].sabe = {1: false}
	check(absf(g.chance(0) - 1.0) < 0.01, "chance usa o que foi espiado mais à frente")

	var jogadas := 0
	var venceu := [0, 0, 0, 0]
	var presas := 0
	for s in 120:   # partidas inteiras só de bichos
		g = PG.new(["a", "b", "c", "d"].slice(0, 2 + s % 3), s)
		var n := 0
		while g.phase != "match_over" and n < 3000:
			n += 1
			if g.phase == "round_over":
				g.next_round()
			var gi: int = g.turn
			var mv: Array = g.bot_move(gi)
			var e: String = g.usa(gi, mv[1], mv[2]) if mv[0] == "usa" else g.atira(gi, mv[2])
			if e != "":
				check(false, "bicho fez jogada inválida: %s %s" % [mv, e])
				n = 9999
			if g.players.any(func(p): return p.truques.size() > PG.MAX_TRUQUES + 1 or p.vidas < 0 or p.vidas > PG.VIDAS):
				check(false, "conta estourou")
				n = 9999
		jogadas += n
		if n >= 3000:
			presas += 1
		else:
			venceu[g.winner] += 1
	check(presas == 0, "toda partida termina")
	check(venceu.min() > 0, "qualquer lugar pode ganhar")
	print("jogadas por partida: ", jogadas / 120, "  vitórias por lugar: ", venceu)
	print("%d passaram, %d falharam" % [ok, ruim])
	quit(1 if ruim > 0 else 0)
