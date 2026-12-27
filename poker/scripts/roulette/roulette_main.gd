## Mesa de Roleta: até 5 jogadores sentados num arco, a roda no meio da mesa e a crupiê (Madame Felina) em pé.
## Modos (Net.mode): SOLO, HOST ou CLIENT, igual ao blackjack. O host sorteia o número e manda para todos;
## cada tela anima a roda e a bolinha até cair nele.
extends Control

const Moveis := preload("res://scripts/moveis.gd")
const Sala := preload("res://scripts/sala.gd")
const BichoFala := preload("res://scripts/bicho_fala.gd")
const RG := preload("res://scripts/roulette/roulette_game.gd")
const Toon := preload("res://scripts/toon.gd")
const Chars := preload("res://scripts/characters.gd")
const UITheme := preload("res://scripts/ui/ui_theme.gd")
const Hud := preload("res://scripts/ui/hud.gd")
const OptionsMenu := preload("res://scripts/ui/options_menu.gd")
const Sfx := preload("res://scripts/sfx.gd")
const Roda := preload("res://scripts/roulette/roda.gd")

const SEATS := 5
const TABLE_Y := 0.76
const RX := 1.5
const RZ := 1.05
const SPIN_TIME := Roda.SPIN_TIME
const NEXT_ROUND := 4.5
const OWN_LAYER := 2
const SEAT_PREF := [1, 3, 0, 4]
const DEALER_ID := "gata"
const CHIP_STEPS := [5, 25, 100]
const WHEEL_POS := Vector3(0, TABLE_Y, -0.42)
const CELL := 0.094                                    # tamanho de cada casa do pano de apostas
const LAYOUT := Vector2(-7.0 * CELL, 0.135)            # canto do pano na mesa (x, z)
## Cor das fichas de cada cadeira (na roleta de verdade cada jogador tem a sua cor).
const SEAT_COLORS := [Color(0.95, 0.55, 0.12), Color(0.2, 0.5, 0.95), Color(0.95, 0.8, 0.2), Color(0.85, 0.35, 0.75), Color(0.25, 0.8, 0.75)]

var kinds: Array = ["empty", "empty", "you", "empty", "empty"]
var names: Array = ["", "", "", "", ""]
var looks: Array = ["human", "human", "human", "human", "human"]
var faces := {}
var peer_seat := {}
var wallets := {}              # host: {cadeira: fichas que a pessoa trouxe}
var confirmed := {}            # host: {cadeira: 0} quem já está jogando com as próprias fichas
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
const Olhar := preload("res://scripts/olhar.gd")
var olhar: Node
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
var _chip_mesh := CylinderMesh.new()
var _chip_mats := {}
var roda: Node3D             # roda, disco e bolinha (scripts/roulette/roda.gd)
var pip: SubViewportContainer # telinha com a roda de perto enquanto a bolinha gira
var pip_view: SubViewport
var pip_cam: Camera3D
var marker: Node3D           # pino de latão no número que saiu
var _shown_round := -1       # rodada cujo giro já foi animado
var _revealed := true        # a bolinha já parou (pode mostrar quem ganhou)

# --- interface
var info_title: Label
var log_label: Label
var status_label: Label
var hand_label: Label
var board: HBoxContainer
var board_buttons := {}      # chave da aposta → Button
var chip_value := 25
var chip_btns: Array = []
var btn_ready: Button
var btn_repete: Button
var _ultimas := {}            # apostas da rodada passada, para repetir com um clique
var faixa: HBoxContainer      # jogadores no alto
var saidas: HBoxContainer     # últimos números, como o painel do cassino
var lobby_panel: PanelContainer
var lobby_list: GridContainer
var lobby_buttons: HBoxContainer
var banner: Label
var options: PanelContainer
var sfx: AudioStreamPlayer


