## Garçons do bar-restaurante. Sentou numa mesa do salão, [F] abre o cardápio; um bicho de paletó vem, anota, busca no balcão e serve
## na mesa. O que chega é uma coisa de verdade (coisas.gd): dá para comer, beber e jogar. Também servem os bichos sentados.
## Quem decide é o host; os amigos mandam o pedido e veem os garçons como os outros bichos (a bandeja vai no estado, ver lobby_npc.leva).
extends Node3D

const Sfx := preload("res://scripts/sfx.gd")
const Coisas := preload("res://scripts/coisas.gd")
const Falas := preload("res://scripts/falas.gd")
const Idioma := preload("res://scripts/idioma.gd")
const UITema := preload("res://scripts/ui/ui_theme.gd")
const MENU := ["chope", "taca_vinho", "coquetel", "copo_uisque", "copo_limonada", "xicara", "hamburguer", "batata_frita", "pizza", "coxinha", "pudim", "rosquinha"]
const QUANTOS := 0              # 0 = sem garçons por enquanto (pedido dele, 28/12); eram 2
const FARDA := "%s###borboleta##terno##branco#preto"
const PASSA := 170.0              # o que ninguém tocou é recolhido

var lobby: Node3D
var mesas: Array = []             # {c (centro no chão), y (tampo), r (onde põe o prato)}
var garcons: Array = []           # só no host: {n, fase, ped, t, alvo}
var fila: Array = []              # {k, pos (assento), npc ou null, de}
var painel: Control
var _t := 0.0
var _bichos := 14.0
var _servidos := {}               # id da coisa → segundos na mesa
static var _alturas := {}


func setup(l: Node3D) -> void:
	lobby = l
	lousa()


## Quem trabalha hoje: os visuais com paletó branco.
static func farda(id: String) -> String:
	return FARDA % id


func contrata(npcs: Array) -> void:
	for i in npcs.size():
		var n: Node3D = npcs[i]
		n.garcom = true
		garcons.append({"n": n, "fase": "livre", "ped": {}, "t": 0.0, "alvo": _posto(i), "posto": _posto(i), "parado": 0.0})
		n.leva(2)
		n.position = _posto(i) + Vector3(0, 0.05, 0)
		n._choose_intent()


func _posto(i: int) -> Vector3:
	return Vector3((lobby.BAR_AT.x + 2.7) * lobby.SET, 0, (lobby.BAR_AT.z + (3.4 if i % 2 == 0 else -3.4)) * lobby.SET)


func _balcao(i: int) -> Vector3:
	return Vector3((lobby.BAR_AT.x + 1.75) * lobby.SET, 0, (lobby.BAR_AT.z + (3.1 if i % 2 == 0 else -3.1)) * lobby.SET)


## A mesa em que este assento está ({} = não é do restaurante).
func mesa_de(p: Vector3) -> Dictionary:
	for m in mesas:
		if Vector2(m.c.x - p.x, m.c.z - p.z).length() < m.get("ate", 1.55):
			return m
	return {}


# ---------------------------------------------------------------- o jogador

func opcao() -> Dictionary:
	if QUANTOS == 0:
		return {}
	if lobby.my_seat.is_empty() or mesa_de(lobby.my_seat.pos).is_empty():
		return {}
	return {"hint": "[F] Cardápio", "act": abre}


func abre() -> void:
	if painel == null:
		painel = preload("res://scripts/ui/cardapio.gd").new()
		lobby.camada.add_child(painel)
		painel.monta(self)
	painel.abre()


func aberto() -> bool:
	return painel != null and painel.visible


func pede(k: int) -> void:
	if lobby.my_seat.is_empty():
		return
	var p: Vector3 = lobby.my_seat.pos
	lobby._play_at(Sfx.get_sound("campainha"), p + Vector3(0, 0.6, 0), 0.0, -10.0)
	if Net.is_client():
		Net.lobby_event_send("pede", [k, p.x, p.z])
	else:
		_entra(k, p, 1)


