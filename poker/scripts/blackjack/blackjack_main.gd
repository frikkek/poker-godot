## Mesa de Blackjack (21): mesa em meia-lua, até 5 jogadores sentados e a banca (um bicho em pé) do outro lado.
## Modos (Net.mode): SOLO (você + bichos), HOST (você hospeda; amigos + bichos), CLIENT (entrou na mesa de alguém).
## O host roda as regras (blackjack_game.gd) e manda a visão para todos (a carta virada da banca vai como "").
extends Control

const BJ := preload("res://scripts/blackjack/blackjack_game.gd")
const CardArt := preload("res://scripts/poker/card_art.gd")
const Cards := preload("res://scripts/poker/cards.gd")
const Toon := preload("res://scripts/toon.gd")
const Chars := preload("res://scripts/characters.gd")
const UITheme := preload("res://scripts/ui/ui_theme.gd")
const OptionsMenu := preload("res://scripts/ui/options_menu.gd")
const Sfx := preload("res://scripts/sfx.gd")

const SEATS := 5
const TABLE_Y := 0.76
const RX := 1.5            # mesa oval: raio em x e em z
const RZ := 1.05
const CARD := Vector2(0.12, 0.168)
const BOT_MIN := 0.7
const BOT_MAX := 1.3
const NEXT_ROUND := 5.0
const OWN_LAYER := 2
const SEAT_PREF := [1, 3, 0, 4]
const DEALER_ID := "ziriguidum"
const BET_STEPS := [10, 25, 50, 100]

# --- mesa (host/solo controlam; cliente só recebe)
var kinds: Array = ["empty", "empty", "you", "empty", "empty"]   # você senta no meio
var names: Array = ["", "", "", "", ""]
var looks: Array = ["human", "human", "human", "human", "human"]
var faces := {}
var peer_seat := {}
var game: RefCounted
var order: Array = []          # índice no jogo → cadeira
var my_seat := 2
var state := {}
var _bots_running := false
var _next_round_at := 0.0
var _last_phase := ""

# --- cena
var font: Font
var world: Node3D
var camera: Camera3D
var head_pivot: Node3D
var head_yaw := 0.0
var head_pitch := -0.55
var orbit: Node3D
var third_person := false
var btn_cam: Button
var seat_nodes: Array = []
var body_nodes: Array = []
var toons: Array = [null, null, null, null, null]
var tags: Array = [null, null, null, null, null]
var voices: Array = []
var dealer_toon: Node3D
var cards_root: Node3D

# --- interface
var info_title: Label
var log_label: Label
var status_label: Label
var hand_label: Label
var bet_row: HBoxContainer
var act_row: HBoxContainer
var btn_double: Button
var bet_amount := 25
var bet_btn: Button
var lobby_panel: PanelContainer
var lobby_list: Label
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
	_build_environment()
	_build_room()
	_build_table()
	for s in SEATS:
		var a := _seat_angle(s)
		var n := Node3D.new()
		n.position = Vector3(cos(a) * (RX + 0.42), 0, sin(a) * (RZ + 0.42))
		n.rotation.y = atan2(n.position.x, n.position.z)
		world.add_child(n)
		seat_nodes.append(n)
		_build_chair(n)
		var body := Node3D.new()
		n.add_child(body)
		body_nodes.append(body)
		var tag := Label3D.new()
		tag.font = font
		tag.font_size = 56
		tag.pixel_size = 0.0012
		tag.outline_size = 14
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		tag.no_depth_test = true
		tag.position = Vector3(0, 1.62, 0)
		n.add_child(tag)
		tags[s] = tag
		var vo: Node3D = preload("res://scripts/voice_out.gd").new()
		vo.position = Vector3(0, 1.3, -0.1)
		n.add_child(vo)
		voices.append(vo)
	# a banca: um bicho em pé do outro lado da mesa
	dealer_toon = Toon.new()
	dealer_toon.standing = true
	dealer_toon.setup(Chars.by_id(DEALER_ID), 1)
	dealer_toon.scale = Vector3.ONE * 1.35
	dealer_toon.position = Vector3(0, 0, -RZ - 0.35)
	dealer_toon.rotation.y = PI
	world.add_child(dealer_toon)
	head_pivot = Node3D.new()
	head_pivot.position = Vector3(0, 1.07, 0)
	seat_nodes[my_seat].add_child(head_pivot)
	camera = Camera3D.new()
	camera.fov = 70
	camera.position = Vector3(0, 0.42, 0.3)
	camera.cull_mask = 0xFFFFF & ~OWN_LAYER
	head_pivot.add_child(camera)
	camera.current = true
	orbit = preload("res://scripts/orbit_cam.gd").new()
	orbit.position = Vector3(0, TABLE_Y, 0)
	orbit.dist = 2.8
	world.add_child(orbit)
	cards_root = Node3D.new()
	world.add_child(cards_root)
	_build_hud()
	Net.hook(self, Settings.changed, func(): refresh())
	Settings.voice_chunk.connect(_on_my_voice)

	if Net.is_client():
		Net.state_received.connect(_set_state)
		Net.hook(self, Net.faces_received, func(f):
			faces = f
			_apply_faces())
		Net.toon_event.connect(_toon_event)
		Net.voice_received.connect(_play_voice)
		Net.hook(self, Net.disconnected, func(reason):
			status_label.text = "Desconectado: %s" % reason
			await get_tree().create_timer(2.5).timeout
			get_tree().change_scene_to_file("res://scenes/menu.tscn"))
		refresh()   # já mostra a tela de espera certa antes do primeiro estado chegar
		if not Net.last_faces.is_empty():
			faces = Net.last_faces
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
			Net.hook(self, Net.voice_from_peer, func(id, data):
				if peer_seat.has(id):
					_play_voice(peer_seat[id], data)
					Net.broadcast_voice(peer_seat[id], data, id))
		else:
			_add_bot()
			_add_bot()
		_after_change()

	var args := OS.get_cmdline_user_args()
	var idx := args.find("--shot")
	if idx != -1 and idx + 1 < args.size():
		await _screenshot_mode(args[idx + 1], args)


