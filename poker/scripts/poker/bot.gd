## Bot simples, só para testar sozinho. Não é bom jogador de propósito.
## Estima a força da mão (0 a 1) e decide com um pouco de sorte.
extends RefCounted

const Cards := preload("res://scripts/poker/cards.gd")
const HE := preload("res://scripts/poker/hand_evaluator.gd")

var rng := RandomNumberGenerator.new()


func _init() -> void:
	rng.randomize()


## Força da mão de 0 a 1.
func strength(hole: Array, board: Array) -> float:
	if board.size() < 3:
		var a := Cards.parse(hole[0])
		var b := Cards.parse(hole[1])
		var hi: int = max(a.rank, b.rank)
		var lo: int = min(a.rank, b.rank)
		var s := (hi + lo) / 28.0 * 0.6
		if a.rank == b.rank:
			s = 0.5 + hi / 28.0
		if a.suit == b.suit:
			s += 0.05
		if hi - lo == 1:
			s += 0.03
		return clamp(s, 0.0, 1.0)
	var v := HE.best_value(hole + board)
	match v[0]:
		1: return 0.1 + v[1] / 100.0
		2: return 0.35 + v[1] / 60.0
		3: return 0.6
		4: return 0.72
		5: return 0.8
		_: return 0.9


## Retorna [ação, valor] para a mesa "t" e a cadeira "i".
func decide(t, i: int) -> Array:
	var p: Dictionary = t.players[i]
	var la: Dictionary = t.legal_actions(i)
	var s := strength(p.hole, t.board) + rng.randf_range(-0.12, 0.12)
	var tc: int = t.to_call(i)
	var pot: int = t.pot_total()

	if la.raise and s > 0.68 and rng.randf() < 0.6:
		# aposta entre metade e o pote inteiro
		var target: int = t.current_bet + int(pot * rng.randf_range(0.5, 1.0))
		target = clamp(target, la.min_to, la.max_to)
		return ["raise", target]
	if la.check:
		if la.raise and s > 0.5 and rng.randf() < 0.25:
			return ["raise", la.min_to]
		return ["check", 0]
	# precisa pagar: compara força com quanto custa
	var price := float(tc) / float(pot + tc)
	if s > price + 0.15 or tc <= t.big_blind and s > 0.2:
		return ["call", 0]
	return ["fold", 0]
