## Mesa de dominó: sala do clube, mesa QUADRADA com 4 cadeiras (uma de cada lado), bichos cartoon.
## Modos (Net.mode): SOLO (você + bichos), HOST (você hospeda; amigos + bichos), CLIENT (entrou na mesa de alguém).
## O host controla o jogo (domino_game.gd) e manda para cada um só as próprias peças.
## Você vê de trás da sua cabeça; as suas peças ficam na bandeja de baixo (clique para jogar).
extends Control

const Moveis := preload("res://scripts/moveis.gd")
const BichoFala := preload("res://scripts/bicho_fala.gd")
const Domino := preload("res://scripts/domino/domino_game.gd")
const Art := preload("res://scripts/domino/domino_art.gd")
const Toon := preload("res://scripts/toon.gd")
const Chars := preload("res://scripts/characters.gd")
const UITheme := preload("res://scripts/ui/ui_theme.gd")
const OptionsMenu := preload("res://scripts/ui/options_menu.gd")
const Sfx := preload("res://scripts/sfx.gd")

const SEATS := 4
const HALF := 0.72          # metade do lado da mesa quadrada
const TABLE_Y := 0.76
const TILE_L := 0.13        # peça deitada: comprimento, largura e altura
const TILE_W := 0.065
const TILE_H := 0.024
const LIMIT := 0.56         # até onde a fila de peças vai antes de virar (zigue-zague)
const BOT_MIN := 1.6     # bicho "pensa" um pouco antes de jogar
const BOT_MAX := 2.8
const NEXT_ROUND := 6.0
const TARGET := 50
const OWN_LAYER := 2
const SEAT_PREF := [2, 1, 3]   # amigos/bichos sentam primeiro de frente para você

# --- mesa (host/solo controlam; cliente só recebe)
var kinds: Array = ["you", "empty", "empty", "empty"]   # empty | you | peer | bot
var names: Array = ["", "", "", ""]
var looks: Array = ["human", "human", "human", "human"]
var faces := {}               # cadeira → PNG do rosto
var peer_seat := {}           # id do amigo → cadeira
var game: RefCounted          # Domino (só host/solo)
var order: Array = []         # índice no jogo → cadeira
var my_seat := 0
var state := {}               # o que você vê (snapshot)
var _bots_running := false
var _next_round_at := 0.0
var _prev_line := 0
var _prev_origin := 0

# --- cena
var font: Font
var world: Node3D
var camera: Camera3D
var head_pivot: Node3D
var head_yaw := 0.0
var head_pitch := -0.62
var orbit: Node3D
var third_person := false
var btn_cam: Button
var seat_nodes: Array = []
var body_nodes: Array = []
var toons: Array = [null, null, null, null]
var tags: Array = [null, null, null, null]
var voices: Array = []        # alto-falante da voz de cada cadeira (posição visual)
var tiles_root: Node3D
var hands_root: Node3D

# --- interface
var info_title: Label
var info_scores: Label
var log_label: Label
var status_label: Label
var hand_box: HFlowContainer
var btn_draw: Button
var btn_pass: Button
var side_row: HBoxContainer
var lobby_panel: PanelContainer
var lobby_list: Label
var lobby_buttons: HBoxContainer
var banner: Label
var options: PanelContainer
var end_panel: PanelContainer
var sfx: AudioStreamPlayer
var _picked := -1             # peça escolhida que encaixa nas duas pontas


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
	for v in SEATS:
		var s := Node3D.new()
		world.add_child(s)
		var a := _seat_angle(v)
		s.position = Vector3(cos(a), 0, sin(a)) * (HALF + 0.42)
		s.rotation.y = atan2(s.position.x, s.position.z)
		seat_nodes.append(s)
		_build_chair(s)
		var body := Node3D.new()
		s.add_child(body)
		body_nodes.append(body)
		var tag := Label3D.new()
		tag.font = font
		tag.font_size = 64
		tag.pixel_size = 0.0012
		tag.outline_size = 16
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		tag.no_depth_test = true
		tag.position = Vector3(0, 1.82, 0)
		tag.visible = v != 0
		s.add_child(tag)
		tags[v] = tag
		var vo: Node3D = preload("res://scripts/voice_out.gd").new()
		vo.position = Vector3(0, 1.3, -0.1)
		s.add_child(vo)
		voices.append(vo)
	head_pivot = Node3D.new()
	head_pivot.position = Vector3(0, 1.07, 0)
	seat_nodes[0].add_child(head_pivot)
	camera = Camera3D.new()
	camera.fov = 70
	camera.position = Vector3(0, 0.42, 0.3)   # logo acima da cabeça do seu boneco
	camera.cull_mask = 0xFFFFF & ~OWN_LAYER
	head_pivot.add_child(camera)
	camera.current = true
	orbit = preload("res://scripts/orbit_cam.gd").new()
	orbit.position = Vector3(0, TABLE_Y, 0)
	orbit.dist = 2.6
	world.add_child(orbit)
	tiles_root = Node3D.new()
	world.add_child(tiles_root)
	hands_root = Node3D.new()
	world.add_child(hands_root)
	_build_hud()
	Net.hook(self, Settings.changed, func(): refresh())
	Settings.voice_chunk.connect(_on_my_voice)

	if Net.is_client():
		Net.state_received.connect(_on_state)
		Net.hook(self, Net.faces_received, func(f):
			faces = f
			_apply_faces())
		Net.toon_event.connect(_toon_event)
		Net.voice_received.connect(_play_voice)
		Net.hook(self, Net.disconnected, func(reason):
			status_label.text = "Desconectado: %s" % reason
			await get_tree().create_timer(2.5).timeout
			get_tree().change_scene_to_file("res://scenes/menu.tscn"))
		if not Net.last_faces.is_empty():
			faces = Net.last_faces
		if not Net.last_state.is_empty():
			_on_state.call_deferred(Net.last_state)
		status_label.text = "Conectado! Esperando o host começar..."
	else:
		names[0] = Settings.player_name
		looks[0] = Settings.look_key()
		faces[0] = Settings.load_face().save_png_to_buffer()
		if Net.is_host():
			Net.peer_joined.connect(_on_peer_joined)
			Net.peer_left.connect(_on_peer_left)
			Net.action_requested.connect(_on_action_requested)
			Net.hook(self, Net.voice_from_peer, func(id, data):
				if peer_seat.has(id):
					_play_voice(peer_seat[id], data)
					Net.broadcast_voice(peer_seat[id], data, id))
		else:
			_add_bot()   # sozinho: começa com um bicho (dá para chamar mais no "+ Bicho")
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
		if not looks.has(c.id):
			kinds[s] = "bot"
			names[s] = c.name
			looks[s] = c.id
			return


