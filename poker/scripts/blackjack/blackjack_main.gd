## Mesa de Blackjack (21): mesa em meia-lua, até 5 jogadores sentados e a banca (um bicho em pé) do outro lado.
## Modos (Net.mode): SOLO (você + bichos), HOST (você hospeda; amigos + bichos), CLIENT (entrou na mesa de alguém).
## O host roda as regras (blackjack_game.gd) e manda a visão para todos (a carta virada da banca vai como "").
extends Control
const Teclas := preload("res://scripts/teclas.gd")

const Viva := preload("res://scripts/mesa_viva.gd")
const Moveis := preload("res://scripts/moveis.gd")
const Sala := preload("res://scripts/sala.gd")
const BichoFala := preload("res://scripts/bicho_fala.gd")
const Idioma := preload("res://scripts/idioma.gd")
const BJ := preload("res://scripts/blackjack/blackjack_game.gd")
const CardArt := preload("res://scripts/poker/card_art.gd")
const Cards := preload("res://scripts/poker/cards.gd")
const Toon := preload("res://scripts/toon.gd")
const Chars := preload("res://scripts/characters.gd")
const UITheme := preload("res://scripts/ui/ui_theme.gd")
const Hud := preload("res://scripts/ui/hud.gd")
const OptionsMenu := preload("res://scripts/ui/options_menu.gd")
const Sfx := preload("res://scripts/sfx.gd")

const SEATS := 5
const TABLE_Y := 0.64
const RX := 1.5            # mesa oval: raio em x e em z
const RZ := 1.05
const CARD := Vector2(0.12, 0.168)
const SAPATO := Vector3(0.52, TABLE_Y + 0.05, -RZ + 0.46)   # caixa de onde saem as cartas
const BOT_MIN := 1.6     # bicho "pensa" um pouco antes de jogar (nem rápido demais, nem lento)
const BOT_MAX := 2.6
const NEXT_ROUND := 5.0
const OWN_LAYER := 2
const SEAT_PREF := [1, 3, 0, 4]
const Maca := preload("res://scripts/maca.gd")   # o dealer
const BET_STEPS := [10, 25, 50, 100]

# --- mesa (host/solo controlam; cliente só recebe)
var kinds: Array = ["empty", "empty", "you", "empty", "empty"]   # você senta no meio
var names: Array = ["", "", "", "", ""]
var looks: Array = ["human", "human", "human", "human", "human"]
var faces := {}
var peer_seat := {}
var wallets := {}              # host: {cadeira: fichas que a pessoa trouxe}
var confirmed := {}            # host: {cadeira: 0} quem já está jogando com as próprias fichas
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
const Olhar := preload("res://scripts/olhar.gd")
var olhar: Node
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
var round_title: Label
var info_bet: Label
var info_chips: Label
var player_bar: HBoxContainer
var log_box: PanelContainer
const RIBBON_H := 64.0
var bet_row: HBoxContainer
var act_row: HBoxContainer
var btn_double: Button
var bet_amount := 25
var bet_btn: Button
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
		tag.add_to_group("nomes")
		var vo: Node3D = preload("res://scripts/voice_out.gd").new()
		vo.position = Vector3(0, 1.3, -0.1)
		n.add_child(vo)
		voices.append(vo)
	# a banca: um bicho em pé do outro lado da mesa
	dealer_toon = Maca.new()
	dealer_toon.position = Vector3(0, 0, -RZ - 0.42)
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
	cards_root = Node3D.new()
	world.add_child(cards_root)
	_build_hud()
	Net.hook(self, Settings.changed, func(): refresh())
	Settings.voice_chunk.connect(_on_my_voice)
	preload("res://scripts/conversa.gd").mesa(self)   # os bichos respondem ao que você fala
	Viva.liga(self)
	preload("res://scripts/gestos_mesa.gd").liga(self)   # segurar Q: joinha, apontar...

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
			Net.vai("res://scenes/menu.tscn"))
		refresh()   # já mostra a tela de espera certa antes do primeiro estado chegar
		if not Net.last_faces.is_empty():
			faces = Net.last_faces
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
	if Chars.pedido != "" and _free_seat() == -1:   # mesa cheia: o escolhido entra no lugar de um bicho
		_remove_bot()
	var s := _free_seat()
	if s == -1 or game != null:
		return
	var c := Chars.sorteia(looks, ["maca"])
	if not c.is_empty():
		kinds[s] = "bot"
		names[s] = c.name
		looks[s] = c.id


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
	game = BJ.new(ns)
	for s in SEATS:   # cada um traz as próprias fichas
		_give_wallet(s)
	_after_change()


