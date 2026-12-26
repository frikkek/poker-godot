## Mesa de Texas Hold'em No-Limit: o "dealer" do jogo.
## Lógica pura (sem visual). Roda só no host. Segue o PDF de regras:
## - seção 3: button, small blind, big blind, heads-up, ordem de ação;
## - seção 4: distribuição uma carta por vez a partir da esquerda do button;
## - seção 5: pré-flop, flop, turn, river (queimando 1 carta antes de cada), showdown;
## - seção 6: check, bet, call, raise, fold, all-in, fim da rodada, potes paralelos;
## - seção 8: empate divide o pote (split pot).
extends RefCounted

const Deck := preload("res://scripts/poker/deck.gd")
const HE := preload("res://scripts/poker/hand_evaluator.gd")

enum Street { PREFLOP, FLOP, TURN, RIVER, SHOWDOWN }
const STREET_NAMES := ["Pre-flop", "Flop", "Turn", "River", "Showdown"]

var small_blind := 5
var big_blind := 10
var players: Array = []      # ver _new_player()
var button := -1             # cadeira do dealer/button
var sb_seat := -1
var bb_seat := -1
var deck: RefCounted
var board: Array = []
var street: int = Street.PREFLOP
var current_bet := 0         # maior aposta da rodada atual
var min_raise := 0           # tamanho do último aumento completo
var to_act := -1             # cadeira de quem deve agir (-1 = ninguém)
var hand_over := true
var hand_number := 0
var results: Array = []      # [{amount, winners: [cadeiras], hand: "nome"}]
var history: Array[String] = []


func _init(names: Array, stack: int, sb := 5, bb := 10, seed_value := 0) -> void:
	small_blind = sb
	big_blind = bb
	deck = Deck.new(seed_value)
	for n in names:
		players.append(_new_player(n, stack))


func _new_player(name: String, stack: int) -> Dictionary:
	return {
		"name": name,
		"stack": stack,
		"hole": [],
		"in_hand": false,    # recebeu cartas nesta mão
		"folded": false,
		"all_in": false,
		"visto": -1,          # aposta da mesa quando agiu pela última vez na rodada (-1 = ainda não agiu)
		"bet": 0,            # apostado nesta rodada
		"total": 0,          # apostado na mão inteira (para os side pots)
		"acted": false,      # já agiu desde o último aumento
		"can_raise": true,   # falso após all-in curto (não reabre a aposta)
		"last_action": "",
	}


# ---------------------------------------------------------------- consultas

func seat_count() -> int:
	return players.size()


func players_with_chips() -> int:
	var n := 0
	for p in players:
		if p.stack > 0:
			n += 1
	return n


func can_start_hand() -> bool:
	return hand_over and players_with_chips() >= 2


func _can_act(p: Dictionary) -> bool:
	return p.in_hand and not p.folded and not p.all_in


func _contender(p: Dictionary) -> bool:
	return p.in_hand and not p.folded


## Próxima cadeira (sentido horário) depois de "from" que satisfaz "pred".
func _next_seat(from: int, pred: Callable) -> int:
	var n := players.size()
	for k in range(1, n + 1):
		var i := posmod(from + k, n)
		if pred.call(players[i]):
			return i
	return -1


func pot_total() -> int:
	var s := 0
	for p in players:
		s += p.total
	return s


func to_call(i: int) -> int:
	return max(0, current_bet - players[i].bet)


## O que o jogador "i" pode fazer agora.
## { fold, check, call (valor a pagar, 0 se não pode), raise (bool), bet_word ("Apostar"/"Aumentar"),
##   min_to, max_to (aposta total na rodada após o aumento) }
func legal_actions(i: int) -> Dictionary:
	var p: Dictionary = players[i]
	var tc := to_call(i)
	var out := {"fold": true, "check": tc == 0, "call": min(tc, p.stack) if tc > 0 else 0,
		"raise": false, "bet_word": "Bet" if current_bet == 0 else "Raise", "min_to": 0, "max_to": 0}
	var others_can_act := false
	for j in players.size():
		if j != i and _can_act(players[j]):
			others_can_act = true
	if p.can_raise and p.stack > tc and others_can_act:
		out.raise = true
		out.max_to = p.bet + p.stack
		var min_to := current_bet + min_raise if current_bet > 0 else big_blind
		out.min_to = min(min_to, out.max_to)
	return out


# ---------------------------------------------------------------- mão