const IDLE_SECS := 45.0
var _idle := 0              # conta as mudanças: se nada mudar em IDLE_SECS, joga por quem sumiu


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
		tag.add_to_group("rotulo")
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
	olhar = Olhar.novo(self, camera, head_pitch)
	orbit = preload("res://scripts/orbit_cam.gd").new()
	orbit.position = Vector3(0, TABLE_Y, 0)
	orbit.dist = 2.8
	world.add_child(orbit)
	chips_root = Node3D.new()
	world.add_child(chips_root)
	_build_hud()
	Net.hook(self, Settings.changed, refresh)
	Settings.voice_chunk.connect(_on_my_voice)
	preload("res://scripts/conversa.gd").mesa(self)   # os bichos respondem ao que você fala
	preload("res://scripts/gestos_mesa.gd").liga(self)   # segurar Q: joinha, apontar...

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
		Net.request_action("carteira", Settings.fichas_para_jogar())   # levo as minhas fichas para a mesa
	else:
		wallets[my_seat] = Settings.fichas_para_jogar()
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
	for s in SEATS:   # cada um traz as próprias fichas
		_give_wallet(s)
	_after_change()


## Fichas de cada pessoa ao sentar: {cadeira: total}. O cliente manda a dele ("carteira"); a minha é a daqui.
func _give_wallet(s: int) -> void:
	var gi := _gi(s)
	if game == null or gi == -1 or not wallets.has(s) or confirmed.has(s):
		return
	if game.phase != "bet" or not game.players[gi].bets.is_empty():   # chegou no meio da rodada: entra na próxima
		return
	game.players[gi].chips = int(wallets[s])
	confirmed[s] = 0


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
				for s in SEATS:
					_give_wallet(s)
				_after_change())
	_watch_idle()
	_run_bots()


func _snap() -> Dictionary:
	var s := {"kinds": kinds, "names": names, "looks": looks, "order": order, "lobby": game == null, "carteira": confirmed}
	if game != null:
		s.merge(game.snapshot())
	return s


## Online: ninguém trava a mesa. Quem fica parado tem a jogada feita sozinha.
func _watch_idle() -> void:
	_idle += 1
	if peer_seat.is_empty() or game == null:
		return
	var mine := _idle
	await get_tree().create_timer(IDLE_SECS).timeout
	if mine != _idle or game == null:
		return
	if game.phase != "bet":
		return
	for gi in order.size():   # quem não clicou em Pronto fica com o que já apostou
		if game.phase == "bet" and kinds[order[gi]] != "bot" and not game.players[gi].ready:
			game.set_ready(gi)
	_after_change()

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
		if kinds[order[gi]] != "bot":   # o amigo voltou para o lugar dele
			continue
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
	BichoFala.plateia(self, seat, kind, kinds, func(quem: int, r: String):
		if kinds[quem] == "bot":
			_toon_event(quem, r, "")
			Net.broadcast_toon(quem, r, ""))


func _on_peer_joined(id: int, pname: String, face_png: PackedByteArray, look: String) -> void:
	var s := _free_seat()
	if s == -1 and game == null:
		for b in [4, 0, 3, 1]:
			if kinds[b] == "bot":
				s = b
				break
	var back: Variant = Net.take_seat(id, pname)   # caiu no meio da partida e voltou: a cadeira era dele
	if game != null and back != null and kinds[int(back)] == "bot":
		s = int(back)
	elif s == -1 or game != null:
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
	if game != null:
		Net.keep_seat(id, str(names[s]), s)   # um bicho joga por ele até ele voltar
	peer_seat.erase(id)
	faces.erase(s)
	if game == null:
		kinds[s] = "empty"
		names[s] = ""
		wallets.erase(s)
	else:
		kinds[s] = "bot"
		for c in Chars.LIST:
			if not looks.has(c.id) and c.id != DEALER_ID:
				looks[s] = c.id
				break
	_after_change()


func _on_action_requested(id: int, action: String, amount: int) -> void:
	if action == "carteira" and peer_seat.has(id):
		wallets[peer_seat[id]] = clampi(amount, Settings.FICHAS_MIN, 999999999)
		_give_wallet(peer_seat[id])
		if game != null:
			_after_change()
		return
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
	Net.vai("res://scenes/menu.tscn")


