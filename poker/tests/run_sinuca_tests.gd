## Testes da sinuca: godot --headless --path poker -s res://tests/run_sinuca_tests.gd
extends SceneTree

const S := preload("res://scripts/sinuca/sinuca_game.gd")
var ok := 0
var bad := 0


func check(cond: bool, name: String) -> void:
	if cond:
		ok += 1
		print("  OK   ", name)
	else:
		bad += 1
		print("  FALHOU ", name)


## Mesa vazia com só as bolas pedidas (as outras ficam "caídas").
func _empty(g, keep: Dictionary) -> void:
	for b in 16:
		g.potted[b] = not keep.has(b)
		g.vel[b] = Vector2.ZERO
		if keep.has(b):
			g.pos[b] = keep[b]
	g.breaking = false


func _init() -> void:
	var g := S.new(["A", "B"])
	var overlap := false
	for a in 16:
		for b in range(a + 1, 16):
			if g.pos[a].distance_to(g.pos[b]) < 2.0 * S.R * 0.99:
				overlap = true
	check(not overlap, "nenhuma bola encavalada no começo")
	check(g.pos[8].distance_to(S.FOOT + Vector2(2 * S.R * 1.75, 0)) < 0.001, "8 no meio da 3ª fileira")
	check(g.shoot(1, 0, 1) != "", "fora da vez recusa")

	# uma bola andando sozinha para e não sai da mesa
	_empty(g, {0: Vector2(0, 0)})
	g.shoot(0, 0.3, 1.0)
	var n := 0
	while g.step() and n < 20000:
		n += 1
	check(n < 20000, "a branca para sozinha")
	check(absf(g.pos[0].x) <= S.W / 2 and absf(g.pos[0].y) <= S.H / 2, "e fica dentro da mesa")

	# batida reta: a branca para e a outra segue (quase toda a energia passa)
	g = S.new(["A", "B"])
	_empty(g, {0: Vector2(-0.4, 0), 3: Vector2(0, 0)})
	g.shoot(0, 0, 0.5)
	for k in 120:
		g.step()
	check(g.vel[3].x > 0.5 and absf(g.vel[0].x) < g.vel[3].x * 0.2, "batida reta passa a velocidade adiante")

	# efeito: no mesmo tiro reto, puxada volta, corrida segue, no centro fica perto
	var ends := []
	for tipy in [-1.0, 0.0, 1.0]:
		g = S.new(["A", "B"])
		_empty(g, {0: Vector2(-0.3, 0), 3: Vector2(0, 0)})
		g.shoot(0, 0, 0.45, Vector2(0, tipy))
		for k in 240:
			g.step()
		ends.append(g.pos[0].x)
	check(ends[0] < -0.15 and absf(ends[1]) < 0.12 and ends[2] > 0.1, "puxada volta, centro para, corrida segue (%.2f %.2f %.2f)" % ends)
	# efeito de lado muda a volta da tabela
	ends = []
	for tipx in [-1.0, 0.0, 1.0]:
		g = S.new(["A", "B"])
		_empty(g, {0: Vector2(0.3, 0)})
		g.shoot(0, 0, 0.5, Vector2(tipx, 0))
		for k in 240:
			g.step()
		ends.append(g.pos[0].y)
	check(ends[0] * ends[2] < 0.0 and absf(ends[1]) < 0.001 and absf(ends[0]) > 0.05, "efeito de lado abre o ângulo na tabela (%.2f %.2f %.2f)" % ends)
	# ângulo de saída com a branca bem rápida: a bola vai na linha dos centros
	g = S.new(["A", "B"])
	_empty(g, {0: Vector2(-0.8, 0.025), 3: Vector2(0, 0)})
	g.shoot(0, 0, 1.0)
	while g.vel[3] == Vector2.ZERO and g.step():
		pass
	check(absf(g.vel[3].angle() - (-asin(0.025 / (2.0 * S.R)))) < 0.03, "corte com tacada forte sai no ângulo certo")
	# a guia promete o ângulo que a bola faz de verdade (corte devagar, forte e com efeito)
	var pior := 0.0
	var puxou := 0.0
	for caso in [[0.25, 0.0], [0.5, 0.0], [0.9, 0.0], [0.5, 1.0], [0.5, -1.0]]:
		var q := S.new(["A", "B"])
		for b in 16:
			q.potted[b] = b != 0 and b != 3
		q.pos[0] = Vector2(-0.5, 0)
		q.pos[3] = Vector2(0.1, 0.035)
		var v0: float = S.speed_of(caso[0])
		q.replay_shot(0.0, caso[0], Vector2(caso[1], 0))
		while q._first_hit == -1 and q.step():
			pass
		var nn := Vector2(sqrt(4.0 * S.R * S.R - 0.035 * 0.035), 0.035).normalized()
		var guia: Vector2 = S.saida(Vector2.RIGHT, nn, S.velocidade_em(v0, 0.56), -v0 * 2.5 * caso[1] * S.MAX_TIP)
		pior = maxf(pior, absf(guia.angle_to(q.vel[3])))
		puxou = maxf(puxou, absf(nn.angle_to(q.vel[3])))
	check(pior < deg_to_rad(1.0), "a guia bate com a física (erro máximo %.2f graus)" % rad_to_deg(pior))
	check(puxou > deg_to_rad(1.0) and puxou < deg_to_rad(7.0), "o atrito entre as bolas puxa de leve (%.1f graus)" % rad_to_deg(puxou))
	# host e cliente simulam igual
	var h1 := S.new(["A", "B"])
	var h2 := S.new(["A", "B"])
	h2.load_snapshot(h1.snapshot())
	h1.shoot(0, 0.01, 1.0, Vector2(0.3, -0.4))
	h2.replay_shot(h1.last_angle, h1.last_power, h1.last_tip)
	var steps := 0
	while h1.step():
		h2.step()
		steps += 1
	h2.step()
	var same := true
	for b in 16:
		if h1.pos[b].distance_to(h2.pos[b]) > 0.0001:
			same = false
	check(same, "host e cliente chegam no mesmo lugar")
	check(steps < 240 * 14, "a abertura acaba logo (%.1f s)" % (steps / 240.0))

	# encaçapar: bola na boca da caçapa do canto
	g = S.new(["A", "B"])
	_empty(g, {0: Vector2(0.6, 0.2), 3: Vector2(0.9, 0.4), 11: Vector2(-0.6, -0.3), 8: Vector2(-0.8, 0.3)})
	var dir: Vector2 = (S.pockets()[5] - g.pos[3]).normalized()
	var ghost: Vector2 = g.pos[3] - dir * 2.0 * S.R
	g.shoot(0, (ghost - g.pos[0]).angle(), 0.45)
	g.simulate()
	check(g.potted[3], "bola 3 encaçapada no canto")
	check(g.group[0] == "lisas" and g.group[1] == "listradas", "time A fica com as lisas")
	check(g.turn == 0, "encaçapou: joga de novo")

	# encaçapar a própria bola com o grupo já definido NÃO é falta (era o erro mais grave)
	g = S.new(["A", "B"])
	g.group = ["lisas", "listradas"]
	_empty(g, {0: Vector2(0.6, 0.2), 3: Vector2(0.9, 0.4), 5: Vector2(-0.3, 0.2), 11: Vector2(-0.6, -0.3), 8: Vector2(-0.8, 0.3)})
	g.shoot(0, (ghost - g.pos[0]).angle(), 0.45)
	g.simulate()
	check(g.potted[3] and g.turn == 0 and not g.ball_in_hand, "derrubou a própria bola: sem falta, joga de novo")
	_empty(g, {0: Vector2(0.6, 0.2), 3: Vector2(0.9, 0.4), 11: Vector2(-0.6, -0.3), 8: Vector2(-0.8, 0.3)})
	g.phase = "aim"
	g.shoot(0, (ghost - g.pos[0]).angle(), 0.45)
	g.simulate()
	check(g.phase == "aim" and g.turn == 0 and g.targets(0) == [8], "derrubou a última lisa: agora é a 8")

	# abertura: mesa continua aberta e a 8 volta
	g = S.new(["A", "B"])
	g.phase = "moving"
	g._legal = g.targets(0)
	g._first_hit = 1
	g._potted_now = [2, 8]
	g.potted[2] = true
	g.potted[8] = true
	g.resolve()
	check(g.phase == "aim" and not g.potted[8] and g.group[0] == "" and g.turn == 0, "abertura: a 8 volta, mesa aberta e joga de novo")

	# branca na mão
	_empty(g, {0: Vector2(0, 0), 11: Vector2(0.3, 0), 8: Vector2(-0.8, -0.3), 2: Vector2(-0.5, 0.3)})
	g.turn = 0
	check(g.place(0, Vector2(0.5, 0.1)) != "", "sem falta não dá para mexer na branca")
	g.ball_in_hand = true
	check(g.place(1, Vector2(0.5, 0.1)) != "" and g.place(0, Vector2(0.31, 0)) != "", "só quem joga, e não em cima de outra bola")
	check(g.place(0, Vector2(9, 0.1)) == "" and absf(g.pos[0].x) < S.W / 2, "branca na mão fica sempre dentro da mesa")

	# boca da caçapa: rente à tabela passa pelo meio; torta bate no bico; reta cai
	_empty(g, {0: Vector2(0.5, S.H / 2 - S.R)})
	g.phase = "aim"
	g.ball_in_hand = false
	g.shoot(0, PI, 0.6)
	for k in 110:
		g.step()
	check(not g.potted[0] and g.pos[0].x < -0.05, "rente à tabela passa direto pela caçapa do meio")
	_empty(g, {0: Vector2(0, 0.2)})
	g.phase = "aim"
	g.shoot(0, PI / 2, 0.5)
	for k in 400:
		g.step()
	check(g.potted[0], "reta para a caçapa do meio: cai")
	var inside := true
	for k in 60:   # tacadas fortes em todas as direções nunca saem da mesa
		_empty(g, {0: Vector2(0.1, 0.05)})
		g.phase = "aim"
		g.shoot(0, k * TAU / 60.0, 1.0)
		var nn := 0
		while g.step() and nn < 6000:
			nn += 1
		if not g.potted[0] and (absf(g.pos[0].x) > S.W / 2 + 0.01 or absf(g.pos[0].y) > S.H / 2 + 0.03):
			inside = false
	check(inside, "nenhuma bola escapa pelas bocas")

	# falta: bater primeiro na bola do outro
	g.group = ["lisas", "listradas"]
	g.potted[3] = false
	_empty(g, {0: Vector2(0, 0), 11: Vector2(0.3, 0), 3: Vector2(-0.5, 0.3), 8: Vector2(-0.8, -0.3)})
	g.phase = "aim"
	g.turn = 0
	g.shoot(0, 0, 0.4)
	g.simulate()
	check(g.turn == 1 and g.ball_in_hand, "bateu na listrada primeiro: falta, B joga com a branca na mão")

	# branca caiu: volta para a cabeceira
	_empty(g, {0: Vector2(0.9, 0.4), 11: Vector2(-0.6, 0.0), 3: Vector2(-0.5, 0.3), 8: Vector2(-0.8, -0.3)})
	g.turn = 1
	var to_pk: Vector2 = S.pockets()[5] - g.pos[0]
	g.shoot(1, to_pk.angle(), 0.3)
	g.simulate()
	check(not g.potted[0] and g.ball_in_hand and g.turn == 0, "branca caiu: volta e passa a vez")

	# bola 8 antes da hora perde
	_empty(g, {0: Vector2(0.6, 0.2), 8: Vector2(0.9, 0.4), 3: Vector2(-0.5, 0.3), 11: Vector2(-0.6, 0.0)})
	g.turn = 0
	dir = (S.pockets()[5] - g.pos[8]).normalized()
	ghost = g.pos[8] - dir * 2.0 * S.R
	g.shoot(0, (ghost - g.pos[0]).angle(), 0.45)
	g.simulate()
	check(g.phase == "over" and g.winner_team == 1, "derrubou a 8 cedo: o outro time ganha")

	# bola 8 depois de limpar ganha
	g = S.new(["A", "B"])
	g.group = ["lisas", "listradas"]
	_empty(g, {0: Vector2(0.6, 0.2), 8: Vector2(0.9, 0.4), 11: Vector2(-0.6, 0.0)})
	g.turn = 0
	check(g.targets(0) == [8], "sem lisas: a próxima é a 8")
	g.shoot(0, (g.pos[8] - (S.pockets()[5] - g.pos[8]).normalized() * 2.0 * S.R - g.pos[0]).angle(), 0.45)
	g.simulate()
	check(g.phase == "over" and g.winner_team == 0, "limpou e derrubou a 8: ganhou")

	# 2x2: alterna os jogadores dentro do time
	var t := S.new(["A1", "B1", "A2", "B2"])
	check(t.teams == [0, 1, 0, 1], "times A e B alternados")
	t.turn = 0
	t._pass_turn()
	var a: int = t.turn
	t._pass_turn()
	var b: int = t.turn
	t._pass_turn()
	var c: int = t.turn
	check(a in [1, 3] and b in [0, 2] and c in [1, 3] and c != a, "2x2: cada time reveza os seus")

	# partidas de bichos até o fim
	var games_ok := 0
	var fouls := 0
	var total := 0
	for m in 12:
		var bg := S.new(["x", "y", "z", "w"].slice(0, 2 if m % 2 == 0 else 4))
		var shots := 0
		while bg.phase != "over" and shots < 400:
			if bg.ball_in_hand:
				fouls += 1
				bg.place(bg.turn, bg.bot_place(bg.turn))
			total += 1
			var sh: Array = bg.bot_shot(bg.turn)
			if bg.shoot(bg.turn, sh[0], sh[1]) != "":
				break
			bg.simulate()
			shots += 1
		if bg.phase == "over":
			games_ok += 1
	print("  (%d tacadas, %d faltas)" % [total, fouls])
	check(games_ok >= 10, "bichos terminam as partidas (%d de 12)" % games_ok)
	print("\n%d passaram, %d falharam" % [ok, bad])
	quit(1 if bad > 0 else 0)