## Fichas de cada pessoa ao sentar: {cadeira: total}. O cliente manda a dele ("carteira"); a minha é a daqui.
func _give_wallet(s: int) -> void:
	var gi := _gi(s)
	if game == null or gi == -1 or not wallets.has(s) or confirmed.has(s):
		return
	if game.phase != "bet" or game.players[gi].bet > 0:   # chegou no meio da rodada: entra na próxima
		return
	game.players[gi].chips = int(wallets[s])
	confirmed[s] = 0


func _gi(seat: int) -> int:
	return order.find(seat)


func _after_change() -> void:
	Viva.sem_repetir(self)
	var seated := 0
	for k in kinds:
		if k != "empty":
			seated += 1
	Net.room_players = seated
	var snap := _snap()
	for id in peer_seat:
		Net.send_state(id, snap)
	Viva.mostra(self)
	_set_state(snap)
	if game == null:
		return
	if game.phase == "done" and _next_round_at <= 0.0:
		_next_round_at = Time.get_ticks_msec() / 1000.0 + NEXT_ROUND
		var rn: int = game.round_number
		Net.after(self, NEXT_ROUND, func():
			_next_round_at = 0.0
			if game != null and game.round_number == rn:
				Viva.entre_rodadas(self)   # quem chegou no meio entra agora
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
	if game.phase == "bet":   # quem não apostou entra com a mínima
		for gi in order.size():
			if game.phase == "bet" and kinds[order[gi]] != "bot" and game.players[gi].state == "bet":
				_do(gi, "bet", game.MIN_BET)
	elif game.phase == "play" and game.to_act >= 0 and kinds[order[game.to_act]] != "bot":
		_do(game.to_act, "stand")
	else:
		return
	_after_change()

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
		_after_change()   # (a trava continua ligada: senão nascia um segundo laço e os bichos jogavam em dobro)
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
		if randf() < 0.45:
			_dealer("bust", 0.9)
	if before != "done" and game.phase == "done":
		var rs: Array = game.players.map(func(p): return str(p.result))
		var perdeu := rs.count("LOSE") > 0
		_dealer("natural" if perdeu and BJ.is_blackjack(game.dealer) else "blackjack" if "BLACKJACK!" in rs else "dealer_bust" if BJ.value(game.dealer)[0] > 21 else "banca" if perdeu and not "WIN" in rs else "", 1.6)
		for gj in order.size():
			var r: String = game.players[gj].result
			if r == "BLACKJACK!":
				_toon(order[gj], "win")
			elif r == "WIN":
				_toon(order[gj], "raise")
			elif r == "LOSE" and BJ.is_blackjack(game.dealer):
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
	_dealer("greet", 3.0)


## O dealer comenta (o host escolhe a frase e manda para todo mundo).
func _dealer(assunto: String, espera := 0.0) -> void:
	if assunto == "" or (assunto != "greet" and randf() < 0.25):
		return
	var texto: String = Maca.FALAS[assunto].pick_random()
	Net.after(self, espera, func():
		_toon_event(-1, "", texto)
		Net.broadcast_toon(-1, "", texto))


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
		wallets.erase(s)
	else:
		kinds[s] = "bot"
		for c in Chars.LIST:
			if not c.id in Chars.ids_de(looks) and c.id != "maca":   # ela é a dealer
				looks[s] = c.id
				break
	_after_change()
	Viva.vagou(self)


func _on_action_requested(id: int, action: String, amount: int) -> void:
	if action == "assistir" and peer_seat.has(id):
		Viva.troca(self, peer_seat[id])
		return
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
	var gi := order.find(my_seat)
	if gi != -1 and not snap.get("lobby", true):   # aposta ainda não jogada continua sendo minha
		var me: Dictionary = snap.players[gi]
		Settings.fichas_da_mesa(snap, my_seat, int(me.chips) + (int(me.bet) if str(snap.phase) == "bet" else 0))
	Viva.aviso(self)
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


const Carta3D := preload("res://scripts/carta3d.gd")


func _card_mesh(code: String) -> MeshInstance3D:
	var verso := CardArt.back_texture(Settings.card_skin, Settings.back_color)
	var escura := Settings.card_skin == CardArt.BLACK_SKIN
	var mi := Carta3D.nova(CARD, verso if code == "" else CardArt.face_texture(Settings.card_skin, code), verso, Color(0.05, 0.05, 0.06) if escura else Color(0.96, 0.94, 0.9))
	mi.rotation.x = -PI / 2
	return mi


## Cartas: as de cada jogador em leque na frente dele; as da banca do lado dela; fichas apostadas.
func _draw_cards() -> void:
	for c in cards_root.get_children():
		c.queue_free()
	_voando.clear()
	if state.get("lobby", true):
		_leque(leque_meu, [], "", 1.0, 0, "")
		_leque(leque_dealer, [], "", 1.0, 0, "")
		return
	if _rodada_cartas != int(state.round_number):
		_rodada_cartas = int(state.round_number)
		_chegou.clear()
	var ps: Array = state.players
	for gi in ps.size():
		var seat: int = order[gi]
		var hand: Array = ps[gi].hand
		var base: Transform3D = seat_nodes[seat].global_transform
		for k in hand.size():
			var cm := _card_mesh(str(hand[k]))
			cards_root.add_child(cm)
			var local := Vector3((k - (hand.size() - 1) / 2.0) * minf(0.127, 0.34 / maxf(1.0, hand.size() - 1.0)), TABLE_Y + 0.003 + k * 0.001, -0.87)
			cm.global_position = base * local
			cm.global_rotation = Vector3(-PI / 2, seat_nodes[seat].rotation.y, 0)
			_voa(cm, "%d_%d" % [gi, k])
		if int(ps[gi].bet) > 0:
			_chip_stack(base * Vector3(0, TABLE_Y, -0.58), int(ps[gi].bet))
	var d: Array = state.dealer
	for k in d.size():
		var cm := _card_mesh(str(d[k]))
		cards_root.add_child(cm)
		cm.position = Vector3((k - (d.size() - 1) / 2.0) * 0.175, TABLE_Y + 0.003, -RZ + 0.42)
		cm.rotation = Vector3(-PI / 2, 0, 0)
		cm.scale = Vector3.ONE * 1.3   # a banca está longe: carta maior para ler daqui
		_voa(cm, "d_%d%s" % [k, "" if str(d[k]) == "" else "v"], _chegou.has("d_%d" % k))
	var gi := order.find(my_seat)
	_leque(leque_meu, ps[gi].hand if gi >= 0 else [], str(gi), 104.0, int(ps[gi].value) if gi >= 0 else 0, "VOCÊ", gi >= 0 and str(ps[gi].state) not in ["stood", "bust", "blackjack"] and str(state.phase) == "play")
	_leque(leque_dealer, d, "d", 78.0, int(state.dealer_value) if not d.is_empty() else 0, "DEALER")


## Cartas grandes na tela (as suas embaixo, as do Dealer no alto à esquerda): aparecem quando a da mesa pousa.
var leque_meu: Control
var leque_dealer: Control


func _leque(onde: Control, mao: Array, chave: String, larg: float, valor: int, titulo: String, joga := false) -> void:
	for f in onde.get_children():
		f.queue_free()
	if mao.is_empty():
		return
	var agora := Time.get_ticks_msec() / 1000.0
	var passo := minf(larg + 6.0, 330.0 / maxf(1.0, mao.size() - 1.0)) if mao.size() > 3 else larg + 6.0
	var total := passo * (mao.size() - 1) + larg
	var x0 := -total / 2.0 if onde == leque_meu else 0.0
	var ultima := 0.0
	for k in mao.size():
		var cod := str(mao[k])
		var t := TextureRect.new()
		t.texture = CardArt.back_texture(Settings.card_skin, Settings.back_color) if cod == "" else CardArt.face_texture(Settings.card_skin, cod)
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.size = Vector2(larg, larg * 1.4)
		t.position = Vector2(x0 + k * passo, -larg * 1.4 if onde == leque_meu else 30.0)
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		onde.add_child(t)
		var falta := float(_chegou.get("%s_%d%s" % [chave, k, "v" if chave == "d" and cod != "" else ""], 0.0)) + VOO - agora
		if falta > 0.0:
			ultima = maxf(ultima, falta)
			t.modulate.a = 0.0
			t.create_tween().tween_property(t, "modulate:a", 1.0, 0.12).set_delay(falta)
	var l := _label("%s  %s" % [tr(titulo), Idioma.t(BJ.escrito(mao, joga)) if not "" in mao else str(valor)] if valor > 0 else titulo, 24)
	l.add_theme_font_override("font", UITheme.title_font())
	l.add_theme_color_override("font_color", UITheme.RED.lightened(0.25) if valor > 21 else (UITheme.GOLD if onde == leque_meu else UITheme.INK))
	l.add_theme_constant_override("outline_size", 9)
	l.position = Vector2(x0, -larg * 1.4 - 34.0 if onde == leque_meu else -4.0)
	onde.add_child(l)
	if joga and BJ.as_virou(mao):   # o total caiu? foi o Ás: explica na hora
		var av := _label("O Ás agora vale 1 (com 11 passaria de 21)", 17)
		av.add_theme_constant_override("outline_size", 7)
		av.position = l.position + Vector2(0, -26)
		onde.add_child(av)
		if ultima > 0.0:
			av.modulate.a = 0.0
			av.create_tween().tween_property(av, "modulate:a", 1.0, 0.12).set_delay(ultima)
	if ultima > 0.0:
		l.modulate.a = 0.0
		l.create_tween().tween_property(l, "modulate:a", 1.0, 0.12).set_delay(ultima)


# As cartas saem do sapato uma por uma e viram no caminho; a carta fechada da banca vira no lugar.
const VOO := 0.36
var _chegou := {}          # carta → hora em que saiu do sapato
var _voando: Array = []    # [carta, destino, hora, vira no lugar, tocou]
var _rodada_cartas := -1
var _fila := 0.0


func _voa(cm: MeshInstance3D, key: String, no_lugar := false) -> void:
	var agora := Time.get_ticks_msec() / 1000.0
	if not _chegou.has(key):
		_fila = maxf(_fila, agora)
		_chegou[key] = _fila
		_fila += 0.17
	if agora < float(_chegou[key]) + VOO:
		_voando.append([cm, cm.global_transform, _chegou[key], no_lugar, agora > float(_chegou[key]) + 0.05])
		if agora <= float(_chegou[key]) + 0.05:
			dealer_toon.carta(float(_chegou[key]), cm.global_position + Vector3(0.05, 0, 0) if no_lugar else SAPATO, cm.global_position)
		_passo_cartas()


func _passo_cartas() -> void:
	var agora := Time.get_ticks_msec() / 1000.0
	for v in _voando:
		if not is_instance_valid(v[0]) or v[0].is_queued_for_deletion():
			continue
		var fim: Transform3D = v[1]
		var u := clampf((agora - float(v[2])) / VOO, 0.0, 1.0)
		v[0].visible = u > 0.0 or v[3]
		if u > 0.0 and not v[4]:
			v[4] = true
			sfx.stream = Sfx.card_down() if v[3] else Sfx.card()
			sfx.play()
		var s := u * u * (3.0 - 2.0 * u)
		var virada := clampf((u - 0.35) / 0.65, 0.0, 1.0)
		var b := fim.basis * Basis(Vector3.UP, PI * (1.0 - virada))   # começa de costas
		var de: Vector3 = fim.origin if v[3] else SAPATO
		v[0].global_transform = Transform3D(b, de.lerp(fim.origin, s) + Vector3(0, sin(u * PI) * (0.09 if v[3] else 0.14), 0))
	_voando = _voando.filter(func(v): return agora < float(v[2]) + VOO + 0.1)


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
	Hud.enche_vagas(lobby_list, kinds, names, my_seat, looks, faces)
	for s in SEATS:
		tags[s].text = ""   # nomes ficam na faixa de cima, como no poker
	_update_player_bar()
	if lobby:
		round_title.text = "BLACKJACK"
		info_title.text = "Esperando jogadores  •  Blackjack paga 3:2"
		log_label.text = ""
		status_label.text = "Chame bichos ou amigos e clique em Começar" if hosting else "Esperando o host começar..."
		info_bet.text = ""
		info_chips.text = ""
		hand_label.text = ""
		bet_row.visible = false
		bet_btn.visible = false
		act_row.visible = false
		return

	var ps: Array = state.players
	var my_gi := order.find(my_seat)
	var phase: String = state.phase
	round_title.text = "RODADA %02d" % int(state.round_number)
	info_title.text = "Dealer: %s  •  Bet mínima %d" % [str(state.dealer_value) if not state.dealer.is_empty() else "—", BJ.MIN_BET]
	log_label.text = "\n".join(state.history)
	if my_gi == -1:
		return
	var me: Dictionary = ps[my_gi]
	info_bet.text = "BET: %d" % int(me.bet)
	info_chips.text = "Fichas %d" % int(me.chips)
	hand_label.text = ""   # a mão e o total ficam no leque grande
	var betting: bool = phase == "bet" and me.state == "bet"
	bet_row.visible = betting
	bet_btn.visible = betting
	var my_turn: bool = phase == "play" and int(state.to_act) == my_gi
	act_row.visible = my_turn
	btn_double.visible = my_turn and me.hand.size() == 2 and int(me.chips) >= int(me.bet)
	bet_amount = clampi(bet_amount, BJ.MIN_BET, maxi(BJ.MIN_BET, int(me.chips)))
	bet_btn.text = "Bet %d ▶" % bet_amount
	status_label.add_theme_color_override("font_color", Color.WHITE)
	match phase:
		"bet":
			status_label.text = "Escolha a Bet" if me.state == "bet" else "Esperando os outros apostarem..."
		"play":
			if my_turn:
				status_label.add_theme_color_override("font_color", UITheme.GOLD)
				status_label.text = "▶  SUA VEZ"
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


## Faixa de cima: o Dealer primeiro, depois você e a mesa (nome, jogada e fichas).
func _update_player_bar() -> void:
	for c in player_bar.get_children():
		c.queue_free()
	if state.get("lobby", true) or not state.has("players"):
		return
	var ps: Array = state.players
	var phase: String = state.phase
	var dealer_pill := "—"
	if not state.dealer.is_empty():
		dealer_pill = "BUST" if int(state.dealer_value) > 21 else str(state.dealer_value)
	_bar_entry("Dealer", dealer_pill, "♛", false, false)
	var my_gi := order.find(my_seat)
	for k in ps.size():
		var gi := (maxi(my_gi, 0) + k) % ps.size()
		var p: Dictionary = ps[gi]
		var pill := ""
		if phase == "done" and str(p.result) != "":
			pill = "%s %+d" % [str(p.result), int(p.delta)]
		elif phase == "bet":
			pill = "BET %d" % int(p.bet) if p.state != "bet" else "APOSTANDO"
		elif not p.hand.is_empty():
			match str(p.state):
				"bust": pill = "BUST"
				"blackjack": pill = "BLACKJACK"
				"stood": pill = "STAND %d" % int(p.value)
				_: pill = BJ.escrito(p.hand)
		var turn: bool = phase == "play" and int(state.to_act) == gi
		_bar_entry(str(p.name), pill, "%d" % int(p.chips), turn, str(p.state) == "bust")


func _bar_entry(pname: String, pill_text: String, big: String, turn: bool, faded: bool) -> void:
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(170, 0)
	box.add_theme_constant_override("separation", 1)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	player_bar.add_child(box)
	var nm := _label(pname, 19)
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	if turn:
		nm.add_theme_color_override("font_color", UITheme.GOLD)
	box.add_child(nm)
	if pill_text != "":
		var pill := PanelContainer.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = _pill_color(pill_text)
		sb.set_corner_radius_all(14)
		sb.content_margin_left = 22
		sb.content_margin_right = 22
		sb.content_margin_top = 1
		sb.content_margin_bottom = 2
		pill.add_theme_stylebox_override("panel", sb)
		pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		pill.add_child(_label(pill_text, 17))
		box.add_child(pill)
	var st := _label(big, 24)
	st.add_theme_font_override("font", UITheme.title_font())
	st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(st)
	if faded:
		box.modulate = Color(1, 1, 1, 0.55)


func _pill_color(text: String) -> Color:
	if text.begins_with("WIN") or text.begins_with("BLACKJACK"):
		return Color(0.2, 0.5, 0.22)
	if text.begins_with("BUST") or text.begins_with("LOSE"):
		return Color(0.6, 0.14, 0.12)
	if text.begins_with("PUSH") or text == "APOSTANDO":
		return Color(0.32, 0.3, 0.36)
	if text.begins_with("BET"):
		return Color(0.13, 0.42, 0.48)
	return Color(0.55, 0.38, 0.2)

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
	if seat < 0:   # o dealer fala
		dealer_toon.diz(text)
		preload("res://scripts/ui/papo.gd").diz(self, "maca", text)
		return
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
	_passo_cartas()
	olhar.pausado = options.visible
	head_yaw = olhar.yaw
	head_pitch = olhar.pitch
	head_pivot.rotation = Vector3(head_pitch, head_yaw, 0)
	# todo mundo olha para quem está jogando (ou para a banca)
	var actor := -1
	if not state.is_empty() and not state.get("lobby", true) and int(state.get("to_act", -1)) >= 0:
		actor = order[int(state.to_act)]
	var rostos := [camera.global_position]
	for t in toons:
		if t != null and t.head != null and t != toons[my_seat]:
			rostos.append(t.olhos_mundo())
	dealer_toon.olha = camera.global_position if actor < 0 or actor == my_seat else seat_nodes[actor].global_position + Vector3(0, 1.2, 0)
	for s in SEATS:
		var t: Node3D = toons[s]
		if t == null:
			continue
		if s != my_seat:
			var target := dealer_toon.global_position + Vector3(0, 1.4, 0)
			if actor >= 0 and actor != s:
				target = seat_nodes[actor].global_position + Vector3(0, 1.2, 0)
			Olhar.vira(t, seat_nodes[s], target, rostos, delta, 6.0)
		t.mic_level = Settings.mic_level if s == my_seat else voices[s].level
		if tags[s] != null and s != my_seat and voices[s].talking():
			tags[s].modulate = Color(0.55, 1, 0.6)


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
			KEY_ESCAPE: options.visible = not options.visible
			KEY_L: log_box.visible = not log_box.visible
			KEY_V: _toggle_view()
			KEY_H: if act_row.visible: _mine("hit")
			KEY_S: if act_row.visible: _mine("stand")
			KEY_D: if btn_double.visible: _mine("double")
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
	Sala.build(world, {"jogo": "blackjack", "parede": Color(0.1, 0.32, 0.22), "tapete_tam": Vector2(6.0, 5.4), "mesa_y": TABLE_Y, "cartaz_x": -0.9})


## Mesa oval de feltro verde com borda acolchoada e a faixa "BLACKJACK PAGA 3 PARA 2".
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
	# sapato (a caixa das cartas), do lado da banca
	var caixa := _box(Vector3(0.15, 0.085, 0.2), Color(0.1, 0.07, 0.07), SAPATO + Vector3(0, -0.006, -0.1))
	caixa.rotation.y = -0.25
	_box(Vector3(0.118, 0.004, 0.05), Color(0.95, 0.93, 0.88), Vector3(0, 0.0, 0.11), caixa).rotation.x = 0.5
	_box(Vector3(0.152, 0.012, 0.202), UITheme.GOLD.darkened(0.2), Vector3(0, 0.0, 0), caixa)
	var sign := Label3D.new()
	sign.text = "BLACKJACK PAYS 3 TO 2\nDEALER STANDS ON 17"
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
	if Moveis.chair(seat):   # cadeira estofada do Blender
		return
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


func _small(text: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 32)
	b.add_theme_font_size_override("font_size", 14)
	b.pressed.connect(on_press)
	var c := Color(0.22, 0.2, 0.24)
	b.add_theme_stylebox_override("normal", UITheme._box(c, c.darkened(0.55), 10, 8, 3))
	b.add_theme_stylebox_override("hover", UITheme._box(c.lightened(0.15), c.darkened(0.55), 10, 8, 3))
	b.add_theme_stylebox_override("pressed", UITheme._box(c.darkened(0.15), c.darkened(0.55), 10, 8, 1))
	b.add_theme_color_override("font_color", Color.WHITE)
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

	# --- faixa de cima (igual ao poker): sombra, arabescos e cada jogador com nome, jogada e fichas
	var shade := TextureRect.new()
	var gt := GradientTexture2D.new()
	gt.gradient = Gradient.new()
	gt.gradient.set_color(0, Color(0, 0, 0, 0.75))
	gt.gradient.set_color(1, Color(0, 0, 0, 0))
	gt.fill_from = Vector2(0, 0)
	gt.fill_to = Vector2(0, 1)
	shade.texture = gt
	shade.set_anchors_preset(Control.PRESET_TOP_WIDE)
	shade.offset_bottom = 150
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(shade)
	player_bar = HBoxContainer.new()
	player_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	player_bar.offset_top = 4
	player_bar.offset_left = 60
	player_bar.offset_right = -60
	player_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	player_bar.add_theme_constant_override("separation", 4)
	player_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(player_bar)
	for side in [0, 1]:
		var orn := Label.new()
		orn.text = "❧" if side == 0 else "☙"
		orn.add_theme_font_size_override("font_size", 46)
		orn.add_theme_color_override("font_color", Color(0.95, 0.88, 0.72))
		orn.set_anchors_preset(Control.PRESET_TOP_LEFT if side == 0 else Control.PRESET_TOP_RIGHT)
		orn.position = Vector2(10, 4) if side == 0 else Vector2(-56, 4)
		orn.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(orn)

	leque_dealer = Control.new()
	leque_dealer.position = Vector2(24, 120)
	leque_meu = Control.new()
	leque_meu.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	leque_meu.offset_top = -RIBBON_H + 22.0
	leque_meu.offset_bottom = leque_meu.offset_top
	for q in [leque_dealer, leque_meu]:
		q.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(q)

	# --- à esquerda: RODADA 01 e a linha de informação embaixo
	var top := VBoxContainer.new()
	top.position = Vector2(18, 122)
	top.add_theme_constant_override("separation", -6)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	round_title = _label("", 26)
	round_title.add_theme_font_override("font", UITheme.title_font())
	round_title.add_theme_color_override("font_color", UITheme.GOLD)
	round_title.add_theme_constant_override("outline_size", 12)
	top.add_child(round_title)
	info_title = _label("", 16)
	info_title.add_theme_color_override("font_color", Color(1, 1, 1, 0.8))
	top.add_child(info_title)

	# --- canto de cima à direita: ☰ Menu (abre a lista)
	var right_col := HBoxContainer.new()
	right_col.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	right_col.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	right_col.position = Vector2(-14, 72)
	right_col.add_theme_constant_override("separation", 6)
	layer.add_child(right_col)
	preload("res://scripts/ui/sair.gd").livra(player_bar, right_col)
	btn_cam = UITheme.botao_icone("eye", "Trocar a câmera: olhos, em volta da mesa e livre (V)\nPara olhar em volta: botão direito, setas do teclado ou o mouse na lateral", _toggle_view)
	var info_btn := UITheme.botao_icone("info", "", func(): pass)
	for b in [btn_cam, info_btn,
			preload("res://scripts/gestos_mesa.gd").botao(), Viva.botao(), OptionsMenu.vozes(self), preload("res://scripts/ui/leitor.gd").botao_manual(self, "blackjack"), UITheme.botao_icone("gear", "Opções (Esc)", func(): options.visible = not options.visible), UITheme.botao_icone("sign-out", "Sair da mesa", func(): preload("res://scripts/ui/sair.gd").pede(self, _leave))]:
		right_col.add_child(b)

	# --- histórico (L): escondido como no poker
	log_label = _label("", 14)
	log_label.modulate = Color(1, 1, 1, 0.85)
	log_box = Hud.ao_passar(layer, info_btn, [top, log_label], 116)

	# --- faixa de baixo: madeira fina com a BET e as fichas
	var ribbon := Panel.new()
	ribbon.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	ribbon.offset_top = -RIBBON_H
	var rb := StyleBoxFlat.new()
	rb.bg_color = Color(0.36, 0.17, 0.09)
	rb.border_color = Color(0.93, 0.83, 0.62)
	rb.border_width_top = 4
	rb.shadow_color = Color(0, 0, 0, 0.45)
	rb.shadow_size = 10
	ribbon.add_theme_stylebox_override("panel", rb)
	ribbon.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(ribbon)
	var inner := Panel.new()
	inner.set_anchors_preset(Control.PRESET_FULL_RECT)
	inner.offset_left = 10
	inner.offset_right = -10
	inner.offset_top = 8
	inner.offset_bottom = -8
	var ib2 := StyleBoxFlat.new()
	ib2.bg_color = Color(0, 0, 0, 0)
	ib2.border_color = Color(0.93, 0.83, 0.62, 0.55)
	ib2.set_border_width_all(2)
	ib2.set_corner_radius_all(14)
	inner.add_theme_stylebox_override("panel", ib2)
	inner.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ribbon.add_child(inner)
	var pot_box := HBoxContainer.new()
	pot_box.position = Vector2(34, 8)
	pot_box.add_theme_constant_override("separation", 14)
	pot_box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	ribbon.add_child(pot_box)
	info_bet = _label("", 34)
	info_bet.add_theme_font_override("font", UITheme.title_font())
	info_bet.add_theme_color_override("font_color", Color(1, 0.97, 0.9))
	info_bet.add_theme_constant_override("outline_size", 8)
	pot_box.add_child(info_bet)
	info_chips = _label("", 15)
	info_chips.modulate = Color(1, 1, 1, 0.8)
	info_chips.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	pot_box.add_child(info_chips)
	hand_label = _label("", 30)   # sua mão, grande, no meio da madeira
	hand_label.add_theme_font_override("font", UITheme.title_font())
	hand_label.add_theme_color_override("font_color", UITheme.GOLD)
	hand_label.add_theme_constant_override("outline_size", 8)
	hand_label.set_anchors_preset(Control.PRESET_CENTER)
	hand_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	hand_label.grow_vertical = Control.GROW_DIRECTION_BOTH
	hand_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	ribbon.add_child(hand_label)

	# --- jogadas: lado direito, acima da madeira (como no poker)
	var act := VBoxContainer.new()
	act.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	act.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	act.grow_vertical = Control.GROW_DIRECTION_BEGIN
	act.position = Vector2(-16, -RIBBON_H - 14)
	act.custom_minimum_size = Vector2(470, 0)
	act.alignment = BoxContainer.ALIGNMENT_END
	act.add_theme_constant_override("separation", 6)
	layer.add_child(act)
	status_label = _label("", 22)
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	act.add_child(status_label)
	bet_row = HBoxContainer.new()
	bet_row.alignment = BoxContainer.ALIGNMENT_END
	bet_row.add_theme_constant_override("separation", 8)
	act.add_child(bet_row)
	for v in BET_STEPS:
		var b := _small("+%d" % v, func(): pass)
		b.custom_minimum_size = Vector2(56, 38)
		var vv: int = v
		b.pressed.connect(func():
			bet_amount = vv if bet_amount == BJ.MIN_BET and vv != BJ.MIN_BET else bet_amount + vv
			_update_hud())
		bet_row.add_child(b)
	var clear := _small("Limpar", func():
		bet_amount = BJ.MIN_BET
		_update_hud())
	clear.custom_minimum_size = Vector2(0, 38)
	bet_row.add_child(clear)
	bet_btn = _button("Bet ▶", UITheme.GREEN)
	bet_btn.custom_minimum_size = Vector2(130, 46)
	bet_btn.pressed.connect(func(): _mine("bet", bet_amount))
	act.add_child(bet_btn)
	bet_btn.size_flags_horizontal = Control.SIZE_SHRINK_END
	act_row = HBoxContainer.new()
	act_row.alignment = BoxContainer.ALIGNMENT_END
	act_row.add_theme_constant_override("separation", 8)
	act.add_child(act_row)
	var hit := _button("Hit (H)", UITheme.GREEN)
	hit.pressed.connect(func(): _mine("hit"))
	var stand := _button("Stand (S)", UITheme.BLUE)
	stand.pressed.connect(func(): _mine("stand"))
	btn_double = _button("Double (D)", UITheme.RED)
	btn_double.pressed.connect(func(): _mine("double"))
	for b in [hit, stand, btn_double]:
		b.custom_minimum_size = Vector2(130, 46)
		act_row.add_child(b)
	var sg := Hud.saguao(layer, "Blackjack", "spade", "Chegue mais perto de 21 que o Dealer, sem passar. Blackjack paga 3 por 2.",
		[func():
			_add_bot()
			_after_change(),
		func():
			_remove_bot()
			_after_change(),
		_start_match], func(): return looks, ["maca"])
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
	for _f in (150 if Net.is_client() else 160):
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(path)
	get_tree().quit()
