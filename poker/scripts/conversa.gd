## Conversa com os bichos: do texto que o jogo entendeu da sua voz sai um assunto, e um bicho responde com uma
## fala gravada (com o sotaque dele quando já existe fala para aquilo). Quem decide é o host; o amigo só manda o
## assunto, nunca o que foi dito.
extends RefCounted

const Chars := preload("res://scripts/characters.gd")
const Falas := preload("res://scripts/falas.gd")
const Banco := preload("res://scripts/banco_falas.gd")

static var _proxima := 0.0
static var pausa := false      # falando com um bicho no celular: os outros não se metem


static func limpa(t: String) -> String:
	t = t.to_lower()
	var de := "áàâãäéèêëíìîïóòôõöúùûüç"
	var pra := "aaaaaeeeeiiiiooooouuuuc"
	for i in de.length():
		t = t.replace(de[i], pra[i])
	for c in [".", ",", "!", "?", "-", "\"", "'"]:
		t = t.replace(c, " ")
	return " " + " ".join(t.split(" ", false)) + " "


## Texto → [assunto ("" = nenhum), quem foi chamado ("" = ninguém; "a,b" = qualquer um deles), se dá para responder
## "hein?", como foi chamado ("xingo" = a palavra também ofende, "comum" = tratamento qualquer, "" = nome mesmo)].
static func entende(texto: String) -> Array:
	var t := limpa(texto)
	var nome := ""
	for id in Banco.NOMES:
		for n: String in Banco.NOMES[id]:
			if n.length() > nome.length() and t.contains(" " + n + " "):
				nome = n
	var quem := ",".join(Banco.NOMES.keys().filter(func(id): return nome != "" and nome in Banco.NOMES[id]))
	var sem_nome := t.replace(" " + nome + " ", " ") if nome != "" else t
	var palavras := t.split(" ", false).size()
	var melhor := ""
	var tam := 0
	for a in Banco.ASSUNTOS:
		if a[0] in Banco.FRACOS and palavras > 4:
			continue
		for p: String in a[2]:
			if p.length() > tam and sem_nome.contains(" " + p + " "):
				tam = p.length()
				melhor = a[0]
	if melhor in Banco.ORDENS and quem == "" and Banco.TODOS.any(func(w): return t.contains(" " + w + " ")):
		quem = "*"   # "todo mundo me segue"
	return [melhor, quem, palavras >= 2, "xingo" if nome in Banco.XINGA_BICHO else "comum" if nome in Banco.COMUNS else ""]


static func resposta(id: String, assunto: String) -> String:
	match assunto:
		"oi": return Chars.line(id, "greet")
		"provoca": return Chars.line(id, "taunt")
		"quem": return str(Banco.QUEM.get(id, ""))
	var dele: Array = Banco.PROPRIAS.get(id, {}).get(assunto, [])
	return Chars._nova(id, dele + Falas.parte(id, Banco.RESPOSTAS.get(assunto, Banco.RESPOSTAS.hein)))


static func reacao(assunto: String) -> String:
	for a in Banco.ASSUNTOS:
		if a[0] == assunto:
			return a[1]
	return ""


## Tudo o que este bicho pode responder (para gravar as vozes).
static func todas(id: String) -> Array:
	var l: Array = [Banco.QUEM[id]] if Banco.QUEM.has(id) else []
	for a in Banco.RESPOSTAS:
		l.append_array(Falas.parte(id, Banco.RESPOSTAS[a]))
	for a in Banco.PROPRIAS.get(id, {}):
		l.append_array(Banco.PROPRIAS[id][a])
	return l


## O microfone pegou a caixa de som? Se a frase é quase igual ao que um bicho acabou de dizer, não é a pessoa.
static func eco(texto: String, ditas: Array) -> bool:
	var p := limpa(texto).split(" ", false)
	if p.is_empty():
		return true
	var agora := Time.get_ticks_msec() / 1000.0
	for d in ditas:
		if agora - float(d[0]) > 9.0:
			continue
		var fala := limpa(d[1])
		var iguais := 0
		for w in p:
			if fala.contains(" " + w + " "):
				iguais += 1
		if p.size() >= 2 and iguais >= p.size() * 0.6:
			return true
	return false


## Liga a conversa numa cena. bichos = func(de_quem) -> Array de [referência, id do bicho] (o primeiro é o preferido);
## falar = func(referência, reação, texto), chamada no host ou no jogo solo.
static func liga(cena: Node, bichos: Callable, falar: Callable) -> void:
	var trata := func(assunto: String, quem: String, como: String, de: int):
		var agora := Time.get_ticks_msec() / 1000.0
		var lista: Array = bichos.call(de)
		if lista.is_empty():
			return
		if assunto in Banco.ORDENS and cena.has_method("ordem"):   # pedido: cumpre na hora
			cena.ordem(lista, quem, assunto, de)
			return
		var nomes := quem.split(",", false)
		var alvo: Array = lista[0]
		var achou := false
		for b in lista:
			if not achou and str(b[1]) in nomes:
				alvo = b
				achou = true
		var sozinho := Net.mode == Net.Mode.SOLO
		if not achou and quem != "" and assunto == "":   # chamou quem não está aqui
			if como == "comum" or not sozinho:
				return
			assunto = "xinga" if como == "xingo" else "ausente"
		if agora < _proxima - (1.2 if achou else 0.0):
			return
		if not sozinho and not achou and randf() > 0.6:
			return   # entre amigos eles não se metem em tudo
		if assunto == "":
			assunto = "chamou" if achou else "hein"
		_proxima = agora + (2.2 if sozinho else 5.0)
		Net.after(cena, randf_range(0.25, 0.6), func(): falar.call(alvo[0], reacao(assunto), resposta(str(alvo[1]), assunto)))
	Net.hook(cena, Settings.ouvido.ouvi, func(texto: String):
		if pausa or not Settings.bichos_ouvem or eco(texto, preload("res://scripts/fala.gd").ditas):
			return
		var e := entende(texto)
		if e[0] == "" and e[1] == "" and (Net.mode != Net.Mode.SOLO or not e[2] or randf() > 0.4):
			return   # papo entre amigos: os bichos só entram quando entendem ou são chamados
		if Net.is_client():
			Net.lobby_event_send("ouvi", [e[0], e[1], e[3]])
		else:
			trata.call(e[0], e[1], e[3], 0))
	Net.hook(cena, Net.lobby_event, func(kind: String, data: Array, de: int):
		if kind == "ouvi" and Net.is_host() and data.size() >= 2 and data.all(func(x): return x is String):
			if data[0] == "" or Banco.RESPOSTAS.has(data[0]) or data[0] in ["oi", "provoca", "quem"]:
				trata.call(data[0], data[1], data[2] if data.size() > 2 else "", de))


## As mesas são todas iguais: lugares "bot" com o visual do bicho e _toon_event para falar.
static func mesa(cena: Node) -> void:
	liga(cena, func(_de: int) -> Array:
		var l: Array = []
		for s in cena.kinds.size():
			if cena.kinds[s] == "bot":
				l.append([s, str(cena.looks[s])])
		l.shuffle()
		return l,
	func(s: int, reac: String, texto: String):
		if cena.kinds[s] == "bot":
			cena._toon_event(s, reac, texto)
			Net.broadcast_toon(s, reac, texto))
