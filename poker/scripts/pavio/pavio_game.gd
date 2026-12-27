## Regras do PAVIO CURTO: um bacamarte de fuligem, uma fila de cartuchos (cheios e secos) embaralhada e truques em cima da mesa.
## Na vez você usa quantos truques quiser e atira em alguém ou no próprio focinho. Seco em você mesmo: joga de novo.
## Quem perde as 4 ferraduras sai da rodada; o último com ferradura leva. Só o host roda isto; ninguém mais sabe a ordem da fila.
extends RefCounted

const VIDAS := 4
const MAX_TRUQUES := 6
const ALVO := 2                 # rodadas para ganhar a partida
const COM_ALVO := ["ima", "sineta"]
const TRUQUES := {
	"olho": ["Olho de vidro", "Mostra só para você um cartucho qualquer da fila."],
	"manivela": ["Manivela", "Embaralha os cartuchos que faltam. O que alguém espiou não vale mais."],
	"pimenta": ["Pimenta", "O próximo tiro, se for cheio, tira 2 ferraduras."],
	"panela": ["Panela", "Na cabeça: segura um tiro cheio."],
	"bolo": ["Bolo de fubá", "Recupera 1 ferradura."],
	"ima": ["Ímã", "Puxa um truque de alguém para você."],
	"espelho": ["Espelho", "O próximo tiro cheio dado em você volta em quem atirou."],
	"sineta": ["Sineta", "Alguém cochila e perde a próxima vez."],
}
const PESOS := {"olho": 4, "manivela": 2, "pimenta": 3, "panela": 2, "bolo": 3, "ima": 2, "espelho": 2, "sineta": 2}

var players: Array = []         # {name, vidas, truques, panela, espelho, cochila, score, sabe}
var phase := "play"             # play, round_over, match_over
var turn := 0
var round_number := 0
var winner := -1
var fila: Array = []            # true = cheio; o primeiro é o próximo
var gastos: Array = []          # os que já saíram nesta carga
var cheios := 0                 # como a carga começou (todo mundo viu)
var secos := 0
var carga := 0
var pimenta := false
var evento := {"n": 0, "tipo": ""}   # o último acontecimento, para a mesa animar
var log: Array = []
var rng := RandomNumberGenerator.new()
var _next_starter := -1


func _init(ns: Array = [], semente := -1) -> void:
	if semente >= 0:
		rng.seed = semente
	else:
		rng.randomize()
	for n in ns:
		players.append({"name": str(n), "vidas": VIDAS, "truques": [], "panela": false, "espelho": false, "cochila": false, "score": 0, "sabe": {}})
	if not ns.is_empty():
		next_round()


func next_round() -> void:
	if phase == "match_over":
		for p in players:
			p.score = 0
	round_number += 1
	phase = "play"
	winner = -1
	for p in players:
		p.vidas = VIDAS
		p.truques = []
		p.panela = false
		p.espelho = false
		p.cochila = false
	turn = _next_starter if _next_starter >= 0 and _next_starter < players.size() else rng.randi() % players.size()
	log = []
	_carrega()


func vivos() -> Array:
	return range(players.size()).filter(func(i): return players[i].vidas > 0)


func _carrega() -> void:
	carga += 1
	var n := rng.randi_range(3, 8)
	cheios = clampi(roundi(n * rng.randf_range(0.35, 0.6)), 1, n - 1)
	secos = n - cheios
	fila = []
	for k in n:
		fila.append(k < cheios)
	_mistura(fila)
	gastos = []
	pimenta = false
	for p in players:
		p.sabe = {}
		if p.vidas > 0:
			for k in (3 if vivos().size() == 2 else 2):
				if p.truques.size() < MAX_TRUQUES:
					p.truques.append(_sorteia())
	_conta("carga", turn, turn)
	_diz("Carregou: %d cheios e %d secos" % [cheios, secos])


func _sorteia() -> String:
	var soma := 0
	for k in PESOS:
		soma += int(PESOS[k])
	var r := rng.randi() % soma
	for k in PESOS:
		r -= int(PESOS[k])
		if r < 0:
			return k
	return "olho"


