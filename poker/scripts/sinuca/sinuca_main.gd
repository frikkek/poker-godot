## Mesa de Sinuca (bola 8): 1x1 ou 2x2. Quem está na vez fica em pé atrás da branca segurando o taco.
## Mira: mexa o mouse (Shift = mira fina). Força: segure o clique (ou Espaço) e solte para tacar.
## V troca a câmera (atrás da branca / de cima). Modos SOLO, HOST e CLIENT como nas outras mesas:
## o host valida a tacada, todo mundo anima igual e o host manda as posições finais.
extends Control

const Moveis := preload("res://scripts/moveis.gd")
const BichoFala := preload("res://scripts/bicho_fala.gd")
const SG := preload("res://scripts/sinuca/sinuca_game.gd")
const Toon := preload("res://scripts/toon.gd")
const Chars := preload("res://scripts/characters.gd")
const UITheme := preload("res://scripts/ui/ui_theme.gd")
const OptionsMenu := preload("res://scripts/ui/options_menu.gd")
const Sfx := preload("res://scripts/sfx.gd")

const SEATS := 4
const TABLE_Y := 0.8
const STEPS_PER_FRAME := 4
const CHARGE_TIME := 1.3         # segundos segurando para chegar a 100%         # 240 passos de física por segundo a 60 fps
const BALL_COLORS := [Color(0.97, 0.96, 0.9), Color(0.98, 0.8, 0.1), Color(0.1, 0.3, 0.85), Color(0.85, 0.12, 0.1),
	Color(0.45, 0.15, 0.6), Color(0.98, 0.5, 0.1), Color(0.1, 0.55, 0.25), Color(0.5, 0.1, 0.12), Color(0.05, 0.05, 0.06)]
const SPOTS := [Vector3(-1.9, 0, 1.2), Vector3(1.9, 0, -1.2), Vector3(-1.9, 0, -1.2), Vector3(1.9, 0, 1.2)]   # onde cada um espera em pé

var kinds: Array = ["you", "empty", "empty", "empty"]
var names: Array = ["", "", "", ""]
var looks: Array = ["human", "human", "human", "human"]
var faces := {}
var peer_seat := {}
var game: RefCounted              # host: o jogo de verdade; cliente: cópia para animar
var order: Array = []
var my_seat := 0
var state := {}
var _bot_busy := false
var _pending: Dictionary = {}     # cliente: resultado do host esperando a animação acabar
var _anim_shot := -1
var _over_shown := -1

# --- mira
var aim := PI
var power := 0.0
var charging := false
var _charge_t := 0.0

# --- cena
var font: Font
var world: Node3D
var aim_cam: Camera3D
var top_cam: Camera3D
var use_top := false
var balls: Array = []
var cue: Node3D
var guide: MeshInstance3D
var ghost: MeshInstance3D
var toons: Array = [null, null, null, null]
var tags: Array = [null, null, null, null]
var holders: Array = []
var voices: Array = []
var _last_clacks := 0
var _last_drops := 0

# --- interface
var info_title: Label
var log_label: Label
var status_label: Label
var groups_label: Label
var power_bar: ProgressBar
var lobby_panel: PanelContainer
var lobby_list: Label
var lobby_buttons: HBoxContainer
var banner: Label
var options: PanelContainer
var sfx: AudioStreamPlayer
var clack: AudioStreamPlayer
var drop: AudioStreamPlayer


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE   # senão a tela inteira engole o mouse e a tacada nunca recebe nada
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	font = UITheme.body_font()
	if Net.is_client():
		my_seat = Net.my_seat
	world = Node3D.new()
	add_child(world)
	_build_environment()
	_build_room()
	_build_table()
	_build_balls()
	for s in SEATS:
		var h := Node3D.new()
		h.position = SPOTS[s]
		world.add_child(h)
		holders.append(h)
		var tag := Label3D.new()
		tag.font = font
		tag.font_size = 56
		tag.pixel_size = 0.0013
		tag.outline_size = 14
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		tag.no_depth_test = true
		tag.position = Vector3(0, 1.5, 0)
		h.add_child(tag)
		tags[s] = tag
		var vo: Node3D = preload("res://scripts/voice_out.gd").new()
		vo.position = Vector3(0, 1.2, 0)
		h.add_child(vo)
		voices.append(vo)
	aim_cam = Camera3D.new()
	aim_cam.fov = 62
	aim_cam.cull_mask = 0xFFFFF & ~2
	world.add_child(aim_cam)
	top_cam = Camera3D.new()
	top_cam.fov = 55
	top_cam.position = Vector3(0, 3.0, 1.6)
	world.add_child(top_cam)
	top_cam.look_at(Vector3(0, TABLE_Y, 0.1))
	top_cam.current = true
	_build_hud()
	Net.hook(self, Settings.changed, refresh)
	Settings.voice_chunk.connect(_on_my_voice)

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
	for s in [1, 2, 3]:
		if kinds[s] == "empty":
			return s
	return -1


