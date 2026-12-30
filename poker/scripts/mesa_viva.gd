## Entrar e sair de uma mesa que já está jogando, igual para dominó, blackjack, roleta, Cartada e sinuca (o poker já fazia isso):
##  - amigo que chega no meio pega o lugar de um bicho; com cadeira vaga, senta e entra na próxima rodada;
##  - mesa toda de gente: fica assistindo e senta sozinho quando vagar;
##  - entre uma rodada e outra um bicho pode chegar ou ir embora;
##  - "assistir": um bicho joga por você até você voltar.
## "m" é a cena da mesa (…_main.gd), que tem kinds, names, looks, faces, order, game e peer_seat.
extends RefCounted

const Chars := preload("res://scripts/characters.gd")
const UITheme := preload("res://scripts/ui/ui_theme.gd")
const Levanta := preload("res://scripts/levanta.gd")
const CHEGA := 0.3    # chance de um bicho chegar entre as rodadas
const VAI := 0.1      # chance de um bicho ir embora

static var _atual: Node


static func liga(m: Node) -> void:
	_atual = m
	Levanta.liga(m)
	m.set_meta("vendo", {})      # id → [nome, rosto, visual]: quem só assiste
	m.set_meta("ausentes", [])   # cadeiras de gente com um bicho jogando no lugar
	if Net.is_client() and int(m.my_seat) < 0:
		Net.toast("A mesa está cheia: você está assistindo e senta assim que vagar.\nArraste o mouse para girar a câmera.", 6.0)
		if "use_orbit" in m:
			m.use_orbit = true
		elif not m.third_person:
			m._toggle_view()


static func vendo(m: Node) -> Dictionary:
	return m.get_meta("vendo", {})


static func ausentes(m: Node) -> Array:
	return m.get_meta("ausentes", [])


## Manda o estado para quem só assiste (sem as cartas de ninguém).
static func mostra(m: Node) -> void:
	if vendo(m).is_empty():
		return
	var s: Dictionary = m._snap_for(-1) if m.has_method("_snap_for") else m._snap()
	for id in vendo(m):
		Net.send_state(id, s)


static func _bicho(m: Node) -> int:   # cadeira de um bicho de verdade (não a de alguém que saiu para o lado)
	var l: Array = []
	for s in m.kinds.size():
		if m.kinds[s] == "bot" and not Net.reservado(s) and not ausentes(m).has(s) and (m.game == null or m.order.has(s)):
			l.append(s)
	return -1 if l.is_empty() else int(l[-1])


static func chega(m: Node, id: int, pname: String, face_png: PackedByteArray, look: String) -> void:
	vendo(m).erase(id)
	var s: int = m._free_seat()
	var back: Variant = Net.take_seat(id, pname)   # caiu no meio da partida e voltou: a cadeira era dele
	if m.game != null and back != null and m.kinds[int(back)] == "bot":
		s = int(back)
	elif m.game != null:   # partida rolando: melhor pegar as cartas de um bicho do que esperar a próxima
		var b := _bicho(m)
		s = b if b != -1 else s
	elif s == -1:
		s = _bicho(m)
	if s == -1:
		vendo(m)[id] = [pname, face_png, look]
		Net.send_welcome(id, -1)
		m._after_change()
		return
	var nome := pname if pname != "" else "Amigo"
	ausentes(m).erase(s)
	m.kinds[s] = "peer"
	m.names[s] = nome
	m.looks[s] = look
	m.faces[s] = face_png
	m.peer_seat[id] = s
	if "wallets" in m:   # ele traz as próprias fichas
		m.wallets.erase(s)
		m.confirmed.erase(s)
	if m.game != null and m.order.has(s):
		_nome(m, m.order.find(s), nome)
	Net.send_welcome(id, s)
	Net.broadcast_faces(m.faces)
	m._after_change()


static func _nome(m: Node, gi: int, nome: String) -> void:
	if "names" in m.game:
		m.game.names[gi] = nome
	else:
		m.game.players[gi].name = nome


## Alguém saiu: quem estava só assistindo há mais tempo ganha o lugar (a mesa dele recarrega já sentado).
static func vagou(m: Node) -> void:
	for id in vendo(m).keys():
		if m._free_seat() == -1 and _bicho(m) == -1:
			return
		vendo(m).erase(id)
		Net.rechama(id)
		return


## Antes de cada rodada nova: entra quem estava esperando e, às vezes, um bicho chega ou vai embora.
static func entre_rodadas(m: Node, com_bichos := true) -> void:
	if com_bichos:
		var n: int = 0
		for s in m.kinds.size():
			n += 1 if m.kinds[s] == "bot" and not Net.reservado(s) and not ausentes(m).has(s) else 0
		var vaga: int = m._free_seat()
		if n > 0 and vaga != -1 and randf() < CHEGA:
			senta_bicho(m, vaga)
		elif n > 1 and m.order.size() > 2 and randf() < VAI:
			levanta_bicho(m, _bicho(m))
	for s in m.kinds.size():
		if m.kinds[s] != "empty" and not m.order.has(s):
			_poe(m, s)


