## Levantar da cadeira no meio da partida: andar pela sala, pegar uma bebida no carrinho, pôr no porta-copo da mesa e ir bebendo.
## A cadeira fica guardada. Quando chega a sua vez, um aviso chama de volta (e, online, vale o relógio que já existia).
## Serve para poker, blackjack, roleta, Cartada, dominó e Donos da Praça: quem liga é o mesa_viva.gd. Lugar de cada um: Net.anda.
## Teclas (grupo "mesa"): T levanta e senta, E dá um gole. Andando: W A S D, Shift corre, F pega ou senta, clique dá um gole.
extends Node

const Teclas := preload("res://scripts/teclas.gd")
const Toon := preload("res://scripts/toon.gd")
const Chars := preload("res://scripts/characters.gd")
const Bebida := preload("res://scripts/bebida.gd")
const Moveis := preload("res://scripts/moveis.gd")
const Passos := preload("res://scripts/passos.gd")
const Sfx := preload("res://scripts/sfx.gd")
const UITheme := preload("res://scripts/ui/ui_theme.gd")
const Hud := preload("res://scripts/ui/hud.gd")

const ANDA := 2.2
const CORRE := 3.9
const SALA := 4.62
const CORPO := 0.3
const CARRINHO := Vector3(4.42, 0, 2.35)
const VOLTA := 1.15               # a que distância da cadeira dá para sentar
## Móveis da sala (sala.gd): centro e raio.
const MOVEIS := [[Vector3(-4.45, 0, -0.62), 0.5], [Vector3(-4.45, 0, 0.0), 0.5], [Vector3(-4.45, 0, 0.62), 0.5], [Vector3(4.35, 0, -0.9), 0.5], [Vector3(4.45, 0, 0.2), 0.25],
	[Vector3(-4.3, 0, -4.2), 0.42], [Vector3(4.3, 0, 4.2), 0.42], [Vector3(-4.3, 0, 4.2), 0.42], [Vector3(4.42, 0, 2.05), 0.4], [Vector3(4.42, 0, 2.65), 0.4]]

static var _atual: Node

var m: Node                      # a cena da mesa
var raiz: Node3D                 # tudo o que é 3D fica no mundo da mesa (o do poker tem tela própria)
var de_pe := false
var pos := Vector3.ZERO
var yaw := 0.0
var pitch := 0.0
var vel := 0.0
var terceira := false
var boneco: Node3D
var cam: Camera3D
var garrafas: Array = []         # as do carrinho: nós com meta "tipo"
var na_mao := -1                 # garrafa que eu carrego (tipo; -1 = nada)
var goles := 0
var copos := {}                  # cadeira → {tipo, no} no porta-copo
var outros := {}                 # cadeira → {boneco, pos, yaw, t, tipo}
var teste := {}                  # teste: {"anda": Vector2}
var _mira: Control
var _dica: Label
var _aviso: Label
var _envia := 0.0
var _gole_cd := 0.0
var _avisei := false
var _juke := Vector3.INF
var _olho := 0.0                 # altura dos olhos, já suavizada
var _tonto := Vector3.ZERO       # bêbado: demora para arrancar e parar


static func serve(cena: Node) -> bool:
	return cena.get("toons") is Array and cena.get("seat_nodes") is Array and not cena.name.to_lower().begins_with("pavio") and not "chambers" in cena


static func liga(cena: Node) -> void:
	if not serve(cena):
		return
	var n: Node = load("res://scripts/levanta.gd").new()
	n.m = cena
	_atual = n
	cena.add_child.call_deferred(n)


static func botao() -> Button:
	return UITheme.botao_icone("person-simple-walk", "Levantar da cadeira (T)\nA cadeira fica guardada", func():
		if is_instance_valid(_atual):
			_atual.troca())


## Quem está de pé agora (as cartas dele ficam deitadas na mesa).
static func em_pe(cena: Node, cadeira: int) -> bool:
	if not is_instance_valid(_atual) or _atual.m != cena:
		return false
	return _atual.de_pe if cadeira == int(cena.my_seat) else _atual.outros.has(cadeira)


