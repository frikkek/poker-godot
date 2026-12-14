## Mesa de Roleta: até 5 jogadores sentados num arco, a roda no meio da mesa e a crupiê (Madame Felina) em pé.
## Modos (Net.mode): SOLO, HOST ou CLIENT, igual ao blackjack. O host sorteia o número e manda para todos;
## cada tela anima a roda e a bolinha até cair nele.
extends Control

const Moveis := preload("res://scripts/moveis.gd")
const BichoFala := preload("res://scripts/bicho_fala.gd")
const RG := preload("res://scripts/roulette/roulette_game.gd")
const Toon := preload("res://scripts/toon.gd")
const Chars := preload("res://scripts/characters.gd")
const UITheme := preload("res://scripts/ui/ui_theme.gd")
const OptionsMenu := preload("res://scripts/ui/options_menu.gd")
const Sfx := preload("res://scripts/sfx.gd")

const SEATS := 5
const TABLE_Y := 0.76
const RX := 1.5
const RZ := 1.05
const SPIN_TIME := 5.5
const NEXT_ROUND := 4.5
const OWN_LAYER := 2
const SEAT_PREF := [1, 3, 0, 4]
const DEALER_ID := "gata"
const CHIP_STEPS := [5, 25, 100]
const WHEEL_R := 0.42

var kinds: Array = ["empty", "empty", "you", "empty", "empty"]
var names: Array = ["", "", "", "", ""]
var looks: Array = ["human", "human", "human", "human", "human"]
var faces := {}
var peer_seat := {}
var game: RefCounted
var order: Array = []
var my_seat := 2
var state := {}
var _bots_running := false
var _round_scheduled := -1

# --- cena
var font: Font
var world: Node3D
var camera: Camera3D
var head_pivot: Node3D
var head_yaw := 0.0
var head_pitch := -0.6
var orbit: Node3D
var third_person := false
var btn_cam: Button
var seat_nodes: Array = []
var body_nodes: Array = []
var toons: Array = [null, null, null, null, null]
var tags: Array = [null, null, null, null, null]
var voices: Array = []
var dealer_toon: Node3D
var chips_root: Node3D
var wheel: Node3D            # disco que gira
var ball: MeshInstance3D
var wheel_angle := 0.0
var ball_angle := 0.0
var ball_r := WHEEL_R - 0.05
var _shown_round := -1       # rodada cujo giro já foi animado
var _revealed := true        # a bolinha já parou (pode mostrar quem ganhou)
var _spin_t := 0.0

# --- interface
var info_title: Label
var log_label: Label
var status_label: Label
var hand_label: Label
var board: VBoxContainer
var board_buttons := {}      # chave da aposta → Button
var chip_value := 25
var chip_btns: Array = []
var btn_ready: Button
var lobby_panel: PanelContainer
var lobby_list: Label
var lobby_buttons: HBoxContainer
var banner: Label
var options: PanelContainer
var sfx: AudioStreamPlayer
var tick: AudioStreamPlayer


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
	_build_wheel()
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
	chips_root = Node3D.new()
	world.add_child(chips_root)
	_build_hud()
	Net.hook(self, Settings.changed, refresh)
	Settings.voice_chunk.connect(_on_my_voice)

	if Net.is_client():
		Net.state_received.connect(_set_state)
		Net.faces_received.connect(_on_faces)
		Net.toon_event.connect(_toon_event)
		Net.voice_received.connect(_play_voice)
		Net.disconnected.connect(_on_disconnected)
		refresh()   # já mostra a tela de espera certa antes do primeiro estado chegar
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
			_add_bot()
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
		get_tree().change_scene_to_file("res://scenes/menu.tscn")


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
	Net.after(self, 1.5, _greet)   # um bicho cumprimenta a mesa
	order = []
	var ns: Array = []
	for s in SEATS:
		if kinds[s] != "empty":
			order.append(s)
			ns.append(names[s])
	if order.is_empty():
		return
	game = RG.new(ns)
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
	if game.phase == "done" and _round_scheduled != game.round_number:
		_round_scheduled = game.round_number
		var rn: int = game.round_number
		Net.after(self, SPIN_TIME + NEXT_ROUND, func():
			if game != null and game.round_number == rn:
				game.new_round()
				_after_change())
	_run_bots()


