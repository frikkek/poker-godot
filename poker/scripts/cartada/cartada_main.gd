## Mesa da Cartada Maluca: mesa redonda para até 8, cada um vê a própria mão embaixo da tela.
## Modos (Net.mode): SOLO, HOST ou CLIENT. O host roda cartada_game.gd e manda a cada um só a própria mão.
extends Control
const Teclas := preload("res://scripts/teclas.gd")

const Viva := preload("res://scripts/mesa_viva.gd")
const Moveis := preload("res://scripts/moveis.gd")
const Sala := preload("res://scripts/sala.gd")
const BichoFala := preload("res://scripts/bicho_fala.gd")
const CG := preload("res://scripts/cartada/cartada_game.gd")
const Toon := preload("res://scripts/toon.gd")
const Chars := preload("res://scripts/characters.gd")
const UITheme := preload("res://scripts/ui/ui_theme.gd")
const Hud := preload("res://scripts/ui/hud.gd")
const OptionsMenu := preload("res://scripts/ui/options_menu.gd")
const Sfx := preload("res://scripts/sfx.gd")

const SEATS := 8
const Falas := preload("res://scripts/falas.gd")
const MexeCartas := preload("res://scripts/mexe_cartas.gd")
const Embaralha := preload("res://scripts/embaralha.gd")
const TABLE_Y := 0.64
const TABLE_R := 1.65
const OWN_LAYER := 2
const SEAT_PREF := [4, 2, 6, 1, 3, 5, 7]
const NEXT_ROUND := 6.0
const CARD_COLORS := {"r": Color(0.87, 0.15, 0.16), "y": Color(0.98, 0.75, 0.04), "g": Color(0.16, 0.63, 0.27),
	"b": Color(0.09, 0.39, 0.8), "w": Color(0.9, 0.88, 0.84)}
const CARD_ORDER := "rygbw"
const IDLE_SECS := 45.0   # online: quem some por tanto tempo tem a vez jogada sozinha
static var _tex := {}
var _leques := {}          # cadeira → {no, n, vira}: o leque desenhado agora
var _mexe := {}            # cadeira → mexe_cartas.gd
var _embaralhou := -1
var _pile: Array = []      # últimas cartas do monte de descarte: [código, giro]
var _pile_round := -1
var _idle := 0
var _catch_for := -1
var btn_call: Button
var btn_catch: Button
var btn_accept: Button
var btn_doubt: Button

var kinds: Array = ["you", "empty", "empty", "empty", "empty", "empty", "empty", "empty"]
var names: Array = ["", "", "", "", "", "", "", ""]
var looks: Array = ["human", "human", "human", "human", "human", "human", "human", "human"]
var faces := {}
var peer_seat := {}
var game: RefCounted
var order: Array = []
var my_seat := 0
var state := {}
var _bots_running := false
var _round_scheduled := -1
var _last_turn := -1
var _last_round := -1

# --- cena
var font: Font
var world: Node3D
var camera: Camera3D
var head_pivot: Node3D
var head_yaw := 0.0
const Olhar := preload("res://scripts/olhar.gd")
var olhar: Node
var head_pitch := -0.62
var orbit: Node3D
var third_person := false
var btn_cam: Button
var seat_nodes: Array = []
var body_nodes: Array = []
var toons: Array = []
var tags: Array = []
var voices: Array = []
var center: Node3D         # monte de descarte, baralho e cartas dos outros
var color_ring: MeshInstance3D

# --- interface
var info_title: Label
var log_label: Label
var status_label: Label
var faixa: HBoxContainer      # jogadores no alto
var vale_box: PanelContainer  # cor que está valendo
var vale_label: Label
var sentido: TextureRect
var hand_box: HBoxContainer
var btn_draw: Button
var btn_pass: Button
var pick_panel: PanelContainer
var _pending_wild := ""
var lobby_panel: PanelContainer
var lobby_list: GridContainer
var lobby_buttons: HBoxContainer
var banner: Label
var options: PanelContainer
var sfx: AudioStreamPlayer


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	font = UITheme.body_font()
	if Net.is_client():
		my_seat = Net.my_seat
	world = Node3D.new()
	add_child(world)
	_build_room()
	_build_table()
	for s in SEATS:
		var a := _seat_angle(s)
		var n := Node3D.new()
		n.position = Vector3(cos(a) * (TABLE_R + 0.35), 0, sin(a) * (TABLE_R + 0.35))
		n.rotation.y = atan2(n.position.x, n.position.z)
		world.add_child(n)
		seat_nodes.append(n)
		_build_chair(n)
		var body := Node3D.new()
		n.add_child(body)
		body_nodes.append(body)
		toons.append(null)
		var tag := Label3D.new()
		tag.font = font
		tag.font_size = 56
		tag.pixel_size = 0.0012
		tag.outline_size = 14
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		tag.no_depth_test = true
		tag.position = Vector3(0, 1.45, 0)
		n.add_child(tag)
		tag.add_to_group("rotulo")
		tag.add_to_group("nomes")
		tags.append(tag)
		var vo: Node3D = preload("res://scripts/voice_out.gd").new()
		vo.position = Vector3(0, 1.3, -0.1)
		n.add_child(vo)
		voices.append(vo)
	head_pivot = Node3D.new()
	head_pivot.position = Vector3(0, 1.07, 0)
	seat_nodes[my_seat].add_child(head_pivot)
	camera = Camera3D.new()
	camera.fov = 72
	camera.position = Vector3(0, 0.42, 0.3)
	camera.cull_mask = 0xFFFFF & ~OWN_LAYER
	head_pivot.add_child(camera)
	camera.current = true
	olhar = Olhar.novo(self, camera, head_pitch)
	orbit = preload("res://scripts/orbit_cam.gd").new()
	orbit.position = Vector3(0, TABLE_Y, 0)
	orbit.dist = 3.2
	world.add_child(orbit)
	center = Node3D.new()
	world.add_child(center)
	_build_hud()
	Net.hook(self, Settings.changed, refresh)
	Settings.voice_chunk.connect(_on_my_voice)
	preload("res://scripts/conversa.gd").mesa(self)   # os bichos respondem ao que você fala
	Viva.liga(self)
	preload("res://scripts/gestos_mesa.gd").liga(self)   # segurar Q: joinha, apontar...

	if Net.is_client():
		Net.state_received.connect(_set_state)
		Net.faces_received.connect(_on_faces)
		Net.toon_event.connect(_toon_event)
		Net.voice_received.connect(_play_voice)
		Net.disconnected.connect(_on_disconnected)
		refresh()
		if not Net.last_faces.is_empty():
			_on_faces(Net.last_faces)
		if not Net.last_state.is_empty():
			_set_state.call_deferred(Net.last_state)
		status_label.text = "Conectado! Esperando o host começar..."
	else:
		names[my_seat] = Settings.player_name
		looks[my_seat] = Settings.look_key()
		faces[my_seat] = Settings.load_face().save_png_to_buffer()
		if Net.is_host():
			Net.peer_joined.connect(_on_peer_joined)
			Net.peer_left.connect(_on_peer_left)
			Net.action_requested.connect(_on_action_requested)
			Net.voice_from_peer.connect(_on_peer_voice)
		else:
			for k in 3:
				_add_bot()
		_after_change()

	var args := OS.get_cmdline_user_args()
	var idx := args.find("--shot")
	if idx != -1 and idx + 1 < args.size():
		await _screenshot_mode(args[idx + 1], args)