## O boneco que anda, de quem está de pé (null = está sentado).
static func boneco_de(cena: Node, cadeira: int) -> Node3D:
	if not is_instance_valid(_atual) or _atual.m != cena:
		return null
	if cadeira == int(cena.my_seat):
		return _atual.boneco if _atual.de_pe else null
	return _atual.outros[cadeira].boneco if _atual.outros.has(cadeira) else null


# ---------------------------------------------------------------- montagem

func _ready() -> void:
	process_priority = 5
	raiz = Node3D.new()
	m.world.add_child(raiz)
	cam = Camera3D.new()
	cam.fov = 74
	cam.near = 0.03
	raiz.add_child(cam)
	Bebida.tela(m.world)   # a tontura vale aqui também
	var c := Moveis.model("carrinho_bar")
	c.position = CARRINHO
	c.rotation.y = -PI / 2
	raiz.add_child(c)
	var k := 0
	for alto in [0.812, 0.322]:   # as dez garrafas, cada uma no seu lugar
		for i in 5:
			var g := Bebida.garrafa([0, 3, 4, 5, 9, 1, 2, 10, 8, 7][k])
			g.position = Vector3(-0.33 + i * 0.165, alto, 0.02 + 0.05 * (1 if i % 2 == 0 else -1))
			g.rotation.y = i * 1.3
			g.scale = Vector3.ONE * 1.1
			c.add_child(g)
			garrafas.append(g)
			k += 1
	for j: Node in m.world.get_children():
		if j.get_script() != null and str(j.get_script().resource_path).ends_with("jukebox.gd"):
			_juke = (j as Node3D).position * Vector3(1, 0, 1)
	var layer := CanvasLayer.new()
	add_child(layer)
	_mira = Control.new()
	_mira.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_mira.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_mira.draw.connect(func():
		_mira.draw_circle(Vector2.ZERO, 4.0, Color(0, 0, 0, 0.5))
		_mira.draw_circle(Vector2.ZERO, 2.4, Color(1, 0.96, 0.85)))
	layer.add_child(_mira)
	_dica = Hud.texto("", 17)
	_dica.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	_dica.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_dica.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_dica.position.y += 36
	_dica.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_dica)
	_aviso = Hud.texto("", 26)
	_aviso.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
	_aviso.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_aviso.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_aviso.position.y = 128
	_aviso.add_theme_color_override("font_color", UITheme.GOLD)
	_aviso.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_aviso)
	_mostra(false)
	Net.hook(self, Net.anda, _chegou_lugar)
	Net.hook(self, Net.anda_de, func(id: int, d: PackedFloat32Array):
		if m.peer_seat.has(id):
			var s := int(m.peer_seat[id])
			_chegou_lugar(s, d)
			Net.manda_anda(s, d))
	Net.hook(self, Net.lobby_event, _evento)


func _exit_tree() -> void:
	if de_pe:
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func _mostra(sim: bool) -> void:
	_mira.visible = sim
	_dica.visible = sim
	_aviso.visible = false


## Índice do boneco e do lugar de uma cadeira (o poker e o dominó giram a mesa para eu ficar sempre embaixo).
func _i(s: int) -> int:
	return m._v(s) if m.has_method("_v") else s


func _lugar(s: int) -> Node3D:
	return m.seat_nodes[_i(s)]


func _sentado(s: int) -> Node3D:
	return m.toons[_i(s)]


# ---------------------------------------------------------------- levantar e sentar

func troca() -> void:
	if de_pe:
		senta()
	else:
		levanta()


func levanta() -> void:
	var s := int(m.my_seat)
	if de_pe or s < 0 or _sentado(s) == null or m.state.is_empty() or m.state.get("lobby", false):
		return
	de_pe = true
	_avisei = false
	get_viewport().gui_release_focus()   # um campo de texto com o foco prendia o teclado e o mouse
	var l := _lugar(s)
	pos = livre(l.global_transform * Vector3(0.62, 0, 0.35))
	yaw = l.global_rotation.y
	pitch = -0.15
	boneco = _novo_boneco(s, 2)
	_olho = 0.0
	_tonto = Vector3.ZERO
	_sentado(s).visible = false
	if copos.has(s):   # leva a bebida junto
		na_mao = int(copos[s].tipo)
		_tira_copo(s)
		Net.lobby_event_send("copo", [s, -1])
		_na_mao(boneco, na_mao)
	cam.current = true
	_mostra(true)
	_som("cadeira", pos, -10.0)
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	_manda()