func _snap() -> Dictionary:
	var s := {"kinds": kinds, "names": names, "looks": looks, "order": order, "lobby": game == null}
	if game != null:
		s.merge(game.snapshot())
	return s


## Os bichos pensam um pouco e apostam, um de cada vez.
func _run_bots() -> void:
	if _bots_running or game == null:
		return
	_bots_running = true
	while game != null and game.phase == "bet":
		var gi := -1
		for g in order.size():
			if kinds[order[g]] == "bot" and not game.players[g].ready:
				gi = g
				break
		if gi == -1:
			break
		await get_tree().create_timer(randf_range(1.5, 3.0)).timeout   # cada bicho pensa na aposta
		if game == null or game.phase != "bet":
			break
		game.bot_play(gi)
		_toon(order[gi], "check")
		_after_change()
	_bots_running = false


func _do(gi: int, action: String, amount: int) -> String:
	var err := ""
	if action.begins_with("bet:"):
		err = game.place_bet(gi, action.substr(4), amount)
	elif action == "clear":
		err = game.clear_bets(gi)
	elif action == "ready":
		err = game.set_ready(gi)
	else:
		err = "ação desconhecida"
	return err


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
	if not snap.get("lobby", true) and snap.phase == "done" and int(snap.round_number) != _shown_round:
		_shown_round = int(snap.round_number)
		_spin_to(int(snap.result))
	refresh()


# ---------------------------------------------------------------- roda

## Gira a roda e a bolinha (em sentidos opostos) até a bolinha parar na casa do número.
func _spin_to(n: int) -> void:
	_revealed = false
	var k: int = RG.WHEEL.find(n)
	var w0 := wheel_angle
	var wf := w0 + TAU * 3.0 + randf() * TAU
	var b0 := ball_angle
	var bf := wf + k * TAU / 37.0 - TAU * 5.0
	# a bolinha precisa terminar "atrás" de onde começou (gira ao contrário)
	while bf > b0 - TAU * 4.0:
		bf -= TAU
	_spin_t = 0.0
	var tw := create_tween()
	tw.tween_method(func(t: float):
		var e := 1.0 - pow(1.0 - t, 3.0)
		wheel_angle = lerpf(w0, wf, e)
		ball_angle = lerpf(b0, bf, 1.0 - pow(1.0 - t, 2.2))
		ball_r = lerpf(WHEEL_R - 0.04, WHEEL_R - 0.13, clampf((t - 0.55) / 0.35, 0.0, 1.0))
		_spin_t = t, 0.0, 1.0, SPIN_TIME)
	tw.tween_callback(func():
		_revealed = true
		refresh()
		if not state.is_empty() and state.has("players"):
			var gi := order.find(my_seat)
			if gi != -1:
				var d := int(state.players[gi].delta)
				if d != 0 or not state.players[gi].bets.is_empty():
					_show_banner("%d %s" % [n, "VERMELHO" if RG.color_of(n) == "red" else ("PRETO" if RG.color_of(n) == "black" else "ZERO")], d > 0)
			if not Net.is_client() and game != null:
				for g in order.size():
					var dd := int(state.players[g].delta)
					if dd > 0:
						_toon(order[g], "win" if dd >= 300 else "raise")
					elif dd < 0 and dd <= -100:
						_toon(order[g], "lose"))


func _seat_angle(s: int) -> float:
	return PI / 2 + (2 - s) * 0.6