func _remove_bot() -> void:
	if game != null:
		return
	for s in [3, 1, 2]:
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
		status_label.text = "Precisa de pelo menos 2 jogadores."
		return
	if end_panel != null:
		end_panel.queue_free()
		end_panel = null
	game = Domino.new(ns, TARGET)
	game.start_round()
	_after_change()


func _gi(seat: int) -> int:
	return order.find(seat)


## Depois de qualquer mudança: manda para cada amigo a visão dele, redesenha e chama os bichos.
func _after_change() -> void:
	var seated := 0
	for k in kinds:
		if k != "empty":
			seated += 1
	Net.room_players = seated
	for id in peer_seat:
		Net.send_state(id, _snap_for(peer_seat[id]))
	_set_state(_snap_for(my_seat))
	if game == null:
		return
	if game.round_over and not game.match_over and _next_round_at <= 0.0:
		_next_round_at = Time.get_ticks_msec() / 1000.0 + NEXT_ROUND
		var rn: int = game.round_number
		Net.after(self, NEXT_ROUND, func():
			_next_round_at = 0.0
			if game != null and game.round_over and game.round_number == rn and not game.match_over:
				game.start_round()
				_after_change())
	_run_bots()


func _snap_for(seat: int) -> Dictionary:
	var s := {"kinds": kinds, "names": names, "looks": looks, "order": order, "lobby": game == null}
	if game != null:
		s.merge(game.snapshot_for(_gi(seat)))
	return s


func _run_bots() -> void:
	if _bots_running or game == null:
		return
	_bots_running = true
	while game != null and not game.round_over and kinds[order[game.to_act]] == "bot":
		await get_tree().create_timer(randf_range(BOT_MIN, BOT_MAX)).timeout
		if game == null or game.round_over:
			break
		var gi: int = game.to_act
		var m: Array = game.bot_move(gi)
		_do(gi, m[0], m[1] if m.size() > 1 else 0, m[2] if m.size() > 2 else "R")
		_bots_running = false
		_after_change()
		_bots_running = true
	_bots_running = false


## Aplica uma jogada do jogador gi (índice no jogo) e dispara as reações dos bichos.
func _do(gi: int, action: String, k := 0, side := "R") -> String:
	var seat: int = order[gi]
	var err := ""
	match action:
		"play": err = game.play(gi, k, side)
		"draw": err = game.draw(gi)
		"pass": err = game.pass_turn(gi)
		_: err = "jogada desconhecida"
	if err != "":
		return err
	var kind: String = {"play": "check", "draw": "think", "pass": "fold"}[action]
	_toon(seat, kind)
	if game.round_over:
		var w: int = game.last_result.get("winner", -1)
		for gj in order.size():
			if gj == w:
				_toon(order[gj], "win")
			elif game.last_result.reason == "bateu":
				_toon(order[gj], "shock")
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


func _on_peer_joined(id: int, pname: String, face_png: PackedByteArray, look: String) -> void:
	var s := _free_seat()
	if s == -1 and game == null:   # mesa cheia de bichos: um bicho levanta para o amigo
		for b in [3, 1, 2]:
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
	else:   # no meio da partida um bicho assume as peças dele
		kinds[s] = "bot"
		for c in Chars.LIST:
			if not looks.has(c.id):
				looks[s] = c.id
				break
	_after_change()