func evento(data: Array, de: int) -> void:
	if Net.is_host() and data.size() == 3 and lobby.remotes.has(de) and (data[1] is float or data[1] is int) and (data[2] is float or data[2] is int):
		for s in lobby.seats:
			if Vector2(s.pos.x - float(data[1]), s.pos.z - float(data[2])).length() < 0.2 and not mesa_de(s.pos).is_empty():
				_entra(int(data[0]), s.pos, de)
				return


func _entra(k: int, p: Vector3, de: int) -> void:
	if k < 0 or k >= MENU.size() or fila.filter(func(f): return f.de == de).size() >= 3:
		return
	fila.append({"k": k, "pos": p, "npc": null, "de": de})


# ---------------------------------------------------------------- o serviço (host)

func _process(delta: float) -> void:
	_t -= delta
	if _t > 0.0:
		return
	_t = 0.1
	_recolhe()
	if garcons.is_empty():   # mundo sem bichos: o pedido aparece na mesa
		if not fila.is_empty():
			fila[0]["espera"] = float(fila[0].get("espera", 1.2)) - 0.1
			if fila[0].espera <= 0.0:
				_poe_na_mesa(fila.pop_front())
		return
	_bichos -= 0.1
	if _bichos <= 0.0:   # um bicho sentado também pede
		_bichos = randf_range(16.0, 30.0)
		var com_sede: Array = lobby.npcs.filter(func(n): return not n.garcom and not n.down and n.toon.sitting and n.intent == "sentar" and n.toon.carry == null and not mesa_de(n.global_position).is_empty())
		if not com_sede.is_empty() and fila.size() < 2:
			var n: Node3D = com_sede.pick_random()
			n._stay = maxf(n._stay, 45.0)
			fila.append({"k": 0, "pos": n.global_position, "npc": n, "de": 0})
	for i in garcons.size():
		_trabalha(garcons[i], i)


func _recolhe() -> void:
	for id in _servidos.keys():
		_servidos[id] += 0.1
		var d: Dictionary = lobby.coisas.lista.get(id, {})
		if d.is_empty() or d.estado != "solta" or int(d.mordida) > 0:
			_servidos.erase(id)
		elif _servidos[id] > PASSA:
			_servidos.erase(id)
			lobby.coisas._some(d)
			lobby.coisas._avisa(["fim", id])


func _trabalha(g: Dictionary, i: int) -> void:
	var n: Node3D = g.n
	if n.down or n.intent != "garcom":   # caiu, fugiu do tiro ou está de papo: volta ao serviço depois
		return
	if g.ped.has("npc") and g.ped.npc != null and (not is_instance_valid(g.ped.npc) or not g.ped.npc.toon.sitting):
		g.ped = {}
		_vai(g, "livre", g.posto)
	if n.target.distance_to(g.alvo) > 0.05:
		n.target = g.alvo
		n._arrived = false
	if g.fase == "leva" and n.levando < 3:   # derrubaram a bandeja: busca de novo
		_vai(g, "busca", _balcao(i))
	g.t -= 0.1
	g.parado += 0.1
	if not n._arrived:
		if g.parado > 45.0:   # não achou caminho
			n.global_position = lobby.casa.solto(g.alvo)
			g.parado = 0.0
		return
	g.parado = 0.0
	match str(g.fase):
		"livre":
			n.face_to = n.global_position + Vector3(3, 0, 0)
			n.leva(2)
			if not fila.is_empty():
				g.ped = fila.pop_front()
				_vai(g, "anota", _lado(g.ped.pos))
		"anota":
			if g.t < -50.0:
				g.t = 1.7
				n.face_to = g.ped.pos
				n.say(n._papo(Falas.GARCOM_ANOTA), 1.7)
				_fala(n, 0)
				n.toon.react("call")
			elif g.t <= 0.0:
				n.leva(2)
				_vai(g, "busca", _balcao(i))
		"busca":
			if g.t < -50.0:
				g.t = 1.6
				n.face_to = n.global_position + Vector3(-2, 0, 0)
				lobby._play_at(Sfx.get_sound("tinido"), n.global_position + Vector3(-0.6, 1.0, 0), 0.6, -8.0)
			elif g.t <= 0.0:
				n.leva(3 + int(g.ped.k))
				_vai(g, "leva", _lado(g.ped.pos))
		"leva":
			if g.t < -50.0:
				g.t = 0.7
				n.face_to = mesa_de(g.ped.pos).get("c", g.ped.pos)   # de frente para a mesa: a bandeja não passa na cara de ninguém
			elif g.t <= 0.0:
				_serve(g)
				n.say(n._papo(Falas.GARCOM_SERVE), 1.6)
				_fala(n, 1)
				g.ped = {}
				g.fase = "volta"
				g.t = 1.6
		"volta":
			if g.t <= 0.0:
				_vai(g, "livre", g.posto)


