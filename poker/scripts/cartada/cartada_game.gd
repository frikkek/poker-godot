## Cartada Maluca: jogo de descartar cartas, original do POR-CARIA (2 a 8 jogadores).
## Quem fica sem cartas primeiro ganha a rodada e soma os pontos das cartas que sobraram com os outros.
## Cartas: 4 cores (laranja, roxo, turquesa, rosa) com números 0-9 e especiais; mais os curingas.
##   código = cor + valor:  "o7", "pS" (pula), "tV" (volta), "r+" (+2), "wC" (curinga), "w4" (curinga +4)
## O host roda as regras e manda para cada um só a própria mão (dos outros, só a quantidade).
extends RefCounted

const COLORS := ["o", "p", "t", "r"]
const COLOR_NAMES := {"o": "laranja", "p": "roxo", "t": "turquesa", "r": "rosa", "w": "curinga"}
const HAND := 7
const TARGET := 300           # pontos para ganhar a partida

var players: Array = []       # {name, hand: Array[String], score}
var deck: Array = []
var discard: Array = []
var color := ""               # cor que vale agora (muda com o curinga)
var turn := 0
var direction := 1
var phase := "play"           # "play" → "round_over" → (nova rodada) ... → "match_over"
var drew := false             # quem está na vez já comprou (agora pode jogar a comprada ou passar)
var winner := -1
var round_number := 1
var last_points := 0
var log_lines: Array = []


func _init(names: Array) -> void:
	for n in names:
		players.append({"name": n, "hand": [], "score": 0})
	_deal()


static func full_deck() -> Array:
	var d: Array = []
	for c in COLORS:
		d.append(c + "0")
		for k in 2:
			for v in range(1, 10):
				d.append(c + str(v))
			for v in ["S", "V", "+"]:
				d.append(c + v)
	for k in 4:
		d.append("wC")
		d.append("w4")
	return d


static func card_color(code: String) -> String:
	return code.substr(0, 1)


static func card_value(code: String) -> String:
	return code.substr(1)


## Carta de número (o curinga +4 tem "4" no código mas não é número).
static func is_number(code: String) -> bool:
	return card_color(code) != "w" and card_value(code).is_valid_int()


static func points(code: String) -> int:
	if card_color(code) == "w":
		return 50
	return int(card_value(code)) if is_number(code) else 20


static func label(code: String) -> String:
	var v := card_value(code)
	match v:
		"S": return "Pula"
		"V": return "Volta"
		"+": return "+2"
		"C": return "Curinga"
		"4": return "+4" if card_color(code) == "w" else "4"
	return v


func _log(s: String) -> void:
	log_lines.push_front(s)
	if log_lines.size() > 8:
		log_lines.resize(8)


func _deal() -> void:
	deck = full_deck()
	deck.shuffle()
	discard.clear()
	for p in players:
		p.hand = []
		for k in HAND:
			p.hand.append(deck.pop_back())
	# a primeira carta da mesa é sempre um número
	var first := ""
	while true:
		first = deck.pop_back()
		if is_number(first):
			break
		deck.push_front(first)
	discard.append(first)
	color = card_color(first)
	direction = 1
	drew = false
	winner = -1
	phase = "play"
	turn = (round_number - 1) % players.size()
	_log("Rodada %d: começa com %s %s" % [round_number, COLOR_NAMES[color], label(first)])


func top() -> String:
	return discard[-1]


func can_play(code: String) -> bool:
	var c := card_color(code)
	if c == "w":
		return true
	return c == color or (card_color(top()) != "w" and card_value(code) == card_value(top()))


func playable(i: int) -> Array:
	var out: Array = []
	for c in players[i].hand:
		if can_play(c):
			out.append(c)
	return out


func _next(from: int, steps := 1) -> int:
	var n := players.size()
	return ((from + direction * steps) % n + n) % n


func _draw_cards(i: int, n: int) -> void:
	for k in n:
		if deck.is_empty():
			if discard.size() <= 1:
				return
			var keep: String = discard.pop_back()
			deck = discard.duplicate()
			deck.shuffle()
			discard = [keep]
		players[i].hand.append(deck.pop_back())


