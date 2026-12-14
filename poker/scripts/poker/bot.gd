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
## style (opcional, de characters.gd): tight = joga menos, aggr = aposta mais, bluff = blefa, loose = paga mais.
func decide(t, i: int, style: Dictionary = {}) -> Array:
	var tight: float = style.get("tight", 0.0)
	var aggr: float = style.get("aggr", 0.3)
	var bluff: float = style.get("bluff", 0.05)
	var loose: float = style.get("loose", 0.0)
	var p: Dictionary = t.players[i]
	var la: Dictionary = t.legal_actions(i)
	var s := strength(p.hole, t.board) + rng.randf_range(-0.12, 0.12)
	var tc: int = t.to_call(i)
	var pot: int = t.pot_total()

	# blefe: aposta com mão fraca de vez em quando
	if la.raise and s < 0.4 and rng.randf() < bluff:
		var bt: int = t.current_bet + int(pot * rng.randf_range(0.5, 0.9))
		return ["raise", clamp(_round5(bt), la.min_to, la.max_to)]
	if la.raise and s > 0.68 + tight * 0.5 - aggr * 0.15 and rng.randf() < 0.35 + aggr:
		# aposta entre metade e o pote inteiro
		var target: int = t.current_bet + int(pot * rng.randf_range(0.5, 1.0))
		target = clamp(_round5(target), la.min_to, la.max_to)
		return ["raise", target]
	if la.check:
		if la.raise and s > 0.5 and rng.randf() < 0.1 + aggr * 0.4:
			return ["raise", la.min_to]
		return ["check", 0]
	# precisa pagar: compara força com quanto custa
	var price := float(tc) / float(pot + tc)
	if s + loose - tight > price + 0.15 or tc <= t.big_blind and s > 0.2 + tight:
		return ["call", 0]
	return ["fold", 0]

func _round5(x: int) -> int:
	return int(round(x / 5.0)) * 5