# ---------------------------------------------------------------- host / solo

func _free_seat() -> int:
	for s in SEAT_PREF:
		if kinds[s] == "empty":
			return s
	return -1


func _add_bot() -> void:
	var s := _free_seat()
	if s == -1 or game != null:
		return
	for c in Chars.LIST:
		if not looks.has(c.id) and c.id != DEALER_ID:
			kinds[s] = "bot"
			names[s] = c.name
			looks[s] = c.id
			return


func _remove_bot() -> void:
	if game != null:
		return
	for s in [4, 0, 3, 1]:
		if kinds[s] == "bot":
			kinds[s] = "empty"
			names[s] = ""
			looks[s] = "human"
			return


func _start_match() -> void:
	order = []
	var ns: Array = []
	for s in SEATS:
		if kinds[s] != "empty":
			order.append(s)
			ns.append(names[s])
	if order.is_empty():
		return
	game = BJ.new(ns)
	_after_change()


func _gi(seat: int) -> int:
	return order.find(seat)


func _after_change() -> void:
	var seated := 0
	for k in kinds:
		if k != "empty":
			seated += 1
	Net.room_players = seated
	var snap := _snap()
	for id in peer_seat:
		Net.send_state(id, snap)
	_set_state(snap)
	if game == null:
		return
	if game.phase == "done" and _next_round_at <= 0.0:
		_next_round_at = Time.get_ticks_msec() / 1000.0 + NEXT_ROUND
		var rn: int = game.round_number
		Net.after(self, NEXT_ROUND, func():
			_next_round_at = 0.0
			if game != null and game.round_number == rn:
				game.new_round()
				_after_change())
	_run_bots()


func _snap() -> Dictionary:
	var s := {"kinds": kinds, "names": names, "looks": looks, "order": order, "lobby": game == null}
	if game != null:
		s.merge(game.snapshot())
	return s


func _run_bots() -> void:
	if _bots_running or game == null:
		return
	_bots_running = true
	while game != null:
		await get_tree().create_timer(randf_range(BOT_MIN, BOT_MAX)).timeout
		if game == null:
			break
		var acted := false
		if game.phase == "bet":
			for gi in order.size():
				if kinds[order[gi]] == "bot" and game.players[gi].state == "bet":
					_do(gi, "bet", game.bot_bet(gi))
					acted = true
					break
		elif game.phase == "play" and game.to_act >= 0 and kinds[order[game.to_act]] == "bot":
			_do(game.to_act, game.bot_action(game.to_act))
			acted = true
		if not acted:
			break
		_bots_running = false
		_after_change()
		_bots_running = true
	_bots_running = false