func _on_action_requested(id: int, action: String, amount: int) -> void:
	if game == null or not peer_seat.has(id):
		return
	var gi := _gi(peer_seat[id])
	if gi != game.to_act:
		return
	if _do(gi, action, amount / 2, "R" if amount % 2 == 1 else "L") == "":
		_after_change()


## Você clicou numa peça ou num botão.
func _mine(action: String, k := 0, side := "R") -> void:
	if state.is_empty() or state.get("lobby", true) or state.round_over:
		return
	if Net.is_client():
		Net.request_action(action, k * 2 + (1 if side == "R" else 0))
		return
	if game.to_act != _gi(my_seat) or _bots_running:
		return
	var err := _do(game.to_act, action, k, side)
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


# ---------------------------------------------------------------- cliente

func _on_state(snap: Dictionary) -> void:
	_set_state(snap)


func _set_state(snap: Dictionary) -> void:
	state = snap
	kinds = snap.kinds
	names = snap.names
	looks = snap.looks
	order = snap.order
	refresh()


# ---------------------------------------------------------------- desenho

func _v(seat: int) -> int:
	return posmod(seat - my_seat, SEATS)


func _seat_angle(v: int) -> float:
	return PI / 2 + TAU * v / SEATS


func refresh() -> void:
	_picked = -1
	for s in SEATS:
		var v := _v(s)
		var empty: bool = kinds[s] == "empty"
		body_nodes[v].visible = not empty
		_set_look(v, "human" if kinds[s] == "empty" else str(looks[s]))
	_apply_faces()
	_draw_tiles()
	_draw_hands()
	_update_hud()


func _set_look(v: int, id: String) -> void:
	var old: Node3D = toons[v]
	if old != null and str(old.get_meta("key", "")) == id:
		return
	if old != null:
		old.queue_free()
	var t := Toon.new()
	t.setup(Chars.by_id(id), OWN_LAYER if v == 0 else 1)
	t.set_meta("key", id)
	body_nodes[v].add_child(t)
	toons[v] = t


func _apply_faces() -> void:
	for s in SEATS:
		var t: Node3D = toons[_v(s)]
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


## Peças na mesa: a primeira no centro; cada lado cresce e vira em zigue-zague perto da borda.
func _draw_tiles() -> void:
	for c in tiles_root.get_children():
		c.queue_free()
	var line: Array = state.get("line", [])
	if line.is_empty():
		_prev_line = 0
		return
	var origin: int = state.get("origin", 0)
	var xfs: Array = []
	xfs.resize(line.size())
	var o: Array = line[origin]
	var o_len := TILE_W if o[0] == o[1] else TILE_L
	xfs[origin] = [_tile_xf(Vector3.ZERO, Vector3.RIGHT, o[0] == o[1]), o[0], o[1]]
	var right: Array = range(origin + 1, line.size())
	var left: Array = range(origin - 1, -1, -1)
	_arm(line, right, Vector3.RIGHT * o_len / 2, Vector3.RIGHT, Vector3.FORWARD, xfs, false)
	_arm(line, left, Vector3.LEFT * o_len / 2, Vector3.LEFT, Vector3.BACK, xfs, true)
	# a peça nova (de qualquer ponta) desce com animação
	var new_idx := -1
	if line.size() == _prev_line + 1:
		new_idx = 0 if origin != _prev_origin else line.size() - 1
	_prev_line = line.size()
	_prev_origin = origin
	for i in line.size():
		var node := _tile_node(int(xfs[i][1]), int(xfs[i][2]))
		tiles_root.add_child(node)
		var xf: Transform3D = xfs[i][0]
		xf.origin += Vector3(0, TABLE_Y + TILE_H / 2, 0)
		if i == new_idx:
			node.transform = xf.translated(Vector3(0, 0.25, 0))
			node.rotation.z += 0.6
			var tw := create_tween().set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
			tw.tween_property(node, "transform", xf, 0.4)
			sfx.stream = Sfx.chip()
			sfx.play()
		else:
			node.transform = xf


## Um lado da fila. flip: no lado esquerdo a peça [a, b] encosta pelo "b".
func _arm(line: Array, idxs: Array, start: Vector3, d: Vector3, turn: Vector3, out: Array, flip: bool) -> void:
	var p := start
	var dir := d
	for i in idxs:
		var t: Array = line[i]
		var dbl: bool = t[0] == t[1]
		var near: int = t[1] if flip else t[0]
		var far: int = t[0] if flip else t[1]
		var len := TILE_W if dbl else TILE_L
		var along: float = (p + dir * len).dot(dir)
		if absf(along) > LIMIT and dir.dot(turn) == 0.0:
			# chegou perto da borda: esta peça vira a esquina e a fila volta no sentido contrário
			var q := p + dir * (TILE_W / 2) - turn * (TILE_W / 2)
			out[i] = [_tile_xf(q + turn * (TILE_L / 2), turn, false), near, far]
			p = q + turn * (TILE_L + TILE_W / 2) + dir * (TILE_W / 2)
			dir = -dir
			continue
		out[i] = [_tile_xf(p + dir * len / 2, dir, dbl), near, far]
		p += dir * len