func _on_faces(f: Dictionary) -> void:
	faces = f
	_apply_faces()


func _on_disconnected(reason: String) -> void:
	status_label.text = "Desconectado: %s" % reason
	await get_tree().create_timer(2.5).timeout
	if is_inside_tree():
		Net.vai("res://scenes/menu.tscn")


func _on_peer_voice(id: int, data: PackedByteArray) -> void:
	if peer_seat.has(id):
		_play_voice(peer_seat[id], data)
		Net.broadcast_voice(peer_seat[id], data, id)


# ---------------------------------------------------------------- host / solo

func _free_seat() -> int:
	for s in SEAT_PREF:
		if kinds[s] == "empty":
			return s
	return -1


func _add_bot() -> void:
	if Chars.pedido != "" and _free_seat() == -1:   # mesa cheia: o escolhido entra no lugar de um bicho
		_remove_bot()
	var s := _free_seat()
	if s == -1 or game != null:
		return
	var c := Chars.sorteia(looks)
	if not c.is_empty():
		kinds[s] = "bot"
		names[s] = c.name
		looks[s] = c.id


func _remove_bot() -> void:
	if game != null:
		return
	for k in range(SEAT_PREF.size() - 1, -1, -1):
		var s: int = SEAT_PREF[k]
		if kinds[s] == "bot":
			kinds[s] = "empty"
			names[s] = ""
			looks[s] = "human"
			return


func _start_match() -> void:
	Net.after(self, 1.5, _greet)   # um bicho cumprimenta a mesa
	order = []
	var ns: Array = []
	for s in SEATS:   # ordem da mesa (sentido horário)
		if kinds[s] != "empty":
			order.append(s)
			ns.append(names[s])
	if order.size() < 2:
		status_label.text = "Precisa de pelo menos 2 na mesa"
		return
	game = CG.new(ns)
	_after_change()


func _gi(seat: int) -> int:
	return order.find(seat)


func _after_change() -> void:
	Viva.sem_repetir(self)
	var seated := 0
	for k in kinds:
		if k != "empty":
			seated += 1
	Net.room_players = seated
	for id in peer_seat:
		Net.send_state(id, _snap_for(peer_seat[id]))
	Viva.mostra(self)
	_set_state(_snap_for(my_seat))
	if game == null:
		return
	if game.phase != "play" and _round_scheduled != game.round_number:
		_round_scheduled = game.round_number
		var rn: int = game.round_number
		var was_match: bool = game.phase == "match_over"
		Net.after(self, NEXT_ROUND * (1.6 if was_match else 1.0), func():
			if game != null and game.round_number == rn and game.phase != "play":
				Viva.entre_rodadas(self)   # quem chegou no meio entra agora
				game.next_round()
				_after_change())
	_watch_idle()
	_bot_catches()
	_run_bots()


## Online: ninguém trava a mesa. Quem fica parado na vez tem a jogada feita sozinha.
func _watch_idle() -> void:
	_idle += 1
	if peer_seat.is_empty() or game == null or game.phase != "play" or kinds[order[game.turn]] == "bot":
		return
	var mine := _idle
	await get_tree().create_timer(IDLE_SECS).timeout
	if mine != _idle or game == null or game.phase != "play":
		return
	var gi: int = game.turn
	var mv: Array = game.bot_move(gi)
	_do(gi, mv[0], mv[1], mv[2])
	_after_change()


## Alguém ficou com 1 carta sem avisar: de vez em quando um bicho percebe.
func _bot_catches() -> void:
	var v: int = game.vulnerable
	if v == -1:
		_catch_for = -1
		return
	if _catch_for == v:
		return
	_catch_for = v
	await get_tree().create_timer(randf_range(1.5, 2.4)).timeout
	if game == null or game.vulnerable != v:
		return
	if randf() > 0.6:   # ninguém percebeu: o bicho esquecido lembra e grita atrasado
		if kinds[order[v]] == "bot" and _do(v, "call") == "":
			_after_change()
		return
	for gi in order.size():
		if gi != v and kinds[order[gi]] == "bot":
			_do(gi, "catch")
			_after_change()
			return


func _snap_for(seat: int) -> Dictionary:
	var s := {"kinds": kinds, "names": names, "looks": looks, "order": order, "lobby": game == null}
	if game != null:
		s.merge(game.snapshot(_gi(seat)))
	return s


func _run_bots() -> void:
	if _bots_running or game == null:
		return
	_bots_running = true
	while game != null and game.phase == "play" and kinds[order[game.turn]] == "bot":
		await get_tree().create_timer(randf_range(1.4, 2.5) + (1.2 if game.vulnerable != -1 else 0.0)).timeout   # bicho olha as cartas antes de jogar
		if game == null or game.phase != "play" or kinds[order[game.turn]] != "bot":
			break
		var gi: int = game.turn
		if game.can_call(gi) and randf() < 0.85:   # às vezes o bicho esquece de avisar: dá para pegar
			game.call_last(gi)
		var mv: Array = game.bot_move(gi)
		_do(gi, mv[0], mv[1], mv[2])
		_after_change()
	_bots_running = false