func _do(gi: int, action: String, amount := 0) -> String:
	var seat: int = order[gi]
	var before: String = game.phase
	var err := ""
	if action == "bet":
		err = game.place_bet(gi, amount)
	else:
		err = game.act(gi, action)
	if err != "":
		return err
	match action:
		"bet": _toon(seat, "check")
		"hit": _toon(seat, "think")
		"double": _toon(seat, "raise")
	if game.players[gi].state == "bust":
		_toon(seat, "lose")
	if before != "done" and game.phase == "done":
		for gj in order.size():
			var r: String = game.players[gj].result
			if r == "BLACKJACK!":
				_toon(order[gj], "win")
			elif r == "ganhou":
				_toon(order[gj], "raise")
			elif r == "perdeu" and BJ.is_blackjack(game.dealer):
				_toon(order[gj], "shock")
	return ""


func _toon(seat: int, kind: String) -> void:
	_toon_event(seat, kind, "")
	Net.broadcast_toon(seat, kind, "")


func _on_peer_joined(id: int, pname: String, face_png: PackedByteArray, look: String) -> void:
	var s := _free_seat()
	if s == -1 and game == null:
		for b in [4, 0, 3, 1]:
			if kinds[b] == "bot":
				s = b
				break
	if s == -1 or game != null:
		Net.send_reject(id, "a mesa está cheia" if game == null else "a partida já começou (espere acabar)")
		return
	kinds[s] = "peer"
	names[s] = pname if pname != "" else "Amigo"
	looks[s] = look
	faces[s] = face_png
	peer_seat[id] = s
	Net.send_welcome(id, s)
	Net.broadcast_faces(faces)
	_after_change()


func _on_peer_left(id: int) -> void:
	if not peer_seat.has(id):
		return
	var s: int = peer_seat[id]
	peer_seat.erase(id)
	faces.erase(s)
	if game == null:
		kinds[s] = "empty"
		names[s] = ""
	else:
		kinds[s] = "bot"
		for c in Chars.LIST:
			if not looks.has(c.id) and c.id != DEALER_ID:
				looks[s] = c.id
				break
	_after_change()


func _on_action_requested(id: int, action: String, amount: int) -> void:
	if game == null or not peer_seat.has(id):
		return
	if _do(_gi(peer_seat[id]), action, amount) == "":
		_after_change()


func _mine(action: String, amount := 0) -> void:
	if state.is_empty() or state.get("lobby", true):
		return
	if Net.is_client():
		Net.request_action(action, amount)
		return
	var err := _do(_gi(my_seat), action, amount)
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
	get_tree().change_scene_to_file("res://scenes/menu.tscn")


func _set_state(snap: Dictionary) -> void:
	state = snap
	kinds = snap.kinds
	names = snap.names
	looks = snap.looks
	order = snap.order
	refresh()


# ---------------------------------------------------------------- desenho

## Cadeiras em arco do lado de cá da mesa (a banca fica do outro lado).
func _seat_angle(s: int) -> float:
	return PI / 2 + (2 - s) * 0.6


func refresh() -> void:
	for s in SEATS:
		body_nodes[s].visible = kinds[s] != "empty"
		_set_look(s, "human" if kinds[s] == "empty" else str(looks[s]))
	_apply_faces()
	_draw_cards()
	_update_hud()


func _set_look(s: int, id: String) -> void:
	var old: Node3D = toons[s]
	if old != null and str(old.get_meta("key", "")) == id:
		return
	if old != null:
		old.queue_free()
	var t := Toon.new()
	t.setup(Chars.by_id(id), OWN_LAYER if s == my_seat else 1)
	t.set_meta("key", id)
	body_nodes[s].add_child(t)
	toons[s] = t


func _apply_faces() -> void:
	for s in SEATS:
		var t: Node3D = toons[s]
		if t == null or t.face_quad == null:
			continue
		var img: Image = Settings.default_face()
		if s == my_seat:
			img = Settings.load_face()
		elif faces.has(s):
			var im := Image.new()
			if im.load_png_from_buffer(faces[s]) == OK:
				img = im
		var m := StandardMaterial3D.new()
		m.albedo_texture = ImageTexture.create_from_image(img)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
		m.roughness = 1.0
		t.face_quad.material_override = m