func _mistura(a: Array) -> void:   # com o sorteio do jogo (o shuffle() comum não aceita semente)
	for i in range(a.size() - 1, 0, -1):
		var j := rng.randi() % (i + 1)
		var x = a[i]
		a[i] = a[j]
		a[j] = x


func _conta(tipo: String, de: int, em: int, mais := {}) -> void:
	evento = {"n": int(evento.n) + 1, "tipo": tipo, "de": de, "em": em}
	evento.merge(mais)


func _diz(t: String) -> void:
	log.push_front(t)
	if log.size() > 6:
		log.pop_back()


func usa(gi: int, truque: String, alvo := -1) -> String:
	if phase != "play" or gi != turn:
		return "não é a sua vez"
	var p: Dictionary = players[gi]
	if not p.truques.has(truque):
		return "você não tem esse truque"
	if truque in COM_ALVO and (alvo < 0 or alvo >= players.size() or alvo == gi or players[alvo].vidas <= 0):
		return "escolha alguém"
	var mais := {"truque": truque}
	match truque:
		"olho":
			var ainda: Array = range(fila.size()).filter(func(k): return not p.sabe.has(k + gastos.size()))
			if ainda.is_empty():
				return "você já sabe tudo"
			var k: int = ainda[rng.randi() % ainda.size()]
			p.sabe[k + gastos.size()] = fila[k]
		"manivela":
			if fila.size() < 2:
				return "só falta um cartucho"
			_mistura(fila)
			for q in players:
				q.sabe = {}
		"pimenta":
			if pimenta:
				return "já está apimentado"
			pimenta = true
		"panela":
			if p.panela:
				return "você já está de panela"
			p.panela = true
		"bolo":
			if p.vidas >= VIDAS:
				return "suas ferraduras estão completas"
			p.vidas += 1
		"ima":
			var t: Array = players[alvo].truques
			if t.is_empty():
				return "essa pessoa não tem truques"
			var i := rng.randi() % t.size()
			mais["levou"] = t[i]
			p.truques.append(t[i])
			t.remove_at(i)
		"espelho":
			if p.espelho:
				return "você já tem um espelho armado"
			p.espelho = true
		"sineta":
			if players[alvo].cochila:
				return "já está cochilando"
			players[alvo].cochila = true
	p.truques.erase(truque)
	_conta("truque", gi, alvo if truque in COM_ALVO else gi, mais)
	_diz("%s usou: %s%s" % [p.name, TRUQUES[truque][0], " em " + str(players[alvo].name) if truque in COM_ALVO else ""])
	return ""


func atira(gi: int, alvo: int) -> String:
	if phase != "play" or gi != turn:
		return "não é a sua vez"
	if alvo < 0 or alvo >= players.size() or players[alvo].vidas <= 0:
		return "escolha alguém que ainda está no jogo"
	var cheio: bool = fila.pop_front()
	gastos.append(cheio)
	var dano := (2 if pimenta else 1) if cheio else 0
	var leva := alvo
	var como := ""
	if cheio:
		if alvo != gi and players[alvo].espelho:
			players[alvo].espelho = false
			como = "espelho"
			leva = gi
		if players[leva].panela:
			players[leva].panela = false
			como += "panela"
			dano = 0
		players[leva].vidas = maxi(0, players[leva].vidas - dano)
	_conta("tiro", gi, alvo, {"cheio": cheio, "leva": leva, "dano": dano, "como": como, "forte": pimenta and cheio, "caiu": players[leva].vidas <= 0})
	pimenta = false
	var quem := "si mesmo" if alvo == gi else str(players[alvo].name)
	_diz("%s atirou em %s: %s" % [players[gi].name, quem, ("CHEIO!" if dano > 0 else "cheio, mas a panela segurou") if cheio else "seco"])
	var v := vivos()
	if v.size() == 1:
		winner = v[0]
		players[winner].score += 1
		_next_starter = winner
		phase = "match_over" if players[winner].score >= ALVO else "round_over"
		_diz("%s ganhou a rodada" % players[winner].name)
		return ""
	if not (alvo == gi and not cheio):
		_passa()
	elif players[gi].vidas <= 0:
		_passa()
	if fila.is_empty():
		var ev := evento   # a mesa anima o tiro primeiro; a carga nova ela percebe pelo número da carga
		_carrega()
		evento = ev
	return ""