func _add_bot() -> void:
	var s := _free_seat()
	if s == -1 or game != null:
		return
	for c in Chars.LIST:
		if not looks.has(c.id):
			kinds[s] = "bot"
			names[s] = c.name
			looks[s] = c.id
			return


func _remove_bot() -> void:
	if game != null:
		return
	for s in [3, 2, 1]:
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
	if order.size() < 2:
		status_label.text = "Precisa de pelo menos 2"
		return
	game = SG.new(ns)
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
	if game.phase == "over" and _over_shown != game.shot_id:
		_over_shown = game.shot_id
		var sid: int = game.shot_id
		Net.after(self, 7.0, func():
			if game != null and game.shot_id == sid and game.phase == "over":
				game.new_game()
				_after_change())
	_run_bot()


func _snap() -> Dictionary:
	var s := {"kinds": kinds, "names": names, "looks": looks, "order": order, "lobby": game == null}
	if game != null:
		s.merge(game.snapshot())
	return s


## Bicho da vez: mira um pouco (o taco gira na tela) e taca.
func _run_bot() -> void:
	if _bot_busy or game == null or game.phase != "aim" or kinds[order[game.turn]] != "bot":
		return
	_bot_busy = true
	var gi: int = game.turn
	var shot: Array = game.bot_shot(gi)
	await get_tree().create_timer(randf_range(0.9, 1.7)).timeout   # bicho estuda a mesa antes de mirar
	if game == null or game.phase != "aim" or game.turn != gi:
		_bot_busy = false
		return
	var tw := create_tween()
	var from := aim
	var to: float = from + wrapf(float(shot[0]) - from, -PI, PI)
	tw.tween_method(func(a: float): aim = a, from, to, 1.7).set_trans(Tween.TRANS_SINE)
	tw.tween_interval(0.35)
	tw.tween_method(func(p: float): power = p, 0.0, float(shot[1]), 0.9)
	await tw.finished
	_bot_busy = false
	if game == null or game.phase != "aim" or game.turn != gi:
		return
	_do(gi, float(shot[0]), float(shot[1]))
	_after_change()


func _do(gi: int, angle: float, pw: float) -> String:
	var err: String = game.shoot(gi, angle, pw)
	if err == "":
		power = 0.0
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
		for b in [3, 2, 1]:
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
			if not looks.has(c.id):
				looks[s] = c.id
				break
	_after_change()


## Cliente manda "shoot:ângulo:força".
func _on_action_requested(id: int, action: String, _amount: int) -> void:
	if game == null or not peer_seat.has(id):
		return
	var p := action.split(":")
	if p.size() == 3 and p[0] == "shoot":
		if _do(_gi(peer_seat[id]), float(p[1]), float(p[2])) == "":
			_after_change()


func _shoot_mine() -> void:
	if state.is_empty() or state.get("lobby", true):
		return
	if Net.is_client():
		Net.request_action("shoot:%f:%f" % [aim, power], 0)
		power = 0.0
		return
	var err := _do(_gi(my_seat), aim, power)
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


## Estado novo. No cliente: tacada nova = anima; resultado final = espera a animação acabar.
func _set_state(snap: Dictionary) -> void:
	if Net.is_client() and not snap.get("lobby", true):
		if game == null:
			game = SG.new(snap.names)
		if snap.phase == "moving" and int(snap.shot_id) != _anim_shot:
			_anim_shot = int(snap.shot_id)
			game.load_snapshot(snap)
			game.phase = "aim"
			game.replay_shot(float(snap.shot[0]), float(snap.shot[1]))
		elif snap.phase != "moving" and game.phase == "moving":
			_pending = snap   # aplica quando as bolas pararem aqui
			state = snap
			return
		elif snap.phase != "moving":
			game.load_snapshot(snap)
	state = snap
	kinds = snap.kinds
	names = snap.names
	looks = snap.looks
	order = snap.order
	refresh()


# ---------------------------------------------------------------- desenho

func refresh() -> void:
	for s in SEATS:
		holders[s].visible = kinds[s] != "empty"
		_set_look(s, "human" if kinds[s] == "empty" else str(looks[s]))
	_apply_faces()
	_update_hud()


func _set_look(s: int, id: String) -> void:
	var old: Node3D = toons[s]
	if old != null and str(old.get_meta("key", "")) == id:
		return
	if old != null:
		old.queue_free()
	var t := Toon.new()
	t.standing = true
	t.setup(Chars.by_id(id), 2 if s == my_seat else 1)   # o meu boneco some na câmera de mira
	t.set_meta("key", id)
	t.scale = Vector3.ONE * 1.25
	holders[s].add_child(t)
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