## Transform da peça: centro, direção da fila (o "perto" fica atrás), carroça fica atravessada.
func _tile_xf(center: Vector3, dir: Vector3, dbl: bool) -> Transform3D:
	var x := dir
	if dbl:
		x = dir.cross(Vector3.UP).normalized()
	var z := x.cross(Vector3.UP)
	return Transform3D(Basis(x, Vector3.UP, z), center)


func _tile_node(a: int, b: int) -> Node3D:
	var root := Node3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(TILE_L, TILE_H, TILE_W)
	var bm := MeshInstance3D.new()
	bm.mesh = box
	bm.material_override = _mat(Art.IVORY.darkened(0.08))
	root.add_child(bm)
	var q := QuadMesh.new()
	q.size = Vector2(TILE_L, TILE_W)
	var top := MeshInstance3D.new()
	top.mesh = q
	top.rotation_degrees = Vector3(-90, 0, 0)
	top.position = Vector3(0, TILE_H / 2 + 0.0006, 0)
	var m := StandardMaterial3D.new()
	m.albedo_texture = Art.tile_texture(a, b)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.roughness = 0.6
	top.material_override = m
	root.add_child(top)
	return root


## Peças em pé na frente de cada jogador (de costas: ninguém vê as dos outros).
func _draw_hands() -> void:
	for c in hands_root.get_children():
		c.queue_free()
	var ps: Array = state.get("players", [])
	for gi in ps.size():
		var seat: int = order[gi]
		var v := _v(seat)
		if v == 0:
			continue
		var n: int = ps[gi].count
		var hand: Array = ps[gi].hand
		for k in n:
			var root := Node3D.new()
			hands_root.add_child(root)
			var local := Vector3((k - (n - 1) / 2.0) * (TILE_W + 0.008), TABLE_Y + TILE_L / 2, -0.36)
			root.global_transform = seat_nodes[v].global_transform * Transform3D(Basis.from_euler(Vector3(PI / 2 - 0.25, 0, PI / 2)), local)
			if state.round_over and k < hand.size():
				root.add_child(_tile_node(int(hand[k][0]), int(hand[k][1])))   # fim da rodada: mostra
				root.rotation.x -= 0.9
			else:
				var box := BoxMesh.new()
				box.size = Vector3(TILE_L, TILE_H, TILE_W)
				var bm := MeshInstance3D.new()
				bm.mesh = box
				bm.material_override = _mat(Color(0.12, 0.1, 0.1))
				root.add_child(bm)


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
		lines.append("Cadeira %d:  %s" % [s + 1, who])
	lobby_list.text = "\n".join(lines)

	for s in SEATS:
		var tag: Label3D = tags[_v(s)]
		tag.text = names[s] if kinds[s] != "empty" else ""
	if lobby:
		info_title.text = "Dominó  •  esperando jogadores"
		info_scores.text = "Partida até %d pontos" % TARGET
		log_label.text = ""
		status_label.text = "Chame os amigos ou bichos e clique em Começar" if hosting else "Esperando o host começar..."
		_fill_hand([], {})
		btn_draw.visible = false
		btn_pass.visible = false
		side_row.visible = false
		return

	var ps: Array = state.players
	var my_gi := order.find(my_seat)
	info_title.text = "Rodada %d  •  Monte: %d  •  até %d" % [state.round_number, state.boneyard, state.target]
	var sl: Array[String] = []
	for gi in ps.size():
		var seat: int = order[gi]
		sl.append("%s%s  %d" % ["▶ " if gi == state.to_act else "", "Você" if seat == my_seat else str(ps[gi].name), int(ps[gi].score)])
		var tag: Label3D = tags[_v(seat)]
		tag.text = "%s\n%d peças • %d pts" % [ps[gi].name, int(ps[gi].count), int(ps[gi].score)]
		tag.modulate = UITheme.GOLD if gi == state.to_act else Color.WHITE
	info_scores.text = "\n".join(sl)
	log_label.text = "\n".join(state.history)

	var la: Dictionary = state.legal
	var my_turn: bool = my_gi != -1 and state.to_act == my_gi and not state.round_over
	var hand: Array = ps[my_gi].hand if my_gi != -1 else []
	_fill_hand(hand, la if my_turn else {})
	btn_draw.visible = my_turn and la.draw
	btn_pass.visible = my_turn and la.pass
	side_row.visible = false
	status_label.add_theme_color_override("font_color", UITheme.INK)
	if state.round_over:
		var r: Dictionary = state.result
		var w: int = r.get("winner", -1)
		if w == -1:
			status_label.text = "Mesa trancada, empate!"
		else:
			var wn: String = "Você" if order[w] == my_seat else str(ps[w].name)
			status_label.text = "%s %s! +%d pontos" % [wn, r.reason, int(r.points)]
		if state.match_over:
			_show_end(w != -1 and order[w] == my_seat, ps, w)
		elif banner.text != status_label.text:
			_show_banner(status_label.text, w != -1 and order[w] == my_seat)
	elif my_turn:
		status_label.add_theme_color_override("font_color", UITheme.GOLD)
		if not la.plays.is_empty():
			status_label.text = "▶ SUA VEZ — clique numa peça"
		elif la.draw:
			status_label.text = "▶ Nenhuma peça encaixa: compre do monte"
		else:
			status_label.text = "▶ Nenhuma peça encaixa: passe a vez"
		sfx.stream = Sfx.turn()
		sfx.play()
	else:
		var who: String = str(ps[state.to_act].name) if state.to_act >= 0 else ""
		status_label.text = "Vez de %s..." % who