func _card_mesh(code: String) -> MeshInstance3D:
	var q := QuadMesh.new()
	q.size = CARD
	var mi := MeshInstance3D.new()
	mi.mesh = q
	var m := StandardMaterial3D.new()
	var tex: Texture2D = CardArt.back_texture(Settings.card_skin, Settings.back_color) if code == "" else CardArt.face_texture(Settings.card_skin, code)
	m.albedo_texture = tex
	m.roughness = 0.6
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	mi.material_override = m
	mi.rotation.x = -PI / 2
	return mi


## Cartas: as de cada jogador em leque na frente dele; as da banca do lado dela; fichas apostadas.
func _draw_cards() -> void:
	for c in cards_root.get_children():
		c.queue_free()
	if state.get("lobby", true):
		return
	var ps: Array = state.players
	for gi in ps.size():
		var seat: int = order[gi]
		var hand: Array = ps[gi].hand
		var base: Transform3D = seat_nodes[seat].global_transform
		for k in hand.size():
			var cm := _card_mesh(str(hand[k]))
			cards_root.add_child(cm)
			var local := Vector3((k - (hand.size() - 1) / 2.0) * 0.07, TABLE_Y + 0.003 + k * 0.001, -0.85 - k * 0.015)
			cm.global_position = base * local
			cm.global_rotation = Vector3(-PI / 2, seat_nodes[seat].rotation.y, 0)
		if int(ps[gi].bet) > 0:
			_chip_stack(base * Vector3(0, TABLE_Y, -0.58), int(ps[gi].bet))
	var d: Array = state.dealer
	for k in d.size():
		var cm := _card_mesh(str(d[k]))
		cards_root.add_child(cm)
		cm.position = Vector3((k - (d.size() - 1) / 2.0) * 0.14, TABLE_Y + 0.003, -RZ + 0.38)
		cm.rotation = Vector3(-PI / 2, 0, 0)


func _chip_stack(at: Vector3, amount: int) -> void:
	var colors := [Color(0.9, 0.9, 0.9), Color(0.85, 0.15, 0.15), Color(0.15, 0.55, 0.25), Color(0.1, 0.1, 0.12)]
	var n := clampi(amount / 10, 1, 14)
	for k in n:
		var c := CylinderMesh.new()
		c.top_radius = 0.022
		c.bottom_radius = 0.022
		c.height = 0.007
		c.radial_segments = 16
		var mi := MeshInstance3D.new()
		mi.mesh = c
		var m := StandardMaterial3D.new()
		m.albedo_color = colors[k % colors.size()]
		m.roughness = 0.5
		mi.material_override = m
		cards_root.add_child(mi)
		mi.global_position = at + Vector3(0, 0.004 + k * 0.0072, 0)


func _update_hud() -> void:
	var lobby: bool = state.get("lobby", true)
	lobby_panel.visible = lobby
	var hosting := not Net.is_client()
	lobby_buttons.visible = hosting
	var lines: Array[String] = []
	for s in SEATS:
		var who: String = "— vazio —"
		match kinds[s]:
			"you": who = names[s] + " (host)" if Net.is_host() else names[s]
			"peer": who = names[s]
			"bot": who = names[s] + "  (bicho)"
		if s == my_seat and kinds[s] != "empty":
			who += "  ← você"
		lines.append("Lugar %d:  %s" % [s + 1, who])
	lobby_list.text = "\n".join(lines)
	for s in SEATS:
		tags[s].text = names[s] if kinds[s] != "empty" and s != my_seat else ""
	if lobby:
		info_title.text = "Blackjack  •  esperando jogadores"
		log_label.text = "Chegue o mais perto de 21 sem passar.\nBanca compra até 17. Blackjack paga 3:2."
		status_label.text = "Chame bichos ou amigos e clique em Começar" if hosting else "Esperando o host começar..."
		hand_label.text = ""
		bet_row.visible = false
		act_row.visible = false
		return

	var ps: Array = state.players
	var my_gi := order.find(my_seat)
	var phase: String = state.phase
	info_title.text = "Rodada %d  •  Banca: %s" % [int(state.round_number), str(state.dealer_value) if not state.dealer.is_empty() else "—"]
	log_label.text = "\n".join(state.history)
	for gi in ps.size():
		var seat: int = order[gi]
		if seat == my_seat:
			continue
		var p: Dictionary = ps[gi]
		var extra := ""
		if p.result != "":
			extra = "\n" + str(p.result)
		elif not p.hand.is_empty():
			extra = "\n%d" % int(p.value)
		tags[seat].text = "%s  •  %d%s" % [p.name, int(p.chips), extra]
		tags[seat].modulate = UITheme.GOLD if gi == state.to_act else Color.WHITE
	if my_gi == -1:
		return
	var me: Dictionary = ps[my_gi]
	hand_label.text = "Fichas: %d%s%s" % [int(me.chips), ("   •   Aposta: %d" % int(me.bet)) if int(me.bet) > 0 else "",
		("   •   Sua mão: %d" % int(me.value)) if not me.hand.is_empty() else ""]
	bet_row.visible = phase == "bet" and me.state == "bet"
	var my_turn: bool = phase == "play" and int(state.to_act) == my_gi
	act_row.visible = my_turn
	btn_double.visible = my_turn and me.hand.size() == 2 and int(me.chips) >= int(me.bet)
	bet_amount = clampi(bet_amount, BJ.MIN_BET, maxi(BJ.MIN_BET, int(me.chips)))
	bet_btn.text = "Apostar %d ▶" % bet_amount
	status_label.add_theme_color_override("font_color", UITheme.INK)
	match phase:
		"bet":
			status_label.text = "Escolha a aposta" if me.state == "bet" else "Esperando os outros apostarem..."
		"play":
			if my_turn:
				status_label.add_theme_color_override("font_color", UITheme.GOLD)
				status_label.text = "▶ SUA VEZ — você tem %d" % int(me.value)
				if _last_phase != "myturn":
					sfx.stream = Sfx.turn()
					sfx.play()
			elif int(state.to_act) >= 0:
				status_label.text = "Vez de %s..." % ps[int(state.to_act)].name
		"done":
			var r: String = str(me.result)
			status_label.text = "%s  (%+d)  —  próxima rodada já já" % [r.to_upper(), int(me.delta)]
			if _last_phase != "done":
				_show_banner(r.to_upper(), int(me.delta) > 0)
	_last_phase = "myturn" if my_turn else phase


