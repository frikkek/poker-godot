## Cérebro dos bichos no poker.
##
## Cada bicho tem uma "cabeça" (mind) com:
##  - skill (0..1): o quanto ele acerta a força da mão e o quanto lê os adversários;
##  - aggr  (0..1): vontade de apostar/aumentar em vez de só pagar;
##  - humor: "normal", "solto" (ganhando/embalado), "travado" (com poucas fichas) ou "tiltado" (perdeu feio);
##  - anotações sobre cada adversário (quantas mãos joga, quanto aumenta).
##
## A decisão segue estes passos e guarda o motivo em last_reason (bom para testar):
##  1. chance de ganhar (equity) simulando mãos aleatórias dos adversários, com os
##     adversários que aumentaram nesta mão segurando mãos mais fortes;
##  2. preço para pagar = falta pagar / (pote + falta pagar);
##  3. projetos (flush/sequência) contam como valor extra quando ainda faltam cartas;
##  4. aposta por valor, semi-blefe, aposta de continuação, blefe, pagar ou largar;
##  5. tamanho da aposta pensado em big blinds (pré-flop) ou fração do pote (depois).
## Também decide se ele "entrega" a mão com um gesto (tell), mais comum em bichos de pouca habilidade.
extends RefCounted

const Cards := preload("res://scripts/poker/cards.gd")

const PREFLOP := 0
const FLOP := 1
const TURN := 2
const RIVER := 3

var rng := RandomNumberGenerator.new()
var minds := {}          # cadeira → Dictionary (ver _new_mind)
var stats := {}          # cadeira → {hands, vpip, raises, calls, name}
var _hand_seen := -1
var _hand_raises := {}   # cadeira → quantas vezes aumentou nesta mão
var _pf_aggressor := -1  # quem deu o último aumento no pré-flop
var _vpip_marked := {}
var last_reason := ""
var last_tell := ""      # "boa", "ruim" ou "" — a cena mostra um gesto
var last_equity := 0.0
var sims_override := -1  # testes: força o número de simulações


func _init() -> void:
	rng.randomize()


# ---------------------------------------------------------------- avaliação rápida (inteiros)

## Converte "As" → rank*4 + naipe (rank 2..14, naipe 0..3).
static func code_to_int(code: String) -> int:
	var c := Cards.parse(code)
	return int(c.rank) * 4 + Cards.SUITS.find(c.suit)


static func _high_straight(mask: int) -> int:
	if mask & (1 << 14):
		mask |= 2   # Ás também vale 1
	for top in range(14, 4, -1):
		var need := 0x1F << (top - 4)
		if mask & need == need:
			return top
	return 0


## Valor de 5 a 7 cartas (inteiros) num único número: maior = melhor.
## categoria * 16^5 + desempates em base 16 (mesma ordem do hand_evaluator).
static func score(cards: Array) -> int:
	var counts := PackedInt32Array()
	counts.resize(15)
	var suit_n := PackedInt32Array([0, 0, 0, 0])
	var suit_mask := PackedInt32Array([0, 0, 0, 0])
	var mask := 0
	for c in cards:
		var r: int = c >> 2
		var s: int = c & 3
		counts[r] += 1
		suit_n[s] += 1
		suit_mask[s] |= 1 << r
		mask |= 1 << r
	for s in 4:
		if suit_n[s] >= 5:
			var sf := _high_straight(suit_mask[s])
			if sf > 0:
				return _pack(9, [sf])
			var top: Array = []
			for r in range(14, 1, -1):
				if suit_mask[s] & (1 << r):
					top.append(r)
					if top.size() == 5:
						break
			return _pack(6, top)
	var quads := 0
	var trips: Array = []
	var pairs: Array = []
	var singles: Array = []
	for r in range(14, 1, -1):
		match counts[r]:
			4: quads = r
			3: trips.append(r)
			2: pairs.append(r)
			1: singles.append(r)
	if quads > 0:
		var k := 0
		for r in range(14, 1, -1):
			if r != quads and counts[r] > 0:
				k = r
				break
		return _pack(8, [quads, k])
	if trips.size() > 0 and (trips.size() > 1 or pairs.size() > 0):
		var pr: int = trips[1] if trips.size() > 1 else 0
		if pairs.size() > 0:
			pr = maxi(pr, pairs[0])
		return _pack(7, [trips[0], pr])
	var st := _high_straight(mask)
	if st > 0:
		return _pack(5, [st])
	if trips.size() > 0:
		return _pack(4, [trips[0]] + singles.slice(0, 2))
	if pairs.size() >= 2:
		var kick := 0
		for r in range(14, 1, -1):
			if counts[r] > 0 and r != pairs[0] and r != pairs[1]:
				kick = r
				break
		return _pack(3, [pairs[0], pairs[1], kick])
	if pairs.size() == 1:
		return _pack(2, [pairs[0]] + singles.slice(0, 3))
	return _pack(1, singles.slice(0, 5))