func refresh() -> void:
	for s in SEATS:
		body_nodes[s].visible = kinds[s] != "empty"
		_set_look(s, "human" if kinds[s] == "empty" else str(looks[s]))
	_apply_faces()
	_draw_chips()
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


## Fichas apostadas: uma pilha na frente de cada um.
func _draw_chips() -> void:
	for c in chips_root.get_children():
		c.queue_free()
	if state.get("lobby", true):
		return
	var ps: Array = state.players
	for gi in ps.size():
		var total := 0
		for k in ps[gi].bets:
			total += int(ps[gi].bets[k])
		if total > 0:
			var base: Transform3D = seat_nodes[order[gi]].global_transform
			_chip_stack(base * Vector3(0, TABLE_Y, -0.62), total)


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
		chips_root.add_child(mi)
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
		info_title.text = "Roleta  •  esperando jogadores"
		log_label.text = "Aposte em números ou cores e torça pela bolinha.\nNúmero paga 35x, dúzia/coluna 2x, cor/par/metade 1x."
		status_label.text = "Chame bichos ou amigos e clique em Começar" if hosting else "Esperando o host começar..."
		hand_label.text = ""
		board.visible = false
		return

	var ps: Array = state.players
	var my_gi := order.find(my_seat)
	var phase: String = state.phase
	var hist: Array = state.history
	var shown: Array = hist.slice(1) if not _revealed and not hist.is_empty() else hist
	var hs: Array[String] = []
	for h in shown.slice(0, 10):
		hs.append(str(h))
	info_title.text = "Rodada %d  •  Últimos: %s" % [int(state.round_number), "  ".join(hs) if not hs.is_empty() else "—"]
	log_label.text = "\n".join(state.log) if _revealed and phase == "done" else ""
	for gi in ps.size():
		var seat: int = order[gi]
		if seat == my_seat:
			continue
		var p: Dictionary = ps[gi]
		var extra := ""
		if phase == "done" and not _revealed:
			extra = ""
		elif phase == "done" and int(p.delta) != 0:
			extra = "\n%+d" % int(p.delta)
		elif phase == "bet":
			extra = "\npronto ✓" if p.ready else "\napostando..."
		var staked := 0
		for k in p.bets:
			staked += int(p.bets[k])
		var shown_chips := int(p.chips) - (int(p.delta) + staked if phase == "done" and not _revealed else 0)
		tags[seat].text = "%s  •  %d%s" % [p.name, shown_chips, extra]
		tags[seat].modulate = Color.WHITE
	if my_gi == -1:
		board.visible = false
		return
	var me: Dictionary = ps[my_gi]
	var my_total := 0
	for k in me.bets:
		my_total += int(me.bets[k])
	var chips_now := int(me.chips) - (int(me.delta) + my_total if phase == "done" and not _revealed else 0)   # não entrega o resultado antes da bolinha parar
	hand_label.text = "Fichas: %d%s" % [chips_now, ("   •   Apostado: %d" % my_total) if my_total > 0 else ""]
	var can_bet: bool = phase == "bet" and not me.ready
	board.visible = phase == "bet"
	for key in board_buttons:
		var b: Button = board_buttons[key]
		var v := int(me.bets.get(key, 0))
		var base: String = b.get_meta("base")
		b.text = base + ("\n● %d" % v if v > 0 else "")
		b.disabled = not can_bet
	btn_ready.disabled = not can_bet or my_total == 0
	for cb in chip_btns:
		cb.modulate = Color.WHITE if int(cb.get_meta("v")) == chip_value else Color(1, 1, 1, 0.5)
	status_label.add_theme_color_override("font_color", UITheme.INK)
	if phase == "bet":
		if me.ready:
			status_label.text = "Apostas feitas! Esperando os outros..."
		else:
			status_label.add_theme_color_override("font_color", UITheme.GOLD)
			status_label.text = "Faça suas apostas e clique em Pronto"
	elif not _revealed:
		status_label.text = "A bolinha está rodando..."
	else:
		var n := int(state.result)
		status_label.text = "Saiu %d  •  %s  —  próxima rodada já já" % [n, ("%+d" % int(me.delta)) if my_total > 0 or int(me.delta) != 0 else "você não apostou"]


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