func _show_banner(text: String, won: bool) -> void:
	banner.text = text
	banner.visible = true
	banner.pivot_offset = banner.size / 2
	banner.scale = Vector2(0.3, 0.3)
	var tw := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(banner, "scale", Vector2.ONE, 0.35)
	tw.tween_interval(2.5)
	tw.tween_callback(func(): banner.visible = false)
	sfx.stream = Sfx.win() if won else Sfx.chip()
	sfx.play()


# ---------------------------------------------------------------- bichos e voz

func _toon_event(seat: int, kind: String, _text: String) -> void:
	if seat < 0 or seat >= SEATS:
		return
	var t: Node3D = toons[seat]
	if t != null and kind != "":
		t.react(kind)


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
	head_pivot.rotation = Vector3(head_pitch, head_yaw, 0)
	# todo mundo olha para quem está jogando (ou para a banca)
	var actor := -1
	if not state.is_empty() and not state.get("lobby", true) and int(state.get("to_act", -1)) >= 0:
		actor = order[int(state.to_act)]
	for s in SEATS:
		var t: Node3D = toons[s]
		if t == null:
			continue
		if s != my_seat:
			var target := dealer_toon.global_position + Vector3(0, 1.4, 0)
			if actor >= 0 and actor != s:
				target = seat_nodes[actor].global_position + Vector3(0, 1.2, 0)
			var local: Vector3 = seat_nodes[s].to_local(target) - seat_nodes[s].to_local(t.head.global_position)
			t.head.rotation.y = lerp_angle(t.head.rotation.y, clampf(atan2(-local.x, -local.z), -1.3, 1.3), delta * 6.0)
			t.head.rotation.x = lerp_angle(t.head.rotation.x, clampf(atan2(local.y, Vector2(local.x, local.z).length()), -0.8, 0.4), delta * 6.0)
		t.mic_level = Settings.mic_level if s == my_seat else voices[s].level
		if tags[s] != null and s != my_seat and voices[s].talking():
			tags[s].modulate = Color(0.55, 1, 0.6)


func _toggle_view() -> void:
	third_person = not third_person
	if third_person:
		orbit.camera.current = true
	else:
		camera.current = true
	if btn_cam != null:
		btn_cam.text = "🎥 3ª pessoa (V)" if third_person else "👁 1ª pessoa (V)"


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ESCAPE: options.visible = not options.visible
			KEY_V: _toggle_view()
			KEY_H: if act_row.visible: _mine("hit")
			KEY_S: if act_row.visible: _mine("stand")
			KEY_D: if btn_double.visible: _mine("double")
		return
	if third_person and orbit.handle(event):
		return
	if event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		var k := 0.002 + Settings.mouse_sensitivity * 0.008
		var dy: float = event.relative.y * (-1.0 if Settings.invert_y else 1.0)
		head_yaw = clampf(head_yaw - event.relative.x * k, -1.7, 1.7)
		head_pitch = clampf(head_pitch - dy * k, -1.1, 0.5)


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