func _set_state(snap: Dictionary) -> void:
	if not is_inside_tree():   # já estou saindo da mesa
		return
	state = snap
	kinds = snap.kinds
	names = snap.names
	looks = snap.looks
	order = snap.order
	var mgi := order.find(my_seat)
	if mgi != -1 and not snap.get("lobby", true):   # aposta ainda não girada continua sendo minha
		var me: Dictionary = snap.players[mgi]
		var staked := 0
		if str(snap.phase) == "bet":
			for k in me.bets:
				staked += int(me.bets[k])
		Settings.fichas_da_mesa(snap, my_seat, int(me.chips) + staked)
	if not snap.get("lobby", true) and snap.phase == "done" and int(snap.round_number) != _shown_round:
		_shown_round = int(snap.round_number)
		_spin_to(int(snap.result))
	refresh()


# ---------------------------------------------------------------- roda

## Lança a bolinha; quando ela cai na casa, mostra o resultado.
func _spin_to(n: int) -> void:
	_revealed = false
	marker.visible = false
	roda.spin_to(n)
	pip.visible = true


func _on_ball_landed() -> void:
	_revealed = true
	refresh()
	Net.after(self, 1.8, func(): pip.visible = not _revealed)
	if state.is_empty() or not state.has("players") or str(state.phase) != "done":
		return
	var n := int(state.result)
	marker.visible = true
	marker.position = _spot(str(n)) + Vector3(0, 0.12, 0)
	create_tween().set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT).tween_property(marker, "position:y", TABLE_Y + 0.004, 0.45)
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
			elif dd <= -100:
				_toon(order[g], "lose")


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
	t.mesa = {"y": TABLE_Y, "a": RX, "b": RZ, "dentro": 0.05, "fora": 0.13, "topo": 0.084}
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


## Centro da casa de uma aposta no pano (mesmas medidas de tools/gerar_roleta.py).
func _spot(key: String) -> Vector3:
	var c := Vector2.ZERO
	if key == "0":
		c = Vector2(0.52, 1.5)
	elif key.is_valid_int():
		c = Vector2(1.5 + (int(key) - 1) / 3, 2.5 - (int(key) - 1) % 3)
	elif key.begins_with("col"):
		c = Vector2(13.5, 3.5 - int(key.right(1)))
	elif key.begins_with("dozen"):
		c = Vector2(int(key.right(1)) * 4.0 - 1.0, 3.4)
	else:
		c = Vector2(2.0 + ["low", "even", "red", "black", "odd", "high"].find(key) * 2.0, 4.2)
	return Vector3(LAYOUT.x + c.x * CELL, TABLE_Y, LAYOUT.y + c.y * CELL)


## Fichas apostadas: cada pilha fica em cima da casa em que a pessoa apostou, na cor dela.
## Depois que a bolinha cai, as que perderam somem e as que ganharam crescem.
func _draw_chips() -> void:
	for c in chips_root.get_children():
		c.queue_free()
	if state.get("lobby", true):
		return
	var done: bool = str(state.phase) == "done" and _revealed
	if str(state.phase) == "bet":
		marker.visible = false
	var ps: Array = state.players
	for gi in ps.size():
		var seat: int = order[gi]
		var off := Vector3(cos(seat * TAU / 5.0) * 0.021, 0, sin(seat * TAU / 5.0) * 0.021)
		for key in ps[gi].bets:
			var v := int(ps[gi].bets[key])
			if done:
				v *= RG.payout(str(key), int(state.result)) + (1 if RG.payout(str(key), int(state.result)) > 0 else 0)
			if v > 0:
				_chip_stack(_spot(str(key)) + off, v, SEAT_COLORS[seat])


func _chip_stack(at: Vector3, amount: int, color: Color) -> void:
	var n := clampi(ceili(sqrt(amount / 5.0) * 1.4), 1, 14)
	for k in n:
		var mi := MeshInstance3D.new()
		mi.mesh = _chip_mesh
		mi.material_override = _chip_mat(color if k % 2 == 0 else color.lerp(Color.WHITE, 0.75))
		mi.position = at + Vector3(sin(k * 2.4) * 0.0012, 0.0045 + k * 0.0066, cos(k * 1.7) * 0.0012)
		chips_root.add_child(mi)


