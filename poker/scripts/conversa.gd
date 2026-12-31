## Conversa com os bichos: do texto que o jogo entendeu da sua voz sai um assunto, e um bicho responde com uma
## fala gravada (com o sotaque dele quando já existe fala para aquilo). Quem decide é o host; o amigo só manda o
## assunto, nunca o que foi dito.
extends RefCounted

const Chars := preload("res://scripts/characters.gd")
const Falas := preload("res://scripts/falas.gd")
const Banco := preload("res://scripts/banco_falas.gd")
const BancoEn := preload("res://scripts/banco_en.gd")
const PAPO := 16.0             # chamou uma vez: por este tempo (que renova a cada fala) não precisa repetir o nome

static var _proxima := 0.0
static var _papo := {}         # (host) quem fala → [id do bicho com quem está conversando, até quando]
static var _meu := 0.0         # até quando eu estou no meio de uma conversa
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
## A palavra aparece nas frases dos assuntos: é conversa, não nome falado torto.
static func _do_dia_a_dia(w: String, tab: GDScript) -> bool:
	return tab.ASSUNTOS.any(func(a): return a[2].any(func(p: String): return w in p.split(" ")))


static func entende(texto: String, lingua := "") -> Array:
	var en := (lingua if lingua != "" else Settings.idioma) == "en"
	var tab: GDScript = BancoEn if en else Banco
	var nomes_: Dictionary = tab.NOMES
	var t := limpa(texto)
	if t.strip_edges() in (["another one", "tell me another", "what else", "tell me more", "go on"] if en else ["manda outra", "e mais", "conta mais", "fala mais", "continua"]):
		return ["", "", true, "mais"]
	var nome := ""
	for id in nomes_:
		for n: String in nomes_[id]:
			if n.length() > nome.length() and t.contains(" " + n + " "):
				nome = n
	if nome == "":   # "Zirigidu", "Boninha": quase o nome já vale
		var perto := 0.62
		for w in t.split(" ", false):
			if w.length() >= 6 and not _do_dia_a_dia(w, tab):   # "quatro" não é "quati"
				for id in nomes_:
					for n: String in nomes_[id]:
						if n.length() >= 5 and not " " in n and w.similarity(n) > perto:
							perto = w.similarity(n)
							nome = n
							t = t.replace(" " + w + " ", " " + n + " ")
	var quem := ",".join(nomes_.keys().filter(func(id): return nome != "" and nome in nomes_[id]))
	var sem_nome := t.replace(" " + nome + " ", " ") if nome != "" else t
	var palavras := t.split(" ", false).size()
	var melhor := ""
	var tam := 0
	for a in tab.ASSUNTOS:
		if a[0] in tab.FRACOS and sem_nome.split(" ", false).size() > 4:
			continue
		for p: String in a[2]:
			if en:
				p = p.replace("'", " ")
			if a[0] == "para" and not " " in p and sem_nome.strip_edges() != p:   # "para" no meio da frase é preposição
				continue
			if p.length() > tam and sem_nome.contains(" " + p + " "):
				tam = p.length()
				melhor = a[0]
	if melhor in Banco.ORDENS and quem == "" and tab.TODOS.any(func(w): return t.contains(" " + w + " ")):
		quem = "*"   # "todo mundo me segue"
	return [melhor, quem, palavras >= 2, "xingo" if nome in tab.XINGA_BICHO else "comum" if nome in tab.COMUNS else ""]


# Apenas assuntos com respostas independentes. Nunca repita uma ordem.
static func continuacao(papo: Array, agora: float, ids: Array) -> String:
	if papo.size() < 3 or agora >= float(papo[1]) or papo[0] not in ids:
		return ""
	if papo[2] in ["piada", "mapa", "escolhe", "segredo", "regras", "ajuda", "sinuca", "roleta", "domino", "vinteum", "poker", "pavio", "cartada", "musica", "viagem", "futebol", "trabalho", "escola"]:
		return papo[2]
	return ""