func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.32, 0.26, 0.24)
	env.ambient_light_energy = 0.55
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.ssao_enabled = true
	env.glow_enabled = true
	env.glow_intensity = 0.4
	env.glow_hdr_threshold = 2.0
	var we := WorldEnvironment.new()
	we.environment = env
	world.add_child(we)
	var spot := SpotLight3D.new()
	spot.position = Vector3(0, 2.5, 0)
	spot.rotation_degrees = Vector3(-90, 0, 0)
	spot.light_color = Color(1.0, 0.88, 0.68)
	spot.light_energy = 3.0
	spot.spot_range = 5.0
	spot.spot_angle = 62.0
	spot.spot_angle_attenuation = 1.6
	spot.light_size = 0.3
	spot.shadow_enabled = true
	spot.shadow_opacity = 0.6
	world.add_child(spot)
	var fill := OmniLight3D.new()
	fill.position = Vector3(0, 1.6, 1.0)
	fill.light_color = Color(1.0, 0.8, 0.6)
	fill.light_energy = 0.8
	fill.omni_range = 4.0
	world.add_child(fill)
	var shade := CylinderMesh.new()
	shade.top_radius = 0.1
	shade.bottom_radius = 0.42
	shade.height = 0.22
	var sh := MeshInstance3D.new()
	sh.mesh = shade
	sh.material_override = _mat(Color(0.1, 0.3, 0.15), 0.4)
	sh.position = Vector3(0, 2.6, 0)
	world.add_child(sh)


func _build_room() -> void:
	var wall := Color(0.2, 0.09, 0.08)   # sala do blackjack: paredes vinho
	_box(Vector3(10, 0.1, 10), Color(0.1, 0.07, 0.05), Vector3(0, -0.05, 0))
	_box(Vector3(10, 3.2, 0.1), wall, Vector3(0, 1.6, -5))
	_box(Vector3(10, 3.2, 0.1), wall, Vector3(0, 1.6, 5))
	_box(Vector3(0.1, 3.2, 10), wall, Vector3(-5, 1.6, 0))
	_box(Vector3(0.1, 3.2, 10), wall, Vector3(5, 1.6, 0))
	for p in [Vector3(-2.5, 1.9, -4.9), Vector3(2.5, 1.9, -4.9), Vector3(-4.9, 1.9, 0), Vector3(4.9, 1.9, 0)]:
		var lamp := _box(Vector3(0.22, 0.32, 0.22), Color(1, 0.7, 0.4), p)
		var lm: StandardMaterial3D = lamp.material_override
		lm.emission_enabled = true
		lm.emission = Color(1, 0.6, 0.3)
		lm.emission_energy_multiplier = 2.5
		var ol := OmniLight3D.new()
		ol.position = p * 0.94
		ol.light_color = Color(1, 0.6, 0.35)
		ol.light_energy = 1.0
		ol.omni_range = 3.0
		world.add_child(ol)
	var juke: Node3D = preload("res://scripts/jukebox.gd").new()
	juke.position = Vector3(2.2, 0, -4.55)
	juke.scale = Vector3.ONE * 1.5
	juke.rotation.y = -0.12
	world.add_child(juke)


