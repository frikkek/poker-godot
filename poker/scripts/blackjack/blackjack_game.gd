## Regras do Blackjack (21) — só o host/solo roda isto; os outros recebem a visão pronta.
## Fichas fictícias. Até 5 jogadores contra a banca (um bicho).
## Fases: "bet" (cada um aposta) → "play" (cada um pede/para/dobra, na ordem) → "done" (banca joga e paga).
## Banca compra até 17 e para em 17 (inclusive 17 "mole"). Blackjack natural paga 3:2. Sem divisão (split).
extends RefCounted

const Cards := preload("res://scripts/poker/cards.gd")

const START_CHIPS := 1000
const MIN_BET := 10
const DECKS := 4

var players: Array = []      # [{name, chips, bet, hand:[códigos], state, result, delta}]
var dealer: Array = []       # cartas da banca
var shoe: Array = []         # sapato (baralhos embaralhados)
var phase := "bet"
var to_act := -1
var round_number := 0
var history: Array = []
var _rng := RandomNumberGenerator.new()


func _init(names: Array, seed := -1) -> void:
	if seed >= 0:
		_rng.seed = seed
	else:
		_rng.randomize()
	for n in names:
		players.append({"name": str(n), "chips": START_CHIPS, "bet": 0, "hand": [], "state": "bet", "result": "", "delta": 0})
	_fill_shoe()
	new_round()


func _fill_shoe() -> void:
	shoe.clear()
	for d in DECKS:
		for c in Cards.full_deck():
			shoe.append(c)
	for i in range(shoe.size() - 1, 0, -1):   # embaralha (Fisher-Yates com o rng da mesa)
		var j := _rng.randi_range(0, i)
		var tmp = shoe[i]
		shoe[i] = shoe[j]
		shoe[j] = tmp


func _draw_card() -> String:
	if shoe.is_empty():   # (só por segurança: o sapato é trocado entre as rodadas)
		_fill_shoe()
	return shoe.pop_back()


## Começa a fase de apostas. Quem quebrou ganha um empréstimo do clube (fichas de mentira).
func new_round() -> void:
	round_number += 1
	if shoe.size() < 60:   # carta de corte: reembaralha só entre rodadas, nunca no meio da mão
		_fill_shoe()
		_log("Sapato reembaralhado")
	phase = "bet"
	to_act = -1
	dealer = []
	for p in players:
		if p.chips < MIN_BET:
			p.chips = START_CHIPS / 2
			_log("%s quebrou e pegou %d fichas emprestadas do clube" % [p.name, START_CHIPS / 2])
		p.bet = 0
		p.hand = []
		p.state = "bet"
		p.result = ""
		p.delta = 0


## Valor da mão: ases valem 11 ou 1. Retorna [total, mole?] (mole = um ás contando 11).
static func value(hand: Array) -> Array:
	var total := 0
	var aces := 0
	for c in hand:
		var r: String = str(c)[0]
		if r == "A":
			aces += 1
			total += 11
		elif r in "TJQK":
			total += 10
		else:
			total += int(r)
	while total > 21 and aces > 0:
		total -= 10
		aces -= 1
	return [total, aces > 0]


## O total escrito para o jogador. Com um Ás ainda valendo 11, mostra os dois valores ("6 ou 16"): ele pode virar 1.
static func escrito(hand: Array, ainda_joga := true) -> String:
	var v := value(hand)
	return "%d ou %d" % [int(v[0]) - 10, v[0]] if ainda_joga and v[1] and int(v[0]) < 21 else str(v[0])


## O Ás acabou de deixar de valer 11 com a última carta?
static func as_virou(hand: Array) -> bool:
	return hand.size() > 2 and value(hand.slice(0, -1))[1] and int(value(hand)[0]) < int(value(hand.slice(0, -1))[0]) + minf(10, value([hand[-1]])[0])


static func is_blackjack(hand: Array) -> bool:
	return hand.size() == 2 and value(hand)[0] == 21


func place_bet(i: int, amount: int) -> String:
	if phase != "bet":
		return "não é hora de apostar"
	var p: Dictionary = players[i]
	if p.state != "bet":
		return "você já apostou"
	if amount < MIN_BET:
		return "Bet mínima: %d" % MIN_BET
	if amount > p.chips:
		return "fichas insuficientes"
	p.bet = amount
	p.chips -= amount
	p.state = "ready"
	_log("%s: Bet %d" % [p.name, amount])
	if all_bets_in():
		_deal()
	return ""


func all_bets_in() -> bool:
	for p in players:
		if p.state == "bet":
			return false
	return true


func _deal() -> void:
	phase = "play"
	for k in 2:
		for p in players:
			p.hand.append(_draw_card())
		dealer.append(_draw_card())
	for p in players:
		p.state = "blackjack" if is_blackjack(p.hand) else "playing"
	if is_blackjack(dealer):   # banca com 21 natural: acaba na hora
		_log("Dealer tem BLACKJACK!")
		_finish()
		return
	_next_player(-1)