static func resposta(id: String, assunto: String) -> String:
	match assunto:
		"oi": return Chars.line(id, "greet")
		"provoca": return Chars.line(id, "taunt")
		"quem": return str(Banco.QUEM.get(id, ""))
		"xinga":
			if Settings.palavroes and randf() < 0.8:
				return Chars._nova(id, Banco.REVIDES.get(id, []))
	var dele: Array = Banco.PROPRIAS.get(id, {}).get(assunto, [])
	# Dê espaço ao jeito de falar do bicho sem insistir numa frase recente.
	if not dele.is_empty() and randf() < 0.65:
		var recentes: Array = Chars._ditas.get(id, [])
		var novas := dele.filter(func(frase): return frase not in recentes)
		if not novas.is_empty():
			return Chars._nova(id, novas)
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
	l.append_array(Banco.REVIDES.get(id, []))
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


const CADERNO := "Conversas com os bichos.txt"
static var _linhas := {}         # por pessoa (0 = eu): a fala à espera da resposta do bicho

static func caderno() -> String:
	return Settings.fotos.base().path_join(CADERNO)


## Caderno para criar respostas novas: só com a opção ligada, só texto, só neste PC.
## Uma linha por fala; a resposta entra na mesma linha. "FALTOU RESPOSTA" = falou com um bicho e nenhum assunto combinou.
## As falas dos amigos só chegam se cada um ligar "Mandar minhas falas para quem hospeda" no PC dele.
static func anota(cena: Node, texto: String, e: Array, de := 0, nome := "Você") -> void:
	if not Settings.anota_papo or "pavio" in str(cena.scene_file_path):
		return
	var l := {"texto": texto, "assunto": str(e[0]), "chamou": str(e[1]), "nome": nome}
	if e.size() > 4:   # nenhum bicho entrou na conversa
		l["solta"] = true
	_linhas[de] = l
	Net.after(cena, 2.5, func(): _escreve(l))


static func anota_resposta(bicho: String, r: String, de := 0) -> void:
	var l: Dictionary = _linhas.get(de, {})
	if not l.is_empty():
		l["bicho"] = bicho
		l["resposta"] = r
		_escreve(l)


## Fala de um amigo que ligou o envio: [texto, assunto, bicho chamado, "1" se foi conversa solta].
static func anota_amigo(cena: Node, d: Array, de: int) -> void:
	if d.size() != 4 or not d.all(func(x): return x is String):
		return
	var limpo := func(t: String, n: int) -> String: return t.replace("\n", " ").replace("\r", " ").replace("|", " ").left(n).strip_edges()
	var nome: String = limpo.call(str(Net.nomes.get(de, "")), 24)
	var e := [limpo.call(d[1], 20), limpo.call(d[2], 60)]
	if d[3] == "1":
		e = [e[0], e[1], false, "", true]
	anota(cena, limpo.call(d[0], 400), e, de, nome if nome != "" else "Amigo")


static func _escreve(l: Dictionary) -> void:
	if l.has("feito") or not Settings.anota_papo:
		return
	l["feito"] = true
	for de in _linhas.keys():
		if is_same(_linhas[de], l):
			_linhas.erase(de)
	var arq := caderno()
	DirAccess.make_dir_recursive_absolute(arq.get_base_dir())
	var novo := not FileAccess.file_exists(arq)
	var f := FileAccess.open(arq, FileAccess.WRITE if novo else FileAccess.READ_WRITE)
	if f == null or f.get_length() > 2000000:
		return
	f.seek_end()
	var d := Time.get_datetime_dict_from_system()
	var t := "%02d/%02d/%d %02d:%02d | %s: %s" % [d.day, d.month, d.year, d.hour, d.minute, l.nome, l.texto]
	if l.has("resposta"):
		t += " | %s: %s" % [Chars.by_id(l.bicho).name, l.resposta]
	t += " | " + ("conversa solta" if l.has("solta") else "assunto: chamou" if l.assunto == "" and str(l.chamou) != "" and str(l.texto).split(" ", false).size() <= 2 else "FALTOU RESPOSTA" if l.assunto == "" else "assunto: " + str(l.assunto))
	f.store_line(t)