## Suas peças na bandeja: as que encaixam ficam acesas e sobem um pouco.
func _fill_hand(hand: Array, la: Dictionary) -> void:
	for c in hand_box.get_children():
		c.queue_free()
	var plays: Array = la.get("plays", [])
	for k in hand.size():
		var t: Array = hand[k]
		var sides: Array = []
		for p in plays:
			if int(p[0]) == k:
				sides.append(p[1])
		var b := TextureButton.new()
		b.texture_normal = Art.tile_texture(int(t[0]), int(t[1]))
		b.ignore_texture_size = true
		b.stretch_mode = TextureButton.STRETCH_KEEP_ASPECT_CENTERED
		b.custom_minimum_size = Vector2(112, 56)
		b.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		if la.is_empty():
			b.modulate = Color(0.85, 0.85, 0.85)
		elif sides.is_empty():
			b.modulate = Color(0.4, 0.4, 0.4)
			b.disabled = true
		else:
			b.modulate = Color(1.1, 1.05, 0.85)
			b.position.y -= 6
			var kk := k
			var ss := sides
			b.pressed.connect(func(): _pick(kk, ss))
			UITheme.add_juice(b)
		hand_box.add_child(b)


func _pick(k: int, sides: Array) -> void:
	if sides.size() == 1:
		_mine("play", k, sides[0])
		return
	# encaixa nas duas pontas: você escolhe
	_picked = k
	for c in side_row.get_children():
		c.queue_free()
	var line: Array = state.line
	var l: int = line[0][0] if not line.is_empty() else 0
	var r: int = line[line.size() - 1][1] if not line.is_empty() else 0
	for spec in [["◀ Ponta %d" % l, "L"], ["Ponta %d ▶" % r, "R"]]:
		var b := _button(spec[0], UITheme.BLUE)
		var side: String = spec[1]
		b.pressed.connect(func(): _mine("play", _picked, side))
		side_row.add_child(b)
	side_row.visible = true
	status_label.text = "Essa peça encaixa nas duas pontas. Em qual?"


func _show_banner(text: String, won: bool) -> void:
	banner.text = text
	banner.visible = true
	banner.pivot_offset = banner.size / 2
	banner.scale = Vector2(0.3, 0.3)
	var tw := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(banner, "scale", Vector2.ONE, 0.35)
	tw.tween_interval(3.0)
	tw.tween_callback(func(): banner.visible = false)
	sfx.stream = Sfx.win() if won else Sfx.chip()
	sfx.play()


func _show_end(won: bool, ps: Array, w: int) -> void:
	if end_panel != null:
		return
	end_panel = PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.05, 0.06, 0.97)
	sb.border_color = UITheme.GOLD
	sb.set_border_width_all(3)
	sb.set_corner_radius_all(12)
	sb.content_margin_left = 40
	sb.content_margin_right = 40
	sb.content_margin_top = 24
	sb.content_margin_bottom = 24
	end_panel.add_theme_stylebox_override("panel", sb)
	end_panel.set_anchors_preset(Control.PRESET_CENTER)
	end_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	end_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	options.get_parent().add_child(end_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 12)
	end_panel.add_child(box)
	var title := _label("VOCÊ VENCEU!" if won else "%s venceu a partida!" % ps[w].name, 40)
	title.add_theme_font_override("font", UITheme.title_font())
	title.add_theme_color_override("font_color", UITheme.GOLD if won else UITheme.INK)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var lines: Array[String] = []
	for gi in ps.size():
		lines.append("%s: %d pontos" % [ps[gi].name, int(ps[gi].score)])
	var body := _label("\n".join(lines), 18)
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(body)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	if not Net.is_client():
		var again := _button("Nova partida", UITheme.GREEN)
		again.pressed.connect(_start_match)
		row.add_child(again)
	var menu := _button("Menu", Color(0.3, 0.28, 0.32))
	menu.pressed.connect(_leave)
	row.add_child(menu)
	if won:
		sfx.stream = Sfx.win()
		sfx.play()


# ---------------------------------------------------------------- bichos

func _toon_event(seat: int, kind: String, text: String) -> void:
	var t: Node3D = toons[_v(seat)]
	if t != null and kind != "":
		t.react(kind)
	if t != null and text != "":
		BichoFala.show(self, t, str(looks[seat]), text)


## Sua voz: cliente manda para o host; o host manda para todos.
func _on_my_voice(data: PackedByteArray) -> void:
	if Net.is_client():
		Net.send_voice(data)
	elif Net.is_host():
		Net.broadcast_voice(my_seat, data, 0)