func _do(gi: int, action: String, code := "", pick := "") -> String:
	var seat: int = order[gi]
	var victim: int = order[game._next(gi)]
	var err := ""
	match action:
		"play": err = game.play(gi, code, pick)
		"draw": err = game.draw(gi)
		"pass": err = game.pass_turn(gi)
		"call": err = game.call_last(gi)
		"catch":
			var who: int = game.vulnerable
			err = game.catch_last(gi)
			if err == "":
				_toon(order[who], "shock")
				_toon(seat, "raise")
			return err
		"accept", "doubt":
			var from: int = game.pending.get("from", -1)
			var guilty: bool = game.pending.get("guilty", false)
			err = game.answer(gi, action == "doubt")
			if err == "":
				if action == "doubt" and guilty:
					_toon(order[from], "shock")
					_toon(seat, "win")
				else:
					_toon(seat, "lose")
				if game.phase != "play":
					_toon(order[game.winner], "win")
			return err
		_: err = "ação desconhecida"
	if err != "":
		return err
	if action == "call":   # a regra manda gritar: o bicho grita, e todo mundo ouve
		var berro := str(Falas.parte(str(looks[seat]), Falas.ULTIMA).pick_random())
		_toon_event(seat, "ultima", berro)
		Net.broadcast_toon(seat, "ultima", berro)
		return ""
	if action == "play":
		var v := CG.card_value(code)
		if v == "+" or (v == "4" and CG.card_color(code) == "w"):
			_toon(victim, "shock")
			_toon(seat, "raise")
		elif v == "S":
			_toon(victim, "lose")
		else:
			_toon(seat, "check")
		if game.phase != "play":
			_toon(seat, "win")
	elif action == "draw":
		_toon(seat, "think")
	return ""


## Um bicho da mesa cumprimenta no começo da partida (com o sotaque dele).
func _greet() -> void:
	var bots: Array = []
	for s in kinds.size():
		if kinds[s] == "bot":
			bots.append(s)
	if not bots.is_empty():
		_toon(bots.pick_random(), "greet")


func _toon(seat: int, kind: String) -> void:
	var text := BichoFala.pick(str(looks[seat]), kind) if kinds[seat] == "bot" else ""   # bicho fala com o sotaque dele
	_toon_event(seat, kind, text)
	Net.broadcast_toon(seat, kind, text)
	BichoFala.plateia(self, seat, kind, kinds, func(quem: int, r: String):
		if kinds[quem] == "bot":
			_toon_event(quem, r, "")
			Net.broadcast_toon(quem, r, ""))


func _on_peer_joined(id: int, pname: String, face_png: PackedByteArray, look: String) -> void:
	Viva.chega(self, id, pname, face_png, look)


func _on_peer_left(id: int) -> void:
	Viva.vendo(self).erase(id)
	if not peer_seat.has(id):
		return
	var s: int = peer_seat[id]
	Viva.ausentes(self).erase(s)
	if game != null:
		Net.keep_seat(id, str(names[s]), s)   # um bicho joga por ele até ele voltar
	peer_seat.erase(id)
	faces.erase(s)
	if game == null:
		kinds[s] = "empty"
		names[s] = ""
	else:
		kinds[s] = "bot"
		for c in Chars.LIST:
			if not c.id in Chars.ids_de(looks):
				looks[s] = c.id
				break
	_after_change()
	Viva.vagou(self)


## Cliente manda "play:código:cor", "draw" ou "pass".
func _on_action_requested(id: int, action: String, _amount: int) -> void:
	if action == "assistir" and peer_seat.has(id):
		Viva.troca(self, peer_seat[id])
		return
	if game == null or not peer_seat.has(id):
		return
	var parts := action.split(":")
	if _do(_gi(peer_seat[id]), parts[0], parts[1] if parts.size() > 1 else "", parts[2] if parts.size() > 2 else "") == "":
		_after_change()


func _mine(action: String, code := "", pick := "") -> void:
	if state.is_empty() or state.get("lobby", true):
		return
	if Net.is_client():
		Net.request_action("%s:%s:%s" % [action, code, pick], 0)
		return
	var err := _do(_gi(my_seat), action, code, pick)
	if err != "":
		status_label.text = "⚠ " + err
		return
	_after_change()


func _leave() -> void:
	if Net.world and Net.is_host():
		Net.start_group("lobby")
		return
	Net.world = false
	Net.leave()
	Net.vai("res://scenes/menu.tscn")


func _set_state(snap: Dictionary) -> void:
	if not is_inside_tree():   # já estou saindo da mesa
		return
	state = snap
	kinds = snap.kinds
	names = snap.names
	looks = snap.looks
	order = snap.order
	Viva.aviso(self)
	refresh()


# ---------------------------------------------------------------- desenho

## Cadeira "s" fica num círculo; quem olha sempre está embaixo (v = 0 fica de frente para a câmera).
func _seat_angle(s: int) -> float:
	var v := (s - my_seat + SEATS) % SEATS
	return PI / 2 + v * TAU / SEATS


func refresh() -> void:
	for s in SEATS:
		body_nodes[s].visible = kinds[s] != "empty"
		seat_nodes[s].visible = kinds[s] != "empty" or state.get("lobby", true)
		_set_look(s, "human" if kinds[s] == "empty" else str(looks[s]))
	_apply_faces()
	_draw_center()
	_update_hud()


func _set_look(s: int, id: String) -> void:
	var old: Node3D = toons[s]
	if old != null and str(old.get_meta("key", "")) == id:
		return
	if old != null:
		old.queue_free()
	var t := Toon.new()
	t.setup(Chars.by_id(id), OWN_LAYER if s == my_seat else 1)
	t.mesa = {"y": TABLE_Y, "a": TABLE_R, "b": TABLE_R, "dentro": 0.0, "fora": 0.15, "topo": 0.05}
	t.auto_olhos = s == my_seat   # na 1ª pessoa vejo meu corpo e minhas mãos
	t.set_meta("key", id)
	body_nodes[s].add_child(t)
	toons[s] = t