func _next_player(from: int) -> void:
	for i in range(from + 1, players.size()):
		if players[i].state == "playing":
			to_act = i
			return
	to_act = -1
	_finish()


## Ações da vez: "hit" (pedir), "stand" (parar), "double" (dobrar: só com 2 cartas; recebe 1 e para).
func can_double(i: int) -> bool:
	var p: Dictionary = players[i]
	return phase == "play" and to_act == i and p.hand.size() == 2 and p.chips >= p.bet


func act(i: int, action: String) -> String:
	if phase != "play" or to_act != i:
		return "não é a sua vez"
	var p: Dictionary = players[i]
	match action:
		"hit":
			p.hand.append(_draw_card())
			var v: int = value(p.hand)[0]
			_log("%s: Hit %s (%d)" % [p.name, Cards.short_label(p.hand.back()), v])
			if v > 21:
				p.state = "bust"
				_log("%s: Bust!" % p.name)
				_next_player(i)
			elif v == 21:
				p.state = "stood"
				_next_player(i)
		"stand":
			p.state = "stood"
			_log("%s: Stand com %d" % [p.name, value(p.hand)[0]])
			_next_player(i)
		"double":
			if not can_double(i):
				return "Double só com 2 cartas e fichas suficientes"
			p.chips -= p.bet
			p.bet *= 2
			p.hand.append(_draw_card())
			var v2: int = value(p.hand)[0]
			p.state = "bust" if v2 > 21 else "stood"
			_log("%s: Double %s (%d)" % [p.name, Cards.short_label(p.hand.back()), v2])
			_next_player(i)
		_:
			return "jogada desconhecida"
	return ""


## Banca joga (compra até 17) e paga todo mundo.
func _finish() -> void:
	phase = "done"
	to_act = -1
	var anyone_alive := false
	for p in players:
		if p.state == "stood":   # só estouros e blackjacks naturais: a banca não precisa comprar
			anyone_alive = true
	while anyone_alive and value(dealer)[0] < 17:
		dealer.append(_draw_card())
	var dv: int = value(dealer)[0]
	var dbj := is_blackjack(dealer)
	_log("Dealer: %d%s" % [dv, " (Bust)" if dv > 21 else ""])
	for p in players:
		var pv: int = value(p.hand)[0]
		var pay := 0
		if p.state == "bust":
			p.result = "BUST"
		elif p.state == "blackjack" and not dbj:
			pay = p.bet + p.bet * 3 / 2
			p.result = "BLACKJACK!"
		elif dbj and p.state != "blackjack":
			p.result = "LOSE"
		elif dv > 21 or pv > dv:
			pay = p.bet * 2
			p.result = "WIN"
		elif pv == dv:
			pay = p.bet
			p.result = "PUSH"
		else:
			p.result = "LOSE"
		p.chips += pay
		p.delta = pay - p.bet
		_log("%s: %s (%+d)" % [p.name, p.result, p.delta])


## Bicho jogando: estratégia básica simplificada.
func bot_bet(i: int) -> int:
	var c: int = players[i].chips
	var b: int = [10, 20, 25, 50, 100].pick_random()
	return clampi(b, MIN_BET, maxi(MIN_BET, c))


func bot_action(i: int) -> String:
	var h: Array = players[i].hand
	var v: Array = value(h)
	var up: int = value([dealer[0]])[0]
	var total: int = v[0]
	if can_double(i) and (total == 11 or (total == 10 and up < 10)):
		return "double"
	if v[1]:   # mão mole (com ás valendo 11)
		return "hit" if total <= 17 else "stand"
	if total <= 11:
		return "hit"
	if total <= 16:
		return "stand" if up >= 2 and up <= 6 else "hit"
	return "stand"


## O que cada um vê: a 2ª carta da banca fica virada ("") até a banca jogar.
func snapshot() -> Dictionary:
	var ps: Array = []
	for p in players:
		ps.append({"name": p.name, "chips": p.chips, "bet": p.bet, "hand": p.hand.duplicate(),
			"value": value(p.hand)[0] if not p.hand.is_empty() else 0, "state": p.state, "result": p.result, "delta": p.delta})
	var d: Array = dealer.duplicate()
	if phase == "play" and d.size() >= 2:
		d[1] = ""
	var dv := 0
	if phase == "done":
		dv = value(dealer)[0]
	elif not d.is_empty():
		dv = value([d[0]])[0]
	return {"players": ps, "dealer": d, "dealer_value": dv, "phase": phase, "to_act": to_act,
		"round_number": round_number, "history": history.slice(maxi(0, history.size() - 8))}


func _log(s: String) -> void:
	history.append(s)
