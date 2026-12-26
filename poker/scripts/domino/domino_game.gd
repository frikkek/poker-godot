## Regras do dominó (sem desenho): 28 peças (0-0 a 6-6), 2 a 4 jogadores, 7 peças cada.
## Com 2 ou 3 jogadores sobra o "monte" para comprar; com 4 não sobra nada.
## 1ª rodada: quem tem a maior carroça abre com ela (ninguém tem carroça: a peça mais pesada).
## Depois abre quem ganhou a rodada anterior, com a peça que quiser.
## Na sua vez: jogue uma peça numa das pontas. Se não tiver peça que encaixa: compra do monte
## (uma por vez) ou, sem monte, passa a vez.
## Rodada acaba quando alguém bate (fica sem peças) ou a mesa tranca (ninguém consegue jogar).
## Quem bate ganha a soma das pontas das peças que sobraram na mão dos outros.
## Trancou: ganha quem tem menos pontos na mão (empate = ninguém pontua).
## A partida vai até "target" pontos.
extends RefCounted

var players: Array = []      # [{name, hand: Array de [a, b], score}]
var line: Array = []         # peças na mesa, da esquerda para a direita, já viradas: [a, b]
var boneyard: Array = []     # monte
var origin := 0              # índice (em line) da primeira peça jogada: a mesa cresce dos dois lados dela
var to_act := -1
var round_number := 0
var round_over := true
var match_over := false
var last_result := {}        # {winner, points, reason}
var target := 50
var history: Array[String] = []
var _passes := 0             # passes seguidos (para saber se trancou)
var _next_starter := -1
var opening: Array = []      # 1ª rodada: a peça obrigatória da saída


func _init(names: Array, target_points := 50) -> void:
	for n in names:
		players.append({"name": n, "hand": [], "score": 0})
	target = target_points


static func pips(t: Array) -> int:
	return int(t[0]) + int(t[1])


func left_end() -> int:
	return -1 if line.is_empty() else int(line[0][0])


func right_end() -> int:
	return -1 if line.is_empty() else int(line[line.size() - 1][1])


func hand_points(i: int) -> int:
	var s := 0
	for t in players[i].hand:
		s += pips(t)
	return s


func start_round(rng_seed := 0) -> void:
	var rng := RandomNumberGenerator.new()
	if rng_seed != 0:
		rng.seed = rng_seed
	else:
		rng.randomize()
	var all: Array = []
	for a in 7:
		for b in range(a, 7):
			all.append([a, b])
	for i in range(all.size() - 1, 0, -1):   # embaralha (Fisher-Yates)
		var j := rng.randi_range(0, i)
		var tmp = all[i]
		all[i] = all[j]
		all[j] = tmp
	for p in players:
		p.hand = []
		for k in 7:
			p.hand.append(all.pop_back())
	boneyard = all
	line = []
	origin = 0
	round_number += 1
	round_over = false
	last_result = {}
	_passes = 0
	opening = []
	# 1ª rodada: começa quem tem a maior carroça (dupla); depois começa quem ganhou a anterior
	if _next_starter >= 0:
		to_act = _next_starter
	else:
		to_act = 0
		var best := -1
		for i in players.size():
			for t in players[i].hand:
				var v: int = (100 + int(t[0]) * 10) if t[0] == t[1] else pips(t)
				if v > best:
					best = v
					to_act = i
					opening = t.duplicate()
	history.append("Rodada %d — começa %s" % [round_number, players[to_act].name])


## Jogadas possíveis do jogador i: lista de [índice da peça, "L" ou "R"].
func playable(i: int) -> Array:
	var out: Array = []
	var hand: Array = players[i].hand
	for k in hand.size():
		var t: Array = hand[k]
		if line.is_empty():
			if opening.is_empty() or t == opening:
				out.append([k, "R"])
			continue
		var l := left_end()
		var r := right_end()
		if t[0] == l or t[1] == l:
			out.append([k, "L"])
		if t[0] == r or t[1] == r:
			out.append([k, "R"])
	return out


func legal(i: int) -> Dictionary:
	var pl := playable(i)
	return {"plays": pl, "draw": pl.is_empty() and not boneyard.is_empty(), "pass": pl.is_empty() and boneyard.is_empty()}