func _apply_faces() -> void:
	for s in SEATS:
		var t: Node3D = toons[s]
		if t == null or t.face_quad == null:
			continue
		t.face_quad.material_override = Settings.rosto_mat(null if s == my_seat else faces.get(s, PackedByteArray()))


static func card_tex(code: String) -> Texture2D:
	var name := "verso" if code == "" else code.replace("+", "P")
	if not _tex.has(name):
		_tex[name] = load("res://assets/cards/cartada/%s.png" % name)
	return _tex[name]


const Carta3D := preload("res://scripts/carta3d.gd")


## Carta 3D (desenho de tools/gerar_cartada.py): deitada na mesa, ou em pé se "flat" for falso.
func _card3d(code: String, parent: Node3D, sz := Vector2(0.23, 0.345), flat := true) -> MeshInstance3D:
	var mi := Carta3D.nova(sz, card_tex(code), card_tex(""), Color(0.97, 0.96, 0.93), sz.x * 0.012, 0.015 if flat else 0.012, 0.12)
	if flat:
		mi.rotation.x = -PI / 2
	parent.add_child(mi)
	return mi


func _draw_center() -> void:
	for c in center.get_children():
		c.queue_free()
	if state.get("lobby", true):
		color_ring.visible = false
		_pile.clear()
		return
	# monte de descarte: as últimas cartas aparecem meio bagunçadas por baixo
	var top := str(state.top)
	if _pile_round != int(state.round_number):
		_pile_round = int(state.round_number)
		_pile.clear()
	var fresh: bool = _pile.is_empty() or str(_pile[-1][0]) != top or int(state.get("played", 0)) != int(_pile[-1][2])
	if fresh:
		_pile.append([top, randf_range(-0.35, 0.35), int(state.get("played", 0))])
		if _pile.size() > 5:
			_pile.pop_front()
	for k in _pile.size():
		var holder := Node3D.new()
		center.add_child(holder)
		var to := Vector3(0.17, TABLE_Y + 0.004 + k * 0.002, 0)
		holder.position = to
		holder.rotation.y = _pile[k][1]
		_card3d(str(_pile[k][0]), holder)
		if fresh and k == _pile.size() - 1 and _pile.size() > 1 and int(state.get("last_by", -1)) >= 0:   # voa da mão de quem jogou
			var seat: int = order[int(state.last_by)]
			holder.position = seat_nodes[seat].transform * Vector3(0, TABLE_Y + 0.25, -0.5)
			holder.rotation.y += 2.5
			preload("res://scripts/voo.gd").arremessa(holder, Transform3D(Basis(Vector3.UP, float(_pile[k][1])), to), 0.34, 0.1, 6.0, 0.0, func():
				sfx.stream = Sfx.card_down()
				sfx.play())
	var layers := clampi(int(state.deck) / 7, 1, 12)
	for k in layers:   # baralho de compra
		var dk := _card3d("", center)
		dk.position = Vector3(-0.17, TABLE_Y + 0.003 + k * 0.0035, 0)
		dk.rotation.y = sin(k * 2.3) * 0.02
	color_ring.visible = true
	var cm: StandardMaterial3D = color_ring.material_override
	cm.albedo_color = CARD_COLORS.get(str(state.color), Color.WHITE)
	cm.emission = cm.albedo_color
	# leque de cartas na mão dos outros (a gente só vê o verso)
	var ps: Array = state.players
	for gi in ps.size():
		var seat: int = order[gi]
		var n: int = mini(int(ps[gi].count), 14)
		var fan := Node3D.new()
		center.add_child(fan)
		var show: Array = ps[gi].hand   # fim da rodada: mostra as cartas viradas para a mesa
		for k in n:
			_card3d(str(show[k]) if k < show.size() else "", fan, Vector2(0.09, 0.135), false)
		_leques[seat] = {"no": fan, "n": n, "vira": seat != my_seat}
	_anda_leques(0.0)
	if state.phase != "play" and _embaralhou != int(state.round_number):   # quem ganhou embaralha para a próxima
		var rn := int(state.round_number)
		_embaralhou = rn
		if state.phase != "match_over":
			Net.after(self, NEXT_ROUND - 3.2, _embaralha.bind(rn))


func _embaralha(rn: int) -> void:
	if state.get("lobby", true) or int(state.round_number) != rn or state.phase == "play":
		return
	for gi in order.size():
		var seat: int = order[gi]
		if int(state.players[gi].count) == 0 and toons[seat] != null:
			var e := Embaralha.faz(world, toons[seat], seat_nodes[seat].global_transform * Transform3D(Basis(), Vector3(0, TABLE_Y + 0.002, -0.62)), Vector2(0.12, 0.18), card_tex(""), Vector3(-0.17, TABLE_Y + 0.02, 0))
			e.vale = func() -> bool: return int(state.get("round_number", -1)) == rn
			e.pronto = func():
				sfx.stream = Sfx.card_down()
				sfx.play()
			return


## As mãos mexem nas cartas o tempo todo: scripts/mexe_cartas.gd.
func _anda_leques(delta: float) -> void:
	for seat in _leques:
		var l: Dictionary = _leques[seat]
		if not is_instance_valid(l.no) or l.no.is_queued_for_deletion() or toons[seat] == null:
			continue
		if not _mexe.has(seat) or _mexe[seat].t != toons[seat]:
			_mexe[seat] = MexeCartas.new(toons[seat])
			_mexe[seat].grosso = 0.0026   # carta grossa e aberta em leque: com menos que isso uma atravessa a outra
		var m: MexeCartas = _mexe[seat]
		var base: Transform3D = seat_nodes[seat].global_transform * Transform3D(Basis(Vector3.RIGHT, -0.45), Vector3(-0.08, TABLE_Y + 0.19, -0.36))
		var pe: Transform3D = m.passo(delta, toons[seat].pe_das_cartas(base, seat_nodes[seat].global_position.y + TABLE_Y), int(l.n))
		toons[seat].cartas = pe if int(l.n) > 0 else null
		if Viva.Levanta.em_pe(self, seat):   # levantou da cadeira: o leque fica deitado na mesa, virado para baixo
			pe = seat_nodes[seat].global_transform * Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3(-0.05, TABLE_Y + 0.012, -0.58))
		l.no.global_transform = pe
		for k in l.no.get_child_count():
			var x := m.carta(k)
			(l.no.get_child(k) as Node3D).transform = x * Transform3D(Basis(Vector3.UP, PI) if l.vira else Basis(), Vector3.ZERO)