static func _pack(cat: int, ks: Array) -> int:
	var v := cat
	for k in 5:
		v = v * 16 + (int(ks[k]) if k < ks.size() else 0)
	return v


## Nota da mão inicial de 0 a 1 (fórmula própria: cartas altas, par, mesmo naipe, conectadas).
static func preflop_score(a: int, b: int) -> float:
	var ra: int = a >> 2
	var rb: int = b >> 2
	var hi := maxi(ra, rb)
	var lo := mini(ra, rb)
	var s: float
	if ra == rb:
		s = 0.5 + (hi - 2) / 12.0 * 0.5          # 22 = 0.5 ... AA = 1.0
	else:
		s = (hi - 2) / 12.0 * 0.38 + (lo - 2) / 12.0 * 0.22
		var gap := hi - lo - 1
		s -= [0.0, 0.03, 0.06, 0.1][mini(gap, 3)]
		if gap <= 1 and lo >= 5:
			s += 0.04
	if (a & 3) == (b & 3):
		s += 0.06
	return clampf(s, 0.0, 1.0)


## Outs dos projetos (flush e sequência) que usam pelo menos uma carta da mão.
static func draw_outs(hole: Array, board: Array) -> int:
	if board.size() < 3 or board.size() >= 5:
		return 0
	var all := hole + board
	var outs := 0
	for s in 4:   # projeto de flush: 4 do naipe, com carta própria
		var n := 0
		var mine := false
		for c in all:
			if c & 3 == s:
				n += 1
		for c in hole:
			if c & 3 == s:
				mine = true
		if n == 4 and mine:
			outs += 9
	var mask := 0
	var bmask := 0
	for c in all:
		mask |= 1 << (c >> 2)
	for c in board:
		bmask |= 1 << (c >> 2)
	if _high_straight(mask) > 0:
		return outs
	var ranks := 0
	for r in range(2, 15):
		if mask & (1 << r):
			continue
		if _high_straight(mask | (1 << r)) > 0 and _high_straight(bmask | (1 << r)) == 0:
			ranks += 1
	return outs + mini(ranks, 2) * 4


# ---------------------------------------------------------------- simulação

## Chance de ganhar a mão (empate conta metade) contra "opps" adversários.
## raisers: quantos desses adversários aumentaram — eles recebem mãos mais fortes.
func equity(hole: Array, board: Array, opps: int, raisers: int, sims: int) -> float:
	opps = clampi(opps, 1, 6)
	var used := {}
	for c in hole + board:
		used[c] = true
	var deck: Array = []
	for r in range(2, 15):
		for s in 4:
			var c := r * 4 + s
			if not used.has(c):
				deck.append(c)
	var need_board := 5 - board.size()
	var win := 0.0
	for _k in sims:
		var left := [deck.size()]   # cartas ainda no monte (array: a função altera)
		var opp_hands: Array = []
		for o in opps:
			var a: int = _pick(deck, left)
			var b: int = _pick(deck, left)
			if o < raisers:   # quem aumentou raramente tem lixo: troca mão fraca (algumas vezes)
				var tries := 0
				while preflop_score(a, b) < 0.42 and tries < 3:
					a = _pick(deck, left)
					b = _pick(deck, left)
					tries += 1
			opp_hands.append([a, b])
		var full := board.duplicate()
		for _b in need_board:
			full.append(_pick(deck, left))
		var me := score(hole + full)
		var best_opp := 0
		var ties := 0
		for h in opp_hands:
			var v := score(h + full)
			if v > best_opp:
				best_opp = v
				ties = 0
			if v == me:
				ties += 1
		if me > best_opp:
			win += 1.0
		elif me == best_opp:
			win += 1.0 / (ties + 1)
	return win / maxf(1.0, sims)


## Tira uma carta aleatória do monte (as usadas vão para o fim; o monte não precisa ser refeito).
func _pick(deck: Array, left: Array) -> int:
	var n: int = left[0]
	var j := rng.randi_range(0, n - 1)
	var c: int = deck[j]
	deck[j] = deck[n - 1]
	deck[n - 1] = c
	left[0] = n - 1
	return c