func senta() -> void:
	if not de_pe:
		return
	var s := int(m.my_seat)
	de_pe = false
	vel = 0.0
	if boneco != null:
		boneco.queue_free()
	boneco = null
	if _sentado(s) != null:
		_sentado(s).visible = true
	if na_mao >= 0:
		_poe_copo(s, na_mao)
		Net.lobby_event_send("copo", [s, na_mao])
		na_mao = -1
	_mostra(false)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if m.has_method("_liga_camera"):
		m._liga_camera()
	elif m.get("third_person"):
		m.orbit.camera.current = true
	else:
		m.camera.current = true
	_manda()


func _novo_boneco(s: int, camada: int) -> Node3D:
	var t: Node3D = Toon.new()
	t.standing = true
	t.para_ao_andar = true
	raiz.add_child(t)
	t.setup(Chars.by_id(str(m.looks[s])), camada)
	t.set_meta("key", str(m.looks[s]))
	Passos.liga(t, func(p: Vector3): return "tapete" if Vector2(p.x, p.z).length() < 2.4 else "madeira", Callable(), -5.0 if camada == 2 else 0.0)
	t.scale = Vector3.ONE * 1.12   # os da mesa são sentados: de pé ele fica da altura certa para a mesa
	if t.face_quad != null:
		t.face_quad.material_override = Settings.rosto_mat(null if s == int(m.my_seat) else m.faces.get(s, PackedByteArray()))
	return t


## Tira o ponto de dentro da mesa, das cadeiras, dos móveis e das paredes.
func livre(p: Vector3) -> Vector3:
	p.y = 0
	var me: Dictionary = {}
	for t in m.toons:
		if t != null and not t.mesa.is_empty():
			me = t.mesa
			break
	for _k in 3:
		if not me.is_empty():
			var a: float = float(me.a) + 0.12 + CORPO
			var b: float = float(me.b) + 0.12 + CORPO
			if me.get("quadrada", false):
				if absf(p.x) < a and absf(p.z) < b:
					if a - absf(p.x) < b - absf(p.z):
						p.x = a * (1.0 if p.x >= 0 else -1.0)
					else:
						p.z = b * (1.0 if p.z >= 0 else -1.0)
			else:
				var q := Vector2(p.x / a, p.z / b)
				if q.length() < 1.0:
					q = q.normalized() if q.length() > 0.01 else Vector2.DOWN
					p = Vector3(q.x * a, 0, q.y * b)
		for i in m.seat_nodes.size():
			p = _fora(p, m.seat_nodes[i].global_position + m.seat_nodes[i].global_basis.z * 0.03, 0.3 + CORPO)
		for mv in MOVEIS:
			p = _fora(p, mv[0], float(mv[1]) + CORPO)
		if _juke != Vector3.INF:
			p = _fora(p, _juke, 0.55 + CORPO)
		if m.get("dealer_toon") is Node3D:
			p = _fora(p, (m.dealer_toon as Node3D).global_position, 0.25 + CORPO)
		p.x = clampf(p.x, -SALA, SALA)
		p.z = clampf(p.z, -SALA, SALA)
	return p


static func _fora(p: Vector3, c: Vector3, r: float) -> Vector3:
	var d := Vector3(p.x - c.x, 0, p.z - c.z)
	if d.length() >= r:
		return p
	d = d.normalized() if d.length() > 0.001 else Vector3.BACK
	return Vector3(c.x + d.x * r, 0, c.z + d.z * r)


# ---------------------------------------------------------------- a minha vez