func _update_hud() -> void:
	var lobby: bool = state.get("lobby", true)
	lobby_panel.visible = lobby
	var hosting := not Net.is_client()
	lobby_buttons.visible = hosting
	Hud.enche_vagas(lobby_list, kinds, names, my_seat, looks, faces)
	for s in SEATS:
		tags[s].text = names[s] if kinds[s] != "empty" and s != my_seat else ""
		tags[s].modulate = Color.WHITE
	for c in hand_box.get_children():
		c.queue_free()
	pick_panel.visible = false
	if lobby:
		info_title.text = "Cartada Maluca  •  esperando jogadores"
		log_label.text = ""
		Hud.limpa(faixa)
		vale_box.visible = false
		info_title.get_parent().get_parent().visible = false
		status_label.text = "Chame bichos ou amigos e clique em Começar" if hosting else "Esperando o host começar..."
		for b in [btn_draw, btn_pass, btn_call, btn_catch, btn_accept, btn_doubt]:
			b.visible = false
		Hud.aviso(status_label, false)
		return

	var ps: Array = state.players
	var my_gi := order.find(my_seat)
	var phase: String = state.phase
	var turn: int = int(state.turn)
	info_title.get_parent().get_parent().visible = true
	info_title.text = "RODADA %d  •  até %d pontos" % [int(state.round_number), int(state.target)]
	log_label.text = "\n".join(state.log.slice(0, 2))
	vale_box.visible = phase == "play"
	var vc: Color = CARD_COLORS.get(str(state.color), Color(0.3, 0.3, 0.3))
	vale_box.add_theme_stylebox_override("panel", Hud.caixa(vc, 16, 16, 5))
	vale_label.text = "VALE " + str(CG.COLOR_NAMES.get(str(state.color), "?")).to_upper()
	sentido.flip_h = int(state.direction) != 1
	Hud.limpa(faixa)
	for k in ps.size():   # você primeiro, depois na ordem da mesa
		var gi := (maxi(my_gi, 0) + k) % ps.size()
		var n := int(ps[gi].count)
		var et := "%d cartas" % n
		var cor := Color(0.3, 0.28, 0.34, 0.9)
		if n == 1 and phase == "play":
			et = "NÃO AVISOU!" if int(state.vulnerable) == gi else "ÚLTIMA!"
			cor = UITheme.RED if int(state.vulnerable) == gi else Color(0.9, 0.55, 0.05)
		tags[order[gi]].text = ""   # nome e cartas ficam na faixa do alto
		Hud.jogador(faixa, order[gi], str(ps[gi].name), et, cor, str(int(ps[gi].score)), gi == turn and phase == "play")
	if my_gi == -1:
		return
	var me: Dictionary = ps[my_gi]
	var my_turn: bool = phase == "play" and turn == my_gi
	var drew: bool = state.drew
	var hand: Array = me.hand
	var pend: bool = int(state.pending) != -1
	var idx: Array = range(hand.size())   # mostra arrumadas por cor e número
	idx.sort_custom(func(a, b):
		var ca := CARD_ORDER.find(CG.card_color(hand[a]))
		var cb := CARD_ORDER.find(CG.card_color(hand[b]))
		return ca < cb if ca != cb else (str(hand[a]) < str(hand[b]) if hand[a] != hand[b] else a < b))
	hand_box.add_theme_constant_override("separation", clampi(int((980.0 - hand.size() * CARD_W) / maxf(hand.size() - 1, 1)), -62, 4))
	for k in idx:
		var code: String = hand[k]
		var ok: bool = my_turn and not pend and _can_play(code) and (not drew or k == hand.size() - 1)
		hand_box.add_child(_card_button(code, ok, my_turn and not pend))
	btn_draw.visible = my_turn and not drew and not pend
	btn_pass.visible = my_turn and drew
	btn_call.visible = bool(state.can_call)
	btn_catch.visible = phase == "play" and int(state.vulnerable) != -1 and int(state.vulnerable) != my_gi
	btn_accept.visible = my_turn and pend
	btn_doubt.visible = my_turn and pend
	status_label.add_theme_color_override("font_color", UITheme.INK)
	if phase != "play":
		var w := int(state.winner)
		var who: String = "Você" if w == my_gi else str(ps[w].name)
		status_label.text = "%s ganhou a %s! (+%d)" % [who, "PARTIDA" if phase == "match_over" else "rodada", int(state.last_points)]
		if _last_round != int(state.round_number):
			_last_round = int(state.round_number)
			var extra := ""
			if phase == "match_over" and w == my_gi:
				extra = "\n+%s fichas" % Settings.fmt(Settings.premio("cartada"))
			_show_banner(("VOCÊ GANHOU!" + extra if w == my_gi else "%s ganhou" % ps[w].name), w == my_gi)
	elif my_turn:
		status_label.add_theme_color_override("font_color", UITheme.GOLD)
		status_label.text = "▶ SUA VEZ — " + ("%s jogou +4: compre ou duvide!" % ps[int(state.pending)].name if pend else ("jogue a carta comprada ou passe" if drew else "jogue uma carta ou compre"))
		if _last_turn != turn:
			sfx.stream = Sfx.turn()
			sfx.play()
	else:
		status_label.text = "Vez de %s..." % ps[turn].name
	Hud.aviso(status_label, my_turn)
	_last_turn = turn if my_turn else -1


func _can_play(code: String) -> bool:
	var c := CG.card_color(code)
	if c == "w" or str(state.color) == "w":
		return true
	var top := str(state.top)
	return c == str(state.color) or (CG.card_color(top) != "w" and CG.card_value(code) == CG.card_value(top))