func _vai(g: Dictionary, fase: String, alvo: Vector3) -> void:
	g.fase = fase
	g.alvo = lobby.casa.solto(alvo)
	g.alvo.y = 0.0
	g.t = -100.0
	g.n.target = g.alvo
	g.n._arrived = false
	g.n.face_to = Vector3.INF


## Ao lado de quem pediu, entre uma cadeira e outra.
func _lado(p: Vector3) -> Vector3:
	var m := mesa_de(p)
	if m.is_empty():
		return p
	var d := Vector3(p.x - m.c.x, 0, p.z - m.c.z).normalized()
	var melhor := p
	var nota := INF
	for s in [-1.0, 1.0]:
		for a in [0.7, 0.8]:
			var q: Vector3 = m.c + d.rotated(Vector3.UP, s * a) * 1.36
			var livre: Vector3 = lobby.casa.solto(q)
			var direita := Vector3(q.x - m.c.x, 0, q.z - m.c.z).cross(Vector3.UP) * -1.0   # a mão da bandeja, virado para a mesa
			var v := (0.6 if direita.dot(d) > 0.0 else 0.0) + livre.distance_to(q) * 3.0 + livre.distance_to(garcons[0].n.global_position) * 0.05
			if v < nota:
				nota = v
				melhor = livre
	return melhor


## Põe na mesa, na frente do cliente, num lugar vago.
func _serve(g: Dictionary) -> void:
	var n: Node3D = g.n
	n.leva(2)
	n.toon.react("call")
	if g.ped.npc != null:
		g.ped.npc.leva(1)
		g.ped.npc._stay = maxf(g.ped.npc._stay, 25.0)
		lobby._play_at(Sfx.get_sound("tinido"), g.ped.pos + Vector3(0, 0.8, 0), 0.5, -10.0)
		return
	_poe_na_mesa(g.ped)


func _poe_na_mesa(ped: Dictionary) -> void:
	var tipo: String = MENU[ped.k]
	var em := vaga(ped.pos, tipo)
	if em == Vector3.INF:
		return
	var id: String = lobby.coisas.serve(tipo, em, atan2(ped.pos.x - em.x, ped.pos.z - em.z))
	_servidos[id] = 0.0


func vaga(p: Vector3, tipo: String) -> Vector3:
	var m := mesa_de(p)
	if m.is_empty():
		return Vector3.INF
	var d := Vector3(p.x - m.c.x, 0, p.z - m.c.z).normalized()
	var melhor: Vector3 = m.c + d * m.r
	for a in [0.32, -0.32, 0.0, 0.62, -0.62]:
		var q: Vector3 = m.c + d.rotated(Vector3.UP, a) * m.r
		var livre := true
		for id in lobby.coisas.lista:
			var c: Dictionary = lobby.coisas.lista[id]
			if c.estado in ["casa", "solta"] and Vector2(c.corpo.global_position.x - q.x, c.corpo.global_position.z - q.z).length() < 0.115:
				livre = false
				break
		if livre:
			melhor = q
			break
	return melhor + Vector3(0, m.y - pe(tipo), 0)