func _chip_mat(c: Color) -> StandardMaterial3D:
	if not _chip_mats.has(c):
		_chip_mats[c] = _mat(c, 0.45)
	return _chip_mats[c]


func _update_hud() -> void:
	var lobby: bool = state.get("lobby", true)
	lobby_panel.visible = lobby
	var hosting := not Net.is_client()
	lobby_buttons.visible = hosting
	Hud.enche_vagas(lobby_list, kinds, names, my_seat)
	for s in SEATS:
		tags[s].text = names[s] if kinds[s] != "empty" and s != my_seat else ""
	if lobby:
		info_title.get_parent().get_parent().visible = false
		Hud.limpa(faixa)
		log_label.text = ""
		status_label.text = "Chame bichos ou amigos e clique em Começar" if hosting else "Esperando o host começar..."
		hand_label.text = ""
		board.visible = false
		Hud.aviso(status_label, false)
		return

	var ps: Array = state.players
	var my_gi := order.find(my_seat)
	var phase: String = state.phase
	var hist: Array = state.history
	var shown: Array = hist.slice(1) if not _revealed and not hist.is_empty() else hist
	info_title.get_parent().get_parent().visible = true
	info_title.text = "RODADA %d" % int(state.round_number)
	Hud.limpa(saidas)
	for k in mini(shown.size(), 8):
		var h := int(shown[k])
		var pn := PanelContainer.new()
		pn.custom_minimum_size = Vector2(30, 26)
		var cor: Color = {"red": Color(0.72, 0.1, 0.1), "black": Color(0.13, 0.13, 0.15), "green": Color(0.1, 0.5, 0.22)}[RG.color_of(h)]
		var hb := Hud.caixa(cor, 7, 3, 1)
		if k == 0:   # o que acabou de sair
			hb.border_color = UITheme.GOLD
			hb.set_border_width_all(2)
		pn.add_theme_stylebox_override("panel", hb)
		var hl := Hud.texto(str(h), 15)
		hl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		pn.add_child(hl)
		saidas.add_child(pn)
	log_label.text = "\n".join(state.log) if _revealed and phase == "done" else ""
	log_label.visible = log_label.text != ""
	Hud.limpa(faixa)
	for k in ps.size():   # você primeiro, depois na ordem da mesa
		var gi := (maxi(my_gi, 0) + k) % ps.size()
		var seat: int = order[gi]
		var p: Dictionary = ps[gi]
		var staked := 0
		for key in p.bets:
			staked += int(p.bets[key])
		var et := ""
		var cor := Color(0.3, 0.28, 0.34, 0.9)
		if phase == "bet":
			et = "PRONTO" if p.ready else "APOSTANDO"
			if p.ready:
				cor = UITheme.GREEN.darkened(0.2)
		elif _revealed and int(p.delta) != 0:
			et = "%+d" % int(p.delta)
			cor = UITheme.GREEN.darkened(0.2) if int(p.delta) > 0 else UITheme.RED.darkened(0.2)
		elif staked > 0:
			et = "APOSTOU %d" % staked
		var shown_chips := int(p.chips) - (int(p.delta) + staked if phase == "done" and not _revealed else 0)
		tags[seat].text = ""   # nome e fichas ficam na faixa do alto, na cor das fichas de cada um
		Hud.jogador(faixa, seat, str(p.name), et, cor, str(shown_chips), false, false, SEAT_COLORS[seat].lerp(Color.WHITE, 0.45))
	if my_gi == -1:
		board.visible = false
		return
	var me: Dictionary = ps[my_gi]
	var my_total := 0
	for k in me.bets:
		my_total += int(me.bets[k])
	var chips_now := int(me.chips) - (int(me.delta) + my_total if phase == "done" and not _revealed else 0)   # não entrega o resultado antes da bolinha parar
	hand_label.text = "Fichas\n%d" % chips_now + ("\nApostado\n%d" % my_total if my_total > 0 else "")
	var can_bet: bool = phase == "bet" and not me.ready
	board.visible = phase == "bet"
	for key in board_buttons:
		var b: Button = board_buttons[key]
		var v := int(me.bets.get(key, 0))
		var ficha: Label = b.get_meta("ficha")
		ficha.visible = v > 0
		ficha.text = str(v)
		b.disabled = not can_bet
	btn_ready.disabled = not can_bet or my_total == 0
	var custo := 0
	for key in _ultimas:
		custo += int(_ultimas[key])
	btn_repete.disabled = not can_bet or my_total > 0 or custo == 0 or custo > int(me.chips)
	btn_repete.tooltip_text = "Faz de novo as apostas da rodada passada (%d fichas)" % custo if custo > 0 else "Repete as suas apostas da rodada passada"
	for cb in chip_btns:
		var on: bool = int(cb.get_meta("v")) == chip_value
		var cc: Color = cb.get_meta("cor")
		for st in ["normal", "hover", "pressed"]:
			var fs := Hud.caixa(cc.lightened(0.15) if st == "hover" else cc, 25, 2, 2)
			fs.border_color = UITheme.GOLD if on else Color(1, 1, 1, 0.45)
			fs.set_border_width_all(5 if on else 3)
			cb.add_theme_stylebox_override(st, fs)
		cb.modulate = Color.WHITE if on else Color(1, 1, 1, 0.75)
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
	Hud.aviso(status_label, phase == "bet" and not me.ready)


