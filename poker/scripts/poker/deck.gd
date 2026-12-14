## Baralho de 52 cartas: embaralha, distribui e queima.
## Roda só no host (quem hospeda a partida).
extends RefCounted

const Cards := preload("res://scripts/poker/cards.gd")

var _cards: Array[String] = []
var burned: Array[String] = []
var _rng := RandomNumberGenerator.new()


## seed_value opcional (0 = aleatório) — útil para testes repetíveis.
func _init(seed_value: int = 0) -> void:
	if seed_value != 0:
		_rng.seed = seed_value
	else:
		_rng.randomize()
	reset()


## Recolhe todas as cartas e embaralha (Fisher-Yates).
func reset() -> void:
	_cards = Cards.full_deck()
	burned.clear()
	for i in range(_cards.size() - 1, 0, -1):
		var j := _rng.randi_range(0, i)
		var tmp := _cards[i]
		_cards[i] = _cards[j]
		_cards[j] = tmp


func remaining() -> int:
	return _cards.size()


## Tira a carta do topo.
func deal() -> String:
	assert(not _cards.is_empty(), "Baralho vazio")
	return _cards.pop_back()


## Queima a carta do topo (fora do jogo, fechada).
func burn() -> void:
	burned.append(deal())
