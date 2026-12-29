## Segurar B: os emotes do salão, em cima da cadeira ("emo:<nome>"; quem joga se vê num espelhinho no canto).
## Gestos com a mão nos jogos de mesa: segure Q (ou clique na mãozinha), escolha e solte. Quem estava embaixo do mouse é o alvo:
## ele fica sabendo e, se for bicho, responde. O host confere e manda para todos ("mao:<gesto>:<alvo>" pelo Net.toon_event).
extends Control
const Teclas := preload("res://scripts/teclas.gd")

const Falas := preload("res://scripts/falas.gd")
const UITheme := preload("res://scripts/ui/ui_theme.gd")
const RodaEmotes := preload("res://scripts/roda_emotes.gd")
const LISTA := [["joinha", "Joinha"], ["ok", "Perfeito"], ["paz", "Paz e amor"], ["rock", "Rock"], ["beijo", "Mandar beijo"], ["vem", "Vem cá"], ["apontar", "Apontar"], ["dinheiro", "Dinheiro"],
	["xiu", "Silêncio"], ["para", "Pode parar"], ["pirado", "Pirado"], ["negativo", "Negativo"], ["degola", "Já era!"], ["dedo", "Dedo do meio"]]
const AVISO := {"apontar": "%s apontou para você", "joinha": "%s fez joinha para você", "dedo": "%s te mostrou o dedo do meio", "degola": "%s te ameaçou", "pirado": "%s te chamou de pirado",
	"ok": "%s achou perfeito o que você fez", "paz": "%s te desejou paz e amor", "rock": "%s curtiu com você", "beijo": "%s te mandou um beijo", "vem": "%s te chamou para a briga", "dinheiro": "%s está cobrando você",
	"xiu": "%s mandou você ficar quieto", "para": "%s mandou você parar", "negativo": "%s não gostou do que você fez"}
const RAIO := 165.0

var cena: Node
var aberta := false
var alvo := -1           # cadeira de quem está na mira (-1 = ninguém)
var escolha := -1
var _vec := Vector2.ZERO
var _tecla := false
var _roda: Control
var emotes: RodaEmotes
var _espelho: Control
var _figs: Array = []
var _nome: Label
var _quando := {}        # cadeira → último gesto (host: ninguém fica repetindo sem parar)


static var _atual: Control


## A mãozinha da barra de botões: abre a mesma roda da tecla Q.
static func botao() -> Button:
	return UITheme.botao_icone("hand", "Gestos com a mão (segure Q)\nO alvo é quem está embaixo do mouse", func():
		if is_instance_valid(_atual):
			_atual.abre(false))


static func liga(dona: Node) -> Control:
	var g := new()
	_atual = g
	g.cena = dona
	var layer := CanvasLayer.new()
	layer.layer = 20
	dona.add_child(layer)
	layer.add_child(g)
	return g


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = UITheme.build()
	_roda = Control.new()
	_roda.set_anchors_preset(Control.PRESET_CENTER)
	_roda.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_roda.visible = false
	add_child(_roda)
	_roda.draw.connect(func():   # fatias, como nas outras rodas
		var n := LISTA.size()
		for i in n:
			var c := -PI / 2 + TAU * i / n
			var m := PI / n - 0.013
			var pts := PackedVector2Array()
			for q in 9:
				pts.append(Vector2.from_angle(c - m + 2.0 * m * q / 8) * (217.0 if i == escolha else 210.0))
			for q in 9:
				pts.append(Vector2.from_angle(c + m - 2.0 * m * q / 8) * 112.0)
			_roda.draw_colored_polygon(pts, Color(0.86, 0.22, 0.2, 0.95) if i == escolha else Color(0.06, 0.05, 0.07, 0.86))
		_roda.draw_circle(Vector2.ZERO, 106.0, Color(0.06, 0.05, 0.07, 0.9), true, -1.0, true))
	for i in LISTA.size():
		var t := TextureRect.new()
		var p := "res://assets/icons/gesto_%s.svg" % LISTA[i][0]
		if ResourceLoader.exists(p):
			t.texture = load(p)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.size = Vector2(66, 66)
		t.pivot_offset = t.size / 2
		t.position = Vector2.from_angle(-PI / 2 + TAU * i / LISTA.size()) * RAIO - t.size / 2
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_roda.add_child(t)
		_figs.append(t)
	_nome = Label.new()
	_nome.size = Vector2(180, 90)
	_nome.position = -_nome.size / 2
	_nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_nome.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_nome.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_nome.add_theme_font_size_override("font_size", 21)
	_nome.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_roda.add_child(_nome)
	emotes = RodaEmotes.new()
	add_child(emotes)
	Net.hook(self, Net.lobby_event, func(kind: String, data: Array, de: int):
		if kind == "mao" and Net.is_host() and data.size() == 2 and data[0] is String and data[1] is int and cena.get("peer_seat") != null and cena.peer_seat.has(de):
			_faz(cena.peer_seat[de], data[0], data[1]))
	Net.hook(self, Net.toon_event, func(seat: int, kind: String, _texto: String):
		if kind.begins_with("mao:"):
			var q := kind.split(":")
			if q.size() == 3:
				mostra(seat, q[1], int(q[2]))
		elif kind.begins_with("cara:"):
			_caras[seat] = int(kind.substr(5)) & 63
		elif kind.begins_with("emo:"):
			_danca(seat, kind.substr(4)))