func _my_turn() -> bool:
	return game != null and not state.get("lobby", true) and game.phase == "aim" and order.find(my_seat) == game.turn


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
		lines.append("Time %s:  %s" % ["A" if s % 2 == 0 else "B", who])
	lobby_list.text = "\n".join(lines) + "\n\n2 jogadores = 1x1  •  3 ou 4 = 2x2 (times A e B)"
	for s in SEATS:
		tags[s].text = names[s] if kinds[s] != "empty" and s != my_seat else ""
		tags[s].modulate = Color.WHITE
	if lobby or game == null:
		info_title.text = "Sinuca  •  esperando jogadores"
		log_label.text = "Bola 8: encaçape o seu grupo (lisas ou listradas) e depois a 8.\nMira: mouse ou A/D (Shift = fino). Força: segure o clique ou Espaço e solte.\nBotão direito cancela. V: câmera de cima (o taco segue o cursor). Esc: menu."
		groups_label.text = ""
		status_label.text = "Chame bichos ou amigos e clique em Começar" if hosting else "Esperando o host começar..."
		power_bar.visible = false
		return
	var st: Dictionary = state
	var turn: int = int(st.turn)
	var team_names := ["A", "B"]
	info_title.text = "Sinuca bola 8  •  vez do time %s" % team_names[turn % 2 if st.teams.is_empty() else int(st.teams[turn])]
	log_label.text = "\n".join(st.log.slice(0, 6))
	var g: Array = st.group
	var left := [0, 0]
	for b in range(1, 16):
		if b != 8 and not st.potted[b]:
			for t in 2:
				if g[t] != "" and SG.group_of(b) == g[t]:
					left[t] += 1
	groups_label.text = "Time A: %s%s     Time B: %s%s" % [g[0] if g[0] != "" else "mesa aberta", (" (faltam %d)" % left[0]) if g[0] != "" else "",
		g[1] if g[1] != "" else "mesa aberta", (" (faltam %d)" % left[1]) if g[1] != "" else ""]
	for gi in order.size():
		var seat: int = order[gi]
		if seat != my_seat:
			tags[seat].text = "%s  (time %s)" % [names[seat], team_names[gi % 2]]
			tags[seat].modulate = UITheme.GOLD if gi == turn else Color.WHITE
	power_bar.visible = _my_turn()
	status_label.add_theme_color_override("font_color", UITheme.INK)
	if st.phase == "over":
		var wt := int(st.winner_team)
		var my_team := order.find(my_seat) % 2
		status_label.text = "Time %s venceu! Nova partida já já" % team_names[wt]
		if _over_shown != int(st.shot_id) or Net.is_client():
			if banner.get_meta("shown", -1) != int(st.shot_id):
				banner.set_meta("shown", int(st.shot_id))
				_show_banner("VOCÊS VENCERAM!" if wt == my_team else "Time %s venceu" % team_names[wt], wt == my_team)
	elif st.phase == "moving" or (game != null and game.phase == "moving"):
		status_label.text = "Bolas rolando..."
	elif _my_turn():
		status_label.add_theme_color_override("font_color", UITheme.GOLD)
		status_label.text = "▶ SUA VEZ — " + ("o taco aponta para o mouse" if use_top else "mouse ou A/D: mira") + " • segure o clique: força • solte: taca • botão direito: cancela" + ("  (branca na cabeceira)" if st.ball_in_hand else "")
	else:
		status_label.text = "Vez de %s..." % st.names[turn]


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


# ---------------------------------------------------------------- quadro a quadro

func _physics_process(_delta: float) -> void:
	if game == null or game.phase != "moving":
		return
	var moving := true
	for k in STEPS_PER_FRAME:
		moving = game.step()
		if not moving:
			break
	if not moving:
		if Net.is_client():
			game.phase = "aim"
			if not _pending.is_empty():
				var p := _pending
				_pending = {}
				_set_state(p)
		else:
			var before_team: int = game.team_of(game.turn)
			var shooter_seat: int = order[game.turn]
			game.resolve()
			if game.phase == "over":
				for gi in order.size():
					_toon(order[gi], "win" if gi % 2 == game.winner_team else "lose")
			elif game.team_of(game.turn) == before_team:
				_toon(shooter_seat, "raise")
			_after_change()


