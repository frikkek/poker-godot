## Cartada Maluca: jogo de descartar cartas do POR-CARIA (2 a 8 jogadores), com as regras clássicas desse tipo de jogo.
## Quem fica sem cartas primeiro ganha a rodada e soma os pontos das cartas que sobraram com os outros. Vai até 500.
## Cartas: 4 cores (vermelho, amarelo, verde, azul) com números 0-9 e especiais; mais os curingas.
##   código = cor + valor:  "r7", "yS" (pula), "gV" (volta), "b+" (+2), "wC" (curinga), "w4" (curinga +4)
## Regras que o pessoal esquece:
##  - 1ª carta da mesa especial já vale: Pula, Volta e +2 atingem quem começa; Curinga = começa com qualquer cor;
##  - Curinga +4 só pode quando NÃO se tem carta da cor da mesa. Dá para blefar, mas o próximo pode duvidar:
##    era blefe → quem jogou compra 4; não era → quem duvidou compra 6 e perde a vez;
##  - ficou com 1 carta tem que avisar "ÚLTIMA!". Se alguém pegar antes de o próximo jogar: compra 2;
##  - bateu com +2 ou +4: o próximo compra antes de contar os pontos.
## O host roda as regras e manda para cada um só a própria mão (dos outros, só a quantidade).
extends RefCounted

const COLORS := ["r", "y", "g", "b"]
const COLOR_NAMES := {"r": "vermelho", "y": "amarelo", "g": "verde", "b": "azul", "w": "qualquer cor"}
const HAND := 7
const TARGET := 500           # pontos para ganhar a partida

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
var pending := {}             # +4 esperando resposta: {from, guilty}; quem responde é o jogador da vez
var vulnerable := -1          # ficou com 1 carta e não avisou: dá para pegar até o próximo jogar
var played := 0               # quantas cartas já foram jogadas (a cena anima quando muda)
var last_by := -1             # quem jogou a última carta
var called := -1              # quem avisou "ÚLTIMA!" antes de jogar a penúltima carta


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
	discard.append(_first_card())
	drew = false
	winner = -1
	pending = {}
	vulnerable = -1
	called = -1
	phase = "play"
	last_by = -1
	direction = 1
	turn = (round_number - 1) % players.size()
	color = card_color(top())
	_log("Rodada %d: começa com %s" % [round_number, full_label(top())])
	_apply_first()


## Só o +4 não pode abrir a rodada: volta para o meio do baralho e vira outra.
func _first_card() -> String:
	while true:
		var c: String = deck.pop_back()
		if c != "w4":
			return c
		deck.insert(randi() % deck.size(), c)
	return ""


## Efeito da primeira carta sobre quem ia começar.
func _apply_first() -> void:
	match card_value(top()):
		"S":
			_log("%s perdeu a vez" % players[turn].name)
			turn = _next(turn)
		"V":   # quem deu as cartas joga primeiro e a roda gira ao contrário
			direction = -1
			turn = _next(turn)
			_log("Sentido invertido: começa %s" % players[turn].name)
		"+":
			_draw_cards(turn, 2)
			_log("%s comprou 2 e perdeu a vez" % players[turn].name)
			turn = _next(turn)


static func full_label(code: String) -> String:
	return label(code) if card_color(code) == "w" else "%s %s" % [label(code), COLOR_NAMES[card_color(code)]]


func top() -> String:
	return discard[-1]


func can_play(code: String) -> bool:
	var c := card_color(code)
	if c == "w" or color == "w":   # curinga serve sempre; cor "w" = a rodada abriu com curinga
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


## Joga a carta "code". Para curinga, "pick" é a cor escolhida ("r", "y", "g" ou "b").
func play(i: int, code: String, pick := "") -> String:
	var err := _check_turn(i)
	if err != "":
		return err
	var p: Dictionary = players[i]
	if not p.hand.has(code):
		return "você não tem essa carta"
	if drew and code != p.hand[-1]:
		return "depois de comprar, só dá para jogar a carta comprada"
	if not can_play(code):
		return "essa carta não combina com a mesa"
	if card_color(code) == "w" and not COLORS.has(pick):
		return "escolha uma cor"
	var bluff: bool = code == "w4" and has_color(i)
	p.hand.remove_at(p.hand.rfind(code) if drew else p.hand.find(code))
	discard.append(code)
	color = pick if card_color(code) == "w" else card_color(code)
	played += 1
	last_by = i
	drew = false
	vulnerable = -1
	var desc := "%s jogou %s" % [p.name, full_label(code)]
	if card_color(code) == "w":
		desc += " e pediu %s" % COLOR_NAMES[color]
	_log(desc)
	if p.hand.size() == 1:
		if called == i:
			_log("%s: ÚLTIMA CARTA!" % p.name)
		else:
			vulnerable = i
	called = -1
	if code == "w4":   # o próximo escolhe: compra 4 ou duvida (mesmo se foi a última carta)
		pending = {"from": i, "guilty": bluff}
		turn = _next(i)
		return ""
	var v := card_value(code)
	if v == "+":
		var t := _next(i)
		_draw_cards(t, 2)
		_log("%s comprou 2 e perdeu a vez" % players[t].name)
	if p.hand.is_empty():
		_round_won(i)
		return ""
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
			skip = 2
	turn = _next(i, skip)
	return ""


