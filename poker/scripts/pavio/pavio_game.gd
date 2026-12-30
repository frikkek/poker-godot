## Regras do PAVIO CURTO: uma espingarda, uma fila de cartuchos (cheios e secos) embaralhada e itens em cima da mesa.
## Na vez você usa quantos itens quiser e atira em alguém ou no próprio focinho. Seco em você mesmo: joga de novo.
## Quem perde todas as ferraduras sai da rodada; o último com ferradura leva. Só o host roda isto; ninguém mais sabe a ordem da fila.
## Os itens fazem o que fazem os do gênero (lupa, cerveja, cigarro, algemas, serra, remédio, inversor, telefone, adrenalina, controle).
extends RefCounted

const VIDAS := 6
const MAX_TRUQUES := 8
const ALVO := 2                 # rodadas para ganhar a partida
## O que o dono da mesa pode mudar. vidas 0 = sorteia a cada rodada; itens -1 = 2 por carga (3 quando sobram dois).
const PADRAO := {"vidas": VIDAS, "rodadas": ALVO, "max": 8, "itens": -1, "tempo": 0, "conta": true, "fora": []}
const COM_ALVO := ["algemas", "adrenalina"]
const TRUQUES := {
	"lupa": ["Lupa", "Mostra só para você o cartucho que está na agulha."],
	"cerveja": ["Cerveja", "Bombeia a espingarda: o cartucho da agulha sai sem disparar."],
	"cigarro": ["Cigarro", "Acalma os nervos: recupera 1 ferradura."],
	"algemas": ["Algemas", "Prende alguém: a pessoa perde a próxima vez."],
	"serra": ["Serra", "Serra o cano: o próximo tiro, se for cheio, tira 2 ferraduras."],
	"remedio": ["Remédio vencido", "Metade das vezes recupera 2 ferraduras. Na outra metade, perde 1."],
	"inversor": ["Inversor", "Inverte o cartucho da agulha: cheio vira seco e seco vira cheio."],
	"telefone": ["Telefone", "Uma voz conta só para você como é um dos próximos cartuchos."],
	"adrenalina": ["Adrenalina", "Pega um item de alguém e usa na hora."],
	"controle": ["Controle", "Inverte o sentido da vez."],
}
const PESOS := {"lupa": 4, "cerveja": 4, "cigarro": 3, "algemas": 2, "serra": 3, "remedio": 2, "inversor": 3, "telefone": 2, "adrenalina": 2, "controle": 2}

var players: Array = []         # {name, vidas, truques, preso, score, sabe}
var phase := "play"             # play, round_over, match_over
var turn := 0
var sentido := 1                # 1 ou -1: para que lado a vez anda
var round_number := 0
var winner := -1
var fila: Array = []            # true = cheio; o primeiro é o próximo
var gastos: Array = []          # os que já saíram nesta carga, como saíram
var eram: Array = []            # os mesmos, como foram carregados (o inversor muda um, mas não a conta)
var invertido := false          # o da agulha está trocado
var cheios := 0                 # como a carga começou (todo mundo viu)
var secos := 0
var carga := 0
var serrada := false
var evento := {"n": 0, "tipo": ""}   # o último acontecimento, para a mesa animar
var log: Array = []
var rng := RandomNumberGenerator.new()
var _next_starter := -1


var regras: Dictionary = PADRAO
var vidas_max := VIDAS           # desta rodada
var cargas := 0                  # quantas vezes carregou nesta rodada
const SUBITA := 6                # a partir desta carga ninguém mais se cura: a rodada tem que acabar


## Regras que vieram de fora (disco, tela): só valores que existem.
static func limpa(q: Dictionary) -> Dictionary:
	var o := PADRAO.duplicate(true)
	for k in ["vidas", "rodadas", "max", "itens", "tempo"]:
		if q.get(k) is int or q.get(k) is float:
			o[k] = int(q[k])
	o.vidas = clampi(o.vidas, 0, 6)
	o.rodadas = clampi(o.rodadas, 1, 5)
	o.max = clampi(o.max, 2, 8)
	o.itens = clampi(o.itens, -1, 4)
	o.tempo = 0 if o.tempo <= 0 else clampi(o.tempo, 10, 120)
	o.conta = bool(q.get("conta", true))
	if q.get("fora") is Array:
		o.fora = TRUQUES.keys().filter(func(t): return t in q.fora)
	return o


func _init(ns: Array = [], semente := -1, rs: Dictionary = {}) -> void:
	regras = limpa(rs)
	if semente >= 0:
		rng.seed = semente
	else:
		rng.randomize()
	for n in ns:
		players.append({"name": str(n), "vidas": VIDAS, "truques": [], "preso": false, "score": 0, "sabe": {}})
	if not ns.is_empty():
		next_round()