var _caras := {}         # cadeira → cara dos olhos ligada
var _cara_foi := 0       # a última que mandei
var _cara_t := 0.0
var _cara_avisa := 0.0


## A cara dos olhos fica ligada: põe no boneco de cada cadeira (mesmo que ele seja trocado) e avisa a mesa quando a minha muda.
func _process(delta: float) -> void:
	_cara_t -= delta
	if _cara_t > 0.0:
		return
	_cara_t = 0.2
	if _joga() and _cara_foi != RodaEmotes.cara:
		_cara_foi = RodaEmotes.cara
		pede("cara:%d" % _cara_foi, -1)
	for s in _caras:
		var t := _boneco(s)
		if t != null and t.get("expressao") != null:
			t.expressao = _caras[s] if s >= cena.kinds.size() or cena.kinds[s] != "bot" else 0
	if Net.is_host():
		_cara_avisa -= 0.2
		if _cara_avisa <= 0.0:   # quem entrou no meio também vê
			_cara_avisa = 8.0
			for s in _caras:
				if _caras[s] != 0:
					Net.broadcast_toon(s, "cara:%d" % _caras[s], "")


func _exit_tree() -> void:
	aberta = false


func _boneco(seat: int) -> Node3D:
	if seat < 0 or seat >= cena.kinds.size():
		return null
	var de_pe: Node3D = load("res://scripts/levanta.gd").boneco_de(cena, seat)   # levantou da cadeira: vale o boneco que anda
	if de_pe != null:
		return de_pe
	var v: int = cena._v(seat) if cena.has_method("_v") else seat
	return cena.toons[v] if v < cena.toons.size() and is_instance_valid(cena.toons[v]) else null


func _joga() -> bool:   # já sentado na partida (não no saguão), com boneco
	return _boneco(cena.my_seat) != null


## Quem está mais perto do ponto da tela.
func _na_mira(ponto: Vector2) -> int:
	var cam: Camera3D = cena.camera if cena.get("camera") != null else get_viewport().get_camera_3d()
	if cam != null and cam.get_viewport().get_camera_3d() != null:
		cam = cam.get_viewport().get_camera_3d()
	var melhor := 170.0
	var quem := -1
	if cam == null:
		return -1
	for s in cena.kinds.size():
		var t := _boneco(s)
		if s == cena.my_seat or t == null or t.head == null or not t.is_visible_in_tree():
			continue
		var cab: Vector3 = t.olhos_mundo()
		if cam.is_position_behind(cab):
			continue
		var d := (cam.unproject_position(cab) * get_viewport_rect().size / cam.get_viewport().get_visible_rect().size).distance_to(ponto)
		if d < melhor:
			melhor = d
			quem = s
	return quem


func abre(tecla: bool) -> void:
	if aberta or not _joga():
		return
	var preso := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	alvo = _na_mira(get_viewport_rect().size / 2 if preso or not tecla else get_viewport().get_mouse_position())
	aberta = true
	_tecla = tecla
	_vec = Vector2.ZERO
	_roda.visible = true
	_roda.scale = Vector2.ONE * 0.7
	_roda.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(_roda, "scale", Vector2.ONE, 0.14)
	_pinta()


func fecha(vale := true) -> void:
	if not aberta:
		return
	aberta = false
	_roda.visible = false
	if vale and escolha >= 0:
		pede(LISTA[escolha][0], alvo)