# ---------------------------------------------------------------- cabeça de cada bicho

func _new_mind(style: Dictionary, name: String) -> Dictionary:
	var aggr: float = clampf(0.25 + float(style.get("aggr", 0.3)) * 0.9, 0.05, 1.0)
	return {
		"name": name,
		"skill": clampf(float(style.get("skill", 0.6)), 0.1, 1.0),
		"base_aggr": aggr,
		"aggr": aggr,
		"bluff": float(style.get("bluff", 0.05)),
		"tight": float(style.get("tight", 0.0)),
		"loose": float(style.get("loose", 0.0)),
		"mood": "normal",
		"streak": 0,
		"start_stack": -1,
	}


func mind(i: int, style: Dictionary = {}, name := "") -> Dictionary:
	if not minds.has(i) or (name != "" and minds[i].name != name):
		minds[i] = _new_mind(style, name)
	return minds[i]


## Humor muda conforme as fichas (em big blinds) e as vitórias seguidas.
func _set_mood(m: Dictionary, mood: String) -> void:
	m.mood = mood
	var b: float = m.base_aggr
	match mood:
		"solto": m.aggr = clampf(b + rng.randf_range(0.05, 0.25), 0.05, 1.0)
		"travado": m.aggr = clampf(b - rng.randf_range(0.1, 0.25), 0.05, 1.0)
		"tiltado": m.aggr = clampf(b + rng.randf_range(0.2, 0.4), 0.05, 1.0)
		_: m.aggr = clampf(b + rng.randf_range(-0.08, 0.08), 0.05, 1.0)


## Chamar no fim de cada mão (host). won: cadeiras que levaram algo.
func hand_finished(t, won: Dictionary) -> void:
	var bb: int = maxi(1, t.big_blind)
	for i in minds:
		if i >= t.players.size():
			continue
		var m: Dictionary = minds[i]
		var p: Dictionary = t.players[i]
		if m.start_stack < 0:
			m.start_stack = p.stack + p.total
		var in_bb: float = float(p.stack) / bb
		var lost_big: bool = not won.has(i) and int(p.total) > 25 * bb
		if won.has(i):
			m.streak = maxi(1, m.streak + 1)
		else:
			m.streak = mini(0, m.streak - 1) if p.in_hand and not p.folded else m.streak
		var mood: String = m.mood
		if lost_big and rng.randf() < 0.55 - m.skill * 0.4:
			mood = "tiltado"
		elif in_bb < 15:
			mood = "travado"
		elif m.streak >= 2 or p.stack > m.start_stack * 1.6:
			mood = "solto"
		elif mood == "tiltado" and rng.randf() < 0.5:
			mood = "normal"
		elif mood != "tiltado" and in_bb >= 15 and m.streak < 2:
			mood = "normal"
		if mood != m.mood:
			_set_mood(m, mood)


## Anota o que cada um fez (bichos de muita habilidade usam isso para ler a mesa).
func observe(t, seat: int, action: String) -> void:
	if t.hand_number != _hand_seen:
		_hand_seen = t.hand_number
		_hand_raises = {}
		_pf_aggressor = -1
		_vpip_marked = {}
		for j in t.players.size():
			if t.players[j].in_hand:
				var st: Dictionary = stats.get(j, {"hands": 0, "vpip": 0, "raises": 0, "calls": 0, "name": ""})
				if st.name != t.players[j].name:
					st = {"hands": 0, "vpip": 0, "raises": 0, "calls": 0, "name": t.players[j].name}
				st.hands += 1
				stats[j] = st
	if not stats.has(seat):
		return
	var st: Dictionary = stats[seat]
	if action == "raise" or action == "allin":
		_hand_raises[seat] = _hand_raises.get(seat, 0) + 1
		st.raises += 1
		if t.street == PREFLOP:
			_pf_aggressor = seat
	elif action == "call":
		st.calls += 1
	if t.street == PREFLOP and (action == "call" or action == "raise" or action == "allin") and not _vpip_marked.has(seat):
		_vpip_marked[seat] = true
		st.vpip += 1


## 0 = só paga; 1 = vive aumentando (com mãos registradas suficientes).
func _opp_aggression(seat: int) -> float:
	var st: Dictionary = stats.get(seat, {})
	if st.is_empty() or st.hands < 6:
		return 0.35
	return clampf(float(st.raises) / float(st.raises + st.calls + 2), 0.0, 1.0)