func next_round() -> void:
	if phase == "match_over":
		for p in players:
			p.score = 0
	round_number += 1
	phase = "play"
	winner = -1
	sentido = 1
	vidas_max = int(regras.vidas) if int(regras.vidas) > 0 else rng.randi_range(2, 6)
	for p in players:
		p.vidas = vidas_max
		p.truques = []
		p.vagas = []
		p.preso = false
	cargas = 0
	turn = _next_starter if _next_starter >= 0 and _next_starter < players.size() else rng.randi() % players.size()
	log = []
	_carrega()


func vivos() -> Array:
	return range(players.size()).filter(func(i): return players[i].vidas > 0)


func subita() -> bool:
	return cargas >= SUBITA


func _carrega() -> void:
	carga += 1
	cargas += 1
	var n := rng.randi_range(2, int(regras.max))
	cheios = clampi(roundi(n * rng.randf_range(0.35, 0.6)), 1, n - 1)
	secos = n - cheios
	fila = []
	for k in n:
		fila.append(k < cheios)
	_mistura(fila)
	gastos = []
	eram = []
	invertido = false
	serrada = false
	var da: int = int(regras.itens) if int(regras.itens) >= 0 else (3 if vivos().size() == 2 else 2)
	for p in players:
		p.sabe = {}
		p["novos"] = 0
		if p.vidas > 0:
			for k in da:
				var it := _sorteia()
				if it != "" and p.truques.size() < MAX_TRUQUES:
					for pos in MAX_TRUQUES:
						if not p.vagas.has(pos):
							p.vagas.append(pos)
							break
					p.truques.append(it)
					p.novos += 1
	_conta("carga", turn, turn)
	_diz("Carregou de novo")


func _sorteia() -> String:
	var pode := PESOS.keys().filter(func(k): return not k in regras.fora and not (k == "controle" and vivos().size() == 2))   # com dois, o controle não serve para nada
	if subita():
		pode = pode.filter(func(k): return not k in ["cigarro", "remedio"])
	if pode == ["adrenalina"]:   # sozinha ela não tem o que pegar
		return ""
	var soma := 0
	for k in pode:
		soma += int(PESOS[k])
	if soma == 0:
		return ""
	var r := rng.randi() % soma
	for k in pode:
		r -= int(PESOS[k])
		if r < 0:
			return k
	return ""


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


## Por que não dá para usar agora ("" = dá).
func impede(gi: int, truque: String, alvo := -1) -> String:
	match truque:
		"lupa": return "você já sabe qual é" if players[gi].sabe.has(gastos.size()) else ""
		"serra": return "o cano já está serrado" if serrada else ""
		"controle": return "só com três ou mais na rodada" if vivos().size() < 3 else ""
		"cigarro", "remedio": return "morte súbita: ninguém mais se cura" if subita() else ""
		"algemas":
			if alvo < 0 or alvo >= players.size() or alvo == gi or players[alvo].vidas <= 0:
				return "escolha alguém"
			return "essa pessoa já está presa" if players[alvo].preso else ""
	return ""