const CARD_W := 88.0


## Carta da mão: o desenho inteiro; as que não servem agora ficam escuras e as que servem sobem um pouco.
func _card_button(code: String, enabled: bool, dim: bool) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(CARD_W, CARD_W * 1.5 + 14)
	for st in ["normal", "hover", "pressed", "disabled", "focus"]:
		b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	var tr := TextureRect.new()
	tr.texture = card_tex(code)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.size = Vector2(CARD_W, CARD_W * 1.5)
	tr.position.y = 0.0 if enabled else 14.0
	tr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if dim and not enabled:
		tr.modulate = Color(0.62, 0.6, 0.66)
	b.add_child(tr)
	b.tooltip_text = CG.full_label(code)
	b.disabled = not enabled
	if enabled:
		UITheme.add_juice(b)
		b.mouse_entered.connect(func(): b.z_index = 1)
		b.mouse_exited.connect(func(): b.z_index = 0)
	b.pressed.connect(func():
		if CG.card_color(code) == "w":
			_pending_wild = code
			pick_panel.visible = true
		else:
			_mine("play", code))
	return b


func _show_banner(text: String, won: bool) -> void:
	banner.text = text
	banner.visible = true
	banner.pivot_offset = banner.size / 2
	banner.scale = Vector2(0.3, 0.3)
	var tw := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(banner, "scale", Vector2.ONE, 0.35)
	tw.tween_interval(2.5)
	tw.tween_callback(func(): banner.visible = false)
	sfx.stream = Sfx.win() if won else Sfx.card_away()
	sfx.play()


# ---------------------------------------------------------------- bichos e voz

func _toon_event(seat: int, kind: String, text: String) -> void:
	if seat < 0 or seat >= SEATS:
		return
	var t: Node3D = toons[seat]
	if t != null and kind != "":
		t.react(kind)
	if kind == "ultima":
		Net.toast("ÚLTIMA CARTA!  %s só tem mais uma" % names[seat], 4.0, true)
	if t != null and text != "":
		BichoFala.show(self, t, str(looks[seat]), text)


func _on_my_voice(data: PackedByteArray) -> void:
	if Net.is_client():
		Net.send_voice(data)
	elif Net.is_host():
		Net.broadcast_voice(my_seat, data, 0)


func _play_voice(seat: int, data: PackedByteArray) -> void:
	if seat == my_seat or seat < 0 or seat >= SEATS:
		return
	voices[seat].push(data, Settings.player_volume(str(names[seat])))


func _process(delta: float) -> void:
	olhar.pausado = options.visible
	head_yaw = olhar.yaw
	head_pitch = olhar.pitch
	head_pivot.rotation = Vector3(head_pitch, head_yaw, 0)
	_anda_leques(delta)
	if color_ring.visible:
		var dir := 1.0 if int(state.get("direction", 1)) == 1 else -1.0
		color_ring.rotation.y -= delta * 0.6 * dir
		for a in color_ring.get_children():   # setas apontam o sentido do jogo
			a.rotation.y = float(a.get_meta("ang")) + (0.0 if dir > 0 else PI)
	# todo mundo olha para quem está jogando (ou para o monte)
	var actor := -1
	if not state.is_empty() and not state.get("lobby", true) and state.phase == "play":
		actor = order[int(state.turn)]
	var rostos := [camera.global_position]
	for t in toons:
		if t != null and t.head != null and t != toons[my_seat]:
			rostos.append(t.olhos_mundo())
	for s in SEATS:
		var t: Node3D = toons[s]
		if t == null:
			continue
		if s != my_seat:
			var target := Vector3(0, TABLE_Y, 0)
			if actor >= 0 and actor != s:
				target = seat_nodes[actor].global_position + Vector3(0, 1.2, 0)
			Olhar.vira(t, seat_nodes[s], target, rostos, delta, 5.0)
		t.mic_level = Settings.mic_level if s == my_seat else voices[s].level
		if tags[s] != null and s != my_seat and voices[s].talking():
			tags[s].modulate = Color(0.55, 1, 0.6)
		Hud.falando(faixa, s, s != my_seat and voices[s].talking())


func _toggle_view() -> void:
	if third_person and orbit.passa():   # em volta da mesa → livre → olhos do boneco
		return
	third_person = not third_person
	if third_person:
		orbit.camera.current = true
	else:
		camera.current = true
	if btn_cam != null:
		btn_cam.icon = UITheme.icone("record" if third_person else "eye")


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match Teclas.de(event, "mesa"):
			KEY_ESCAPE:
				if pick_panel.visible:
					pick_panel.visible = false
				else:
					options.visible = not options.visible
			KEY_V: _toggle_view()
			KEY_C: if btn_draw.visible: _mine("draw")
			KEY_P: if btn_pass.visible: _mine("pass")
			KEY_U: if btn_call.visible: _mine("call")
			KEY_G: if btn_catch.visible: _mine("catch")
		return
	if third_person and orbit.handle(event):
		return


# ---------------------------------------------------------------- construção

func _mat(c: Color, rough := 0.8) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	return m


func _box(size: Vector3, c: Color, pos: Vector3, parent: Node3D = null) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = b
	mi.material_override = _mat(c)
	mi.position = pos
	(parent if parent != null else world).add_child(mi)
	return mi


## Sala pronta (paredes, móveis, luz, jukebox): scripts/sala.gd.
func _build_room() -> void:
	Sala.build(world, {"jogo": "cartada", "parede": Color(0.4, 0.14, 0.4), "tapete_tam": Vector2(5.6, 5.6), "mesa_y": TABLE_Y, "cartaz_x": -0.9,
		"destaque": Color(1, 0.6, 0.5)})