## Altura da base do modelo (a origem fica no meio dele).
static func pe(tipo: String) -> float:
	if not _alturas.has(tipo):
		var n: Node3D = Coisas.modelo(tipo)
		var y := 0.0
		for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
			y = minf(y, (mi.transform * mi.get_aabb()).position.y)
		n.free()
		_alturas[tipo] = y
	return _alturas[tipo]


## A mesma fala nos PCs dos amigos: [garçom, 0 = anotou, 1 = serviu].
func _fala(n: Node3D, qual: int) -> void:
	Net.lobby_event_send("garcom", [lobby.npcs.find(n), qual])


func recebe_fala(data: Array) -> void:
	if Net.is_client() and data.size() == 2 and int(data[0]) >= 0 and int(data[0]) < lobby.npcs.size():
		var n: Node3D = lobby.npcs[int(data[0])]
		n.say(n._papo(Falas.GARCOM_SERVE if int(data[1]) == 1 else Falas.GARCOM_ANOTA), 1.7)


# ---------------------------------------------------------------- bandeja e lousa

## A bandeja na palma da mão, com o que for (k = -1: vazia).
static func bandeja(k: int) -> Node3D:
	var n := Node3D.new()
	var b: Node3D = preload("res://scripts/brinquedos.gd").model("rest_bandeja")
	n.add_child(b)
	if k >= 0 and k < MENU.size():
		var c: Node3D = Coisas.modelo(MENU[k])
		c.position.y = 0.0075 - pe(MENU[k])
		n.add_child(c)
	n.set_meta("pega", {"formas": [[Vector3(-0.14, 0.006, 0), Vector3(0.14, 0.006, 0), 0.006], [Vector3(0, 0.006, -0.14), Vector3(0, 0.006, 0.14), 0.006], [Vector3(-0.1, 0.006, -0.1), Vector3(0.1, 0.006, 0.1), 0.006],
		[Vector3(-0.1, 0.006, 0.1), Vector3(0.1, 0.006, -0.1), 0.006]], "jeito": "bandeja", "pose": [-0.12, 0.0, -0.1, 0.0, -0.12, 0.0, -0.45, 0.0, 0.1], "folga": 0.012})
	return n


## Cavalete com o cardápio escrito a giz, entre o balcão e as mesas.
func lousa() -> void:
	var em := Vector3(-8.0, 0, -5.9)
	var n: Node3D = preload("res://scripts/brinquedos.gd").model("rest_lousa")
	n.position = em
	n.rotation.y = 0.5
	add_child(n)
	lobby.casa.parede_fis(self, Vector3(0.6, 1.1, 0.5), em + Vector3(0, 0.55, 0), 0.5)
	for lado in [0.0, PI]:
		var g := Node3D.new()
		g.rotation.y = lado
		n.add_child(g)
		var linhas := ["CARDÁPIO"] + MENU.map(func(t): return Coisas.TIPOS[t][0])
		for i in linhas.size():
			var t := Label3D.new()
			t.text = Idioma.t(linhas[i])
			t.font = UITema.title_font()
			t.font_size = 48
			t.pixel_size = 0.0014 if i == 0 else 0.00085
			t.modulate = Color(1, 0.85, 0.45) if i == 0 else Color(0.93, 0.93, 0.88)
			t.outline_size = 0
			t.shaded = true
			var y := 0.97 - (0.0 if i == 0 else 0.03 + i * 0.0485)
			t.position = Vector3(0, y, 0.15 + (0.65 - y) * 0.23)
			t.rotation.x = -0.227
			g.add_child(t)