func _toon_event(seat: int, kind: String, text: String) -> void:
	if seat < 0 or seat >= SEATS:
		return
	var t: Node3D = toons[seat]
	if t != null and kind != "":
		t.react(kind)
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
	head_pivot.rotation = Vector3(head_pitch, head_yaw, 0)
	wheel.rotation.y = wheel_angle
	ball.position = Vector3(cos(-ball_angle) * ball_r, 0.07 + absf(sin(_spin_t * 40.0)) * 0.012 * (1.0 - _spin_t), sin(-ball_angle) * ball_r)
	if not _revealed:   # tique-tique da bolinha batendo nas casas
		var pocket := int(floor(ball_angle / (TAU / 37.0)))
		if pocket != tick.get_meta("p", 0) and _spin_t > 0.3:
			tick.set_meta("p", pocket)
			tick.pitch_scale = randf_range(1.6, 2.0)
			tick.play()
	# todo mundo olha para a roda
	var target := wheel.global_position + Vector3(0, 0.1, 0)
	for s in SEATS:
		var t: Node3D = toons[s]
		if t == null:
			continue
		if s != my_seat:
			var local: Vector3 = seat_nodes[s].to_local(target) - seat_nodes[s].to_local(t.head.global_position)
			t.head.rotation.y = lerp_angle(t.head.rotation.y, clampf(atan2(-local.x, -local.z), -1.3, 1.3), delta * 4.0)
			t.head.rotation.x = lerp_angle(t.head.rotation.x, clampf(atan2(local.y, Vector2(local.x, local.z).length()), -0.8, 0.4), delta * 4.0)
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
			KEY_ENTER, KEY_SPACE: if not btn_ready.disabled and board.visible: _mine("ready")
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
	env.ambient_light_color = Color(0.26, 0.26, 0.32)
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
	spot.light_color = Color(1.0, 0.9, 0.72)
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
	fill.light_color = Color(1.0, 0.85, 0.7)
	fill.light_energy = 0.8
	fill.omni_range = 4.0
	world.add_child(fill)
	var shade := CylinderMesh.new()
	shade.top_radius = 0.1
	shade.bottom_radius = 0.42
	shade.height = 0.22
	var sh := MeshInstance3D.new()
	sh.mesh = shade
	sh.material_override = _mat(Color(0.12, 0.14, 0.32), 0.4)
	sh.position = Vector3(0, 2.6, 0)
	world.add_child(sh)


func _build_room() -> void:
	var wall := Color(0.08, 0.1, 0.2)   # sala da roleta: paredes azul-noite
	_box(Vector3(10, 0.1, 10), Color(0.1, 0.07, 0.05), Vector3(0, -0.05, 0))
	_box(Vector3(10, 3.2, 0.1), wall, Vector3(0, 1.6, -5))
	_box(Vector3(10, 3.2, 0.1), wall, Vector3(0, 1.6, 5))
	_box(Vector3(0.1, 3.2, 10), wall, Vector3(-5, 1.6, 0))
	_box(Vector3(0.1, 3.2, 10), wall, Vector3(5, 1.6, 0))
	for p in [Vector3(-2.5, 1.9, -4.9), Vector3(2.5, 1.9, -4.9), Vector3(-4.9, 1.9, 0), Vector3(4.9, 1.9, 0)]:
		var lamp := _box(Vector3(0.22, 0.32, 0.22), Color(1, 0.8, 0.5), p)
		var lm: StandardMaterial3D = lamp.material_override
		lm.emission_enabled = true
		lm.emission = Color(1, 0.7, 0.4)
		lm.emission_energy_multiplier = 2.5
		var ol := OmniLight3D.new()
		ol.position = p * 0.94
		ol.light_color = Color(1, 0.7, 0.45)
		ol.light_energy = 1.0
		ol.omni_range = 3.0
		world.add_child(ol)
	var juke: Node3D = preload("res://scripts/jukebox.gd").new()
	juke.position = Vector3(2.2, 0, -4.55)
	juke.scale = Vector3.ONE * 1.5
	juke.rotation.y = -0.12
	world.add_child(juke)