func _play_voice(seat: int, data: PackedByteArray) -> void:
	if seat == my_seat or seat < 0 or seat >= SEATS:
		return
	voices[_v(seat)].push(data, Settings.player_volume(str(names[seat])))


func _process(delta: float) -> void:
	log_label.get_parent().visible = log_label.text != ""   # sem histórico: some o quadradinho vazio
	head_pivot.rotation = Vector3(head_pitch, head_yaw, 0)
	# os bichos olham para quem está jogando
	var actor := -1
	if not state.is_empty() and not state.get("lobby", true) and state.to_act >= 0:
		actor = order[state.to_act]
	for s in SEATS:
		var v := _v(s)
		var t: Node3D = toons[v]
		if v == 0 or t == null:
			continue
		var target := Vector3(0, TABLE_Y, 0)
		if actor >= 0 and actor != s:
			target = seat_nodes[_v(actor)].global_position + Vector3(0, 1.2, 0)
		var local: Vector3 = seat_nodes[v].to_local(target) - seat_nodes[v].to_local(t.head.global_position)
		var yaw := clampf(atan2(-local.x, -local.z), -1.3, 1.3)
		var pitch := clampf(atan2(local.y, Vector2(local.x, local.z).length()), -0.8, 0.4)
		t.head.rotation.y = lerp_angle(t.head.rotation.y, yaw, delta * 6.0)
		t.head.rotation.x = lerp_angle(t.head.rotation.x, pitch, delta * 6.0)
	for v in SEATS:
		var tt: Node3D = toons[v]
		if tt != null:
			tt.mic_level = Settings.mic_level if v == 0 else voices[v].level
		if tags[v] != null:
			tags[v].modulate = Color(0.55, 1, 0.6) if v != 0 and voices[v].talking() else Color.WHITE


func _toggle_view() -> void:
	third_person = not third_person
	if third_person:
		orbit.camera.current = true
	else:
		camera.current = true
	if btn_cam != null:
		btn_cam.text = "🎥 3ª pessoa (V)" if third_person else "👁 1ª pessoa (V)"


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_ESCAPE:
		options.visible = not options.visible
	elif event is InputEventKey and event.pressed and not event.echo and event.keycode == KEY_V:
		_toggle_view()
	elif third_person and orbit.handle(event):
		pass
	elif event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		var k := 0.002 + Settings.mouse_sensitivity * 0.008
		var dy: float = event.relative.y * (-1.0 if Settings.invert_y else 1.0)
		head_yaw = clampf(head_yaw - event.relative.x * k, -1.7, 1.7)
		head_pitch = clampf(head_pitch - dy * k, -1.1, 0.5)


# ---------------------------------------------------------------- construção