func start_hand() -> void:
	assert(can_start_hand(), "precisa de 2 jogadores com fichas")
	hand_number += 1
	results.clear()
	history.clear()
	board.clear()
	deck.reset()
	for p in players:
		p.in_hand = p.stack > 0
		p.hole = []
		p.folded = false
		p.all_in = false
		p.bet = 0
		p.total = 0
		p.acted = false
		p.can_raise = true
		p.visto = -1
		p.last_action = ""

	var in_hand := func(p): return p.in_hand
	button = _next_seat(button, in_hand)
	var n_in := 0
	for p in players:
		if p.in_hand:
			n_in += 1
	if n_in == 2:
		# heads-up: o button paga o small blind e age primeiro no pré-flop
		sb_seat = button
		bb_seat = _next_seat(button, in_hand)
	else:
		sb_seat = _next_seat(button, in_hand)
		bb_seat = _next_seat(sb_seat, in_hand)
	_pay(sb_seat, small_blind)
	players[sb_seat].last_action = "Small blind %d" % players[sb_seat].bet
	_pay(bb_seat, big_blind)
	players[bb_seat].last_action = "Big blind %d" % players[bb_seat].bet
	current_bet = big_blind
	min_raise = big_blind

	# duas voltas, uma carta por vez, começando à esquerda do button
	var first := _next_seat(button, in_hand)
	for _volta in 2:
		var i := first
		for _k in n_in:
			players[i].hole.append(deck.deal())
			i = _next_seat(i, in_hand)

	street = Street.PREFLOP
	hand_over = false
	_log("Mão %d — button: %s, SB: %s, BB: %s" % [hand_number, players[button].name, players[sb_seat].name, players[bb_seat].name])
	# pré-flop: começa à esquerda do big blind (em heads-up isso é o button)
	to_act = _next_seat(bb_seat, _can_act)
	if _round_complete():
		_next_street()


func _pay(i: int, amount: int) -> int:
	var p: Dictionary = players[i]
	var a: int = min(amount, p.stack)
	p.stack -= a
	p.bet += a
	p.total += a
	if p.stack == 0:
		p.all_in = true
	return a


## Executa uma ação. action: "fold", "check", "call", "raise" (amount = aposta total na rodada), "allin".
## Retorna "" se deu certo, ou a mensagem de erro.
func act(i: int, action: String, amount := 0) -> String:
	if hand_over:
		return "a mão já terminou"
	if i != to_act:
		return "não é a vez de %s" % players[i].name
	var p: Dictionary = players[i]
	var legal := legal_actions(i)
	if action == "allin":
		if legal.raise:
			action = "raise"
			amount = legal.max_to
		elif legal.call > 0:
			action = "call"
		else:
			return "não há o que apostar"
	match action:
		"fold":
			p.folded = true
			p.last_action = "Fold"
		"check":
			if not legal.check:
				return "não pode passar: precisa pagar %d" % to_call(i)
			p.last_action = "Check"
		"call":
			if legal.call == 0:
				return "não há aposta para pagar"
			_pay(i, legal.call)
			p.last_action = "All-in %d" % p.bet if p.all_in else "Call %d" % p.bet
		"raise":
			if not legal.raise:
				return "não pode aumentar agora"
			if amount > legal.max_to or (amount < legal.min_to and amount != legal.max_to):
				return "valor deve ser entre %d e %d" % [legal.min_to, legal.max_to]
			var word: String = legal.bet_word
			_pay(i, amount - p.bet)
			var raise_size: int = amount - current_bet
			var full := raise_size >= min_raise
			if full:
				min_raise = raise_size
			current_bet = amount
			for j in players.size():
				var o: Dictionary = players[j]
				if j == i or not _can_act(o):
					continue
				if full:
					o.can_raise = true
				elif int(o.visto) >= 0:   # all-in curto não reabre para quem já agiu... a não ser que vários somem um aumento inteiro
					o.can_raise = amount - int(o.visto) >= min_raise
				o.acted = false
			p.last_action = ("All-in %d" % p.bet) if p.all_in else ("%s %d" % [word, p.bet])
		_:
			return "ação desconhecida: %s" % action
	p.acted = true
	p.visto = current_bet
	_log("%s: %s" % [p.name, p.last_action])
	_advance()
	return ""


func _advance() -> void:
	var alive: Array = []
	for j in players.size():
		if _contender(players[j]):
			alive.append(j)
	if alive.size() == 1:
		_devolve_sobra()
		# todos os outros desistiram: o último leva tudo, sem mostrar cartas
		var w: int = alive[0]
		var amount := pot_total()
		players[w].stack += amount
		results = [{"amount": amount, "winners": [w], "hand": ""}]
		_log("%s levou %d (todos deram fold)" % [players[w].name, amount])
		_finish()
		return
	if _round_complete():
		_next_street()
	else:
		to_act = _next_seat(to_act, _needs_action)


func _needs_action(p: Dictionary) -> bool:
	return _can_act(p) and (not p.acted or p.bet < current_bet)


func _round_complete() -> bool:
	# só um ainda pode apostar e já cobriu os all-ins: não há o que perguntar
	var ativos: Array = players.filter(_can_act)
	if ativos.size() == 1:
		var maior := 0
		for p in players:
			if p != ativos[0] and _contender(p):
				maior = maxi(maior, p.bet)
		if ativos[0].bet >= maior:
			return true
	for p in players:
		if _needs_action(p):
			return false
	return true