func _process(delta: float) -> void:
	if charging:
		_charge_t += delta
		power = clampf(_charge_t / CHARGE_TIME, 0.0, 1.0)   # enche até o máximo e fica lá
	if _my_turn() and not charging:   # A/D (ou setas) giram a mira; Shift = devagar
		var turn_dir := Input.get_axis("ui_left", "ui_right")
		if Input.is_physical_key_pressed(KEY_A):
			turn_dir -= 1.0
		if Input.is_physical_key_pressed(KEY_D):
			turn_dir += 1.0
		if turn_dir != 0.0:
			aim = wrapf(aim + turn_dir * delta * (0.15 if Input.is_key_pressed(KEY_SHIFT) else 0.9), -PI, PI)
	_update_mouse_mode()
	power_bar.value = power * 100.0
	# bolas
	if game != null and not state.get("lobby", true):
		for b in 16:
			var mi: MeshInstance3D = balls[b]
			mi.visible = not game.potted[b]
			var p: Vector2 = game.pos[b]
			var np := Vector3(p.x, TABLE_Y + SG.R, p.y)
			var v: Vector2 = game.vel[b]
			if v.length() > 0.001:   # rola de verdade
				var axis := Vector3(v.y, 0, -v.x).normalized()
				mi.rotate(axis, v.length() * delta / SG.R)
			mi.position = np
		if game.clacks != _last_clacks:
			_last_clacks = game.clacks
			clack.pitch_scale = randf_range(1.4, 1.8)
			clack.play()
		if game.drops != _last_drops:
			_last_drops = game.drops
			drop.play()
	_place_players(delta)
	_place_cue_and_cameras()
	for s in SEATS:
		var t: Node3D = toons[s]
		if t != null:
			t.mic_level = Settings.mic_level if s == my_seat else voices[s].level
			if s != my_seat and voices[s].talking():
				tags[s].modulate = Color(0.55, 1, 0.6)


## Quem está na vez vai para trás da branca; os outros esperam nos cantos.
func _place_players(delta: float) -> void:
	var shooter := -1
	if game != null and not state.get("lobby", true) and game.phase != "over":
		shooter = order[game.turn]
	var cb := _cue_ball_world()
	for s in SEATS:
		var h: Node3D = holders[s]
		var t: Node3D = toons[s]
		var target: Vector3 = SPOTS[s]
		var look := Vector3(0, 0, 0)
		if s == shooter:
			var back := Vector3(-cos(aim), 0, -sin(aim))
			var d := 0.4   # anda para trás até sair da mesa
			while d < 3.0:
				var q := Vector3(cb.x, 0, cb.z) + back * d
				if absf(q.x) > SG.W / 2 + 0.42 or absf(q.z) > SG.H / 2 + 0.42:
					break
				d += 0.05
			target = Vector3(cb.x, 0, cb.z) + back * d
			look = Vector3(cb.x, 0, cb.z)
			if t != null:
				t.arm_pose = [3, 3]
		elif t != null:
			t.arm_pose = [0, 0]
		h.position = h.position.lerp(target, clampf(delta * 5.0, 0.0, 1.0))
		var to := look - h.position
		if t != null and to.length() > 0.01:
			t.rotation.y = lerp_angle(t.rotation.y, atan2(-to.x, -to.z), delta * 8.0)
		if t != null:
			t.walk_speed = 1.0 if h.position.distance_to(target) > 0.08 else 0.0


func _cue_ball_world() -> Vector3:
	if game == null:
		return Vector3(SG.HEAD.x, TABLE_Y + SG.R, 0)
	var p: Vector2 = game.pos[0]
	return Vector3(p.x, TABLE_Y + SG.R, p.y)


func _place_cue_and_cameras() -> void:
	var cb := _cue_ball_world()
	var dir := Vector3(cos(aim), 0, sin(aim))
	var show_cue: bool = game != null and not state.get("lobby", true) and game.phase == "aim"
	cue.visible = show_cue
	guide.visible = show_cue and _my_turn()
	ghost.visible = guide.visible
	if show_cue:
		var pull := 0.03 + power * 0.28
		cue.position = cb - dir * pull + Vector3(0, 0.035, 0)
		cue.look_at(cue.position + dir + Vector3(0, -0.08, 0), Vector3.UP)
		# linha-guia até a primeira bola (ou tabela) no caminho
		var hit := _first_contact(Vector2(cb.x, cb.z), Vector2(cos(aim), sin(aim)))
		var end := Vector3(hit.x, TABLE_Y + 0.002, hit.y)
		var mid := (Vector3(cb.x, TABLE_Y + 0.002, cb.z) + end) / 2.0
		var length := Vector2(cb.x, cb.z).distance_to(hit)
		guide.position = mid
		guide.scale = Vector3(1, 1, maxf(length, 0.01))
		guide.rotation = Vector3(0, -aim + PI / 2, 0)
		ghost.position = Vector3(hit.x, TABLE_Y + SG.R, hit.y)
	# câmera atrás da branca (quando é a minha vez) ou de cima
	var want_aim: bool = _my_turn() and not use_top
	if want_aim:
		var cam_pos := cb - dir * (0.85 + power * 0.15) + Vector3(0, 0.42, 0)
		aim_cam.position = aim_cam.position.lerp(cam_pos, 0.25) if aim_cam.current else cam_pos
		aim_cam.look_at(cb + dir * 0.6, Vector3.UP)
		aim_cam.current = true
	else:
		top_cam.current = true