func minha_vez() -> bool:
	var st: Dictionary = m.state
	var s := int(m.my_seat)
	if st.is_empty() or st.get("lobby", false) or s < 0 or str(m.kinds[s]) == "bot":
		return false
	if st.has("street"):   # poker: to_act já é a cadeira
		return int(st.to_act) == s and not st.hand_over
	var gi: int = m.order.find(s)
	if gi < 0:
		return false
	var fase := str(st.get("phase", ""))
	if st.has("players") and gi < st.players.size() and st.players[gi] is Dictionary and fase == "bet":
		return str(st.players[gi].get("state", "")) == "bet" or st.players[gi].has("ready") and not st.players[gi].ready
	if st.get("round_over", false) or fase in ["over", "fim", "match_over", "round_over", "result", "spin", "dealer"]:
		return false
	return int(st.get("to_act", st.get("turn", -1))) == gi


# ---------------------------------------------------------------- quadro a quadro

func _process(delta: float) -> void:
	_gole_cd -= delta
	var s := int(m.my_seat)
	if de_pe and (m.state.is_empty() or m.state.get("lobby", false) or s < 0 or _sentado(s) == null):   # a partida acabou: volta para a cadeira
		senta()
	for id in outros.keys():
		_anda_outro(id, delta)
	for c in copos:   # a mesa pode ter trocado o boneco: o copo fica
		if str(m.kinds[c]) == "empty":
			_tira_copo(c)
			break
	var alto := Bebida.nivel()
	if s >= 0 and _sentado(s) != null:
		_sentado(s).bebado = alto
		if m.get("camera") is Camera3D:
			m.camera.rotation.z = _balanco(alto)
	if not de_pe:
		return
	boneco.bebado = alto
	_sentado(s).visible = false
	if str(boneco.get_meta("key")) != str(m.looks[s]):
		boneco.queue_free()
		boneco = _novo_boneco(s, 2)
		_na_mao(boneco, na_mao)
	var menu: bool = m.options.visible
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if menu else Input.MOUSE_MODE_CAPTURED
	_anda(delta, menu)
	boneco.mic_level = Settings.mic_level
	_camera()
	_textos(menu)
	_envia += delta
	if _envia > 0.08:
		_manda()


func _anda(delta: float, menu: bool) -> void:
	var dir: Vector2 = teste.get("anda", Vector2.ZERO)
	if not menu:
		for k in [[KEY_A, Vector2.LEFT], [KEY_D, Vector2.RIGHT], [KEY_W, Vector2.UP], [KEY_S, Vector2.DOWN]]:
			if Teclas.segura(k[0]):
				dir += k[1]
	dir = dir.limit_length(1.0)
	var antes := pos
	var alto := Bebida.nivel()
	var quer := Basis(Vector3.UP, yaw) * Vector3(dir.x, 0, dir.y) * (CORRE if Teclas.segura(KEY_SHIFT) or teste.has("corre") else ANDA)
	if alto > 0.05:   # bêbado: mais devagar e puxando para os lados, como no salão
		quer = quer.rotated(Vector3.UP, sin(Time.get_ticks_msec() / 620.0) * 0.75 * alto) * (1.0 - 0.5 * alto)
	_tonto = _tonto.lerp(quer, clampf(delta * lerpf(16.0, 2.2, alto), 0.0, 1.0))
	pos = livre(pos + _tonto * delta)
	vel = lerpf(vel, pos.distance_to(antes) / maxf(delta, 0.001), clampf(delta * 12.0, 0.0, 1.0))
	boneco.position = pos
	boneco.rotation.y = lerp_angle(boneco.rotation.y, yaw, clampf(delta * 14.0, 0.0, 1.0))
	boneco.walk_speed = vel if vel > 0.15 else 0.0


func _camera() -> void:
	var fora: bool = terceira or boneco.emote != "" or boneco.mole != null   # dançando, a câmera sai para você se ver
	boneco.olhos(not fora)
	cam.cull_mask = 0xFFFFF if fora else (0xFFFFF & ~2)
	cam.rotation = Vector3(pitch, yaw, _balanco(Bebida.nivel()))
	if boneco.emote == "" and boneco.mole == null:   # a altura dos olhos de cada bicho, sem o sobe e desce do passo
		var h: float = clampf(boneco.olhos_mundo().y + 0.05, 0.7, 1.5)
		_olho = h if _olho == 0.0 else lerpf(_olho, h, clampf(get_process_delta_time() * 3.0, 0.0, 1.0))
	var p := pos + Vector3(0, _olho, 0)
	if fora:
		p += cam.basis * Vector3(0.4, 0.2, 2.0)
		p = Vector3(clampf(p.x, -4.8, 4.8), clampf(p.y, 0.3, 3.0), clampf(p.z, -4.8, 4.8))
	cam.position = p