func _build_table() -> void:
	var top := CylinderMesh.new()
	top.top_radius = TABLE_R
	top.bottom_radius = TABLE_R
	top.height = 0.04
	top.radial_segments = 64
	var felt := MeshInstance3D.new()
	felt.mesh = top
	felt.material_override = Moveis.Mat.felt(Color(0.1, 0.13, 0.26))   # feltro azul-escuro
	felt.position = Vector3(0, TABLE_Y - 0.02, 0)
	world.add_child(felt)
	var movel := Moveis.na_altura(Moveis.model("jogo_mesa_cartada"), TABLE_Y)   # borda, saia, pés e enfeites: tools/blender_jogos.py
	if movel != null:
		world.add_child(movel)
	# anel em volta do monte: mostra a cor que vale e gira no sentido do jogo
	var ring := TorusMesh.new()
	ring.inner_radius = 0.4
	ring.outer_radius = 0.44
	ring.rings = 48
	color_ring = MeshInstance3D.new()
	color_ring.mesh = ring
	var m := _mat(Color.WHITE, 0.3)
	m.emission_enabled = true
	m.emission_energy_multiplier = 0.8
	color_ring.material_override = m
	color_ring.position = Vector3(0, TABLE_Y + 0.003, 0)
	color_ring.scale = Vector3(1, 0.3, 1)
	world.add_child(color_ring)
	for k in 6:   # setinhas em cima do anel
		var cone := PrismMesh.new()
		cone.size = Vector3(0.1, 0.11, 0.02)
		var am := MeshInstance3D.new()
		am.mesh = cone
		am.material_override = m
		var holder := Node3D.new()
		var ang := k * TAU / 6.0
		holder.position = Vector3(cos(ang) * 0.42, 0.012, sin(ang) * 0.42)
		holder.set_meta("ang", -ang - PI)
		am.rotation.x = -PI / 2
		holder.add_child(am)
		color_ring.add_child(holder)
	var title := Label3D.new()
	title.text = "CARTADA MALUCA"
	title.font = UITheme.title_font()
	title.font_size = 64
	title.pixel_size = 0.0016
	title.modulate = Color(1, 0.85, 0.4, 0.7)
	title.rotation = Vector3(-PI / 2, 0, 0)
	title.position = Vector3(0, TABLE_Y + 0.002, 0.7)
	world.add_child(title)


func _build_chair(seat: Node3D) -> void:
	if Moveis.chair(seat):   # cadeira estofada do Blender
		return
	var c := Color(0.3, 0.1, 0.35)
	_box(Vector3(0.45, 0.08, 0.45), c, Vector3(0, 0.45, 0), seat)
	_box(Vector3(0.45, 0.55, 0.07), c, Vector3(0, 0.76, 0.22), seat)
	_box(Vector3(0.06, 0.42, 0.06), Color(0.8, 0.65, 0.3), Vector3(0, 0.21, 0), seat)


# ---------------------------------------------------------------- interface