## Onde a branca vai encostar primeiro andando na direção "d" (bola fantasma ou tabela).
func _first_contact(from: Vector2, d: Vector2) -> Vector2:
	var best := INF
	for b in range(1, 16):
		if game.potted[b]:
			continue
		var to: Vector2 = game.pos[b] - from
		var t := to.dot(d)
		if t <= 0:
			continue
		var perp := (to - d * t).length()
		if perp < 2.0 * SG.R:
			var back := sqrt(4.0 * SG.R * SG.R - perp * perp)
			best = minf(best, t - back)
	var lim_x := SG.W / 2 - SG.R
	var lim_y := SG.H / 2 - SG.R
	if absf(d.x) > 0.0001:
		best = minf(best, ((lim_x if d.x > 0 else -lim_x) - from.x) / d.x)
	if absf(d.y) > 0.0001:
		best = minf(best, ((lim_y if d.y > 0 else -lim_y) - from.y) / d.y)
	return from + d * maxf(best, 0.0)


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


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and not event.echo:
		if event.pressed:
			match event.keycode:
				KEY_ESCAPE:
					if charging:
						charging = false
						power = 0.0
					else:
						options.visible = not options.visible
				KEY_V: use_top = not use_top
				KEY_SPACE:
					if _my_turn() and not charging:
						charging = true
						_charge_t = 0.0
		elif event.keycode == KEY_SPACE and charging:
			charging = false
			if _my_turn():
				_shoot_mine()
		return
	if not _my_turn():
		return
	if event is InputEventMouseMotion and not charging:
		if Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:   # câmera atrás da branca: gira a mira
			var k := 0.0006 if Input.is_key_pressed(KEY_SHIFT) else 0.0035
			aim = wrapf(aim + event.relative.x * k * (0.4 + Settings.mouse_sensitivity), -PI, PI)
		elif use_top:   # vista de cima: a mira aponta para o cursor
			_aim_at_cursor(event.position)
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_RIGHT and charging:
		charging = false   # botão direito cancela
		power = 0.0
	elif event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		if event.pressed and not charging:
			if use_top:
				_aim_at_cursor(event.position)
			charging = true
			_charge_t = 0.0
		elif not event.pressed and charging:
			charging = false
			_shoot_mine()


## Mouse preso só quando dá para mirar com ele (sua vez, câmera atrás da branca, sem menu aberto).
func _update_mouse_mode() -> void:
	var want := _my_turn() and not use_top and not options.visible and not lobby_panel.visible
	var mode := Input.MOUSE_MODE_CAPTURED if want else Input.MOUSE_MODE_VISIBLE
	if Input.mouse_mode != mode:
		Input.mouse_mode = mode


func _aim_at_cursor(screen: Vector2) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var o := cam.project_ray_origin(screen)
	var d := cam.project_ray_normal(screen)
	if absf(d.y) < 0.0001:
		return
	var k := (TABLE_Y + SG.R - o.y) / d.y
	if k <= 0.0:
		return
	var hit := o + d * k
	var cb := _cue_ball_world()
	if Vector2(hit.x - cb.x, hit.z - cb.z).length() > 0.02:
		aim = atan2(hit.z - cb.z, hit.x - cb.x)


func _exit_tree() -> void:
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE

# ---------------------------------------------------------------- construção

func _mat(c: Color, rough := 0.8) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	return m


func _box(size: Vector3, c: Color, pos: Vector3, rough := 0.8) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	var mi := MeshInstance3D.new()
	mi.mesh = b
	mi.material_override = _mat(c, rough)
	mi.position = pos
	world.add_child(mi)
	return mi