func _balanco(alto: float) -> float:
	var t := Time.get_ticks_msec() / 1000.0
	return (sin(t * 0.9) + sin(t * 1.7) * 0.4) * 0.09 * alto


func _textos(menu: bool) -> void:
	_mira.visible = not menu
	var t := ""
	var g := mirada()
	if g != null:
		t = "[F] %s" % Bebida.TIPOS[int(g.get_meta("tipo"))][0]
	elif perto_da_cadeira():
		t = "[F] Sentar"
	elif na_mao >= 0 and pos.distance_to(CARRINHO) < 1.5:
		t = "[F] Devolver a garrafa"
	_dica.text = Teclas.dica(t) if t != "" else ""
	_dica.visible = not menu
	var vez := minha_vez()
	if vez and not _avisei:
		var p := AudioStreamPlayer.new()
		p.stream = Sfx.get_sound("tinido")
		p.bus = "SFX"
		add_child(p)
		p.play()
		p.finished.connect(p.queue_free)
	_avisei = vez
	_aviso.visible = vez and not menu
	_aviso.text = Teclas.dica("Sua vez! [T] volta para a cadeira", "mesa")


func perto_da_cadeira() -> bool:
	return pos.distance_to(_lugar(int(m.my_seat)).global_position * Vector3(1, 0, 1)) < VOLTA


## A garrafa do carrinho que está no meio da tela.
func mirada() -> Node3D:
	if pos.distance_to(CARRINHO) > 1.7:
		return null
	var melhor: Node3D = null
	var menor := 0.13
	for g: Node3D in garrafas:
		if not g.visible:
			continue
		var d := g.global_position + Vector3(0, 0.12, 0) - cam.global_position
		var a := (-cam.global_basis.z).angle_to(d)
		if a < menor:
			menor = a
			melhor = g
	return melhor


func usa() -> void:
	var g := mirada()
	if g != null:
		na_mao = int(g.get_meta("tipo"))
		goles = Bebida.GOLES
		_na_mao(boneco, na_mao)
		_some(g)
		_som("tinido", CARRINHO + Vector3(0, 0.9, 0), -8.0)
		_manda()
	elif perto_da_cadeira():
		senta()
	elif na_mao >= 0 and pos.distance_to(CARRINHO) < 1.5:
		na_mao = -1
		_na_mao(boneco, -1)
		_som("tinido", CARRINHO + Vector3(0, 0.9, 0), -8.0)
		_manda()


func _some(g: Node3D) -> void:
	g.visible = false
	Net.after(self, 10.0, func(): g.visible = true)


## Põe (ou tira, com -1) a garrafa na mão direita de um boneco de pé.
func _na_mao(t: Node3D, k: int) -> void:
	if t.carry != null and is_instance_valid(t.carry):
		t.carry.queue_free()
	t.carry = null
	if k >= 0:
		var g := Bebida.garrafa(k)
		t.add_child(g)
		g.top_level = true
		t.carry = g
		t.carry_grip = 0.09


## Gole: em pé com a garrafa na mão, ou sentado pegando a do porta-copo.
func gole() -> void:
	var s := int(m.my_seat)
	var k := na_mao if de_pe else int(copos[s].tipo) if copos.has(s) else -1
	if k < 0 or _gole_cd > 0.0 or m.options.visible:
		return
	if goles <= 0:
		Net.toast("Acabou. Tem mais no carrinho.", 2.5, true)
		return
	_gole_cd = 1.7
	goles -= 1
	_bebe(s, k)
	Net.lobby_event_send("gole_mesa", [s])
	Net.after(self, 0.8, func(): Bebida.beber(k))