## Um jogador está com o personagem de um bicho da mesa: o bicho vira outro que ninguém está usando. (O host chama a cada mudança da mesa.)
static func sem_repetir(m: Node) -> void:
	if Net.is_client():
		return
	var gente: Array = []
	for s in m.kinds.size():
		if m.kinds[s] in ["you", "peer"]:
			gente.append(str(m.looks[s]).get_slice("#", 0))
	for s in m.kinds.size():
		if m.kinds[s] != "bot" or not str(m.looks[s]).get_slice("#", 0) in gente:
			continue
		var c := Chars.sorteia_livre(m.looks, ["maca", "human", "gata"] if "dealer_toon" in m else ["human"])
		if c.is_empty():
			continue
		m.looks[s] = c.id
		if "table" in m and m.table != null and "players" in m.table:
			m.table.players[s].name = c.name
		elif "names" in m:
			m.names[s] = c.name
			if m.game != null and m.order.has(s):
				_nome(m, m.order.find(s), c.name)


static func senta_bicho(m: Node, s: int) -> bool:
	var ja := Chars.ids_de(m.looks)   # o visual de gente vem com a roupa junto (gata#...): compara só o bicho
	var livres: Array = Chars.LIST.filter(func(c): return not c.id in ja and c.id != "maca")
	if livres.is_empty() or m.kinds[s] != "empty":
		return false
	var c: Dictionary = livres.pick_random()
	m.kinds[s] = "bot"
	m.names[s] = c.name
	m.looks[s] = c.id
	Net.after(m, 1.0, func():
		if m.kinds[s] == "bot":
			m._toon(s, "greet"))
	return true


static func levanta_bicho(m: Node, s: int) -> void:
	var gi: int = m.order.find(s)
	if s == -1 or gi == -1:
		return
	m.order.remove_at(gi)
	if "names" in m.game:
		m.game.names.remove_at(gi)
		m.game.teams.pop_back()
	else:
		m.game.players.remove_at(gi)
	if "_next_starter" in m.game and int(m.game._next_starter) >= gi:
		m.game._next_starter = -1 if int(m.game._next_starter) == gi else int(m.game._next_starter) - 1
	m.kinds[s] = "empty"
	m.names[s] = ""
	m.looks[s] = "human"


static func _poe(m: Node, s: int) -> void:   # na ordem das cadeiras
	var gi := 0
	while gi < m.order.size() and int(m.order[gi]) < s:
		gi += 1
	m.order.insert(gi, s)
	if "names" in m.game:
		m.game.names.insert(gi, m.names[s])
		m.game.teams = range(m.game.names.size()).map(func(i): return i % 2)
		return
	var p: Dictionary = m.game.players[0].duplicate(true)   # mesma ficha dos outros, zerada
	for k in p:
		if p[k] is Array or p[k] is Dictionary:
			p[k].clear()
		elif p[k] is int or p[k] is float:
			p[k] = 0
		elif p[k] is bool:
			p[k] = false
		else:
			p[k] = ""
	p.name = m.names[s]
	if p.has("chips"):
		p.chips = m.game.START_CHIPS
	m.game.players.insert(gi, p)
	if "_next_starter" in m.game and int(m.game._next_starter) >= gi:
		m.game._next_starter += 1


# ---------------------------------------------------------------- "um bicho joga por mim"

static func botao() -> Button:
	var b := _botao()
	b.ready.connect(func(): _par.call_deferred(b))   # do lado dele, o de levantar da cadeira
	return b


static func _par(b: Button) -> void:
	if is_instance_valid(b) and is_instance_valid(_atual) and Levanta.serve(_atual):
		b.add_sibling(Levanta.botao())


static func _botao() -> Button:
	return UITheme.botao_icone("monitor", "Assistir: um bicho joga por você\n(clique de novo para voltar)", func():
		if is_instance_valid(_atual):
			_clicou(_atual))


static func _clicou(m: Node) -> void:
	if int(m.my_seat) < 0:
		return
	if Net.is_client():
		Net.request_action("assistir", 0)
		return
	troca(m, m.my_seat)


static func troca(m: Node, s: int) -> void:
	var l := ausentes(m)
	if l.has(s):
		l.erase(s)
		m.kinds[s] = "peer" if m.peer_seat.values().has(s) else "you"
	else:
		l.append(s)
		m.kinds[s] = "bot"
	m._after_change()


## Aviso na tela de quem está sendo substituído (vem pelo estado, vale para host e amigos).
static func aviso(m: Node) -> void:
	var s: int = m.my_seat
	var fora: bool = s >= 0 and s < m.kinds.size() and m.kinds[s] == "bot"
	if fora != bool(m.get_meta("fora", false)):
		m.set_meta("fora", fora)
		Net.toast("Um bicho está jogando por você. Clique no olho para voltar." if fora else "Você voltou para a mesa.", 4.0)