func _next_street() -> void:
	for p in players:
		p.bet = 0
		p.acted = false
		p.can_raise = true
		p.visto = -1
	current_bet = 0
	min_raise = big_blind
	if street == Street.RIVER:
		_showdown()
		return
	deck.burn()
	if street == Street.PREFLOP:
		for _k in 3:
			board.append(deck.deal())
	else:
		board.append(deck.deal())
	street += 1
	_log("%s: %s" % [STREET_NAMES[street], " ".join(PackedStringArray(board))])
	var actors := 0
	for p in players:
		if _can_act(p):
			actors += 1
	if actors <= 1:
		# ninguém mais pode apostar (all-ins): abre as cartas restantes
		_next_street()
		return
	for p in players:
		if _can_act(p):
			p.last_action = ""
	# depois do flop: começa no primeiro jogador ativo à esquerda do button
	to_act = _next_seat(button, _can_act)


## Potes (principal + paralelos) a partir do total que cada um colocou.
## Retorna [{amount, eligible: [cadeiras]}].
func build_pots() -> Array:
	var levels: Array = []
	for p in players:
		if p.total > 0 and not levels.has(p.total):
			levels.append(p.total)
	levels.sort()
	var pots: Array = []
	var prev := 0
	for lvl in levels:
		var amount := 0
		var eligible: Array = []
		for j in players.size():
			var p: Dictionary = players[j]
			amount += min(p.total, lvl) - min(p.total, prev)
			if _contender(p) and p.total >= lvl:
				eligible.append(j)
		prev = lvl
		if amount == 0:
			continue
		if eligible.is_empty() and not pots.is_empty():
			pots[-1].amount += amount
		elif not pots.is_empty() and pots[-1].eligible == eligible:
			pots[-1].amount += amount
		else:
			pots.append({"amount": amount, "eligible": eligible})
	return pots


## A parte da maior aposta que ninguém pagou volta para o dono (não é prêmio).
func _devolve_sobra() -> void:
	var dono := 0
	for j in players.size():
		if players[j].total > players[dono].total:
			dono = j
	var segundo := 0
	for j in players.size():
		if j != dono:
			segundo = maxi(segundo, players[j].total)
	var sobra: int = players[dono].total - segundo
	if sobra > 0 and _contender(players[dono]):
		players[dono].total -= sobra
		players[dono].stack += sobra
		_log("%s recebeu de volta %d" % [players[dono].name, sobra])


func _showdown() -> void:
	street = Street.SHOWDOWN
	to_act = -1
	_devolve_sobra()
	var values := {}
	for j in players.size():
		if _contender(players[j]):
			values[j] = HE.evaluate(players[j].hole + board)
	for pot in build_pots():
		var best: Array = []
		var winners: Array = []
		for j in pot.eligible:
			var v: Array = values[j].value
			var c := 1 if best.is_empty() else HE.compare(v, best)
			if c > 0:
				best = v
				winners = [j]
			elif c == 0:
				winners.append(j)
		# ordem a partir da esquerda do button (ficha ímpar vai para o primeiro)
		winners.sort_custom(func(a, b): return posmod(a - button - 1, players.size()) < posmod(b - button - 1, players.size()))
		var share: int = pot.amount / winners.size()
		var extra: int = pot.amount % winners.size()
		for k in winners.size():
			players[winners[k]].stack += share + (1 if k < extra else 0)
		var names: Array[String] = []
		for w in winners:
			names.append(players[w].name)
		results.append({"amount": pot.amount, "winners": winners, "hand": HE.name_of(best)})
		_log("Pot de %d → %s (%s)" % [pot.amount, ", ".join(names), HE.name_of(best)])
	_finish()


func _finish() -> void:
	hand_over = true
	to_act = -1


func _log(s: String) -> void:
	history.append(s)


# ---------------------------------------------------------------- lugares e rede

## Senta alguém numa cadeira (nome e fichas). Cadeira vazia = nome "" e 0 fichas.
func set_seat(i: int, name: String, stack: int) -> void:
	players[i].name = name
	players[i].stack = stack


func is_empty(i: int) -> bool:
	return players[i].name == ""


func first_empty_seat() -> int:
	for i in players.size():
		if is_empty(i):
			return i
	return -1


## O que o jogador da cadeira "viewer" pode ver (anti-trapaça):
## as próprias cartas; as dos outros só no showdown. -1 = espectador.
func snapshot_for(viewer: int) -> Dictionary:
	var showdown := street == Street.SHOWDOWN
	var ps: Array = []
	for j in players.size():
		var p: Dictionary = players[j]
		var hole: Array = []
		for c in p.hole:
			hole.append(c if (j == viewer or (showdown and _contender(p))) else "")
		ps.append({
			"name": p.name, "stack": p.stack, "bet": p.bet, "total": p.total,
			"in_hand": p.in_hand, "folded": p.folded, "all_in": p.all_in,
			"last_action": p.last_action, "hole": hole,
		})
	var snap := {
		"players": ps, "board": board.duplicate(), "street": street, "button": button,
		"to_act": to_act, "hand_over": hand_over, "hand_number": hand_number,
		"results": results.duplicate(true), "history": history.duplicate(),
		"pot": pot_total(), "big_blind": big_blind, "legal": {},
	}
	if viewer >= 0 and viewer == to_act and not hand_over:
		snap.legal = legal_actions(viewer)
	return snap