func _show_banner(text: String, won: bool) -> void:
	banner.text = text
	banner.visible = true
	banner.pivot_offset = banner.size / 2
	banner.scale = Vector2(0.3, 0.3)
	var tw := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(banner, "scale", Vector2.ONE, 0.35)
	tw.tween_interval(2.5)
	tw.tween_callback(func(): banner.visible = false)
	sfx.stream = Sfx.win() if won else Sfx.chips_rake()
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
	olhar.pausado = options.visible
	head_yaw = olhar.yaw
	head_pitch = olhar.pitch
	head_pivot.rotation = Vector3(head_pitch, head_yaw, 0)
	# todo mundo olha para a roda
	var target := WHEEL_POS + Vector3(0, 0.1, 0)
	if roda.spinning:   # os olhos seguem a bolinha
		target = roda.ball.global_position
	var rostos := [camera.global_position]
	for t in toons:
		if t != null and t.head != null and t != toons[my_seat]:
			rostos.append(t.olhos_mundo())
	for s in SEATS:
		var t: Node3D = toons[s]
		if t == null:
			continue
		if s != my_seat:
			Olhar.vira(t, seat_nodes[s], target, rostos, delta, 4.0)
		t.mic_level = Settings.mic_level if s == my_seat else voices[s].level
		if tags[s] != null and s != my_seat and voices[s].talking():
			tags[s].modulate = Color(0.55, 1, 0.6)
		Hud.falando(faixa, s, s != my_seat and voices[s].talking())