func _bebe(s: int, k: int) -> void:
	var t: Node3D = boneco if s == int(m.my_seat) and de_pe else outros[s].boneco if outros.has(s) else _sentado(s)
	if t == null:
		return
	if not t.standing:   # sentado: a garrafa sai do porta-copo, vai à boca e volta
		if not copos.has(s) or t.carry != null:
			return
		var no: Node3D = copos[s].no
		no.visible = false
		_na_mao(t, k)
		Net.after(self, 1.35, func():
			if is_instance_valid(t):
				_na_mao(t, -1)
			if is_instance_valid(no):
				no.visible = true
				_som("tinido", no.global_position, -14.0))
	t.gesto("beber", 1.2)
	Net.after(t, 1.1, func():
		if k == Bebida.PIMENTA:
			t.fogo()
		elif float(Bebida.TIPOS[k][1]) >= 0.2:
			t.react("shock")
		else:
			t.humor("feliz", 2.0))


# ---------------------------------------------------------------- porta-copo

## Lugar do porta-copo: na beirada da mesa, à direita de quem senta.
func lugar_do_copo(s: int) -> Vector3:
	var l := _lugar(s)
	var me: Dictionary = {}
	for t in m.toons:
		if t != null and not t.mesa.is_empty():
			me = t.mesa
			break
	var p: Vector3 = l.global_transform * Vector3(0.36, 0, -0.45)
	var a: float = float(me.a) - 0.1 - float(me.get("dentro", 0.0))
	var b: float = float(me.b) - 0.1 - float(me.get("dentro", 0.0))
	if me.get("quadrada", false):
		p = Vector3(clampf(p.x, -a, a), 0, clampf(p.z, -b, b))
	else:
		var q := Vector2(p.x / a, p.z / b).normalized()
		p = Vector3(q.x * a, 0, q.y * b)
	return p + Vector3(0, float(me.y), 0)


func _poe_copo(s: int, k: int) -> void:
	_tira_copo(s)
	var no := Node3D.new()
	raiz.add_child(no)
	no.position = lugar_do_copo(s)
	var aro := Moveis.model("porta_copo")
	raiz.add_child(aro)
	aro.position = no.position
	var g := Bebida.garrafa(k)
	g.scale = Vector3.ONE * 1.0
	g.position.y = 0.004
	g.rotation.y = _lugar(s).global_rotation.y
	no.add_child(g)
	copos[s] = {"tipo": k, "no": no, "aro": aro}
	_som("tinido", no.position, -12.0)


func _tira_copo(s: int) -> void:
	if copos.has(s):
		copos[s].no.queue_free()
		copos[s].aro.queue_free()
		copos.erase(s)


# ---------------------------------------------------------------- rede

func _manda() -> void:
	_envia = 0.0
	if Net.mode == Net.Mode.SOLO:
		return
	var d := PackedFloat32Array([pos.x, pos.z, yaw, vel, na_mao, 1.0 if de_pe else 0.0])
	if Net.is_client():
		Net.manda_anda(-1, d)
	else:
		Net.manda_anda(int(m.my_seat), d)


func _chegou_lugar(s: int, d: PackedFloat32Array) -> void:
	if s < 0 or s >= m.kinds.size() or s == int(m.my_seat) or d.size() != 6:
		return
	for v in d:
		if not is_finite(v):
			return
	if d[5] < 0.5:
		_sentou(s)
		return
	if m.state.is_empty() or _sentado(s) == null:
		return
	var p := Vector3(clampf(d[0], -SALA, SALA), 0, clampf(d[1], -SALA, SALA))
	if not outros.has(s):
		var t := _novo_boneco(s, 1)
		t.position = p
		t.rotation.y = d[2]
		var nome := Label3D.new()
		nome.text = str(m.names[s]) if m.get("names") is Array else str(m.state.players[s].name)
		nome.font_size = 56
		nome.pixel_size = 0.0012
		nome.outline_size = 14
		nome.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		nome.position.y = 1.75
		nome.add_to_group("nomes")
		t.add_child(nome)
		outros[s] = {"boneco": t, "tipo": -1}
	var o: Dictionary = outros[s]
	o["pos"] = p
	o["yaw"] = d[2]
	o["vel"] = clampf(d[3], 0.0, CORRE)
	o["ms"] = Time.get_ticks_msec()
	var k := clampi(int(d[4]), -1, Bebida.TIPOS.size() - 1)
	if k != int(o.tipo):
		o.tipo = k
		_na_mao(o.boneco, k)