## Manda o gesto (o amigo pede ao host; o host confere e mostra a todos).
func pede(g: String, quem: int) -> void:
	if Net.is_client():
		Net.lobby_event_send("mao", [g, quem])
	else:
		_faz(cena.my_seat, g, quem)


func _pinta() -> void:
	escolha = -1
	if _vec.length() > 28.0:
		escolha = int(fposmod(_vec.angle() + PI / 2 + PI / LISTA.size(), TAU) / (TAU / LISTA.size())) % LISTA.size()
	for i in _figs.size():
		_figs[i].scale = Vector2.ONE * (1.22 if i == escolha else 1.0)
	_roda.queue_redraw()
	var para := "" if alvo < 0 else "\npara " + _nome_de(alvo)
	_nome.text = (LISTA[escolha][1] if escolha >= 0 else "Gestos") + para
	_nome.modulate = Color.WHITE if escolha >= 0 else Color(1, 1, 1, 0.7)


func _nome_de(seat: int) -> String:
	var n: Array = cena.names if cena.get("names") != null else []
	if cena.has_method("nome_da_cadeira"):
		return cena.nome_da_cadeira(seat)
	return str(n[seat]) if seat < n.size() else ""


func _input(e: InputEvent) -> void:
	if e is InputEventKey and Teclas.de(e, "mesa") == KEY_Q and not e.echo:
		var foco := get_viewport().gui_get_focus_owner()
		if e.pressed and not (foco is LineEdit or foco is TextEdit):
			abre(true)
		elif not e.pressed and _tecla:
			fecha()
	if e is InputEventKey and Teclas.de(e, "mesa") == KEY_B and not e.echo:
		var foco := get_viewport().gui_get_focus_owner()
		if e.pressed and not aberta and _joga() and not (foco is LineEdit or foco is TextEdit) and not _b_e_do_jogo():
			emotes.abre()
			get_viewport().set_input_as_handled()
		elif not e.pressed and emotes.visible:
			var em := emotes.fecha()
			if em.begins_with("mao:"):
				pede(em.substr(4), _na_mira(get_viewport_rect().size / 2 if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED else get_viewport().get_mouse_position()))
			elif em != "":
				pede("emo:" + em, -1)
	if emotes.evento(e):
		get_viewport().set_input_as_handled()
		return
	if not aberta:
		return
	if e is InputEventMouseMotion:
		_vec = (_vec + e.relative).limit_length(120.0) if _tecla else e.position - get_viewport_rect().size / 2
		_pinta()
		get_viewport().set_input_as_handled()
	elif e is InputEventMouseButton and e.pressed:
		fecha(e.button_index == MOUSE_BUTTON_LEFT)
		get_viewport().set_input_as_handled()
	elif e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_ESCAPE:
			fecha(false)
			get_viewport().set_input_as_handled()
		elif e.keycode >= KEY_1 and e.keycode < KEY_1 + mini(9, LISTA.size()):
			escolha = e.keycode - KEY_1
			fecha()
			get_viewport().set_input_as_handled()


## Na sinuca, com a branca na mão, o B é de mudar a branca de lugar.
func _b_e_do_jogo() -> bool:
	return cena.get("placing") != null and cena._my_turn() and bool(cena.game.ball_in_hand)


func _danca(seat: int, nome: String) -> void:
	var t := _boneco(seat)
	if t == null or not RodaEmotes.existe(nome):
		return
	t.emote_na_mesa(nome)
	if seat == cena.my_seat and t.duble != null and t.nos_olhos:
		_mostra_espelho(t.duble)


## 1ª pessoa: uma janelinha redonda mostra você dançando.
func _mostra_espelho(d: Node3D) -> void:
	if _espelho != null:
		_espelho.queue_free()
	var moldura := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.08, 0.05, 0.05)
	sb.set_corner_radius_all(16)
	sb.border_color = Color(1, 0.85, 0.4, 0.8)
	sb.set_border_width_all(3)
	moldura.add_theme_stylebox_override("panel", sb)
	moldura.size = Vector2(210, 250)
	moldura.position = Vector2(16, get_viewport_rect().size.y * 0.5 - 125)
	moldura.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(moldura)
	_espelho = moldura
	var caixa := SubViewportContainer.new()
	caixa.stretch = true
	caixa.position = Vector2(5, 5)
	caixa.size = Vector2(200, 240)
	caixa.mouse_filter = Control.MOUSE_FILTER_IGNORE
	moldura.add_child(caixa)
	var sv := SubViewport.new()
	sv.world_3d = d.get_world_3d()
	sv.msaa_3d = get_viewport().msaa_3d
	caixa.add_child(sv)
	var c := Camera3D.new()
	c.fov = 42
	sv.add_child(c)
	var g := d.global_basis.orthonormalized()
	var meio := d.get_parent_node_3d().global_transform * (d.position + Vector3(0, 0.92, 0))
	c.look_at_from_position(meio + g * Vector3(0.25, 0.25, -2.3), meio)
	c.make_current()
	d.tree_exiting.connect(func():
		if is_instance_valid(moldura):
			moldura.queue_free()
			if _espelho == moldura:
				_espelho = null)