func _build_table() -> void:
	var top := CylinderMesh.new()
	top.top_radius = 1.0
	top.bottom_radius = 1.0
	top.height = 0.04
	top.radial_segments = 64
	var felt := MeshInstance3D.new()
	felt.mesh = top
	felt.material_override = Moveis.Mat.felt(Settings.FELT_COLORS[Settings.felt_color])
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
	Moveis.leather(rm)
	Moveis.pedestal(world, TABLE_Y - 0.04, 0.9)   # pé torneado do Blender
	# tabuleiro de apostas pintado no feltro (enfeite: as apostas são feitas no painel de baixo)
	for i in 36:
		var n := i + 1
		var col := (n - 1) / 3
		var row := (n - 1) % 3
		var c := Color(0.75, 0.1, 0.1) if RG.color_of(n) == "red" else Color(0.08, 0.08, 0.08)
		var cell := _box(Vector3(0.075, 0.004, 0.07), c, Vector3(-0.45 + col * 0.08, TABLE_Y + 0.001, 0.2 + (2 - row) * 0.075))
		var lbl := Label3D.new()
		lbl.text = str(n)
		lbl.font = font
		lbl.font_size = 40
		lbl.pixel_size = 0.0009
		lbl.rotation = Vector3(-PI / 2, 0, 0)
		lbl.position = Vector3(0, 0.003, 0)
		cell.add_child(lbl)
	_box(Vector3(0.075, 0.004, 0.22), Color(0.1, 0.5, 0.2), Vector3(-0.53, TABLE_Y + 0.001, 0.275))


## Roda: cuba de madeira, disco com 37 casas coloridas que gira, e a bolinha.
func _build_wheel() -> void:
	var holder := Node3D.new()
	holder.position = Vector3(0, TABLE_Y, -0.42)
	world.add_child(holder)
	var bowl := CylinderMesh.new()
	bowl.top_radius = WHEEL_R + 0.06
	bowl.bottom_radius = WHEEL_R
	bowl.height = 0.1
	bowl.radial_segments = 48
	var bw := MeshInstance3D.new()
	bw.mesh = bowl
	bw.material_override = _mat(Color(0.3, 0.14, 0.06), 0.35)
	bw.position = Vector3(0, 0.03, 0)
	holder.add_child(bw)
	var track := CylinderMesh.new()   # pista onde a bolinha corre
	track.top_radius = WHEEL_R + 0.02
	track.bottom_radius = WHEEL_R + 0.02
	track.height = 0.01
	track.radial_segments = 48
	var tr := MeshInstance3D.new()
	tr.mesh = track
	tr.material_override = _mat(Color(0.55, 0.32, 0.15), 0.3)
	tr.position = Vector3(0, 0.08, 0)
	holder.add_child(tr)
	wheel = Node3D.new()
	wheel.position = Vector3(0, 0.085, 0)
	holder.add_child(wheel)
	for k in 37:
		var n: int = RG.WHEEL[k]
		var a := k * TAU / 37.0
		var c := Color(0.1, 0.55, 0.2) if n == 0 else (Color(0.78, 0.08, 0.08) if RG.color_of(n) == "red" else Color(0.06, 0.06, 0.06))
		var seg := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.068, 0.012, 0.16)
		seg.mesh = bm
		seg.material_override = _mat(c, 0.4)
		seg.position = Vector3(cos(-a) * (WHEEL_R - 0.1), 0, sin(-a) * (WHEEL_R - 0.1))
		seg.rotation.y = a + PI / 2
		wheel.add_child(seg)
		var lbl := Label3D.new()
		lbl.text = str(n)
		lbl.font = font
		lbl.font_size = 36
		lbl.pixel_size = 0.0009
		lbl.modulate = Color(1, 0.95, 0.8)
		lbl.position = Vector3(cos(-a) * (WHEEL_R - 0.05), 0.008, sin(-a) * (WHEEL_R - 0.05))
		lbl.rotation = Vector3(-PI / 2, a - PI / 2, 0)
		wheel.add_child(lbl)
	var hub := CylinderMesh.new()
	hub.top_radius = 0.1
	hub.bottom_radius = 0.16
	hub.height = 0.05
	var hb := MeshInstance3D.new()
	hb.mesh = hub
	hb.material_override = _mat(Color(0.8, 0.6, 0.25), 0.55)
	hb.position = Vector3(0, 0.02, 0)
	wheel.add_child(hb)
	var spike := CylinderMesh.new()
	spike.top_radius = 0.01
	spike.bottom_radius = 0.025
	spike.height = 0.09
	var sp := MeshInstance3D.new()
	sp.mesh = spike
	sp.material_override = hb.material_override
	sp.position = Vector3(0, 0.08, 0)
	wheel.add_child(sp)
	var bs := SphereMesh.new()
	bs.radius = 0.018
	bs.height = 0.036
	ball = MeshInstance3D.new()
	ball.mesh = bs
	ball.material_override = _mat(Color(0.97, 0.97, 0.95), 0.15)
	holder.add_child(ball)