func _label(text: String, size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	return l


func _button(text: String, c: Color) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(110, 44)
	b.add_theme_stylebox_override("normal", UITheme._box(c, c.darkened(0.55), 10, 8, 5))
	b.add_theme_stylebox_override("hover", UITheme._box(c.lightened(0.15), c.darkened(0.55), 10, 8, 5))
	b.add_theme_stylebox_override("pressed", UITheme._box(c.darkened(0.15), c.darkened(0.55), 10, 8, 1))
	b.add_theme_color_override("font_color", Color.WHITE)
	UITheme.add_juice(b)
	return b


func _panel_box(alpha := 0.9) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.05, 0.04, 0.06, alpha)
	s.border_color = Color(1, 1, 1, 0.08)
	s.set_border_width_all(1)
	s.set_corner_radius_all(10)
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	return s


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	sfx = AudioStreamPlayer.new()
	sfx.bus = "SFX"
	sfx.volume_db = -7.0
	add_child(sfx)

	faixa = Hud.faixa(layer)
	var info := PanelContainer.new()
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	info.add_theme_stylebox_override("panel", _panel_box(0.55))
	info.position = Vector2(14, 112)
	var ib := VBoxContainer.new()
	info.add_child(ib)
	info_title = _label("", 17)
	info_title.add_theme_color_override("font_color", UITheme.GOLD)
	ib.add_child(info_title)
	log_label = _label("", 14)
	ib.add_child(log_label)
	vale_box = PanelContainer.new()
	vale_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	vale_box.visible = false
	var vr := HBoxContainer.new()
	vr.add_theme_constant_override("separation", 8)
	vale_box.add_child(vr)
	sentido = UITheme.figura("arrow-clockwise", 22)
	vr.add_child(sentido)
	vale_label = _label("", 18)
	vr.add_child(vale_label)

	var right := HBoxContainer.new()
	right.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	right.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	right.position = Vector2(-12, 12)
	right.add_theme_constant_override("separation", 6)
	layer.add_child(right)
	preload("res://scripts/ui/sair.gd").livra(faixa, right)
	btn_cam = UITheme.botao_icone("eye", "Trocar a câmera: olhos, em volta da mesa e livre (V)\nPara olhar em volta: botão direito, setas do teclado ou o mouse na lateral", _toggle_view)
	right.add_child(btn_cam)
	var info_btn := UITheme.botao_icone("info", "", func(): pass)
	right.add_child(info_btn)
	Hud.ao_passar(layer, info_btn, [info], 60)
	right.add_child(preload("res://scripts/gestos_mesa.gd").botao())
	right.add_child(Viva.botao())
	right.add_child(OptionsMenu.vozes(self))
	right.add_child(preload("res://scripts/ui/leitor.gd").botao_manual(self, "cartada"))
	right.add_child(UITheme.botao_icone("gear", "Opções (Esc)", func(): options.visible = not options.visible))
	right.add_child(UITheme.botao_icone("sign-out", "Sair da mesa", func(): preload("res://scripts/ui/sair.gd").pede(self, _leave)))

	var tray := PanelContainer.new()
	tray.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	tray.add_to_group("barra_de_baixo")   # o chat e o microfone ficam em cima dela
	tray.grow_vertical = Control.GROW_DIRECTION_BEGIN
	tray.add_theme_stylebox_override("panel", Hud.fundo_bandeja())
	layer.add_child(tray)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	tray.add_child(col)
	status_label = _label("", 18)
	status_label.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var linha := HBoxContainer.new()   # a cor que vale fica aqui embaixo, junto do aviso (em cima tapava quem senta na frente)
	linha.alignment = BoxContainer.ALIGNMENT_CENTER
	linha.add_theme_constant_override("separation", 10)
	linha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	linha.add_child(vale_box)
	linha.add_child(status_label)
	col.add_child(linha)
	var hand_row := HBoxContainer.new()
	hand_row.alignment = BoxContainer.ALIGNMENT_CENTER
	hand_row.add_theme_constant_override("separation", 14)
	col.add_child(hand_row)
	hand_box = HBoxContainer.new()
	hand_box.alignment = BoxContainer.ALIGNMENT_CENTER
	hand_box.custom_minimum_size = Vector2(0, CARD_W * 1.5 + 14)
	hand_row.add_child(hand_box)
	var acts := VBoxContainer.new()
	acts.alignment = BoxContainer.ALIGNMENT_CENTER
	acts.add_theme_constant_override("separation", 6)
	hand_row.add_child(acts)
	btn_draw = _button("Comprar (C)", UITheme.BLUE)
	btn_draw.custom_minimum_size = Vector2(150, 46)
	btn_draw.pressed.connect(func(): _mine("draw"))
	acts.add_child(btn_draw)
	btn_pass = _button("Passar (P)", Color(0.4, 0.38, 0.42))
	btn_pass.custom_minimum_size = Vector2(150, 46)
	btn_pass.pressed.connect(func(): _mine("pass"))
	acts.add_child(btn_pass)

	btn_accept = _button("Comprar 4", UITheme.BLUE)
	btn_accept.pressed.connect(func(): _mine("accept"))
	btn_doubt = _button("Duvidar! 🤨", UITheme.RED)
	btn_doubt.tooltip_text = "Se ele tinha carta da cor, compra 4 no seu lugar. Se não tinha, você compra 6."
	btn_doubt.pressed.connect(func(): _mine("doubt"))
	btn_call = _button("ÚLTIMA! (U)", Color(0.9, 0.55, 0.05))
	btn_call.pressed.connect(func(): _mine("call"))
	btn_catch = _button("PEGAR! (G)", UITheme.RED)
	btn_catch.tooltip_text = "Ficou com 1 carta e não avisou: compra 2"
	btn_catch.pressed.connect(func(): _mine("catch"))
	for b in [btn_accept, btn_doubt, btn_call, btn_catch]:
		b.custom_minimum_size = Vector2(150, 46)
		b.visible = false
		acts.add_child(b)

	# escolher a cor do curinga
	pick_panel = PanelContainer.new()
	var psb := _panel_box(0.96)
	psb.border_color = UITheme.GOLD.darkened(0.3)
	psb.set_border_width_all(2)
	psb.content_margin_left = 24
	psb.content_margin_right = 24
	psb.content_margin_top = 14
	psb.content_margin_bottom = 16
	pick_panel.add_theme_stylebox_override("panel", psb)
	pick_panel.set_anchors_preset(Control.PRESET_CENTER)
	pick_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	pick_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	pick_panel.position.y -= 60
	pick_panel.visible = false
	layer.add_child(pick_panel)
	var pb := VBoxContainer.new()
	pb.add_theme_constant_override("separation", 10)
	pick_panel.add_child(pb)
	var pt := _label("Escolha a cor", 24)
	pt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pb.add_child(pt)
	var prow := HBoxContainer.new()
	prow.add_theme_constant_override("separation", 10)
	pb.add_child(prow)
	for c in CG.COLORS:
		var cb := _button(CG.COLOR_NAMES[c].capitalize(), CARD_COLORS[c])
		cb.custom_minimum_size = Vector2(120, 60)
		var cc: String = c
		cb.pressed.connect(func():
			pick_panel.visible = false
			if _pending_wild != "":
				_mine("play", _pending_wild, cc)
				_pending_wild = "")
		prow.add_child(cb)

	var sg := Hud.saguao(layer, "Cartada Maluca", "cards", "Jogue uma carta da mesma cor, número ou símbolo. Ficou com 1 carta? Avise ÚLTIMA! ou alguém te pega (+2). O +4 só vale sem carta da cor da mesa: desconfiou, duvide!",
		[func():
			_add_bot()
			_after_change(),
		func():
			_remove_bot()
			_after_change(),
		_start_match], func(): return looks)
	lobby_panel = sg.painel
	lobby_list = sg.vagas
	lobby_buttons = sg.botoes

	banner = _label("", 44)
	banner.add_theme_font_override("font", UITheme.title_font())
	banner.add_theme_color_override("font_color", UITheme.GOLD)
	banner.add_theme_constant_override("outline_size", 14)
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.set_anchors_preset(Control.PRESET_CENTER)
	banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	banner.grow_vertical = Control.GROW_DIRECTION_BOTH
	banner.position.y -= 170
	banner.visible = false
	layer.add_child(banner)

	options = OptionsMenu.new()
	options.visible = false
	layer.add_child(options)


# ---------------------------------------------------------------- teste (prints)

## "-- --shot arquivo.png [--deal] [--third]": começa com 6 na mesa e joga até a sua vez.
func _screenshot_mode(path: String, args: PackedStringArray) -> void:
	if args.has("--deal") and not Net.is_client():
		for k in 2:
			_add_bot()
		_start_match()
		_bots_running = true
		var guard := 0
		while game.phase == "play" and order[game.turn] != my_seat and guard < 40:
			guard += 1
			var mv: Array = game.bot_move(game.turn)
			_do(game.turn, mv[0], mv[1], mv[2])
			_set_state(_snap_for(my_seat))
		if args.has("--desafio"):   # teste: alguém jogou +4 em mim
			game.pending = {"from": game._next(game.turn, -1), "guilty": true}
			game.vulnerable = game._next(game.turn, 1)
		_after_change()
	if args.has("--third"):
		_toggle_view()
	if args.has("--falar"):   # teste: um bicho fala (balão + voz)
		for s in kinds.size():
			if kinds[s] == "bot" and str(looks[s]) == "tartaruga":
				_toon_event(s, "win", Chars.line(str(looks[s]), "win"))
				break
	for _f in (150 if Net.is_client() else 40):
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(path)
	get_tree().quit()