## truque = "serra" ou, com a adrenalina, "adrenalina>serra" (alvo = de quem) ou "adrenalina>algemas>2" (2 = quem vai preso).
func usa(gi: int, truque: String, alvo := -1) -> String:
	if phase != "play" or gi != turn:
		return "não é a sua vez"
	var partes := truque.split(">")
	var t := partes[0]
	var p: Dictionary = players[gi]
	if not TRUQUES.has(t) or not p.truques.has(t):
		return "você não tem esse item"
	var mais := {"truque": t}
	var em := alvo if t == "algemas" else gi
	if t == "adrenalina":
		if alvo < 0 or alvo >= players.size() or alvo == gi or players[alvo].vidas <= 0:
			return "escolha alguém"
		var leva := partes[1] if partes.size() > 1 else ""
		if leva == "adrenalina" or not players[alvo].truques.has(leva):
			return "escolha um item dessa pessoa"
		em = int(partes[2]) if leva == "algemas" and partes.size() > 2 and partes[2].is_valid_int() else gi
		var nao := impede(gi, leva, em)
		if nao != "":
			return nao
		mais["levou"] = leva
		mais["dono"] = alvo
		mais["vaga2"] = players[alvo].truques.find(leva)
		if players[alvo].vagas.size() == players[alvo].truques.size():
			players[alvo].vagas.remove_at(mais.vaga2)
		players[alvo].truques.erase(leva)
	else:
		var nao := impede(gi, t, alvo)
		if nao != "":
			return nao
	mais["vaga"] = p.truques.find(t)   # de que lugar da mesa a mão pega
	if p.vagas.size() == p.truques.size():
		p.vagas.remove_at(mais.vaga)
	p.truques.erase(t)
	var faz: String = mais.get("levou", t)
	_diz("%s usou: %s%s" % [p.name, TRUQUES[t][0], " e pegou: " + TRUQUES[faz][0] if faz != t else (" em " + str(players[em].name) if t == "algemas" else "")])
	var acabou := false
	match faz:
		"lupa":
			p.sabe[gastos.size()] = fila[0]
		"cerveja":
			mais["cheio"] = _tira()
			acabou = fila.is_empty()
		"cigarro":
			mais["ganhou"] = 1 if p.vidas < vidas_max else 0
			p.vidas = mini(vidas_max, p.vidas + 1)
		"remedio":
			var bom := rng.randf() < 0.5
			var antes: int = p.vidas
			p.vidas = clampi(p.vidas + (2 if bom else -1), 0, vidas_max)
			mais["bom"] = bom
			mais["ganhou"] = p.vidas - antes
			mais["caiu"] = p.vidas <= 0
		"serra": serrada = true
		"algemas": players[em].preso = true
		"inversor":
			fila[0] = not fila[0]
			invertido = not invertido
			for q in players:   # quem já sabia também sabe que virou
				if q.sabe.has(gastos.size()):
					q.sabe[gastos.size()] = fila[0]
		"telefone":
			if fila.size() > 2 or fila.size() == 2 and vivos().size() == 2:
				var k := gastos.size() + rng.randi_range(1, fila.size() - 1)
				p.sabe[k] = fila[k - gastos.size()]
				p["ouviu"] = k
			else:
				p["ouviu"] = -1
		"controle": sentido = -sentido
	p.preso = p.preso and p.vidas > 0
	_conta("truque", gi, em, mais)
	if p.vidas <= 0 and not _venceu():
		_passa()
	elif acabou:   # bombeou o último: acaba a vez dele e carrega de novo
		_passa()
		var ev := evento
		_carrega()
		evento = ev
	return ""


func _tira() -> bool:
	var c: bool = fila.pop_front()
	gastos.append(c)
	eram.append(c != invertido)
	invertido = false
	return c


## Sobrou um só? Fecha a rodada.
func _venceu() -> bool:
	var v := vivos()
	if v.size() != 1:
		return false
	winner = v[0]
	players[winner].score += 1
	_next_starter = winner
	phase = "match_over" if players[winner].score >= int(regras.rodadas) else "round_over"
	_diz("%s ganhou a rodada" % players[winner].name)
	return true


func atira(gi: int, alvo: int) -> String:
	if phase != "play" or gi != turn:
		return "não é a sua vez"
	if alvo < 0 or alvo >= players.size() or players[alvo].vidas <= 0:
		return "escolha alguém que ainda está no jogo"
	var cheio := _tira()
	var dano := (2 if serrada else 1) if cheio else 0
	players[alvo].vidas = maxi(0, players[alvo].vidas - dano)
	players[alvo].preso = players[alvo].preso and players[alvo].vidas > 0
	_conta("tiro", gi, alvo, {"cheio": cheio, "dano": dano, "caiu": players[alvo].vidas <= 0})
	serrada = false
	_diz("%s atirou em %s" % [players[gi].name, "si mesmo" if alvo == gi else str(players[alvo].name)])   # se foi cheio ou seco, cada um que lembre
	if _venceu():
		return ""
	if alvo != gi or cheio:
		_passa()
	if fila.is_empty():
		var ev := evento   # a mesa anima o tiro primeiro; a carga nova ela percebe pelo número da carga
		_carrega()
		evento = ev
	return ""


func _proximo(de: int) -> int:
	for k in players.size():
		de = posmod(de + sentido, players.size())
		if players[de].vidas > 0:
			return de
	return de


func _passa() -> void:
	serrada = false
	for k in players.size() * 2:
		turn = _proximo(turn)
		if players[turn].preso:
			players[turn].preso = false
			_diz("%s estava de algemas e perdeu a vez" % players[turn].name)
			continue
		return


## Quantos cheios ainda faltam, pela conta que todo mundo pode fazer.
func faltam() -> int:
	return cheios - eram.count(true)