func _toggle_view() -> void:
	third_person = not third_person
	if third_person:
		orbit.camera.current = true
	else:
		camera.current = true
	if btn_cam != null:
		btn_cam.icon = UITheme.icone("record" if third_person else "eye")


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match event.keycode:
			KEY_ESCAPE: options.visible = not options.visible
			KEY_V: _toggle_view()
			KEY_ENTER, KEY_SPACE: if not btn_ready.disabled and board.visible: btn_ready.pressed.emit()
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
	Sala.build(world, {"jogo": "roleta", "parede": Color(0.13, 0.2, 0.46), "tapete_tam": Vector2(6.0, 5.4), "mesa_y": TABLE_Y, "cartaz_x": -0.9,
		"destaque": Color(1, 0.72, 0.46)})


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
	# friso de latão na beira do pano
	var trim := TorusMesh.new()
	trim.inner_radius = 0.952
	trim.outer_radius = 0.962
	trim.rings = 96
	var tm := MeshInstance3D.new()
	tm.mesh = trim
	tm.material_override = Moveis.Mat.brass(Color(0.9, 0.65, 0.28))
	tm.scale = Vector3(RX, 0.6, RZ)
	tm.position = Vector3(0, TABLE_Y, 0)
	world.add_child(tm)
	# pano de apostas pintado no feltro (as fichas ficam em cima das casas)
	var tex: Texture2D = preload("res://assets/sala/pano_roleta.png")
	var q := QuadMesh.new()
	q.size = Vector2(tex.get_width(), tex.get_height()) / 128.0 * CELL
	var lay := MeshInstance3D.new()
	lay.mesh = q
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.roughness = 0.95
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	lay.material_override = m
	lay.rotation.x = -PI / 2
	lay.position = Vector3(LAYOUT.x + 7.0 * CELL, TABLE_Y + 0.0015, LAYOUT.y + 2.3 * CELL)
	world.add_child(lay)
	for s in [-1, 1]:   # bandejas de fichas da crupiê
		var rack: Node3D = Moveis.model("roleta_fichas")
		rack.position = Vector3(s * 0.78, TABLE_Y, -0.42)
		rack.rotation.y = s * 0.35
		world.add_child(rack)
	marker = Node3D.new()
	marker.visible = false
	world.add_child(marker)
	var prof := [[0.017, 0.0, 0.006], [0.007, 0.006, 0.05], [0.013, 0.05, 0.062]]   # [raio, base, topo]
	for p in prof:
		var cm := CylinderMesh.new()
		cm.top_radius = p[0]
		cm.bottom_radius = p[0]
		cm.height = p[2] - p[1]
		var mi := MeshInstance3D.new()
		mi.mesh = cm
		mi.material_override = Moveis.Mat.brass(Color(0.95, 0.75, 0.35))
		mi.position.y = (p[1] + p[2]) / 2.0
		marker.add_child(mi)
	_chip_mesh.top_radius = 0.0175
	_chip_mesh.bottom_radius = 0.0175
	_chip_mesh.height = 0.006
	_chip_mesh.radial_segments = 20