# ---------------------------------------------------------------- decisão

## Retorna [ação, valor] para a mesa "t" e a cadeira "i".
## style (characters.gd): skill, tight, aggr, bluff, loose.
func decide(t, i: int, style: Dictionary = {}) -> Array:
	var m := mind(i, style, str(t.players[i].name))
	var p: Dictionary = t.players[i]
	var la: Dictionary = t.legal_actions(i)
	var tc: int = t.to_call(i)
	var pot: int = t.pot_total()
	var bb: int = maxi(1, t.big_blind)
	var street: int = t.street
	var hole: Array = []
	for c in p.hole:
		hole.append(code_to_int(c))
	var board: Array = []
	for c in t.board:
		board.append(code_to_int(c))

	# quem ainda disputa e quem aumentou nesta mão
	var opps := 0
	var raisers := 0
	var opp_aggr := 0.0
	for j in t.players.size():
		var o: Dictionary = t.players[j]
		if j == i or not o.in_hand or o.folded:
			continue
		opps += 1
		if _hand_raises.get(j, 0) > 0 or (str(o.last_action).begins_with("Raise") or str(o.last_action).begins_with("Bet") or str(o.last_action).begins_with("All-in")):
			raisers += 1
			opp_aggr = maxf(opp_aggr, _opp_aggression(j))
	opps = maxi(opps, 1)
	var skill: float = m.skill
	var aggr: float = m.aggr
	# muita habilidade: contra quem aumenta toda hora não estreita tanto a mão dele
	var eff_raisers := raisers
	if skill > 0.6 and opp_aggr > 0.55:
		eff_raisers = maxi(0, raisers - 1)
	var sims := sims_override if sims_override > 0 else int(lerpf(70.0, 220.0, skill))
	var eq := equity(hole, board, mini(opps, 5), eff_raisers, sims)
	eq = clampf(eq + rng.randfn(0.0, (1.0 - skill) * 0.08), 0.0, 1.0)   # bicho distraído erra a conta
	last_equity = eq
	var fair := 1.0 / (opps + 1)            # chance "justa" se todos fossem iguais
	var edge := eq - fair
	var outs := draw_outs(hole, board)
	var draw_eq := 0.0
	if outs > 0 and street < RIVER:
		draw_eq = outs * (4.0 if street == FLOP else 2.0) / 100.0   # regra do 4 e do 2
	var price: float = float(tc) / float(pot + tc) if tc > 0 else 0.0
	var stack_bb: float = float(p.stack + p.bet) / bb
	var mood_loose: float = {"normal": 0.0, "solto": 0.04, "travado": -0.05, "tiltado": 0.08}[m.mood]
	_make_tell(m, eq, fair)

	# 1) pouca ficha no pré-flop: vai de tudo ou larga
	if street == PREFLOP and stack_bb <= 12.0:
		var push_at: float = fair + 0.06 - aggr * 0.08 - mood_loose + m.tight * 0.3
		if eq >= push_at and (la.raise or la.call > 0):
			return _say("pouca ficha, mão boa: all-in", ["raise", la.max_to] if la.raise else ["call", 0])
		if la.check:
			return _say("pouca ficha: passa", ["check", 0])
		if price < 0.2 and eq > price + 0.05:
			return _say("pouca ficha, barato: paga", ["call", 0])
		return _say("pouca ficha, mão fraca: larga", ["fold", 0])

	# 2) monstro: às vezes finge fraqueza (slowplay) se for paciente
	if edge > 0.4 and street < RIVER and la.check and rng.randf() < 0.35 * (1.0 - aggr):
		return _say("mão enorme, finge fraqueza", ["check", 0])

	# 3) aposta/aumenta por valor
	var value_line: float = 0.2 + m.tight * 0.5 - aggr * 0.12 - mood_loose
	if street == PREFLOP:
		value_line = 0.12 + m.tight * 0.5 - aggr * 0.1 - mood_loose
	if opps == 1:
		value_line -= 0.06   # mano a mano: aposta mais leve
	if tc > 0:
		value_line += 0.08   # já tem aposta: aumentar pede mão melhor
	value_line += 0.1 * raisers   # cada aumento na mão: re-aumentar pede ainda mais
	if la.raise and edge > value_line and rng.randf() < 0.55 + aggr * 0.45:
		var big := edge > value_line + 0.25
		return _say("mão forte: aposta por valor", ["raise", _size(t, la, m, street, "grande" if big else "valor")])

	# 4) semi-blefe com projeto bom
	if la.raise and outs >= 8 and street < RIVER and (tc == 0 or tc <= pot / 3) and rng.randf() < 0.15 + aggr * 0.35:
		return _say("projeto (%d outs): semi-blefe" % outs, ["raise", _size(t, la, m, street, "blefe")])

	# 5) aposta de continuação: quem aumentou antes do flop aposta no flop
	if la.raise and la.check and street == FLOP and _pf_aggressor == i and opps <= 2 and rng.randf() < 0.35 + aggr * 0.4:
		return _say("aumentou antes do flop: continua apostando", ["raise", _size(t, la, m, street, "cbet")])

	# 6) blefe puro (menos contra muita gente)
	var bluff_chance: float = (m.bluff + aggr * 0.06 + (0.05 if m.mood == "tiltado" else 0.0)) / float(opps)
	if street == RIVER and raisers == 0:
		bluff_chance *= 1.5
	if la.raise and edge < 0.0 and tc <= bb * 2 and rng.randf() < bluff_chance:
		return _say("blefe", ["raise", _size(t, la, m, street, "blefe")])

	if la.check:
		if la.raise and edge > 0.05 and rng.randf() < 0.12 + aggr * 0.3:
			return _say("vantagem pequena: aposta pequena", ["raise", _size(t, la, m, street, "pequena")])
		return _say("passa", ["check", 0])

	# 7) pagar ou largar pelo preço
	var margin: float = 0.03 + m.tight * 0.4 - m.loose * 0.5 - mood_loose
	if skill > 0.6 and raisers > 0:
		margin -= (opp_aggr - 0.35) * 0.2   # adversário que blefa muito: paga mais leve
	if opps == 1 and street == PREFLOP:
		margin -= 0.05   # mano a mano antes do flop: defende mais
	var implied: float = draw_eq * (0.5 if street == TURN else 0.8)
	var value_eq := maxf(eq, eq * 0.6 + implied)
	if value_eq > price + margin:
		return _say("preço bom (%.0f%% contra %.0f%%): paga" % [value_eq * 100, price * 100], ["call", 0])
	if street == PREFLOP and tc <= bb and eq > fair * 0.75:
		return _say("só completar o blind: paga", ["call", 0])
	return _say("caro demais (%.0f%% contra %.0f%%): larga" % [value_eq * 100, price * 100], ["fold", 0])