func _build_environment() -> void:
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color.BLACK
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.28, 0.27, 0.25)
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.ssao_enabled = true
	env.glow_enabled = true
	env.glow_intensity = 0.35
	env.glow_hdr_threshold = 2.0
	var we := WorldEnvironment.new()
	we.environment = env
	world.add_child(we)
	for x in [-0.7, 0.7]:   # duas lâmpadas compridas em cima da mesa
		var spot := SpotLight3D.new()
		spot.position = Vector3(x, 2.3, 0)
		spot.rotation_degrees = Vector3(-90, 0, 0)
		spot.light_color = Color(1.0, 0.92, 0.75)
		spot.light_energy = 2.6
		spot.spot_range = 4.0
		spot.spot_angle = 55.0
		spot.spot_angle_attenuation = 1.4
		spot.light_size = 0.25
		spot.shadow_enabled = true
		spot.shadow_opacity = 0.7
		world.add_child(spot)
		var shade := CylinderMesh.new()
		shade.top_radius = 0.08
		shade.bottom_radius = 0.3
		shade.height = 0.18
		var sh := MeshInstance3D.new()
		sh.mesh = shade
		sh.material_override = _mat(Color(0.1, 0.3, 0.15), 0.4)
		sh.position = Vector3(x, 2.4, 0)
		world.add_child(sh)
	var fill := OmniLight3D.new()
	fill.position = Vector3(0, 1.8, 2.0)
	fill.light_color = Color(1.0, 0.85, 0.7)
	fill.light_energy = 0.7
	fill.omni_range = 5.0
	world.add_child(fill)


func _build_room() -> void:
	var wall := Color(0.1, 0.16, 0.12)   # salão de sinuca: verde escuro
	_box(Vector3(10, 0.1, 10), Color(0.12, 0.08, 0.06), Vector3(0, -0.05, 0))
	_box(Vector3(10, 3.2, 0.1), wall, Vector3(0, 1.6, -4))
	_box(Vector3(10, 3.2, 0.1), wall, Vector3(0, 1.6, 4))
	_box(Vector3(0.1, 3.2, 8), wall, Vector3(-4.2, 1.6, 0))
	_box(Vector3(0.1, 3.2, 8), wall, Vector3(4.2, 1.6, 0))
	# suporte de tacos na parede
	for k in 6:
		var rack := Moveis.model("taco")   # tacos do Blender em pé na parede
		if rack != null:
			rack.rotation = Vector3(-PI / 2, 0, 0.04)
			rack.position = Vector3(-1.0 + k * 0.12, 0.13, -3.9)
			world.add_child(rack)
			continue
		var stick := _box(Vector3(0.025, 1.4, 0.025), Color(0.6, 0.42, 0.22), Vector3(-1.0 + k * 0.12, 0.85, -3.9))
		stick.rotation.z = 0.04
	var juke: Node3D = preload("res://scripts/jukebox.gd").new()
	juke.position = Vector3(2.6, 0, -3.55)
	juke.scale = Vector3.ONE * 1.4
	juke.rotation.y = -0.15
	world.add_child(juke)