func _build_wheel() -> void:
	roda = Roda.new()
	roda.position = WHEEL_POS
	world.add_child(roda)
	roda.landed.connect(_on_ball_landed)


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
	# fichinha apostada: no canto da casa, sem empurrar o número
	var ficha := Label.new()
	ficha.add_theme_font_size_override("font_size", 12)
	ficha.add_theme_color_override("font_color", Color(0.15, 0.1, 0.02))
	ficha.add_theme_constant_override("outline_size", 0)
	ficha.add_theme_stylebox_override("normal", Hud.caixa(UITheme.GOLD, 9, 5, 0))
	ficha.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	ficha.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	ficha.offset_left = 8
	ficha.offset_right = 8
	ficha.offset_top = -9
	ficha.offset_bottom = -9
	ficha.z_index = 2
	ficha.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ficha.visible = false
	b.add_child(ficha)
	b.set_meta("ficha", ficha)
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

	# telinha: a roda vista de cima enquanto a bolinha gira
	pip = SubViewportContainer.new()
	pip.stretch = true
	pip.custom_minimum_size = Vector2(330, 250)
	pip.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	pip.offset_left = -342
	pip.offset_right = -12
	pip.offset_top = 112
	pip.offset_bottom = 362
	pip.visible = false
	pip.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(pip)
	pip_view = SubViewport.new()
	pip_view.msaa_3d = Viewport.MSAA_2X
	pip.add_child(pip_view)
	pip_cam = Camera3D.new()
	pip_cam.fov = 40
	pip_view.add_child(pip_cam)
	pip_cam.look_at_from_position(WHEEL_POS + Vector3(0, 1.05, 0.62), WHEEL_POS + Vector3(0, 0.05, 0.03))
	pip_cam.current = true
	var fr := Panel.new()
	var fsb := StyleBoxFlat.new()
	fsb.bg_color = Color(0, 0, 0, 0)
	fsb.border_color = UITheme.GOLD.darkened(0.2)
	fsb.set_border_width_all(3)
	fsb.set_corner_radius_all(4)
	fr.add_theme_stylebox_override("panel", fsb)
	fr.set_anchors_preset(Control.PRESET_FULL_RECT)
	fr.mouse_filter = Control.MOUSE_FILTER_IGNORE
	pip.add_child(fr)

	faixa = Hud.faixa(layer)
	var info := PanelContainer.new()
	info.add_theme_stylebox_override("panel", _panel_box(0.55))
	info.position = Vector2(14, 112)
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var ib := VBoxContainer.new()
	info.add_child(ib)
	info_title = _label("", 17)
	info_title.add_theme_color_override("font_color", UITheme.GOLD)
	ib.add_child(info_title)
	saidas = HBoxContainer.new()
	saidas.add_theme_constant_override("separation", 3)
	ib.add_child(saidas)
	log_label = _label("", 14)
	ib.add_child(log_label)

	var right := HBoxContainer.new()
	right.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	right.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	right.position = Vector2(-12, 12)
	right.add_theme_constant_override("separation", 6)
	layer.add_child(right)
	var info_btn := UITheme.botao_icone("info", "", func(): pass)
	right.add_child(info_btn)
	Hud.ao_passar(layer, info_btn, [info], 60)
	btn_cam = UITheme.botao_icone("eye", "Trocar a câmera (V)\nPara olhar em volta: botão direito, setas do teclado ou o mouse na lateral", _toggle_view)
	right.add_child(btn_cam)
	right.add_child(preload("res://scripts/gestos_mesa.gd").botao())
	right.add_child(UITheme.botao_icone("gear", "Opções (Esc)", func(): options.visible = not options.visible))
	right.add_child(UITheme.botao_icone("sign-out", "Sair da mesa", _leave))

	# faixa de baixo: fichas | status ; tabuleiro de apostas
	var tray := PanelContainer.new()
	tray.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	tray.grow_vertical = Control.GROW_DIRECTION_BEGIN
	tray.add_theme_stylebox_override("panel", Hud.fundo_bandeja())
	layer.add_child(tray)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	tray.add_child(col)
	status_label = _label("", 18)
	status_label.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(status_label)
	# fichas à esquerda | pano no meio | botões à direita: baixinho, para a mesa aparecer
	board = HBoxContainer.new()
	board.add_theme_constant_override("separation", 22)
	board.alignment = BoxContainer.ALIGNMENT_CENTER
	col.add_child(board)
	var lado_e := VBoxContainer.new()
	lado_e.alignment = BoxContainer.ALIGNMENT_CENTER
	lado_e.add_theme_constant_override("separation", 6)
	board.add_child(lado_e)
	hand_label = _label("", 16)
	hand_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hand_label.custom_minimum_size = Vector2(110, 0)
	var pano := VBoxContainer.new()
	pano.add_theme_constant_override("separation", 3)
	pano.alignment = BoxContainer.ALIGNMENT_CENTER
	board.add_child(pano)
	var lado_d := VBoxContainer.new()
	lado_d.alignment = BoxContainer.ALIGNMENT_CENTER
	lado_d.add_theme_constant_override("separation", 6)
	board.add_child(lado_d)
	var red := Color(0.72, 0.1, 0.1)
	var black := Color(0.13, 0.13, 0.15)
	var green := Color(0.1, 0.5, 0.22)
	var felt := Color(0.12, 0.35, 0.2)
	var grid_row := HBoxContainer.new()
	grid_row.alignment = BoxContainer.ALIGNMENT_CENTER
	grid_row.add_theme_constant_override("separation", 3)
	pano.add_child(grid_row)
	grid_row.add_child(_cell("0", "0", green, 46, 3 * 34 + 6))
	var grid := GridContainer.new()
	grid.columns = 13
	grid.add_theme_constant_override("h_separation", 3)
	grid.add_theme_constant_override("v_separation", 3)
	grid_row.add_child(grid)
	for row in 3:   # linha de cima: 3, 6, 9...; de baixo: 1, 4, 7...
		for c in 12:
			var n := c * 3 + (3 - row)
			grid.add_child(_cell(str(n), str(n), red if RG.color_of(n) == "red" else black, 46, 34))
		grid.add_child(_cell("col%d" % (3 - row), "2:1", felt, 46, 34))
	var outs := HBoxContainer.new()
	outs.alignment = BoxContainer.ALIGNMENT_CENTER
	outs.add_theme_constant_override("separation", 3)
	pano.add_child(outs)
	for spec in [["dozen1", "1ª 12"], ["dozen2", "2ª 12"], ["dozen3", "3ª 12"]]:
		outs.add_child(_cell(spec[0], spec[1], felt, 194, 28))
	var outs2 := HBoxContainer.new()
	outs2.alignment = BoxContainer.ALIGNMENT_CENTER
	outs2.add_theme_constant_override("separation", 3)
	pano.add_child(outs2)
	for spec in [["low", "1-18", felt], ["even", "PAR", felt], ["red", "VERMELHO", red], ["black", "PRETO", black], ["odd", "ÍMPAR", felt], ["high", "19-36", felt]]:
		outs2.add_child(_cell(spec[0], spec[1], spec[2], 95, 28))
	var fichas := HBoxContainer.new()
	fichas.add_theme_constant_override("separation", 6)
	for v in CHIP_STEPS:   # fichas redondas: a escolhida fica maior e dourada na borda
		var cb := Button.new()
		cb.text = str(v)
		cb.custom_minimum_size = Vector2(50, 50)
		cb.focus_mode = Control.FOCUS_NONE
		cb.tooltip_text = "Apostar de %d em %d" % [v, v]
		cb.add_theme_font_size_override("font_size", 16)
		cb.set_meta("v", v)
		cb.set_meta("cor", Color(0.8, 0.2, 0.2) if v == 5 else (Color(0.16, 0.5, 0.26) if v == 25 else Color(0.16, 0.16, 0.2)))
		var vv: int = v
		cb.pressed.connect(func():
			chip_value = vv
			_update_hud())
		UITheme.add_juice(cb)
		chip_btns.append(cb)
		fichas.add_child(cb)
	lado_e.add_child(hand_label)
	lado_e.add_child(fichas)
	btn_ready = UITheme.botao("Pronto", "check", UITheme.GREEN, 20)
	btn_ready.tooltip_text = "Confirmar as apostas (Espaço)"
	btn_ready.custom_minimum_size = Vector2(150, 48)
	btn_ready.pressed.connect(func():
		var gi := order.find(my_seat)
		if gi != -1:
			_ultimas = (state.players[gi].bets as Dictionary).duplicate()
		_mine("ready"))
	btn_repete = UITheme.botao("Repetir", "arrow-clockwise", UITheme.BLUE, 16)
	btn_repete.pressed.connect(func():
		for key in _ultimas.duplicate():
			_mine("bet:" + str(key), int(_ultimas[key])))
	var clear := UITheme.botao("Limpar", "eraser", Color(0.36, 0.34, 0.39), 16)
	clear.pressed.connect(func(): _mine("clear"))
	for b in [btn_ready, btn_repete, clear]:
		b.focus_mode = Control.FOCUS_NONE
		lado_d.add_child(b)

	var sg := Hud.saguao(layer, "Roleta", "record", "Aposte em números ou cores e torça pela bolinha. Número paga 35x, dúzia e coluna 2x, cor, par e metade 1x.",
		[func():
			_add_bot()
			_after_change(),
		func():
			_remove_bot()
			_after_change(),
		_start_match])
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
			var wi := args.find("--wait")
			await get_tree().create_timer(float(args[wi + 1]) if wi != -1 else 3.0).timeout
	if args.has("--third"):
		_toggle_view()
	for _f in (150 if Net.is_client() else 40):
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(path)
	get_tree().quit()