## Tamanho da aposta (valor total na rodada), arredondado de 5 em 5.
func _size(t, la: Dictionary, m: Dictionary, street: int, kind: String) -> int:
	var bb: int = maxi(1, t.big_blind)
	var pot: int = t.pot_total()
	var cur: int = t.current_bet
	var to := 0
	if street == PREFLOP:
		var limpers := 0
		for o in t.players:
			if o.in_hand and not o.folded and int(o.bet) == cur and str(o.last_action).begins_with("Call"):
				limpers += 1
		if cur <= bb:
			to = int(bb * (2.5 + limpers + rng.randf_range(-0.3, 0.5)))   # abertura: 2,5 BB + 1 por quem só pagou
		else:
			to = int(cur * rng.randf_range(2.6, 3.3))                    # re-aumento: ~3x
		if kind == "grande":
			to = int(to * 1.3)
		elif kind == "pequena":
			to = cur + bb
	else:
		var frac := 0.6
		match kind:
			"grande": frac = rng.randf_range(0.75, 1.05)
			"valor": frac = rng.randf_range(0.55, 0.8)
			"cbet": frac = rng.randf_range(0.35, 0.55)
			"blefe": frac = rng.randf_range(0.45, 0.7)
			"pequena": frac = rng.randf_range(0.3, 0.45)
		frac += (m.aggr - 0.5) * 0.15
		to = cur + int(pot * frac)
	to = int(round(to / 5.0)) * 5
	to = clampi(to, la.min_to, la.max_to)
	if to > la.max_to * 0.75:   # quase tudo: vai de tudo
		to = la.max_to
	return to


func _say(reason: String, d: Array) -> Array:
	last_reason = reason
	return d


## Gesto que entrega a mão: quanto menos habilidade, mais escapa.
func _make_tell(m: Dictionary, eq: float, fair: float) -> void:
	last_tell = ""
	if rng.randf() > 0.3 * (1.0 - m.skill) + 0.04:
		return
	if eq > fair + 0.3:
		last_tell = "boa"
	elif eq < fair * 0.5:
		last_tell = "ruim"