## Joga a carta "code". Para curinga, "pick" é a cor escolhida ("o", "p", "t" ou "r").
func play(i: int, code: String, pick := "") -> String:
	if phase != "play":
		return "a rodada acabou"
	if i != turn:
		return "não é sua vez"
	var p: Dictionary = players[i]
	if not p.hand.has(code):
		return "você não tem essa carta"
	if drew and code != p.hand[-1]:
		return "depois de comprar, só dá para jogar a carta comprada"
	if not can_play(code):
		return "essa carta não combina com a mesa"
	if card_color(code) == "w" and not COLORS.has(pick):
		return "escolha uma cor"
	p.hand.erase(code)
	discard.append(code)
	color = pick if card_color(code) == "w" else card_color(code)
	drew = false
	var v := card_value(code)
	var desc := "%s jogou %s" % [p.name, label(code)]
	if card_color(code) == "w":
		desc += " e pediu %s" % COLOR_NAMES[color]
	_log(desc)
	if p.hand.is_empty():
		_round_won(i)
		return ""
	if p.hand.size() == 1:
		_log("%s: ÚLTIMA CARTA!" % p.name)
	var skip := 1
	match v:
		"S":
			skip = 2
			_log("%s perdeu a vez" % players[_next(i)].name)
		"V":
			if players.size() == 2:
				skip = 2
			else:
				direction = -direction
				_log("Sentido invertido")
		"+":
			var t := _next(i)
			_draw_cards(t, 2)
			_log("%s comprou 2 e perdeu a vez" % players[t].name)
			skip = 2
		"4":
			if card_color(code) == "w":
				var t := _next(i)
				_draw_cards(t, 4)
				_log("%s comprou 4 e perdeu a vez" % players[t].name)
				skip = 2
	turn = _next(i, skip)
	return ""


## Compra uma carta. Se ela servir, pode jogar; senão, passa.
func draw(i: int) -> String:
	if phase != "play":
		return "a rodada acabou"
	if i != turn:
		return "não é sua vez"
	if drew:
		return "você já comprou"
	_draw_cards(i, 1)
	drew = true
	_log("%s comprou uma carta" % players[i].name)
	if not can_play(players[i].hand[-1]):
		pass_turn(i)
	return ""


func pass_turn(i: int) -> String:
	if i != turn or not drew:
		return "compre antes de passar"
	drew = false
	turn = _next(i)
	return ""


func _round_won(i: int) -> void:
	var pts := 0
	for p in players:
		for c in p.hand:
			pts += points(c)
	players[i].score += pts
	winner = i
	last_points = pts
	_log("%s ganhou a rodada (+%d pontos)" % [players[i].name, pts])
	phase = "match_over" if players[i].score >= TARGET else "round_over"


func next_round() -> void:
	if phase == "match_over":
		for p in players:
			p.score = 0
		round_number = 0
	round_number += 1
	_deal()


## Bicho: joga a primeira que der (guarda curinga para o fim); escolhe a cor que mais tem.
func bot_move(i: int) -> Array:
	var opts := playable(i)
	if drew:
		var last: String = players[i].hand[-1]
		opts = [last] if can_play(last) else []
		if opts.is_empty():
			return ["pass", "", ""]
	if opts.is_empty():
		return ["draw", "", ""]
	opts.sort_custom(func(a, b): return _bot_rank(a) > _bot_rank(b))
	var code: String = opts[0]
	var pick := ""
	if card_color(code) == "w":
		var count := {"o": 0, "p": 0, "t": 0, "r": 0}
		for c in players[i].hand:
			if count.has(card_color(c)):
				count[card_color(c)] += 1
		pick = "o"
		for k in count:
			if count[k] > count[pick]:
				pick = k
	return ["play", code, pick]


func _bot_rank(code: String) -> int:
	if card_color(code) == "w":
		return 0
	var nxt := _next(turn)
	if players[nxt].hand.size() <= 2 and not is_number(code):
		return 30   # o próximo está quase ganhando: segura ele
	return 10 + points(code)


## Visão de um jogador: a própria mão inteira; dos outros, só quantas cartas têm.
func snapshot(viewer: int) -> Dictionary:
	var ps: Array = []
	for k in players.size():
		var p: Dictionary = players[k]
		ps.append({"name": p.name, "count": p.hand.size(), "score": p.score,
			"hand": p.hand.duplicate() if k == viewer or phase != "play" else []})
	return {"players": ps, "top": top(), "color": color, "turn": turn, "direction": direction,
		"phase": phase, "drew": drew, "winner": winner, "round_number": round_number,
		"deck": deck.size(), "log": log_lines.duplicate(), "last_points": last_points, "target": TARGET}