func _passa() -> void:
	for k in players.size() * 2:
		turn = (turn + 1) % players.size()
		if players[turn].vidas <= 0:
			continue
		if players[turn].cochila:
			players[turn].cochila = false
			_diz("%s cochilou e perdeu a vez" % players[turn].name)
			continue
		return


## Chance (0 a 1) de o próximo ser cheio, com o que gi sabe.
func chance(gi: int) -> float:
	var sabe: Dictionary = players[gi].sabe
	if sabe.has(gastos.size()):
		return 1.0 if sabe[gastos.size()] else 0.0
	var c := cheios - gastos.count(true)
	var n := fila.size()
	for k in sabe:
		if int(k) >= gastos.size():
			n -= 1
			c -= 1 if sabe[k] else 0
	return float(c) / maxf(n, 1.0)


## Uma jogada do bicho: ["usa", truque, alvo] ou ["atira", "", alvo].
func bot_move(gi: int) -> Array:
	var p: Dictionary = players[gi]
	var t: Array = p.truques
	var c := chance(gi)
	var outros := vivos().filter(func(i): return i != gi)
	var sorte := {}   # empate: qualquer um serve (senão todo bicho escolhia sempre o primeiro da mesa)
	for i in outros:
		sorte[i] = rng.randf()
	outros.sort_custom(func(a, b):
		var pa: int = players[a].vidas + (3 if players[a].panela else 0) + (9 if players[a].espelho else 0)
		var pb: int = players[b].vidas + (3 if players[b].panela else 0) + (9 if players[b].espelho else 0)
		return pa < pb if pa != pb else sorte[a] < sorte[b])
	var alvo: int = outros[0]
	if t.has("bolo") and p.vidas < VIDAS:
		return ["usa", "bolo", gi]
	if t.has("ima"):
		var ricos := outros.filter(func(i): return not players[i].truques.is_empty())
		if not ricos.is_empty():
			ricos.sort_custom(func(a, b): return players[a].truques.size() > players[b].truques.size())
			return ["usa", "ima", ricos[0]]
	if t.has("olho") and c > 0.0 and c < 1.0:
		return ["usa", "olho", gi]
	if t.has("panela") and not p.panela and p.vidas <= 3:
		return ["usa", "panela", gi]
	if t.has("espelho") and not p.espelho and p.vidas <= 3:
		return ["usa", "espelho", gi]
	if c >= 0.5:
		if t.has("sineta") and outros.size() == 1 and not players[alvo].cochila:
			return ["usa", "sineta", alvo]
		if t.has("pimenta") and not pimenta and c >= 0.65 and not players[alvo].espelho:
			return ["usa", "pimenta", gi]
		if players[alvo].espelho and t.has("manivela") and fila.size() > 1 and c >= 0.99 and gastos.count(true) < cheios - 1:
			return ["usa", "manivela", gi]
	if c == 0.0 or (c < 0.34 and not pimenta):
		return ["atira", "", gi]
	return ["atira", "", alvo]


func snapshot(gi: int) -> Dictionary:
	var ps: Array = []
	for p in players:
		ps.append({"name": p.name, "vidas": p.vidas, "truques": p.truques.duplicate(), "panela": p.panela, "espelho": p.espelho, "cochila": p.cochila, "score": p.score})
	return {"players": ps, "phase": phase, "turn": turn, "round_number": round_number, "winner": winner, "restam": fila.size(), "gastos": gastos.duplicate(),
		"cheios": cheios, "secos": secos, "carga": carga, "pimenta": pimenta, "evento": evento.duplicate(), "log": log.duplicate(), "target": ALVO,
		"sabe": players[gi].sabe.duplicate() if gi >= 0 and gi < players.size() else {}}