func _check_turn(i: int) -> String:
	if phase != "play":
		return "a rodada acabou"
	if i != turn:
		return "não é sua vez"
	if not pending.is_empty():
		return "responda ao +4: compre ou duvide"
	return ""


## Tem carta da cor que está valendo? (então o +4 é blefe)
func has_color(i: int) -> bool:
	return color != "w" and players[i].hand.any(func(c): return card_color(c) == color)


## Resposta ao +4: aceita (compra 4) ou duvida.
func answer(i: int, doubt: bool) -> String:
	if phase != "play" or pending.is_empty() or i != turn:
		return "não tem +4 para responder"
	var from: int = pending.from
	var guilty: bool = pending.guilty
	pending = {}
	vulnerable = -1
	if doubt and guilty:
		_draw_cards(from, 4)
		_log("Era BLEFE! %s comprou 4 e %s joga normal" % [players[from].name, players[i].name])
		return ""
	_draw_cards(i, 6 if doubt else 4)
	_log(("%s duvidou à toa: comprou 6 e perdeu a vez" if doubt else "%s comprou 4 e perdeu a vez") % players[i].name)
	if players[from].hand.is_empty():
		_round_won(from)
	else:
		turn = _next(i)
	return ""


## "ÚLTIMA!": avisa antes de jogar a penúltima carta, ou logo depois (se ninguém pegou ainda).
func can_call(i: int) -> bool:
	return phase == "play" and (vulnerable == i or (i == turn and pending.is_empty() and called != i and players[i].hand.size() == 2))


func call_last(i: int) -> String:
	if not can_call(i):
		return "só dá para avisar com 2 cartas na sua vez, ou logo depois de ficar com 1"
	if vulnerable == i:
		vulnerable = -1
		_log("%s: ÚLTIMA CARTA!" % players[i].name)
	else:
		called = i
	return ""


## Pega quem esqueceu de avisar: ele compra 2.
func catch_last(i: int) -> String:
	if phase != "play" or vulnerable == -1 or vulnerable == i:
		return "ninguém esqueceu de avisar"
	_draw_cards(vulnerable, 2)
	_log("%s pegou %s sem avisar: +2 cartas!" % [players[i].name, players[vulnerable].name])
	vulnerable = -1
	return ""


## Compra uma carta. Se ela servir, pode jogar; senão, passa.
func draw(i: int) -> String:
	var err := _check_turn(i)
	if err != "":
		return err
	if drew:
		return "você já comprou"
	var before: int = players[i].hand.size()
	_draw_cards(i, 1)
	drew = true
	vulnerable = -1
	called = -1
	_log("%s comprou uma carta" % players[i].name)
	if players[i].hand.size() == before or not can_play(players[i].hand[-1]):
		pass_turn(i)
	return ""


func pass_turn(i: int) -> String:
	var err := _check_turn(i)
	if err != "":
		return err
	if not drew:
		return "compre antes de passar"
	drew = false
	called = -1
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
	vulnerable = -1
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
	if not pending.is_empty():   # desconfia mais de quem ainda tem muita carta
		var many: bool = players[pending.from].hand.size() >= 5
		return ["doubt" if randf() < (0.4 if many else 0.2) else "accept", "", ""]
	var opts := playable(i)
	if has_color(i) and randf() > 0.12:   # quase sempre joga o +4 honestamente
		opts = opts.filter(func(c): return c != "w4")
	if drew:
		var last: String = players[i].hand[-1]
		opts = [last] if can_play(last) and not (last == "w4" and has_color(i)) else []
		if opts.is_empty():
			return ["pass", "", ""]
	if opts.is_empty():
		return ["draw", "", ""]
	opts.sort_custom(func(a, b): return _bot_rank(a) > _bot_rank(b))
	var code: String = opts[0]
	var pick := ""
	if card_color(code) == "w":
		var count := {"r": 0, "y": 0, "g": 0, "b": 0}
		for c in players[i].hand:
			if count.has(card_color(c)):
				count[card_color(c)] += 1
		pick = COLORS.pick_random()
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
		"deck": deck.size(), "can_call": can_call(viewer), "vulnerable": vulnerable, "called": called,
		"pending": pending.get("from", -1), "played": played, "last_by": last_by, "log": log_lines.duplicate(), "last_points": last_points, "target": TARGET}