func _mat(c: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.8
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
	env.ambient_light_color = Color(0.3, 0.25, 0.25)
	env.ambient_light_energy = 0.5
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.fog_enabled = true
	env.fog_light_color = Color(0.05, 0.04, 0.04)
	env.fog_density = 0.1
	env.glow_enabled = true
	env.glow_intensity = 0.4
	env.glow_hdr_threshold = 2.0
	var we := WorldEnvironment.new()
	we.environment = env
	world.add_child(we)
	var spot := SpotLight3D.new()
	spot.position = Vector3(0, 2.35, 0)
	spot.rotation_degrees = Vector3(-90, 0, 0)
	spot.light_color = Color(1.0, 0.86, 0.62)
	spot.light_energy = 2.6
	spot.spot_range = 4.0
	spot.spot_angle = 60.0
	spot.shadow_enabled = true
	world.add_child(spot)
	var fill := OmniLight3D.new()
	fill.position = Vector3(0, 1.8, 0)
	fill.light_color = Color(1.0, 0.8, 0.6)
	fill.light_energy = 0.7
	fill.omni_range = 3.5
	world.add_child(fill)
	var shade := CylinderMesh.new()   # luminária quadrada, combinando com a mesa
	shade.top_radius = 0.12
	shade.bottom_radius = 0.4
	shade.height = 0.25
	shade.radial_segments = 4
	var sh := MeshInstance3D.new()
	sh.mesh = shade
	sh.material_override = _mat(Color(0.12, 0.12, 0.1))
	sh.position = Vector3(0, 2.5, 0)
	sh.rotation_degrees = Vector3(0, 45, 0)
	world.add_child(sh)


func _build_room() -> void:
	var wall := Color(0.16, 0.13, 0.2)   # sala do dominó: paredes arroxeadas
	_box(Vector3(10, 0.1, 10), Color(0.12, 0.09, 0.06), Vector3(0, -0.05, 0))
	_box(Vector3(10, 3.2, 0.1), wall, Vector3(0, 1.6, -5))
	_box(Vector3(10, 3.2, 0.1), wall, Vector3(0, 1.6, 5))
	_box(Vector3(0.1, 3.2, 10), wall, Vector3(-5, 1.6, 0))
	_box(Vector3(0.1, 3.2, 10), wall, Vector3(5, 1.6, 0))
	for p in [Vector3(-2.2, 1.9, -4.9), Vector3(2.2, 1.9, -4.9), Vector3(-4.9, 1.9, 0), Vector3(4.9, 1.9, 0), Vector3(-2.2, 1.9, 4.9), Vector3(2.2, 1.9, 4.9)]:
		var lamp := _box(Vector3(0.22, 0.32, 0.22), Color(1, 0.7, 0.4), p)
		var lm: StandardMaterial3D = lamp.material_override
		lm.emission_enabled = true
		lm.emission = Color(1, 0.6, 0.3)
		lm.emission_energy_multiplier = 2.5
		var ol := OmniLight3D.new()
		ol.position = p * 0.94
		ol.light_color = Color(1, 0.6, 0.35)
		ol.light_energy = 1.2
		ol.omni_range = 3.0
		world.add_child(ol)
	var juke: Node3D = preload("res://scripts/jukebox.gd").new()
	juke.position = Vector3(-1.45, 0, -4.55)
	juke.scale = Vector3.ONE * 1.5
	juke.rotation.y = 0.12
	world.add_child(juke)


## Mesa quadrada: tampo de feltro, borda de madeira, quatro pés.
func _build_table() -> void:
	var wood := Color(0.3, 0.17, 0.08)
	_box(Vector3(HALF * 2 + 0.16, 0.06, HALF * 2 + 0.16), wood, Vector3(0, TABLE_Y - 0.04, 0))
	_box(Vector3(HALF * 2, 0.02, HALF * 2), Settings.FELT_COLORS[Settings.felt_color], Vector3(0, TABLE_Y - 0.01, 0))
	for sx in [-1.0, 1.0]:   # borda levantada
		_box(Vector3(0.08, 0.04, HALF * 2 + 0.16), wood.darkened(0.2), Vector3(sx * (HALF + 0.04), TABLE_Y + 0.01, 0))
		_box(Vector3(HALF * 2 + 0.16, 0.04, 0.08), wood.darkened(0.2), Vector3(0, TABLE_Y + 0.01, sx * (HALF + 0.04)))
		for sz in [-1.0, 1.0]:
			if not Moveis.leg(world, TABLE_Y - 0.07, 0.16, Vector3(sx * (HALF - 0.06), 0, sz * (HALF - 0.06))):
				_box(Vector3(0.08, TABLE_Y - 0.07, 0.08), wood.darkened(0.35), Vector3(sx * (HALF - 0.05), (TABLE_Y - 0.07) / 2, sz * (HALF - 0.05)))


func _build_chair(seat: Node3D) -> void:
	if Moveis.chair(seat):   # cadeira estofada do Blender
		return
	var c := Color(0.08, 0.06, 0.06)
	_box(Vector3(0.45, 0.06, 0.45), c, Vector3(0, 0.45, 0), seat)
	_box(Vector3(0.45, 0.6, 0.06), c, Vector3(0, 0.78, 0.22), seat)
	_box(Vector3(0.06, 0.42, 0.06), c, Vector3(0, 0.21, 0), seat)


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
	b.custom_minimum_size = Vector2(120, 44)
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
	info.add_theme_stylebox_override("panel", _panel_box(0.94))
	info.position = Vector2(12, 12)
	layer.add_child(info)
	var ib := VBoxContainer.new()
	info.add_child(ib)
	info_title = _label("", 15)
	info_title.add_theme_color_override("font_color", UITheme.MUTED)
	info_scores = _label("", 19)
	ib.add_child(info_title)
	ib.add_child(info_scores)

	var right := VBoxContainer.new()
	right.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	right.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	right.position = Vector2(-12, 12)
	right.add_theme_constant_override("separation", 8)
	layer.add_child(right)
	var menu_row := HBoxContainer.new()
	menu_row.size_flags_horizontal = Control.SIZE_SHRINK_END
	menu_row.add_theme_constant_override("separation", 6)
	right.add_child(menu_row)
	btn_cam = _button("👁 1ª pessoa (V)", Color(0.22, 0.2, 0.24))
	btn_cam.custom_minimum_size = Vector2(0, 32)
	btn_cam.pressed.connect(_toggle_view)
	menu_row.add_child(btn_cam)
	var opt := _button("Opções (Esc)", Color(0.22, 0.2, 0.24))
	opt.custom_minimum_size = Vector2(0, 32)
	opt.pressed.connect(func(): options.visible = not options.visible)
	var back := _button("Sair", Color(0.22, 0.2, 0.24))
	back.custom_minimum_size = Vector2(0, 32)
	back.pressed.connect(_leave)
	menu_row.add_child(opt)
	menu_row.add_child(back)
	var log_panel := PanelContainer.new()
	log_panel.add_theme_stylebox_override("panel", _panel_box(0.85))
	log_panel.size_flags_horizontal = Control.SIZE_SHRINK_END
	right.add_child(log_panel)
	log_label = _label("", 14)
	log_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	log_panel.add_child(log_label)

	# bandeja de baixo: suas peças | status e botões
	var tray := PanelContainer.new()
	tray.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	tray.offset_top = -150
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.07, 0.05, 0.06)
	sb.border_color = UITheme.GOLD.darkened(0.35)
	sb.border_width_top = 3
	sb.content_margin_left = 18
	sb.content_margin_right = 18
	sb.content_margin_top = 10
	sb.content_margin_bottom = 10
	tray.add_theme_stylebox_override("panel", sb)
	layer.add_child(tray)
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 24)
	tray.add_child(row)
	var hb := VBoxContainer.new()
	hb.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	row.add_child(hb)
	var cap := _label("SUAS PEÇAS", 13)
	cap.add_theme_color_override("font_color", UITheme.MUTED)
	hb.add_child(cap)
	hand_box = HFlowContainer.new()
	hand_box.add_theme_constant_override("h_separation", 8)
	hand_box.add_theme_constant_override("v_separation", 6)
	hb.add_child(hand_box)
	var act := VBoxContainer.new()
	act.custom_minimum_size = Vector2(380, 0)
	act.alignment = BoxContainer.ALIGNMENT_CENTER
	act.add_theme_constant_override("separation", 8)
	row.add_child(act)
	status_label = _label("", 20)
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	act.add_child(status_label)
	side_row = HBoxContainer.new()
	side_row.alignment = BoxContainer.ALIGNMENT_CENTER
	side_row.add_theme_constant_override("separation", 8)
	act.add_child(side_row)
	var br := HBoxContainer.new()
	br.alignment = BoxContainer.ALIGNMENT_CENTER
	br.add_theme_constant_override("separation", 8)
	act.add_child(br)
	btn_draw = _button("Comprar do monte", UITheme.GREEN)
	btn_draw.pressed.connect(func(): _mine("draw"))
	btn_pass = _button("Passar a vez", Color(0.4, 0.38, 0.42))
	btn_pass.pressed.connect(func(): _mine("pass"))
	br.add_child(btn_draw)
	br.add_child(btn_pass)

	# saguão: quem está na mesa, chamar bichos, começar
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
	lobby_panel.position.y -= 70
	layer.add_child(lobby_panel)
	var lb := VBoxContainer.new()
	lb.add_theme_constant_override("separation", 12)
	lobby_panel.add_child(lb)
	var lt := _label("Mesa de dominó (2 a 4)", 30)
	lt.add_theme_font_override("font", UITheme.title_font())
	lt.add_theme_color_override("font_color", UITheme.GOLD)
	lt.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lb.add_child(lt)
	if Net.is_host():
		var ips: Array = Net.local_addresses()
		var ip: String = ips[0] if not ips.is_empty() else "127.0.0.1"
		var il := _label("Sala aberta! Amigos acham na lista do menu ou pelo IP %s" % ip, 15)
		il.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		lb.add_child(il)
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
	if Net.is_host():
		var ipb := _button("Copiar IP", Color(0.3, 0.28, 0.32))
		ipb.pressed.connect(func():
			var ips2: Array = Net.local_addresses()
			DisplayServer.clipboard_set(ips2[0] if not ips2.is_empty() else "127.0.0.1")
			ipb.text = "IP copiado!")
		lobby_buttons.add_child(ipb)

	banner = _label("", 40)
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