## Mesa oval de feltro verde com borda acolchoada e a faixa "BLACKJACK PAGA 3 PARA 2".
func _build_table() -> void:
	var top := CylinderMesh.new()
	top.top_radius = 1.0
	top.bottom_radius = 1.0
	top.height = 0.04
	top.radial_segments = 64
	var felt := MeshInstance3D.new()
	felt.mesh = top
	felt.material_override = _mat(Settings.FELT_COLORS[Settings.felt_color], 0.95)
	felt.scale = Vector3(RX, 1, RZ)
	felt.position = Vector3(0, TABLE_Y - 0.02, 0)
	world.add_child(felt)
	var rail := TorusMesh.new()
	rail.inner_radius = 0.96
	rail.outer_radius = 1.08
	rail.rings = 64
	var rm := MeshInstance3D.new()
	rm.mesh = rail
	rm.material_override = _mat(Color(0.18, 0.08, 0.05), 0.4)
	rm.scale = Vector3(RX, 1.4, RZ)
	rm.position = Vector3(0, TABLE_Y, 0)
	world.add_child(rm)
	var base := CylinderMesh.new()
	base.top_radius = 0.25
	base.bottom_radius = 0.4
	base.height = TABLE_Y - 0.04
	var bm := MeshInstance3D.new()
	bm.mesh = base
	bm.material_override = _mat(Color(0.15, 0.07, 0.04))
	bm.position = Vector3(0, (TABLE_Y - 0.04) / 2, 0)
	world.add_child(bm)
	var sign := Label3D.new()
	sign.text = "BLACKJACK PAGA 3 PARA 2\nBanca para no 17"
	sign.font = font
	sign.font_size = 48
	sign.pixel_size = 0.0018
	sign.modulate = Color(1, 0.85, 0.4, 0.85)
	sign.position = Vector3(0, TABLE_Y + 0.002, -0.05)
	sign.rotation = Vector3(-PI / 2, 0, 0)
	world.add_child(sign)
	# arcos dourados marcando o lugar de cada um
	for s in SEATS:
		var a := _seat_angle(s)
		var ring := TorusMesh.new()
		ring.inner_radius = 0.07
		ring.outer_radius = 0.08
		var ri := MeshInstance3D.new()
		ri.mesh = ring
		ri.material_override = _mat(Color(1, 0.8, 0.35), 0.3)
		ri.position = Vector3(cos(a) * (RX - 0.16), TABLE_Y + 0.002, sin(a) * (RZ - 0.16))
		world.add_child(ri)


