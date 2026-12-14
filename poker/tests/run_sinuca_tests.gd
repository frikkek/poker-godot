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

	# falta: bater primeiro na bola do outro
	_empty(g, {0: Vector2(0, 0), 11: Vector2(0.3, 0), 3: Vector2(-0.5, 0.3), 8: Vector2(-0.8, -0.3)})
	g.phase = "aim"
	g.turn = 0
	g.shoot(0, 0, 0.4)
	g.simulate()
	check(g.turn == 1, "bateu na listrada primeiro: falta, vez do B")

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
	for m in 12:
		var bg := S.new(["x", "y", "z", "w"].slice(0, 2 if m % 2 == 0 else 4))
		var shots := 0
		while bg.phase != "over" and shots < 400:
			var sh: Array = bg.bot_shot(bg.turn)
			if bg.shoot(bg.turn, sh[0], sh[1]) != "":
				break
			bg.simulate()
			shots += 1
		if bg.phase == "over":
			games_ok += 1
	check(games_ok >= 10, "bichos terminam as partidas (%d de 12)" % games_ok)
	print("\n%d passaram, %d falharam" % [ok, bad])
	quit(1 if bad > 0 else 0)