## Host/solo: confere, mostra, avisa os amigos e o bicho responde.
func _faz(seat: int, g: String, quem: int) -> void:
	var agora := Time.get_ticks_msec() / 1000.0
	if g.begins_with("cara:"):
		_caras[seat] = int(g.substr(5)) & 63
		Net.broadcast_toon(seat, "cara:%d" % _caras[seat], "")
		return
	if g.begins_with("emo:"):
		if RodaEmotes.existe(g.substr(4)) and _boneco(seat) != null and agora - float(_quando.get("e%d" % seat, -9.0)) > 2.0:
			_quando["e%d" % seat] = agora
			_danca(seat, g.substr(4))
			Net.broadcast_toon(seat, g, "")
		return
	if not LISTA.any(func(l): return l[0] == g) or _boneco(seat) == null or agora - float(_quando.get(seat, -9.0)) < 0.6:
		return
	if quem == seat or _boneco(quem) == null:
		quem = -1
	_quando[seat] = agora
	mostra(seat, g, quem)
	Net.broadcast_toon(seat, "mao:%s:%d" % [g, quem], "")
	if agora > float(_quando.get("diz", -9.0)) + 2.5:   # o personagem fala o que a mão está dizendo
		_quando["diz"] = agora
		var diz: String = Falas.parte(str(cena.looks[seat]), Falas.GESTO_DIZ[g]).pick_random()
		cena._toon_event(seat, "", diz)
		Net.broadcast_toon(seat, "", diz)
	if quem < 0 or cena.kinds[quem] != "bot":
		return
	Net.after(self, randf_range(1.5, 1.9), func():
		if _boneco(quem) == null or cena.kinds[quem] != "bot":
			return
		var volta := ""   # às vezes devolve na mesma moeda
		match g:
			"joinha": volta = "joinha"
			"dedo": volta = ["dedo", "", "degola"].pick_random()
			"pirado": volta = ["pirado", ""].pick_random()
			"apontar": volta = ["apontar", ""].pick_random()
			"paz", "rock", "ok", "beijo", "negativo": volta = [g, ""].pick_random()
			"vem": volta = ["vem", "para", "xiu"].pick_random()
			"xiu", "para": volta = ["", "ok", "dedo"].pick_random()
			"dinheiro": volta = ["negativo", "", "dinheiro"].pick_random()
		if volta != "":
			mostra(quem, volta, seat)
			Net.broadcast_toon(quem, "mao:%s:%d" % [volta, seat], "")
		var fala: String = "" if agora < float(_quando.get("fala", -9.0)) + 3.0 else Falas.parte(str(cena.looks[quem]), Falas.GESTO[g]).pick_random()
		_quando["fala"] = agora
		var reac: String = {"degola": "shock", "dedo": "olho"}.get(g, "") if volta == "" else ""
		cena._toon_event(quem, reac, fala)
		Net.broadcast_toon(quem, reac, fala))


func mostra(seat: int, g: String, quem: int) -> void:
	var t := _boneco(seat)
	if t == null or not g in t.GESTOS_MAO:
		return
	var at: Variant = null
	var a := _boneco(quem)
	if a != null and a.head != null:
		at = a.head.global_position
		if a.has_method("olhar_para"):
			a.olhar_para(t.head.global_position, 1.8)
		t.olhar_para(at, 1.8)
	elif g == "apontar":   # para ninguém: aponta para o meio da mesa
		at = Vector3(0, t.head.global_position.y - 0.1, 0) if t.head != null else null
	t.stop_emote()
	t.gesto(g, 2.0 if g != "degola" else 1.5, at)
	if quem == cena.my_seat and seat != quem:
		Net.toast(AVISO[g] % _nome_de(seat), 2.5)