## Chance (0 a 1) de o próximo ser cheio, com o que gi sabe.
func chance(gi: int) -> float:
	var sabe: Dictionary = players[gi].sabe
	if sabe.has(gastos.size()):
		return 1.0 if sabe[gastos.size()] else 0.0
	if not regras.conta:   # ninguém viu a carga: o bicho também não
		return 0.5
	var c := faltam()
	var n := fila.size()
	for k in sabe:
		if int(k) > gastos.size():
			n -= 1
			c -= 1 if sabe[k] else 0
	var q := clampf(float(c) / maxf(n, 1.0), 0.0, 1.0)
	return 1.0 - q if invertido else q


## O item que ajuda agora ("" = nenhum). Serve para os seus e, com adrenalina, para os dos outros.
func _escolhe(gi: int, t: Array, c: float, outros: Array) -> String:
	var p: Dictionary = players[gi]
	if t.has("cigarro") and p.vidas < vidas_max and not subita():
		return "cigarro"
	if t.has("remedio") and not t.has("cigarro") and p.vidas == 2 and vidas_max > 2 and not subita():
		return "remedio"
	if t.has("lupa") and c > 0.0 and c < 1.0:
		return "lupa"
	if t.has("telefone") and fila.size() > 2 and not p.sabe.has(gastos.size() + 1) and c > 0.0 and c < 1.0:
		return "telefone"
	if t.has("inversor") and c < 0.35:
		return "inversor"
	if t.has("cerveja") and fila.size() > 1 and c > 0.35 and c < 0.65:
		return "cerveja"
	if c >= 0.5:
		if t.has("algemas") and outros.any(func(i): return not players[i].preso):
			return "algemas"
		if t.has("serra") and not serrada and c >= 0.65 and players[outros[0]].vidas > 1:
			return "serra"
	if t.has("controle") and outros.size() > 1 and players[_proximo(gi)].truques.size() > 4 and rng.randf() < 0.5:
		return "controle"
	return ""


## Uma jogada do bicho: ["usa", item, alvo] ou ["atira", "", alvo].
func bot_move(gi: int) -> Array:
	var p: Dictionary = players[gi]
	var c := chance(gi)
	var outros := vivos().filter(func(i): return i != gi)
	var sorte := {}   # empate: qualquer um serve (senão todo bicho escolhia sempre o primeiro da mesa)
	for i in outros:
		sorte[i] = rng.randf()
	outros.sort_custom(func(a, b): return players[a].vidas < players[b].vidas if players[a].vidas != players[b].vidas else sorte[a] < sorte[b])
	var prende: Array = outros.filter(func(i): return not players[i].preso)
	var seguinte := _proximo(gi)
	var preso: int = -1 if prende.is_empty() else (seguinte if seguinte in prende else int(prende[0]))
	var it := _escolhe(gi, p.truques, c, outros)
	if it != "":
		return ["usa", it, preso if it == "algemas" else gi]
	if p.truques.has("adrenalina"):
		for i in outros:
			var q := _escolhe(gi, players[i].truques, c, outros)
			if q != "" and impede(gi, q, preso) == "":
				return ["usa", "adrenalina>%s%s" % [q, ">%d" % preso if q == "algemas" else ""], i]
	return tiro(gi)


## Só o tiro, sem itens (também para quem deixou o tempo acabar).
func tiro(gi: int) -> Array:
	if chance(gi) < 0.34:
		return ["atira", "", gi]
	var outros := vivos().filter(func(i): return i != gi)
	outros.shuffle()
	outros.sort_custom(func(a, b): return players[a].vidas < players[b].vidas)
	return ["atira", "", outros[0]]


func snapshot(gi: int) -> Dictionary:
	var ps: Array = []
	for p in players:
		ps.append({"name": p.name, "vidas": p.vidas, "vagas": p.vagas.duplicate(), "truques": p.truques.duplicate(), "preso": p.preso, "score": p.score, "novos": p.get("novos", 0)})
	var eu: Dictionary = players[gi] if gi >= 0 and gi < players.size() else {}
	return {"players": ps, "phase": phase, "turn": turn, "sentido": sentido, "round_number": round_number, "winner": winner, "restam": fila.size(), "gastos": gastos.duplicate(),
		"cheios": cheios if regras.conta else 0, "secos": secos if regras.conta else 0, "faltam": faltam() if regras.conta else 0, "invertido": invertido, "carga": carga, "subita": subita(), "serrada": serrada, "evento": evento.duplicate(), "log": log.duplicate(), "target": int(regras.rodadas), "vidas_max": vidas_max,
		"sabe": eu.sabe.duplicate() if not eu.is_empty() else {}, "ouviu": eu.get("ouviu", -1)}