## Liga a conversa numa cena. bichos = func(de_quem) -> Array de [referência, id do bicho] (o primeiro é o preferido);
## falar = func(referência, reação, texto), chamada no host ou no jogo solo.
static func liga(cena: Node, bichos: Callable, falar: Callable) -> void:
	_papo.clear()
	_meu = 0.0
	var trata := func(assunto: String, quem: String, como: String, de: int):
		var agora := Time.get_ticks_msec() / 1000.0
		var lista: Array = bichos.call(de)
		if lista.is_empty():
			return
		var ids := lista.map(func(b): return str(b[1]))
		var meu: Array = _papo.get(de, ["", 0.0])
		var conversando: bool = agora < float(meu[1]) and str(meu[0]) in ids   # o assunto continua com o mesmo bicho
		if como == "mais" and assunto == "" and quem == "":
			assunto = continuacao(meu, agora, ids)
			if assunto == "":
				return
		if conversando and (quem == "" or str(meu[0]) in quem.split(",")):   # (o mesmo apelido serve para vários: é aquele com quem já falava)
			quem = meu[0]
		if assunto in Banco.ORDENS and cena.has_method("ordem"):   # pedido: cumpre na hora
			var fez: String = cena.ordem(lista, quem, assunto, de)
			if assunto == "solta":
				_papo.erase(de)
			elif fez != "":
				_papo[de] = [fez, agora + PAPO]
			return
		var nomes := quem.split(",", false)
		var alvo: Array = lista[0]
		var achou := false
		for b in lista:
			if not achou and str(b[1]) in nomes:
				alvo = b
				achou = true
		var sozinho := Net.mode == Net.Mode.SOLO
		if not achou and quem != "" and conversando:   # "seu burro!" para o macaco com quem estava falando
			alvo = lista[ids.find(str(meu[0]))]
			if assunto == "" and como == "xingo":
				assunto = "xinga"
				achou = true
		if not achou and quem != "" and assunto == "":   # chamou quem não está aqui
			if como == "comum" or not sozinho:
				return
			assunto = "xinga" if como == "xingo" else "ausente"
		if agora < _proxima - (1.6 if achou else 0.0):
			return
		if not sozinho and not achou and randf() > 0.6:
			return   # entre amigos eles não se metem em tudo
		if assunto == "":
			assunto = "hein" if conversando and como == "segue" else "chamou" if achou else "hein"
		_proxima = agora + (2.2 if sozinho else 5.0)
		if assunto == "tchau":
			_papo.erase(de)
		elif achou or sozinho:
			_papo[de] = [str(alvo[1]), agora + PAPO, assunto]
		if cena.has_method("atende"):   # para, vira e escuta
			cena.atende(alvo[0], de)
		Net.after(cena, randf_range(0.25, 0.6), func():
			var r := resposta(str(alvo[1]), assunto)
			anota_resposta(str(alvo[1]), r, de)
			falar.call(alvo[0], reacao(assunto), r))
	Net.hook(cena, Settings.ouvido.ouvi, func(texto: String):
		if pausa or not Settings.bichos_ouvem or eco(texto, preload("res://scripts/fala.gd").ditas):
			return
		var e := entende(texto)
		var agora := Time.get_ticks_msec() / 1000.0
		var solo := Net.mode == Net.Mode.SOLO
		var conta := func(l: Array):   # tudo o que foi entendido vai para o caderno (e para o de quem hospeda, se eu deixei)
			anota(cena, texto, l)
			if Net.is_client() and Settings.manda_papo and not "pavio" in str(cena.scene_file_path):
				Net.lobby_event_send("papo", [texto.left(400), str(l[0]), str(l[1]), "1" if l.size() > 4 else ""])
		if e[3] == "mais":
			if agora >= _meu:
				return
			_meu = agora + PAPO
		elif e[0] == "" and e[1] == "":
			if agora < _meu and e[2] and (solo or randf() < 0.35):
				e[3] = "segue"   # no meio da conversa, mas ele não entendeu
			elif not solo or not e[2] or randf() > 0.4:
				conta.call([e[0], e[1], e[2], e[3], true])
				return   # papo entre amigos: os bichos só entram quando entendem ou são chamados
		conta.call(e)
		if e[1] != "" or agora < _meu and e[0] != "" or solo and e[0] != "":
			_meu = agora + PAPO
		if Net.is_client():
			Net.lobby_event_send("ouvi", [e[0], e[1], e[3]])
		else:
			trata.call(e[0], e[1], e[3], 0))
	Net.hook(cena, Net.lobby_event, func(kind: String, data: Array, de: int):
		if kind == "papo" and Net.is_host():
			anota_amigo(cena, data, de)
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
