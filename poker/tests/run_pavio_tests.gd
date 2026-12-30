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
	g.eram = []
	g.invertido = false
	for p in g.players:
		p.truques = []
	return g


func _init() -> void:
	check(novo(2, [true, false]).vidas_max == 6, "seis ferraduras no clássico")
	var sorteios := {}
	for seed_id in 100:
		var partida := PG.new(["A", "B"], seed_id, {"vidas": 0})
		sorteios[partida.vidas_max] = true
	check(sorteios.size() == 5 and sorteios.keys().all(func(v): return v >= 2 and v <= 6), "sorteio de duas a seis")
	for s in 200:   # toda carga tem pelo menos um de cada
		var g := PG.new(["a", "b"], s)
		if not (g.fila.has(true) and g.fila.has(false) and g.fila.size() == g.cheios + g.secos and g.players[0].truques.size() == 3):
			check(false, "carga com a semente %d" % s)
			break
	var g := novo(3, [false, true, true, false])
	check(g.atira(1, 0) != "", "fora da vez não atira")
	check(g.atira(0, 0) == "" and g.turn == 0, "seco em si mesmo: joga de novo")
	check(g.atira(0, 1) == "" and g.players[1].vidas == 5 and g.turn == 1, "cheio tira uma ferradura e passa a vez")
	check(g.atira(1, 1) == "" and g.players[1].vidas == 4 and g.turn == 2, "cheio em si mesmo passa a vez")
	var carga: int = g.carga
	check(g.atira(2, 0) == "" and g.carga == carga + 1 and not g.fila.is_empty() and g.turn == 0, "acabou a fila: carrega de novo")
	check(g.evento.tipo == "tiro" and g.players[0].truques.size() == 2, "a mesa anima o tiro e todos ganham truques")

	g = novo(2, [true, false, true])
	g.players[0].truques = ["serra", "lupa", "cigarro", "serra"]
	check(g.usa(0, "cerveja") != "", "não usa o que não tem")
	check(g.usa(0, "lupa") == "" and g.players[0].sabe == {0: true} and g.snapshot(1).sabe.is_empty(), "a lupa mostra o da agulha, só para quem usou")
	check(not g.snapshot(0).has("fila") and not g.snapshot(1).has("fila"), "ninguém recebe a ordem da fila")
	g.players[0].truques.append("lupa")
	check(g.usa(0, "lupa") != "" and g.players[0].truques.has("lupa"), "lupa repetida não gasta")
	check(g.usa(0, "serra") == "" and g.usa(0, "serra") != "", "não serra duas vezes")
	g.atira(0, 1)
	check(g.players[1].vidas == 4 and not g.serrada, "cano serrado tira duas e volta ao normal")

	g = novo(3, [true, false, true])
	g.players[0].truques = ["cerveja", "cigarro", "cigarro", "remedio"]
	g.players[0].vidas = 2
	check(g.usa(0, "cerveja") == "" and g.gastos == [true] and g.turn == 0 and g.players[0].vidas == 2 and g.evento.cheio, "cerveja tira o cartucho sem atirar")
	g.usa(0, "cigarro")
	check(g.players[0].vidas == 3, "cigarro recupera uma")
	g.usa(0, "remedio")
	check(g.players[0].vidas in [4, 2], "remédio: cura ou faz mal")
	g = novo(3, [true])
	g.players[0].truques = ["cerveja"]
	carga = g.carga
	g.usa(0, "cerveja")
	check(g.carga == carga + 1 and g.turn == 1 and g.evento.truque == "cerveja", "bombear o último acaba a vez e carrega de novo")

	g = novo(3, [false, true, true])
	g.players[0].truques = ["inversor", "telefone", "algemas", "controle"]
	g.players[1].sabe = {0: false}
	check(g.usa(0, "inversor") == "" and g.fila[0] and g.players[1].sabe[0] and g.faltam() == 2, "inversor vira o cartucho e não a conta")
	check(absf(g.chance(0) - 1.0 / 3.0) < 0.01, "chance com o cartucho invertido")
	g.usa(0, "telefone")
	check(g.players[0].sabe.size() == 1 and not g.players[0].sabe.has(0) and int(g.snapshot(0).ouviu) > 0, "telefone conta um dos próximos")
	check(g.usa(0, "algemas") != "" and g.usa(0, "algemas", 0) != "", "algemas precisam de outra pessoa")
	check(g.usa(0, "algemas", 2) == "" and g.usa(0, "controle") == "" and g.sentido == -1, "prende e inverte o sentido")
	g.atira(0, 1)
	check(g.players[1].vidas == 5 and g.turn == 1 and not g.players[2].preso, "a vez anda para trás e pula quem está preso")
	check(g.eram == [false] and g.faltam() == 2, "a conta lembra o que o invertido era")

	g = novo(3, [true, false, true])
	g.players[0].truques = ["adrenalina", "adrenalina"]
	g.players[1].truques = ["serra", "algemas", "adrenalina"]
	check(g.usa(0, "adrenalina>adrenalina", 1) != "" and g.usa(0, "adrenalina>lupa", 1) != "" and g.usa(0, "adrenalina", 1) != "", "não rouba adrenalina nem o que não existe")
	check(g.usa(0, "adrenalina>serra", 1) == "" and g.serrada and g.players[1].truques == ["algemas", "adrenalina"], "adrenalina pega e usa na hora")
	check(g.usa(0, "adrenalina>algemas>2", 1) == "" and g.players[2].preso and g.players[0].truques.is_empty(), "adrenalina com algemas prende um terceiro")

	g = novo(2, [true, false])
	g.players[0].vidas = 1
	for s in 40:   # o remédio pode derrubar
		g = novo(2, [true, false], s)
		g.players[0].vidas = 1
		g.players[0].truques = ["remedio"]
		g.usa(0, "remedio")
		if g.players[0].vidas == 0:
			break
	check(g.players[0].vidas == 0 and g.winner == 1 and g.phase == "round_over", "remédio que faz mal pode tirar da rodada")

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
			if g.players.any(func(p): return p.truques.size() > PG.MAX_TRUQUES or p.vidas < 0 or p.vidas > PG.VIDAS):
				check(false, "conta estourou")
				n = 9999
		jogadas += n
		if n >= 3000:
			presas += 1
		else:
			venceu[g.winner] += 1
	check(presas == 0, "toda partida termina")
	check(venceu.min() > 0, "qualquer lugar pode ganhar")
	# regras da partida
	check(PG.limpa({}) == PG.PADRAO and PG.limpa({"vidas": 99, "itens": "x", "fora": ["lupa", "nada"], "max": 1}) == {"vidas": 6, "rodadas": 2, "max": 2, "itens": -1, "tempo": 0, "conta": true, "fora": ["lupa"]}, "regras estranhas viram regras válidas")
	for rs in [{"vidas": 1, "rodadas": 1, "itens": 0}, {"vidas": 0, "max": 4, "itens": 4}, {"vidas": 6, "itens": 4, "fora": ["cigarro", "lupa", "controle", "remedio"]}, {"fora": PG.TRUQUES.keys(), "rodadas": 5}, {"vidas": 6, "itens": 4, "max": 2, "fora": PG.TRUQUES.keys().filter(func(t): return t != "cigarro")}]:
		for s in 12:
			g = PG.new(["a", "b", "c", "d"].slice(0, 2 + s % 3), s, rs)
			var n := 0
			var bom := true
			while g.phase != "match_over" and n < 4000:
				n += 1
				if g.phase == "round_over":
					g.next_round()
				bom = bom and g.fila.size() <= int(g.regras.max) and g.players.all(func(p): return p.vidas <= g.vidas_max and not p.truques.any(func(t): return t in g.regras.fora) and (int(g.regras.itens) != 0 or p.truques.is_empty()))
				var gi: int = g.turn
				var mv: Array = g.bot_move(gi)
				bom = bom and (g.usa(gi, mv[1], mv[2]) if mv[0] == "usa" else g.atira(gi, mv[2])) == ""
			check(bom and n < 4000 and g.players[g.winner].score == int(g.regras.rodadas), "partida com regras %s" % rs)
	print("jogadas por partida: ", jogadas / 120, "  vitórias por lugar: ", venceu)
	print("%d passaram, %d falharam" % [ok, ruim])
	quit(1 if ruim > 0 else 0)