func _build_table() -> void:
	var w := SG.W
	var h := SG.H
	var wood := Color(0.32, 0.15, 0.07)
	var felt: Color = Settings.FELT_COLORS[Settings.felt_color]
	_box(Vector3(w, 0.04, h), felt, Vector3(0, TABLE_Y - 0.02, 0), 0.95)
	# tabelas (borda verde) e moldura de madeira
	var rail := 0.05
	_box(Vector3(w, 0.045, rail), felt.darkened(0.15), Vector3(0, TABLE_Y + 0.02, -h / 2 - rail / 2), 0.9)
	_box(Vector3(w, 0.045, rail), felt.darkened(0.15), Vector3(0, TABLE_Y + 0.02, h / 2 + rail / 2), 0.9)
	_box(Vector3(rail, 0.045, h), felt.darkened(0.15), Vector3(-w / 2 - rail / 2, TABLE_Y + 0.02, 0), 0.9)
	_box(Vector3(rail, 0.045, h), felt.darkened(0.15), Vector3(w / 2 + rail / 2, TABLE_Y + 0.02, 0), 0.9)
	var fw := 0.14
	_box(Vector3(w + 2 * (rail + fw), 0.07, fw), wood, Vector3(0, TABLE_Y + 0.01, -h / 2 - rail - fw / 2), 0.35)
	_box(Vector3(w + 2 * (rail + fw), 0.07, fw), wood, Vector3(0, TABLE_Y + 0.01, h / 2 + rail + fw / 2), 0.35)
	_box(Vector3(fw, 0.07, h + 2 * rail), wood, Vector3(-w / 2 - rail - fw / 2, TABLE_Y + 0.01, 0), 0.35)
	_box(Vector3(fw, 0.07, h + 2 * rail), wood, Vector3(w / 2 + rail + fw / 2, TABLE_Y + 0.01, 0), 0.35)
	_box(Vector3(w + 0.2, 0.22, h + 0.2), wood.darkened(0.2), Vector3(0, TABLE_Y - 0.14, 0), 0.5)
	for x in [-w / 2 + 0.1, w / 2 - 0.1]:
		for z in [-h / 2 + 0.08, h / 2 - 0.08]:
			if not Moveis.leg(world, TABLE_Y - 0.25, 0.26, Vector3(x, 0, z)):
				_box(Vector3(0.14, TABLE_Y - 0.25, 0.14), wood.darkened(0.3), Vector3(x, (TABLE_Y - 0.25) / 2, z), 0.5)
	# caçapas: buracos pretos
	for pk in SG.pockets():
		var c := CylinderMesh.new()
		c.top_radius = SG.POCKET_R
		c.bottom_radius = SG.POCKET_R * 0.8
		c.height = 0.06
		var mi := MeshInstance3D.new()
		mi.mesh = c
		mi.material_override = _mat(Color(0.02, 0.02, 0.02), 1.0)
		mi.position = Vector3(pk.x, TABLE_Y + 0.0, pk.y)
		world.add_child(mi)
	# pontinhos da cabeceira e do pé
	for p in [SG.HEAD, SG.FOOT]:
		var d := CylinderMesh.new()
		d.top_radius = 0.008
		d.bottom_radius = 0.008
		d.height = 0.002
		var dm := MeshInstance3D.new()
		dm.mesh = d
		dm.material_override = _mat(Color(0.9, 0.9, 0.85))
		dm.position = Vector3(p.x, TABLE_Y + 0.001, p.y)
		world.add_child(dm)
	# taco, linha-guia e bola fantasma
	cue = Node3D.new()
	world.add_child(cue)
	var cue_model := Moveis.model("taco")   # taco do Blender: ponta na origem, cabo para +Z
	if cue_model != null:
		cue.add_child(cue_model)
	var stick := CylinderMesh.new()
	stick.top_radius = 0.006
	stick.bottom_radius = 0.014
	stick.height = 1.45
	var sm := MeshInstance3D.new()
	sm.mesh = stick
	var cm := _mat(Color(0.72, 0.52, 0.28), 0.35)
	sm.material_override = cm
	sm.rotation.x = -PI / 2
	sm.position = Vector3(0, 0, 0.725)  # a ponta fica na origem (olhando para -Z)
	if cue_model == null:
		cue.add_child(sm)
	var tip := CylinderMesh.new()
	tip.top_radius = 0.0062
	tip.bottom_radius = 0.0062
	tip.height = 0.012
	var tm := MeshInstance3D.new()
	tm.mesh = tip
	tm.material_override = _mat(Color(0.2, 0.4, 0.8), 0.6)
	tm.rotation.x = -PI / 2
	tm.position = Vector3(0, 0, 0.004)
	if cue_model == null:
		cue.add_child(tm)
	var gl := BoxMesh.new()
	gl.size = Vector3(0.004, 0.001, 1.0)
	guide = MeshInstance3D.new()
	guide.mesh = gl
	var gm := StandardMaterial3D.new()
	gm.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	gm.albedo_color = Color(1, 1, 1, 0.55)
	gm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	guide.material_override = gm
	world.add_child(guide)
	var gs := SphereMesh.new()
	gs.radius = SG.R
	gs.height = SG.R * 2
	ghost = MeshInstance3D.new()
	ghost.mesh = gs
	var ghm := gm.duplicate()
	ghm.albedo_color = Color(1, 1, 1, 0.25)
	ghost.material_override = ghm
	world.add_child(ghost)