## "-- --shot arquivo.png [--bots N] [--moves N]": começa, os bots jogam N lances e tira o print.
func _screenshot_mode(path: String, args: PackedStringArray) -> void:
	var bi := args.find("--bots")
	if bi != -1 and not Net.is_client():
		for i in int(args[bi + 1]) - 1:
			_add_bot()
		_after_change()
	var mi := args.find("--moves")
	if mi != -1 and not Net.is_client():
		_start_match()
		for i in int(args[mi + 1]):
			if game.round_over:
				break
			var gi: int = game.to_act
			var m: Array = game.bot_move(gi)
			_do(gi, m[0], m[1] if m.size() > 1 else 0, m[2] if m.size() > 2 else "R")
		# para na sua vez para mostrar a bandeja acesa
		var guard := 0
		while not game.round_over and order[game.to_act] != my_seat and guard < 50:
			guard += 1
			var gi2: int = game.to_act
			var m2: Array = game.bot_move(gi2)
			_do(gi2, m2[0], m2[1] if m2.size() > 1 else 0, m2[2] if m2.size() > 2 else "R")
		_bots_running = true   # congela os bots para o print
		_after_change()
	if Net.is_client():
		for _i in 80:
			await get_tree().create_timer(0.1).timeout
			if not state.is_empty() and not state.get("lobby", true):
				break
	elif Net.is_host() and args.has("--wait-friend"):
		for _i in 100:
			await get_tree().create_timer(0.1).timeout
			if not peer_seat.is_empty():
				break
		_add_bot()
		_start_match()
		await get_tree().create_timer(2.0).timeout
	if args.has("--third"):
		_toggle_view()
	var st := args.find("--stay")
	if st != -1:
		await get_tree().create_timer(float(args[st + 1])).timeout
	for _f in 40:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(path)
	get_tree().quit()
