## Avaliador de mãos do Texas Hold'em.
## Recebe 7 cartas (2 privadas + 5 da mesa), testa as 21 combinações de 5
## e devolve a melhor como: [categoria, desempates...] — comparável numericamente.
## Naipe nunca desempata.
extends RefCounted

const Cards := preload("res://scripts/poker/cards.gd")

enum Category {
	HIGH_CARD = 1, ONE_PAIR, TWO_PAIR, THREE_OF_A_KIND, STRAIGHT,
	FLUSH, FULL_HOUSE, FOUR_OF_A_KIND, STRAIGHT_FLUSH,
}

const CATEGORY_NAMES := {
	1: "High Card", 2: "One Pair", 3: "Two Pair", 4: "Three of a Kind", 5: "Straight",
	6: "Flush", 7: "Full House", 8: "Four of a Kind", 9: "Straight Flush",
}


## Valida e avalia 7 cartas.
## Retorna {"ok": true, "value": [...], "best": [5 códigos], "name": "..."}
## ou {"ok": false, "error": "..."}.
static func evaluate(codes: Array) -> Dictionary:
	if codes.size() != 7:
		return {"ok": false, "error": "precisa de exatamente 7 cartas (recebeu %d)" % codes.size()}
	var parsed: Array = []
	var seen := {}
	for code in codes:
		var c := Cards.parse(str(code))
		if c.is_empty():
			return {"ok": false, "error": "carta inválida: %s" % code}
		var key := str(code).to_upper()
		if seen.has(key):
			return {"ok": false, "error": "carta repetida: %s" % code}
		seen[key] = true
		c["code"] = code
		parsed.append(c)

	var best_value: Array = []
	var best_five: Array = []
	for a in range(7):
		for b in range(a + 1, 7):
			# as 5 cartas são as 7 menos as posições a e b
			var five: Array = []
			for i in range(7):
				if i != a and i != b:
					five.append(parsed[i])
			var v := evaluate_five(five)
			if best_value.is_empty() or compare(v, best_value) > 0:
				best_value = v
				best_five = five

	var best_codes: Array = []
	for c in best_five:
		best_codes.append(c.code)
	return {"ok": true, "value": best_value, "best": best_codes, "name": name_of(best_value)}


## Melhor mão com 5 a 7 cartas, sem validação (usado pelos bots no flop/turn).
## Retorna o valor [categoria, desempates...].
static func best_value(codes: Array) -> Array:
	var parsed: Array = []
	for code in codes:
		parsed.append(Cards.parse(str(code)))
	var n := parsed.size()
	var best: Array = []
	for mask in range(1 << n):
		var bits := 0
		for i in n:
			if mask & (1 << i):
				bits += 1
		if bits != 5:
			continue
		var five: Array = []
		for i in n:
			if mask & (1 << i):
				five.append(parsed[i])
		var v := evaluate_five(five)
		if best.is_empty() or compare(v, best) > 0:
			best = v
	return best


## As 5 cartas (códigos) que formam a melhor mão entre as 7.
static func best_five(codes: Array) -> Array:
	var n := codes.size()
	var best: Array = []
	var best_codes: Array = []
	for mask in range(1 << n):
		var five: Array = []
		var five_codes: Array = []
		for i in n:
			if mask & (1 << i):
				five.append(Cards.parse(str(codes[i])))
				five_codes.append(codes[i])
		if five.size() != 5:
			continue
		var v := evaluate_five(five)
		if best.is_empty() or compare(v, best) > 0:
			best = v
			best_codes = five_codes
	return best_codes


## Avalia exatamente 5 cartas já convertidas ({rank, suit}).
static func evaluate_five(five: Array) -> Array:
	var ranks: Array = []
	for c in five:
		ranks.append(c.rank)
	ranks.sort()
	ranks.reverse()

	var is_flush := true
	for c in five:
		if c.suit != five[0].suit:
			is_flush = false

	# sequência: 5 valores diferentes e consecutivos, ou A-2-3-4-5 (alta = 5)
	var straight_high := 0
	var unique := {}
	for r in ranks:
		unique[r] = true
	if unique.size() == 5:
		if ranks[0] - ranks[4] == 4:
			straight_high = ranks[0]
		elif ranks == [14, 5, 4, 3, 2]:
			straight_high = 5

	# grupos: [quantidade, valor], ordenados por quantidade e depois valor
	var counts := {}
	for r in ranks:
		counts[r] = counts.get(r, 0) + 1
	var groups: Array = []
	for r in counts:
		groups.append([counts[r], r])
	groups.sort_custom(func(x, y): return x[0] > y[0] or (x[0] == y[0] and x[1] > y[1]))
	var shape: Array = []
	var by_group: Array = []
	for g in groups:
		shape.append(g[0])
		by_group.append(g[1])

	if is_flush and straight_high > 0:
		return [Category.STRAIGHT_FLUSH, straight_high]
	if shape == [4, 1]:
		return [Category.FOUR_OF_A_KIND] + by_group
	if shape == [3, 2]:
		return [Category.FULL_HOUSE] + by_group
	if is_flush:
		return [Category.FLUSH] + ranks
	if straight_high > 0:
		return [Category.STRAIGHT, straight_high]
	if shape == [3, 1, 1]:
		return [Category.THREE_OF_A_KIND] + by_group
	if shape == [2, 2, 1]:
		return [Category.TWO_PAIR] + by_group
	if shape == [2, 1, 1, 1]:
		return [Category.ONE_PAIR] + by_group
	return [Category.HIGH_CARD] + ranks


## Compara dois valores: 1 se a > b, -1 se a < b, 0 se empate.
static func compare(a: Array, b: Array) -> int:
	for i in range(min(a.size(), b.size())):
		if a[i] > b[i]:
			return 1
		if a[i] < b[i]:
			return -1
	return 0


static func name_of(value: Array) -> String:
	if value[0] == Category.STRAIGHT_FLUSH and value[1] == 14:
		return "Royal Flush"
	return CATEGORY_NAMES[value[0]]