## Bolas: lisas de uma cor; listradas brancas com uma faixa colorida; a 8 preta.
func _build_balls() -> void:
	for b in 16:
		var s := SphereMesh.new()
		s.radius = SG.R
		s.height = SG.R * 2
		var mi := MeshInstance3D.new()
		mi.mesh = s
		var col: Color = BALL_COLORS[b] if b <= 8 else Color(0.97, 0.96, 0.9)
		var m := _mat(col, 0.15)
		m.metallic_specular = 0.8
		mi.material_override = m
		if b >= 9:
			var band := CylinderMesh.new()
			band.top_radius = SG.R * 1.005
			band.bottom_radius = SG.R * 1.005
			band.height = SG.R * 1.0
			var bm := MeshInstance3D.new()
			bm.mesh = band
			bm.material_override = _mat(BALL_COLORS[b - 8], 0.15)
			bm.rotation.z = PI / 2
			mi.add_child(bm)
		if b != 0:   # bolinha branca com o número (ponto claro)
			var dot := SphereMesh.new()
			dot.radius = SG.R * 0.42
			dot.height = SG.R * 0.3
			var dm := MeshInstance3D.new()
			dm.mesh = dot
			dm.material_override = _mat(Color(0.97, 0.96, 0.9), 0.2)
			dm.position = Vector3(0, SG.R * 0.88, 0)
			mi.add_child(dm)
		world.add_child(mi)
		mi.position = Vector3(0, -1, 0)
		balls.append(mi)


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
	s.bg_color = Color(0.04, 0.05, 0.04, alpha)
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
	clack = AudioStreamPlayer.new()
	clack.bus = "SFX"
	clack.volume_db = -8.0
	clack.stream = Sfx.chip()
	add_child(clack)
	drop = AudioStreamPlayer.new()
	drop.bus = "SFX"
	drop.volume_db = -6.0
	drop.pitch_scale = 0.6
	drop.stream = Sfx.chip()
	add_child(drop)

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
	var cam := _button("🎥 Câmera (V)", Color(0.22, 0.2, 0.24))
	cam.custom_minimum_size = Vector2(0, 32)
	cam.pressed.connect(func(): use_top = not use_top)
	right.add_child(cam)
	var opt := _button("Opções (Esc)", Color(0.22, 0.2, 0.24))
	opt.custom_minimum_size = Vector2(0, 32)
	opt.pressed.connect(func(): options.visible = not options.visible)
	right.add_child(opt)
	var back := _button("Sair", Color(0.22, 0.2, 0.24))
	back.custom_minimum_size = Vector2(0, 32)
	back.pressed.connect(_leave)
	right.add_child(back)

	var tray := PanelContainer.new()
	tray.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	tray.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.04, 0.06, 0.05, 0.92)
	sb.border_color = UITheme.GOLD.darkened(0.35)
	sb.border_width_top = 3
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 8
	sb.content_margin_bottom = 10
	tray.add_theme_stylebox_override("panel", sb)
	layer.add_child(tray)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	tray.add_child(col)
	var row := HBoxContainer.new()
	col.add_child(row)
	groups_label = _label("", 17)
	groups_label.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(groups_label)
	status_label = _label("", 19)
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	row.add_child(status_label)
	power_bar = ProgressBar.new()
	power_bar.custom_minimum_size = Vector2(0, 16)
	power_bar.show_percentage = false
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.6)
	bg.set_corner_radius_all(6)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.95, 0.55, 0.15)
	fill.set_corner_radius_all(6)
	power_bar.add_theme_stylebox_override("background", bg)
	power_bar.add_theme_stylebox_override("fill", fill)
	col.add_child(power_bar)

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
	lobby_panel.position.y -= 40
	layer.add_child(lobby_panel)
	var lb := VBoxContainer.new()
	lb.add_theme_constant_override("separation", 12)
	lobby_panel.add_child(lb)
	var lt := _label("Sinuca — bola 8 (1x1 ou 2x2)", 30)
	lt.add_theme_font_override("font", UITheme.title_font())
	lt.add_theme_color_override("font_color", UITheme.GOLD)
	lt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lb.add_child(lt)
	lobby_list = _label("", 17)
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

## "-- --shot arquivo.png [--deal] [--break] [--top]": --deal começa (sua vez, mirando);
## --break dá a tacada de abertura e fotografa no meio do movimento.
func _screenshot_mode(path: String, args: PackedStringArray) -> void:
	if (args.has("--deal") or args.has("--break")) and not Net.is_client():
		_start_match()
		game.turn = order.find(my_seat)
		aim = 0.02
		power = 0.6
		if args.has("--break"):
			_shoot_mine()
			for _f in 25:
				await get_tree().physics_frame
	if args.has("--play") and not Net.is_client():   # teste: mouse de verdade (eventos) mira e taca
		_start_match()
		game.turn = order.find(my_seat)
		if args.has("--top"):
			use_top = true
		for _f in 10:
			await get_tree().process_frame
		var a0 := aim
		var mm := InputEventMouseMotion.new()
		mm.relative = Vector2(60, 0)
		mm.position = get_viewport().get_visible_rect().size * Vector2(0.7, 0.3)
		Input.parse_input_event(mm)
		for _f in 5:
			await get_tree().process_frame
		print("MIRA mudou: ", absf(aim - a0) > 0.01, " (", a0, " -> ", aim, ")  mouse preso: ", Input.mouse_mode == Input.MOUSE_MODE_CAPTURED)
		var press := InputEventMouseButton.new()
		press.button_index = MOUSE_BUTTON_LEFT
		press.pressed = true
		press.position = mm.position
		Input.parse_input_event(press)
		for _f in 50:
			await get_tree().process_frame
		print("FORÇA segurando: ", power)
		var rel := press.duplicate()
		rel.pressed = false
		Input.parse_input_event(rel)
		for _f in 3:
			await get_tree().process_frame
		print("TACOU: ", game.shot_id > 0, "  fase: ", game.phase)
	if args.has("--top"):
		use_top = true
	for _f in (150 if Net.is_client() else 40):
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(path)
	get_tree().quit()