func play(i: int, k: int, side: String) -> String:
	if round_over or i != to_act:
		return "não é a sua vez"
	var hand: Array = players[i].hand
	if k < 0 or k >= hand.size():
		return "peça inválida"
	var t: Array = hand[k]
	if line.is_empty():
		if not opening.is_empty() and t != opening:
			return "a saída é com %d|%d" % [opening[0], opening[1]]
		line.append([t[0], t[1]])
	elif side == "L":
		var l := left_end()
		if t[1] == l:
			line.push_front([t[0], t[1]])
			origin += 1
		elif t[0] == l:
			line.push_front([t[1], t[0]])
			origin += 1
		else:
			return "essa peça não encaixa na ponta esquerda"
	else:
		var r := right_end()
		if t[0] == r:
			line.append([t[0], t[1]])
		elif t[1] == r:
			line.append([t[1], t[0]])
		else:
			return "essa peça não encaixa na ponta direita"
	hand.remove_at(k)
	_passes = 0
	history.append("%s jogou %d|%d" % [players[i].name, t[0], t[1]])
	if hand.is_empty():
		_end_round(i, "bateu")
		return ""
	_next()
	return ""


func draw(i: int) -> String:
	if round_over or i != to_act:
		return "não é a sua vez"
	if not playable(i).is_empty():
		return "você tem peça para jogar"
	if boneyard.is_empty():
		return "o monte acabou"
	players[i].hand.append(boneyard.pop_back())
	history.append("%s comprou" % players[i].name)
	return ""


func pass_turn(i: int) -> String:
	if round_over or i != to_act:
		return "não é a sua vez"
	if not playable(i).is_empty() or not boneyard.is_empty():
		return "você ainda pode jogar ou comprar"
	history.append("%s passou" % players[i].name)
	_passes += 1
	if _passes >= players.size():
		_blocked()
		return ""
	_next()
	return ""


func _next() -> void:
	to_act = (to_act + 1) % players.size()


func _blocked() -> void:
	var best := -1
	var tie := false
	for i in players.size():
		if best == -1 or hand_points(i) < hand_points(best):
			best = i
			tie = false
		elif hand_points(i) == hand_points(best):
			tie = true
	if tie:
		round_over = true
		last_result = {"winner": -1, "points": 0, "reason": "trancou empatado"}
		history.append("Mesa trancada, empate: ninguém pontua")
		_next_starter = to_act
		return
	_end_round(best, "trancou")


func _end_round(w: int, reason: String) -> void:
	var pts := 0
	for i in players.size():
		if i != w:
			pts += hand_points(i)
	players[w].score += pts
	round_over = true
	to_act = -1
	_next_starter = w
	last_result = {"winner": w, "points": pts, "reason": reason}
	history.append("%s %s e fez %d pontos" % [players[w].name, reason, pts])
	if players[w].score >= target:
		match_over = true
		history.append("%s venceu a partida!" % players[w].name)


## O que o jogador "viewer" pode ver: as próprias peças; dos outros só a quantidade
## (no fim da rodada todo mundo mostra a mão).
func snapshot_for(viewer: int) -> Dictionary:
	var ps: Array = []
	for i in players.size():
		var p: Dictionary = players[i]
		var show: bool = i == viewer or round_over
		ps.append({"name": p.name, "score": p.score, "count": p.hand.size(), "hand": p.hand.duplicate(true) if show else []})
	return {
		"players": ps, "line": line.duplicate(true), "origin": origin, "boneyard": boneyard.size(), "to_act": to_act,
		"round_number": round_number, "round_over": round_over, "match_over": match_over,
		"result": last_result.duplicate(), "target": target, "history": history.slice(maxi(0, history.size() - 8)),
		"legal": legal(viewer) if viewer == to_act and not round_over else {"plays": [], "draw": false, "pass": false},
	}


## Bot simples: joga a peça que vale mais (prefere carroças); senão compra; senão passa.
func bot_move(i: int) -> Array:
	var pl := playable(i)
	if pl.is_empty():
		return ["draw"] if not boneyard.is_empty() else ["pass"]
	var best: Array = pl[0]
	var best_v := -1
	for m in pl:
		var t: Array = players[i].hand[m[0]]
		var v := pips(t) * 2 + (5 if t[0] == t[1] else 0) + randi() % 3
		if v > best_v:
			best_v = v
			best = m
	return ["play", best[0], best[1]]