func _build_chair(seat: Node3D) -> void:
	if Moveis.chair(seat):   # cadeira estofada do Blender
		return
	var c := Color(0.1, 0.12, 0.35)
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
	b.add_theme_stylebox_override("disabled", UITheme._box(c.darkened(0.45), c.darkened(0.7), 10, 8, 2))
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_color_override("font_disabled_color", Color(1, 1, 1, 0.6))
	UITheme.add_juice(b)
	return b


## Casa do tabuleiro de apostas (número ou aposta externa).
func _cell(key: String, text: String, c: Color, w: float, h := 40.0) -> Button:
	var b := _button(text, c)
	b.custom_minimum_size = Vector2(w, h)
	b.add_theme_font_size_override("font_size", 14)
	for st in ["normal", "hover", "pressed", "disabled"]:
		var sb: StyleBoxFlat = b.get_theme_stylebox(st)
		sb.content_margin_left = 2
		sb.content_margin_right = 2
		sb.content_margin_top = 2
		sb.content_margin_bottom = 2
	b.set_meta("base", text)
	b.pressed.connect(func(): _mine("bet:" + key, chip_value))
	board_buttons[key] = b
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
	tick = AudioStreamPlayer.new()
	tick.bus = "SFX"
	tick.volume_db = -16.0
	tick.stream = Sfx.chip()
	add_child(tick)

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

	# faixa de baixo: fichas | status ; tabuleiro de apostas
	var tray := PanelContainer.new()
	tray.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	tray.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.06, 0.1, 0.95)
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

	board = VBoxContainer.new()
	board.add_theme_constant_override("separation", 3)
	board.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(board)
	var red := Color(0.72, 0.1, 0.1)
	var black := Color(0.13, 0.13, 0.15)
	var green := Color(0.1, 0.5, 0.22)
	var felt := Color(0.12, 0.35, 0.2)
	var grid_row := HBoxContainer.new()
	grid_row.alignment = BoxContainer.ALIGNMENT_CENTER
	grid_row.add_theme_constant_override("separation", 3)
	board.add_child(grid_row)
	grid_row.add_child(_cell("0", "0", green, 46, 3 * 40 + 6))
	var grid := GridContainer.new()
	grid.columns = 13
	grid.add_theme_constant_override("h_separation", 3)
	grid.add_theme_constant_override("v_separation", 3)
	grid_row.add_child(grid)
	for row in 3:   # linha de cima: 3, 6, 9...; de baixo: 1, 4, 7...
		for c in 12:
			var n := c * 3 + (3 - row)
			grid.add_child(_cell(str(n), str(n), red if RG.color_of(n) == "red" else black, 46))
		grid.add_child(_cell("col%d" % (3 - row), "2:1", felt, 46))
	var outs := HBoxContainer.new()
	outs.alignment = BoxContainer.ALIGNMENT_CENTER
	outs.add_theme_constant_override("separation", 3)
	board.add_child(outs)
	for spec in [["dozen1", "1ª 12"], ["dozen2", "2ª 12"], ["dozen3", "3ª 12"]]:
		outs.add_child(_cell(spec[0], spec[1], felt, 196, 32))
	var outs2 := HBoxContainer.new()
	outs2.alignment = BoxContainer.ALIGNMENT_CENTER
	outs2.add_theme_constant_override("separation", 3)
	board.add_child(outs2)
	for spec in [["low", "1-18", felt], ["even", "PAR", felt], ["red", "VERMELHO", red], ["black", "PRETO", black], ["odd", "ÍMPAR", felt], ["high", "19-36", felt]]:
		outs2.add_child(_cell(spec[0], spec[1], spec[2], 96, 32))
	var ctrl := HBoxContainer.new()
	ctrl.alignment = BoxContainer.ALIGNMENT_CENTER
	ctrl.add_theme_constant_override("separation", 8)
	board.add_child(ctrl)
	ctrl.add_child(_label("Ficha:", 16))
	for v in CHIP_STEPS:
		var cb := _button(str(v), Color(0.85, 0.65, 0.2) if v == 25 else (Color(0.6, 0.6, 0.62) if v == 5 else UITheme.BLUE))
		cb.custom_minimum_size = Vector2(56, 38)
		cb.set_meta("v", v)
		var vv: int = v
		cb.pressed.connect(func():
			chip_value = vv
			_update_hud())
		chip_btns.append(cb)
		ctrl.add_child(cb)
	var clear := _button("Limpar", Color(0.4, 0.38, 0.42))
	clear.custom_minimum_size = Vector2(110, 38)
	clear.pressed.connect(func(): _mine("clear"))
	ctrl.add_child(clear)
	btn_ready = _button("Pronto ▶ (Espaço)", UITheme.GREEN)
	btn_ready.custom_minimum_size = Vector2(190, 38)
	btn_ready.pressed.connect(func(): _mine("ready"))
	ctrl.add_child(btn_ready)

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
	var lt := _label("Mesa de Roleta (até 5)", 30)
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
	banner.position.y -= 170
	banner.visible = false
	layer.add_child(banner)

	options = OptionsMenu.new()
	options.visible = false
	layer.add_child(options)


# ---------------------------------------------------------------- teste (prints)

## "-- --shot arquivo.png [--deal] [--spin] [--third]": começa; --deal faz umas apostas; --spin gira até o fim.
func _screenshot_mode(path: String, args: PackedStringArray) -> void:
	if (args.has("--deal") or args.has("--spin")) and not Net.is_client():
		_add_bot()
		_start_match()
		_bots_running = true
		var me := _gi(my_seat)
		game.place_bet(me, "red", 25)
		game.place_bet(me, "17", 5)
		if args.has("--spin"):
			for gi in order.size():
				if gi != me:
					game.bot_play(gi)
			game.set_ready(me)
		_after_change()
		if args.has("--spin"):
			for _f in 60:
				await get_tree().process_frame
	if args.has("--third"):
		_toggle_view()
	for _f in (150 if Net.is_client() else 40):
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(path)
	get_tree().quit()
