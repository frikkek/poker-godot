## Regras da roleta europeia (um zero só), sem cena: o host usa isto e manda a visão para todos.
## Apostas: número (paga 35x), vermelho/preto, par/ímpar, 1-18/19-36 (1x), dúzias e colunas (2x).
## Fases: "bet" (todos apostam e clicam Pronto) → "done" (a bola caiu, pagamentos feitos).
extends RefCounted

const START_CHIPS := 1000
const MIN_BET := 5
const REDS := [1, 3, 5, 7, 9, 12, 14, 16, 18, 19, 21, 23, 25, 27, 30, 32, 34, 36]
## Ordem dos números na roda (sentido horário), para desenhar e girar.
const WHEEL := [0, 32, 15, 19, 4, 21, 2, 25, 17, 34, 6, 27, 13, 36, 11, 30, 8, 23, 10, 5, 24, 16, 33, 1, 20, 14, 31, 9, 22, 18, 29, 7, 28, 12, 35, 3, 26]
const KINDS := ["red", "black", "even", "odd", "low", "high", "dozen1", "dozen2", "dozen3", "col1", "col2", "col3"]

var players: Array = []      # {name, chips, bets: {chave: valor}, ready, delta}
var phase := "bet"
var round_number := 1
var result := -1
var history: Array = []      # últimos números que saíram
var log_lines: Array = []


func _init(names: Array) -> void:
	for n in names:
		players.append({"name": n, "chips": START_CHIPS, "bets": {}, "ready": false, "delta": 0})


static func color_of(n: int) -> String:
	if n == 0:
		return "green"
	return "red" if REDS.has(n) else "black"


## Quanto a aposta "key" paga (multiplicador do lucro) se sair "n"; 0 = perdeu.
static func payout(key: String, n: int) -> int:
	if key.is_valid_int():
		return 35 if int(key) == n else 0
	if n == 0:
		return 0
	match key:
		"red": return 1 if color_of(n) == "red" else 0
		"black": return 1 if color_of(n) == "black" else 0
		"even": return 1 if n % 2 == 0 else 0
		"odd": return 1 if n % 2 == 1 else 0
		"low": return 1 if n <= 18 else 0
		"high": return 1 if n >= 19 else 0
		"dozen1": return 2 if n <= 12 else 0
		"dozen2": return 2 if n >= 13 and n <= 24 else 0
		"dozen3": return 2 if n >= 25 else 0
		"col1": return 2 if n % 3 == 1 else 0
		"col2": return 2 if n % 3 == 2 else 0
		"col3": return 2 if n % 3 == 0 else 0
	return 0


static func valid_key(key: String) -> bool:
	if key.is_valid_int():
		return int(key) >= 0 and int(key) <= 36
	return KINDS.has(key)


static func label(key: String) -> String:
	if key.is_valid_int():
		return "nº " + key
	return {"red": "vermelho", "black": "preto", "even": "par", "odd": "ímpar", "low": "1-18", "high": "19-36",
		"dozen1": "1ª dúzia", "dozen2": "2ª dúzia", "dozen3": "3ª dúzia",
		"col1": "1ª coluna", "col2": "2ª coluna", "col3": "3ª coluna"}.get(key, key)


func total_bet(i: int) -> int:
	var t := 0
	for k in players[i].bets:
		t += int(players[i].bets[k])
	return t


## Põe fichas numa aposta (soma com o que já tinha nela).
func place_bet(i: int, key: String, amount: int) -> String:
	if phase != "bet":
		return "não é hora de apostar"
	if not valid_key(key):
		return "aposta inválida"
	if amount < MIN_BET:
		return "aposta mínima é %d" % MIN_BET
	var p: Dictionary = players[i]
	if p.ready:
		return "você já confirmou"
	if amount > int(p.chips):
		return "fichas insuficientes"
	p.chips -= amount
	p.bets[key] = int(p.bets.get(key, 0)) + amount
	return ""


## Tira todas as apostas (devolve as fichas).
func clear_bets(i: int) -> String:
	if phase != "bet" or players[i].ready:
		return "não dá mais para mudar"
	players[i].chips += total_bet(i)
	players[i].bets = {}
	return ""


## Confirma as apostas. Quando todos confirmam, a bola é lançada (spin).
func set_ready(i: int) -> String:
	if phase != "bet":
		return "não é hora"
	players[i].ready = true
	if players.all(func(p): return p.ready):
		spin()
	return ""


func spin(forced := -1) -> void:
	result = forced if forced >= 0 else randi() % 37
	phase = "done"
	history.push_front(result)
	if history.size() > 12:
		history.resize(12)
	log_lines.clear()
	log_lines.append("Saiu %d (%s)" % [result, {"red": "vermelho", "black": "preto", "green": "verde"}[color_of(result)]])
	for p in players:
		var back := 0
		var staked := 0
		for k in p.bets:
			var v := int(p.bets[k])
			staked += v
			var m := payout(k, result)
			if m > 0:
				back += v * (m + 1)
		p.chips += back
		p.delta = back - staked
		if staked > 0:
			log_lines.append("%s: %+d" % [p.name, p.delta])


func new_round() -> void:
	phase = "bet"
	round_number += 1
	result = -1
	for p in players:
		p.bets = {}
		p.ready = false
		p.delta = 0
		if int(p.chips) < MIN_BET:   # quebrou: o cassino empresta
			p.chips = 500


## Bicho: aposta um pouco em uma ou duas coisas e confirma.
func bot_play(i: int) -> void:
	var p: Dictionary = players[i]
	var budget := clampi(int(p.chips) / 20, MIN_BET, 100)
	var n := randi_range(1, 2)
	for k in n:
		var key: String = KINDS.pick_random() if randf() < 0.7 else str(randi() % 37)
		var amt := clampi(budget / n / MIN_BET * MIN_BET, MIN_BET, int(p.chips))
		if amt >= MIN_BET:
			place_bet(i, key, amt)
	set_ready(i)


func snapshot() -> Dictionary:
	var ps: Array = []
	for p in players:
		ps.append({"name": p.name, "chips": p.chips, "bets": p.bets.duplicate(), "ready": p.ready, "delta": p.delta})
	return {"players": ps, "phase": phase, "round_number": round_number, "result": result,
		"history": history.duplicate(), "log": log_lines.duplicate()}