func _build_chair(seat: Node3D) -> void:
	var c := Color(0.35, 0.05, 0.06)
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
	s.bg_color = Color(0.05, 0.04, 0.05, alpha)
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

	var info := PanelContainer.new()
	info.add_theme_stylebox_override("panel", _panel_box(0.9))
	info.position = Vector2(12, 12)
	layer.add_child(info)
	var ib := VBoxContainer.new()
	info.add_child(ib)
	info_title = _label("", 17)
	info_title.add_theme_color_override("font_color", UITheme.GOLD)
	ib.add_child(info_title)
	log_label = _label("", 14)
	ib.add_child(log_label)

	var right := HBoxContainer.new()
	right.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	right.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	right.position = Vector2(-12, 12)
	right.add_theme_constant_override("separation", 6)
	layer.add_child(right)
	btn_cam = _button("👁 1ª pessoa (V)", Color(0.22, 0.2, 0.24))
	btn_cam.custom_minimum_size = Vector2(0, 32)
	btn_cam.pressed.connect(_toggle_view)
	right.add_child(btn_cam)
	var opt := _button("Opções (Esc)", Color(0.22, 0.2, 0.24))
	opt.custom_minimum_size = Vector2(0, 32)
	opt.pressed.connect(func(): options.visible = not options.visible)
	right.add_child(opt)
	var back := _button("Sair", Color(0.22, 0.2, 0.24))
	back.custom_minimum_size = Vector2(0, 32)
	back.pressed.connect(_leave)
	right.add_child(back)

	# faixa de baixo: fichas e mão | status | botões
	var tray := PanelContainer.new()
	tray.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	tray.offset_top = -118
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.05, 0.06, 0.95)
	sb.border_color = UITheme.GOLD.darkened(0.35)
	sb.border_width_top = 3
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 8
	sb.content_margin_bottom = 8
	tray.add_theme_stylebox_override("panel", sb)
	layer.add_child(tray)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	tray.add_child(col)
	var top_row := HBoxContainer.new()
	col.add_child(top_row)
	hand_label = _label("", 18)
	hand_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	top_row.add_child(hand_label)
	status_label = _label("", 20)
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	top_row.add_child(status_label)
	var rows := HBoxContainer.new()
	rows.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(rows)
	bet_row = HBoxContainer.new()
	bet_row.add_theme_constant_override("separation", 8)
	rows.add_child(bet_row)
	for v in BET_STEPS:
		var b := _button("+%d" % v, UITheme.BLUE)
		b.custom_minimum_size = Vector2(70, 44)
		var vv: int = v
		b.pressed.connect(func():
			bet_amount = vv if bet_amount == BJ.MIN_BET and vv != BJ.MIN_BET else bet_amount + vv
			_update_hud())
		bet_row.add_child(b)
	var clear := _button("Limpar", Color(0.4, 0.38, 0.42))
	clear.pressed.connect(func():
		bet_amount = BJ.MIN_BET
		_update_hud())
	bet_row.add_child(clear)
	bet_btn = _button("Apostar ▶", UITheme.GREEN)
	bet_btn.custom_minimum_size = Vector2(170, 44)
	bet_btn.pressed.connect(func(): _mine("bet", bet_amount))
	bet_row.add_child(bet_btn)
	act_row = HBoxContainer.new()
	act_row.add_theme_constant_override("separation", 10)
	rows.add_child(act_row)
	var hit := _button("Pedir carta (H)", UITheme.GREEN)
	hit.custom_minimum_size = Vector2(170, 46)
	hit.pressed.connect(func(): _mine("hit"))
	var stand := _button("Parar (S)", UITheme.RED)
	stand.custom_minimum_size = Vector2(150, 46)
	stand.pressed.connect(func(): _mine("stand"))
	btn_double = _button("Dobrar (D)", UITheme.BLUE)
	btn_double.custom_minimum_size = Vector2(150, 46)
	btn_double.pressed.connect(func(): _mine("double"))
	for b in [hit, stand, btn_double]:
		act_row.add_child(b)

	lobby_panel = PanelContainer.new()
	var lsb := _panel_box(0.95)
	lsb.border_color = UITheme.GOLD.darkened(0.3)
	lsb.set_border_width_all(2)
	lsb.content_margin_left = 30
	lsb.content_margin_right = 30
	lsb.content_margin_top = 18
	lsb.content_margin_bottom = 18
	lobby_panel.add_theme_stylebox_override("panel", lsb)
	lobby_panel.set_anchors_preset(Control.PRESET_CENTER)
	lobby_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	lobby_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	lobby_panel.position.y -= 60
	layer.add_child(lobby_panel)
	var lb := VBoxContainer.new()
	lb.add_theme_constant_override("separation", 12)
	lobby_panel.add_child(lb)
	var lt := _label("Mesa de Blackjack (até 5)", 30)
	lt.add_theme_font_override("font", UITheme.title_font())
	lt.add_theme_color_override("font_color", UITheme.GOLD)
	lt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lb.add_child(lt)
	lobby_list = _label("", 18)
	lb.add_child(lobby_list)
	lobby_buttons = HBoxContainer.new()
	lobby_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	lobby_buttons.add_theme_constant_override("separation", 8)
	lb.add_child(lobby_buttons)
	var add := _button("+ Bicho", UITheme.BLUE)
	add.pressed.connect(func():
		_add_bot()
		_after_change())
	var rem := _button("− Bicho", Color(0.4, 0.38, 0.42))
	rem.pressed.connect(func():
		_remove_bot()
		_after_change())
	var start := _button("Começar ▶", UITheme.GREEN)
	start.custom_minimum_size = Vector2(170, 48)
	start.pressed.connect(_start_match)
	for b in [add, rem, start]:
		lobby_buttons.add_child(b)

	banner = _label("", 44)
	banner.add_theme_font_override("font", UITheme.title_font())
	banner.add_theme_color_override("font_color", UITheme.GOLD)
	banner.add_theme_constant_override("outline_size", 14)
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.set_anchors_preset(Control.PRESET_CENTER)
	banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	banner.grow_vertical = Control.GROW_DIRECTION_BOTH
	banner.position.y -= 150
	banner.visible = false
	layer.add_child(banner)

	options = OptionsMenu.new()
	options.visible = false
	layer.add_child(options)


# ---------------------------------------------------------------- teste (prints)

## "-- --shot arquivo.png [--deal]": começa, todos apostam e para na sua vez.
func _screenshot_mode(path: String, args: PackedStringArray) -> void:
	if args.has("--deal") and not Net.is_client():
		_add_bot()
		_start_match()
		_bots_running = true
		for gi in order.size():
			if order[gi] != my_seat:
				game.place_bet(gi, game.bot_bet(gi))
		game.place_bet(_gi(my_seat), 50)
		var guard := 0
		while game.phase == "play" and order[game.to_act] != my_seat and guard < 30:
			guard += 1
			game.act(game.to_act, game.bot_action(game.to_act))
		_after_change()
	if args.has("--third"):
		_toggle_view()
	for _f in (150 if Net.is_client() else 40):
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(path)
	get_tree().quit()