func _anda_outro(s: int, delta: float) -> void:
	var o: Dictionary = outros[s]
	if Time.get_ticks_msec() - int(o.ms) > 3000 or str(m.kinds[s]) == "empty" or _sentado(s) == null:
		_sentou(s)
		return
	var t: Node3D = o.boneco
	_sentado(s).visible = false
	t.position = t.position.lerp(o.pos, clampf(delta * 12.0, 0.0, 1.0))
	t.rotation.y = lerp_angle(t.rotation.y, float(o.yaw), clampf(delta * 12.0, 0.0, 1.0))
	t.walk_speed = float(o.vel) if float(o.vel) > 0.15 else 0.0
	t.mic_level = m.voices[_i(s)].level


func _sentou(s: int) -> void:
	if outros.has(s):
		outros[s].boneco.queue_free()
		outros.erase(s)
	if s < m.kinds.size() and _sentado(s) != null:
		_sentado(s).visible = true


func _evento(kind: String, data: Array, de: int) -> void:
	if not kind in ["copo", "gole_mesa"] or data.is_empty() or not data[0] is int:
		return
	var s := int(data[0])
	if s < 0 or s >= m.kinds.size() or s == int(m.my_seat) or Net.is_host() and int(m.peer_seat.get(de, -1)) != s:
		return
	if kind == "copo" and data.size() == 2 and data[1] is int:
		if int(data[1]) < 0 or int(data[1]) >= Bebida.TIPOS.size():
			_tira_copo(s)
		else:
			_poe_copo(s, int(data[1]))
	elif kind == "gole_mesa":
		var k := int(outros[s].tipo) if outros.has(s) else int(copos[s].tipo) if copos.has(s) else -1
		if k >= 0:
			_bebe(s, k)


# ---------------------------------------------------------------- teclado e mouse

func _input(e: InputEvent) -> void:
	var foco := get_viewport().gui_get_focus_owner()
	if foco is LineEdit or foco is TextEdit or m.options.visible:
		return
	if de_pe and _roda_aberta():   # escolhendo gesto ou emote: o mouse é da roda
		return
	if e is InputEventKey:
		var k := Teclas.de(e, "mesa")
		if e.pressed and not e.echo and k == KEY_T:
			troca()
			get_viewport().set_input_as_handled()
			return
		if not de_pe:
			if e.pressed and not e.echo and k == KEY_E and copos.has(int(m.my_seat)) and not (m.get("orbit") != null and m.orbit.livre):
				gole()
				get_viewport().set_input_as_handled()
			return
		if e.keycode == KEY_ESCAPE:
			return
		if e.pressed and not e.echo:
			match Teclas.de(e):
				KEY_F: usa()
				KEY_V: terceira = not terceira
				KEY_E: gole()
		if not Teclas.de(e, "mesa") in [KEY_Q, KEY_B, KEY_N]:
			get_viewport().set_input_as_handled()   # andando, as letras não jogam (o A não vira all-in)
	elif de_pe and e is InputEventMouseMotion:
		var q: float = 0.002 + Settings.mouse_sensitivity * 0.008
		yaw = wrapf(yaw - e.relative.x * q, -PI, PI)
		pitch = clampf(pitch - e.relative.y * q * (-1.0 if Settings.invert_y else 1.0), -1.3, 1.1)
		get_viewport().set_input_as_handled()
	elif de_pe and e is InputEventMouseButton:
		if e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			gole()
		get_viewport().set_input_as_handled()


func _roda_aberta() -> bool:
	var g: Variant = load("res://scripts/gestos_mesa.gd")._atual
	return is_instance_valid(g) and (g.aberta or g.emotes.visible)


func _som(nome: String, onde: Vector3, db := -8.0) -> void:
	var s: AudioStream = Sfx.get_sound(nome)
	if s == null:
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = s
	p.volume_db = db
	p.bus = "SFX"
	raiz.add_child(p)
	p.position = onde
	p.play()
	p.finished.connect(p.queue_free)
