## Cena da mesa: sala escura com uma lâmpada, mesa oval de 8 lugares, bonecos palito.
## Você vê pelos olhos do seu boneco (a câmera fica na cabeça).
## Modos (Net.mode): SOLO (você + bots), HOST (você hospeda; amigos e bots), CLIENT (entrou na mesa de alguém).
## Visual retrô: o 3D é desenhado em baixa resolução (pixels grandes) e com poucas cores.
## Controles: botões embaixo | botão direito + mouse = virar a cabeça | Esc = opções.
extends Control
const Teclas := preload("res://scripts/teclas.gd")

const Viva := preload("res://scripts/mesa_viva.gd")
const Moveis := preload("res://scripts/moveis.gd")
const Sala := preload("res://scripts/sala.gd")
const Cards := preload("res://scripts/poker/cards.gd")
const HE := preload("res://scripts/poker/hand_evaluator.gd")
const Table := preload("res://scripts/poker/table.gd")
const Bot := preload("res://scripts/poker/bot.gd")
const CardArt := preload("res://scripts/poker/card_art.gd")
const OptionsMenu := preload("res://scripts/ui/options_menu.gd")
const UITheme := preload("res://scripts/ui/ui_theme.gd")
const Sfx := preload("res://scripts/sfx.gd")
const BotVoice := preload("res://scripts/bot_voice.gd")
const Fala := preload("res://scripts/fala.gd")
const VoiceCodec := preload("res://scripts/voice_codec.gd")
const Toon := preload("res://scripts/toon.gd")
const Chars := preload("res://scripts/characters.gd")
const TURN_TIME := 30.0   # segundos para jogar (só com amigos); depois passa ou desiste sozinho

const SEATS := 8
const START_STACK := 1000
const SMALL_BLIND := 5
const BIG_BLIND := 10
const BOT_MIN := 1.7     # cada bot "pensa" entre BOT_MIN e BOT_MAX segundos
const BOT_MAX := 2.9
const STREET_PAUSE := 1.5  # pausa extra quando abre flop / turn / river (dá tempo de ver as cartas)
const AUTO_NEXT := 9.0  # segundos até a próxima mão começar sozinha
const BOARD_SCALE := 1.7   # cartas da mesa maiores que as da mão
const CARD_UI := Vector2(84, 118)   # cartas na bandeja de baixo da tela
const TRAY_H := 184.0
const RIBBON_H := 64.0
const BOARD_UI := Vector2(96, 134)
const HOLE_UI := Vector2(120, 168)
# torneio contra o clube (modo solo): blinds sobem a cada HANDS_PER_LEVEL mãos
const BLIND_LEVELS := [[5, 10], [10, 20], [15, 30], [25, 50], [50, 100], [75, 150], [100, 200], [150, 300], [250, 500]]
const HANDS_PER_LEVEL := 5

const Hud := preload("res://scripts/ui/hud.gd")
const MexeCartas := preload("res://scripts/mexe_cartas.gd")
const Embaralha := preload("res://scripts/embaralha.gd")
const TABLE_A := 1.4    # meio-comprimento da mesa (eixo X)
const TABLE_B := 0.8    # meia-largura da mesa (eixo Z)
const TABLE_Y := 0.76   # altura do feltro
const CARD_SIZE := Vector3(0.09, 0.004, 0.125)
const Carta3D := preload("res://scripts/carta3d.gd")
const Voo := preload("res://scripts/voo.gd")
const DECK_POS := Vector3(0.62, TABLE_Y + 0.02, -0.22)
const OWN_BODY_LAYER := 2   # seu próprio corpo: a sua câmera não desenha a sua cabeça

const CHIP_VALUES := [200, 100, 50, 20, 10, 5]
const CHIP_COLORS := {
	200: Color(0.95, 0.8, 0.1), 100: Color(0.93, 0.9, 0.82), 50: Color(0.1, 0.45, 0.2),
	20: Color(0.7, 0.1, 0.1), 10: Color(0.1, 0.15, 0.35), 5: Color(0.08, 0.08, 0.08),
}

# --- cena
var font: Font
var view3d: SubViewportContainer
var world: Node3D
var camera: Camera3D
var info_title: Label
var info_pot: Label
var info_stack: Label
var round_title: Label
var player_bar: HBoxContainer
var log_btn: Button
var cheat_panel: PanelContainer
var reveal_panel: PanelContainer   # fim da mão: mão do vencedor + board (as 5 que valeram acendem)
var btn_cam: Button
var log_box: Control
var orbit: Node3D               # câmera em terceira pessoa (gira em volta da mesa)
var third_person := false
var tray_hand: Array = []     # 2 espaços de carta (sua mão) na bandeja
var tray_board: Array = []    # 5 espaços (cartas da mesa)
var hand_name: Label
var status_label: Label
var raise_row: HBoxContainer
var raise_value: Label
var _next_deadline := 0.0
var _bot_street := -1
var tournament := false
var tournament_over := false
var t_level := 0
var felt_mesh: MeshInstance3D
var end_panel: PanelContainer
var log_label: Label
var lobby_label: Label
var dynamic_layer: Node3D     # fichas e botão do dealer (redesenhados a cada ação)
var cards_root: Node3D        # cartas (persistem para poderem ser animadas)
var card_nodes := {}          # chave → nó  ("h<cadeira>_<n>" ou "b<n>")
var seat_nodes: Array = []    # por posição VISUAL (0 = você)
var body_nodes: Array = []
var head_pivots: Array = []
var name_tags: Array = []
var face_quads: Array = []
var toons: Array = []        # por posição visual: boneco cartoon
var looks: Array = []        # por cadeira: id do personagem (bots) ou "human"
var voices: Array = []        # por posição visual: alto-falante 3D na cabeça (voz dos amigos)
var players_panel: PanelContainer        # por posição visual: boca que abre com o microfone
var _layer := 1

# --- você
var my_seat := 0
var head_yaw := 0.0
var _prev_hand := 0
var _prev_fora := 0
const BichoFalaMesa := preload("res://scripts/bicho_fala.gd")
const Olhar := preload("res://scripts/olhar.gd")
var olhar: Node
var head_pitch := -0.42
var _head_send := 0.0

# --- estado mostrado na tela (snapshot da mesa, já filtrado para você)
var state := {}
var reserva := {}             # host: {cadeira: fichas da pessoa que ficaram fora da mesa}
var heads := {}               # cadeira → [yaw, pitch] dos outros humanos
var faces := {}               # cadeira → PackedByteArray (PNG do rosto)
var kinds: Array = []         # cadeira → "empty" | "you" | "bot" | "peer" | "gone"

# --- só no host/solo
var table: RefCounted
var bot := Bot.new()
var bots_running := false
var peer_seat := {}           # id do amigo → cadeira

# --- interface
var btn_fold: Button
var btn_call: Button
var btn_raise: Button
var btn_allin: Button
var btn_next: Button
var btn_add_bot: Button
var btn_open_room: Button
var _auto_hand := -1
var btn_copy_ip: Button
var banner: Label
var timer_label: Label
var sfx_player: AudioStreamPlayer
var sounds := {}
var _turn_key := ""
var _turn_started := 0.0
var _last_tick := -1
var _prev_to_act := -2
var _prev_over := true
var _prev_bets := 0
var raise_slider: HSlider
var options: PanelContainer


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	font = UITheme.body_font()
	name_tags.resize(SEATS)
	face_quads.resize(SEATS)
	toons.resize(SEATS)
	head_pivots.resize(SEATS)
	looks.resize(SEATS)
	looks.fill("human")
	kinds.resize(SEATS)
	kinds.fill("empty")
	if Net.is_client():
		my_seat = Net.my_seat

	_build_view()
	get_viewport().size_changed.connect(_fit_view)
	_build_room()
	_build_table()
	for v in SEATS:
		var s := Node3D.new()
		world.add_child(s)
		s.position = _ellipse_point(_seat_angle(v), 0.5)
		s.rotation.y = atan2(s.position.x, s.position.z)   # vira para o centro
		seat_nodes.append(s)
		_build_chair(s)
		var body := Node3D.new()
		s.add_child(body)
		body_nodes.append(body)
		_layer = OWN_BODY_LAYER if v == 0 else 1
		_build_stickman(v, body)
		_layer = 1
	_build_camera()
	_build_hud()
	dynamic_layer = Node3D.new()
	world.add_child(dynamic_layer)
	cards_root = Node3D.new()
	world.add_child(cards_root)
	_build_deck_pile()
	Settings.changed.connect(_on_settings_changed)
	Settings.voice_chunk.connect(_on_my_voice)
	preload("res://scripts/conversa.gd").mesa(self)   # os bichos respondem ao que você fala
	Viva.liga(self)
	preload("res://scripts/gestos_mesa.gd").liga(self)   # segurar Q: joinha, apontar...
	_apply_retro()

	match Net.mode:
		Net.Mode.CLIENT:
			Net.state_received.connect(_on_state)
			Net.toon_event.connect(_toon_event)
			Net.voice_received.connect(_play_voice)
			Net.hook(self, Net.heads_received, func(h): heads = h)
			Net.faces_received.connect(_on_faces)
			Net.disconnected.connect(_on_disconnected)
			Net.request_action("carteira", Settings.fichas_para_jogar())   # levo as minhas fichas para a mesa
			lobby_label.text = "Conectado em %s — esperando o host começar a mão" % Net.join_address
			if not Net.last_faces.is_empty():
				_on_faces.call_deferred(Net.last_faces)
			if not Net.last_state.is_empty():   # o 1º estado pode ter chegado antes desta tela
				_on_state.call_deferred(Net.last_state)
		_:
			_setup_host_table()

	Settings.look_changed.connect(_on_my_look_changed)

	# uso interno: "-- --shot arquivo.png" tira um print e fecha
	var args := OS.get_cmdline_user_args()
	var idx := args.find("--shot")
	if idx != -1 and idx + 1 < args.size():
		await _screenshot_mode(args[idx + 1], args)


# ---------------------------------------------------------------- host / solo

func _setup_host_table() -> void:
	var names: Array = []
	for i in SEATS:
		names.append("")
	table = Table.new(names, 0, SMALL_BLIND, BIG_BLIND)
	table.set_seat(0, Settings.player_name, START_STACK)
	_buy_in(0, Settings.fichas_para_jogar())
	kinds[0] = "you"
	looks[0] = Settings.look_key()
	faces[0] = Settings.load_face().save_png_to_buffer()
	if Net.is_host():
		_connect_host_signals()
		_after_change()
	else:
		tournament = true
		for seat in [2, 3, 4, 5, 6]:   # os 5 bichos sentam de frente para você
			_add_bot(seat)
		lobby_label.text = ""
		new_hand()
		_toon_greet()


## Compra as fichas da mesa com a carteira da pessoa: no máximo START_STACK na mesa, o resto fica guardado.
func _buy_in(seat: int, total: int) -> void:
	if reserva.has(seat):
		return
	var p: Dictionary = table.players[seat]
	if table.hand_over or not p.in_hand:
		p.stack = mini(int(p.stack), total)   # (quem caiu e voltou continua com o que tinha na mesa)
	reserva[seat] = maxi(0, total - int(p.stack) - int(p.total if p.in_hand and not table.hand_over else 0))


## Quebrou: compra de novo com o que sobrou fora da mesa; sem nada, a casa empresta um pouco.
func _rebuy(seat: int) -> void:
	if not reserva.has(seat):
		table.players[seat].stack = START_STACK
		return
	var take := mini(int(reserva[seat]), START_STACK)
	if take < Settings.FICHAS_MIN:
		table.players[seat].stack = Settings.FICHAS_EMPRESTIMO
		reserva[seat] = 0
		table.history.append("A casa emprestou %d fichas para %s" % [Settings.FICHAS_EMPRESTIMO, table.players[seat].name])
	else:
		table.players[seat].stack = take
		reserva[seat] = int(reserva[seat]) - take


func _connect_host_signals() -> void:
		Net.peer_joined.connect(_on_peer_joined)
		Net.hook(self, Net.voice_from_peer, func(id, data):
			if peer_seat.has(id):
				_play_voice(peer_seat[id], data)
				Net.broadcast_voice(peer_seat[id], data, id))
		Net.peer_left.connect(_on_peer_left)
		Net.hook(self, Net.look_from_peer, func(id, face_png, look):
			if peer_seat.has(id):
				_change_look(peer_seat[id], face_png, look))
		Net.action_requested.connect(_on_action_requested)
		Net.hook(self, Net.head_moved, func(id, y, p, m):
			if peer_seat.has(id):
				heads[peer_seat[id]] = [y, p, m])
		var ips: Array = Net.local_addresses()
		var main_ip: String = ips[0] if not ips.is_empty() else "127.0.0.1"
		lobby_label.text = "Sala aberta! Os amigos acham a mesa na lista do menu ou digitam o IP: %s" % main_ip
		btn_add_bot.visible = true
		btn_open_room.visible = false
		btn_copy_ip.visible = true
		btn_copy_ip.pressed.connect(func():
			DisplayServer.clipboard_set(main_ip)
			Net.toast("IP copiado!"))


## Transforma a partida contra bots numa sala que os amigos podem entrar.
func _open_room() -> void:
	var err := Net.host()
	if err != "":
		lobby_label.text = "Não deu para abrir a sala: " + err
		return
	tournament = false   # com amigos vira jogo livre (quem quebra ganha fichas de novo)
	_connect_host_signals()
	_after_change()


## Cadeira livre, preferindo as de frente para quem hospeda (aparecem melhor na tela).
func _free_seat() -> int:
	for s in [4, 3, 5, 2, 6, 1, 7]:
		if kinds[s] == "empty":
			return s
	return -1


## Senta um bicho do clube (o próximo que ainda não está na mesa).
func _add_bot(seat := -1) -> void:
	if seat == -1:
		seat = _free_seat()
	if seat == -1 or kinds[seat] != "empty":
		return
	var pick: Dictionary = Chars.LIST[randi() % Chars.LIST.size()]
	var free: Array = []
	for c in Chars.LIST:
		if not looks.has(c.id):
			free.append(c)
	var forced := OS.get_cmdline_user_args().find("--looks")   # teste: escolhe os bichos
	if forced != -1:
		for id in OS.get_cmdline_user_args()[forced + 1].split(","):
			if not looks.has(id) and Chars.by_id(id).has("name"):
				free = [Chars.by_id(id)]
				break
	if not free.is_empty():
		pick = free[randi() % free.size()] if forced == -1 else free[0]
	table.set_seat(seat, pick.name, START_STACK)
	kinds[seat] = "bot"
	looks[seat] = pick.id


func new_hand() -> void:
	if table == null or not table.hand_over or tournament_over:
		return
	# quem saiu libera a cadeira; quem quebrou ganha fichas de novo (é só diversão)
	# no torneio: bicho que quebrou sai da mesa
	for i in SEATS:
		if kinds[i] == "gone":
			table.set_seat(i, "", 0)
			kinds[i] = "empty"
			looks[i] = "human"
			faces.erase(i)
		elif kinds[i] != "empty" and table.players[i].stack == 0:
			if tournament and kinds[i] == "bot" and not Viva.ausentes(self).has(i):
				table.set_seat(i, "", 0)
				kinds[i] = "empty"
			else:
				_rebuy(i)
	if not tournament and table.hand_number > 0:   # mesa aberta: bichos chegam e vão embora
		var bichos: Array = range(SEATS).filter(func(i): return kinds[i] == "bot" and not Viva.ausentes(self).has(i))
		var vaga := _free_seat()
		if not bichos.is_empty() and vaga != -1 and randf() < Viva.CHEGA * 0.6:
			_add_bot(vaga)
			_toon(vaga, "greet", "")
		elif bichos.size() > 2 and randf() < Viva.VAI:
			var sai: int = bichos.pick_random()
			table.history.append("%s foi tomar um ar" % table.players[sai].name)
			table.set_seat(sai, "", 0)
			kinds[sai] = "empty"
			looks[sai] = "human"
		Viva.vagou(self)
	if tournament:
		var lvl: int = mini(table.hand_number / HANDS_PER_LEVEL, BLIND_LEVELS.size() - 1)
		if lvl != t_level:
			t_level = lvl
			table.history.append("Blinds subiram para %d/%d!" % BLIND_LEVELS[lvl])
			lobby_label.text = "Blinds subiram: %d / %d" % BLIND_LEVELS[lvl]
			Net.after(self, 3.0, func(): lobby_label.text = "")
		table.small_blind = BLIND_LEVELS[lvl][0]
		table.big_blind = BLIND_LEVELS[lvl][1]
	if not table.can_start_hand():
		lobby_label.text = "Precisa de pelo menos 2 jogadores (amigos ou bots)."
		return
	if Net.is_host():
		lobby_label.text = ""
		Net.broadcast_faces(faces)
	table.start_hand()
	_after_change()


## Depois de qualquer mudança na mesa: manda para cada amigo a visão dele e redesenha.
func _after_change() -> void:
	for id in peer_seat:
		var snap: Dictionary = table.snapshot_for(peer_seat[id])
		snap["kinds"] = kinds
		snap["looks"] = looks
		snap["carteira"] = reserva
		Net.send_state(id, snap)
	for id in Viva.vendo(self):
		var snap: Dictionary = table.snapshot_for(-1)
		snap["kinds"] = kinds
		snap["looks"] = looks
		Net.send_state(id, snap)
	Viva.aviso(self)
	state = table.snapshot_for(my_seat)
	state["kinds"] = kinds
	state["looks"] = looks
	state["carteira"] = reserva
	Settings.fichas_da_mesa(state, my_seat, int(state.players[my_seat].stack))
	var seated := 0
	for k in kinds:
		if k != "empty" and k != "gone":
			seated += 1
	Net.room_players = seated
	refresh()
	if table.hand_over and table.hand_number > 0:
		_toon_hand_end()
	_run_bots()
	if table.hand_over and table.hand_number > 0 and _auto_hand != table.hand_number:
		_auto_hand = table.hand_number
		var n: int = table.hand_number
		_next_deadline = Time.get_ticks_msec() / 1000.0 + AUTO_NEXT
		await get_tree().create_timer(AUTO_NEXT).timeout
		if table.hand_over and table.hand_number == n:
			new_hand()


## Bots (e quem caiu da mesa) jogam até chegar a vez de um humano.
## Cada bot demora um pouco (aleatório) e há uma pausa extra quando vira o flop/turn/river.
func _run_bots() -> void:
	if bots_running or table == null:
		return
	bots_running = true
	while not table.hand_over and (kinds[table.to_act] == "bot" or kinds[table.to_act] == "gone"):
		var wait := 0.6 if kinds[table.to_act] == "gone" else randf_range(BOT_MIN, BOT_MAX)
		if table.street != _bot_street:
			if _bot_street != -1:
				wait += STREET_PAUSE
			_bot_street = table.street
		if kinds[table.to_act] == "bot" and randf() < 0.35:
			_toon(table.to_act, "think", "")
		await get_tree().create_timer(wait).timeout
		if table.hand_over or (kinds[table.to_act] != "bot" and kinds[table.to_act] != "gone"):   # a vez mudou enquanto ele pensava
			break
		var i: int = table.to_act
		var d: Array = ["fold", 0] if kinds[i] == "gone" else bot.decide(table, i, Chars.by_id(str(looks[i])).get("style", {}))
		if kinds[i] == "bot" and bot.last_tell != "":   # o bicho deixou escapar um gesto
			_toon(i, "tell_good" if bot.last_tell == "boa" else "tell_bad", "")
			await get_tree().create_timer(0.7).timeout
			if table.hand_over or table.to_act != i:
				break
		_observe(i, d[0], d[1])
		if table.act(i, d[0], d[1]) != "":
			table.act(i, "fold")
			d[0] = "fold"
		_after_action(i, d[0])
		_after_change()   # (a trava continua ligada: senão nascia um segundo laço e os bichos jogavam em dobro)
	bots_running = false


## Antes de cada jogada: os bichos anotam o que cada um fez (para ler a mesa).
func _observe(seat: int, action: String, amount: int) -> void:
	if table == null or table.hand_over or table.to_act != seat:
		return
	var a := action
	if action == "raise" and amount >= int(table.players[seat].bet + table.players[seat].stack):
		a = "allin"
	bot.observe(table, seat, a)


func _on_peer_joined(id: int, name: String, face_png: PackedByteArray, look: String) -> void:
	var seat: int = _free_seat()
	var stack := START_STACK
	var back: Variant = Net.take_seat(id, name)   # caiu e voltou: mesma cadeira e mesmas fichas
	if back != null and kinds[int(back[0])] in ["gone", "empty"]:
		seat = int(back[0])
		stack = int(back[1])
	Viva.vendo(self).erase(id)
	var troca := false
	if seat == -1:   # um bicho dá o lugar (com as cartas dele, se a mão está rolando)
		for i in range(SEATS - 1, -1, -1):
			if kinds[i] == "bot" and not Viva.ausentes(self).has(i):
				seat = i
				troca = not table.hand_over and table.players[i].in_hand
				break
	if seat == -1:   # só gente: assiste até vagar
		Viva.vendo(self)[id] = [name, face_png, look]
		Net.send_welcome(id, -1)
		_after_change()
		return
	Viva.ausentes(self).erase(seat)
	if troca:
		table.players[seat].name = name if name != "" else "Amigo"
	elif kinds[seat] != "gone":   # "gone" = a mão dele ainda está rolando: continua de onde parou
		table.set_seat(seat, name if name != "" else "Amigo", stack)
	kinds[seat] = "peer"
	looks[seat] = look
	peer_seat[id] = seat
	faces[seat] = face_png
	Net.send_welcome(id, seat)
	Net.broadcast_faces(faces)
	_apply_faces()
	table.history.append("%s sentou na cadeira %d" % [name, seat + 1])
	_after_change()


func _on_peer_left(id: int) -> void:
	Viva.vendo(self).erase(id)
	if not peer_seat.has(id):
		return
	var seat: int = peer_seat[id]
	peer_seat.erase(id)
	Viva.ausentes(self).erase(seat)
	heads.erase(seat)
	reserva.erase(seat)
	table.history.append("%s saiu da mesa" % table.players[seat].name)
	Net.keep_seat(id, str(table.players[seat].name), [seat, int(table.players[seat].stack)])
	if table.hand_over:
		table.set_seat(seat, "", 0)
		kinds[seat] = "empty"
		looks[seat] = "human"
		faces.erase(seat)
	else:
		kinds[seat] = "gone"   # desiste sozinho quando for a vez dele
	_after_change()
	Viva.vagou(self)


func _on_action_requested(id: int, action: String, amount: int) -> void:
	if action == "assistir" and peer_seat.has(id):
		Viva.troca(self, peer_seat[id])
		return
	if action == "carteira" and peer_seat.has(id):
		_buy_in(peer_seat[id], clampi(amount, Settings.FICHAS_MIN, 999999999))
		_after_change()
		return
	if not peer_seat.has(id) or peer_seat[id] != table.to_act:
		return
	_observe(peer_seat[id], action, amount)
	if table.act(peer_seat[id], action, amount) == "":
		_after_action(peer_seat[id], action)
		_after_change()


# ---------------------------------------------------------------- cliente

func _on_state(snap: Dictionary) -> void:
	if not is_inside_tree():   # já estou saindo da mesa
		return
	var old_hand: int = state.get("hand_number", -1)
	state = snap
	kinds = snap.get("kinds", kinds)
	looks = snap.get("looks", looks)
	Settings.fichas_da_mesa(snap, my_seat, int(snap.players[my_seat].stack))
	if snap.hand_number != old_hand:
		_clear_cards()
	if snap.hand_number > 0:
		lobby_label.text = ""
	Viva.aviso(self)
	if my_seat < 0:
		lobby_label.text = "Assistindo: a mesa está cheia"
	elif not snap.hand_over and not snap.players[my_seat].in_hand:
		lobby_label.text = "Você está assistindo — entra na próxima mão"
	refresh()


## Eu troquei o visual: host/solo aplica direto; cliente pede ao host.
func _on_my_look_changed() -> void:
	if Net.is_client():
		Net.send_look()
	else:
		_change_look(my_seat, Settings.load_face().save_png_to_buffer(), Settings.look_key())


func _change_look(seat: int, face_png: PackedByteArray, look: String) -> void:
	looks[seat] = look
	faces[seat] = face_png
	if Net.is_host():
		Net.broadcast_faces(faces)
	_apply_faces()
	_after_change()


func _on_faces(f: Dictionary) -> void:
	faces = f
	_apply_faces()


func _on_disconnected(reason: String) -> void:
	lobby_label.text = "Desconectado: %s" % reason
	await get_tree().create_timer(2.5).timeout
	Net.vai("res://scenes/menu.tscn")


## Você clicou num botão de jogada.
func _human(action: String, amount := 0) -> void:
	if state.is_empty() or state.to_act != my_seat or state.hand_over:
		return
	if Net.is_client():
		Net.request_action(action, amount)
		return
	if bots_running:
		return
	_observe(my_seat, action, amount)
	var err: String = table.act(my_seat, action, amount)
	if err != "":
		log_label.text = "⚠ " + err
		return
	_after_action(my_seat, action)
	_after_change()


func _leave_to_menu() -> void:
	if Net.world and Net.is_host():   # mundo: o host volta ao salão e leva os amigos
		Net.start_group("lobby")
		return
	Net.world = false
	Net.leave()
	Net.vai("res://scenes/menu.tscn")


# ---------------------------------------------------------------- cabeças

## Cadeira de verdade → posição na tela (você sempre na posição 0, perto da câmera).
func nome_da_cadeira(seat: int) -> String:
	return str(state.players[seat].name) if state.has("players") and seat < state.players.size() else ""


func _v(seat: int) -> int:
	return posmod(seat - my_seat, SEATS)


func _process(delta: float) -> void:
	olhar.pausado = options.visible
	head_yaw = olhar.yaw
	head_pitch = olhar.pitch
	head_pivots[0].rotation = Vector3(head_pitch, head_yaw, 0)
	_tick_turn_timer()
	_update_mouths(delta)
	_update_bubbles()
	_toon_idle()
	if not state.is_empty():
		_anda_cartas(delta)
	if btn_next.visible:
		var left := _next_deadline - Time.get_ticks_msec() / 1000.0
		var base: String = "Começar mão ▶" if state.get("hand_number", 0) == 0 else "Próxima mão ▶"
		btn_next.text = base + (" (%d)" % ceili(left) if left > 0.0 and state.get("hand_over", false) else "")
	# manda a sua cabeça para os outros (10x por segundo)
	_head_send += delta
	if _head_send > 0.1 and Net.mode != Net.Mode.SOLO:
		_head_send = 0.0
		if Net.is_client():
			Net.send_head(head_yaw, head_pitch, Settings.mic_level)
		else:
			heads[my_seat] = [head_yaw, head_pitch, Settings.mic_level]
			Net.broadcast_heads(heads)
	if state.is_empty():
		return
	var to_act: int = state.to_act
	for seat in SEATS:
		if seat == my_seat:
			continue
		var v := _v(seat)
		var pivot: Node3D = head_pivots[v]
		var yaw := 0.0
		var pitch := -0.4
		if heads.has(seat) and kinds[seat] != "bot":
			yaw = heads[seat][0]
			pitch = heads[seat][1]
		else:
			# bots olham para quem está jogando (ou para a mesa)
			var target := Vector3(0, TABLE_Y, 0)
			if to_act >= 0 and to_act != seat:
				target = seat_nodes[_v(to_act)].global_position + Vector3(0, 1.2, 0)
			var dono: Node3D = toons[v] if v < toons.size() and toons[v] != null else null
			if dono != null and dono.head == pivot:
				Olhar.vira(dono, seat_nodes[v], target, _rostos(), delta, 6.0)
				continue
			var local: Vector3 = seat_nodes[v].to_local(target) - seat_nodes[v].to_local(pivot.global_position)
			yaw = clamp(atan2(-local.x, -local.z), -1.3, 1.3)
			pitch = clamp(atan2(local.y, Vector2(local.x, local.z).length()), -0.8, 0.4)
		pivot.rotation.y = lerp_angle(pivot.rotation.y, yaw, delta * 6.0)
		pivot.rotation.x = lerp_angle(pivot.rotation.x, pitch, delta * 6.0)


## Onde estão as cabeças da mesa (a sua é a primeira): para os bichos espiarem uns aos outros.
func _rostos() -> Array:
	var r := [camera.global_position]
	for v in range(1, SEATS):
		if head_pivots[v] != null and kinds[posmod(v + my_seat, SEATS)] != "empty":
			r.append(toons[v].olhos_mundo() if toons[v] != null else head_pivots[v].global_position + Vector3(0, 0.24, 0))
	return r


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		var my_turn: bool = not state.is_empty() and state.to_act == my_seat and not state.hand_over
		match Teclas.de(event, "mesa"):
			KEY_ESCAPE:
				options.visible = not options.visible
			KEY_V:
				_toggle_view()
			KEY_H:
				_toggle_cheat()
			KEY_L:
				log_box.visible = not log_box.visible
			KEY_TAB:
				_toggle_players_panel()
			KEY_F:
				if my_turn: _human("fold")
			KEY_C:
				if my_turn: _human("check" if state.legal.get("check", false) else "call")
			KEY_R:
				if my_turn and state.legal.get("raise", false): _human("raise", int(raise_slider.value))
			KEY_A:
				if my_turn: _human("allin")
			KEY_SPACE, KEY_ENTER:
				if btn_next.visible: new_hand()
			KEY_UP:
				if my_turn: raise_slider.value += raise_slider.step * 2
			KEY_DOWN:
				if my_turn: raise_slider.value -= raise_slider.step * 2
	elif third_person and orbit.handle(event):
		pass


# ---------------------------------------------------------------- desenho

func _on_settings_changed() -> void:
	_clear_cards()
	_apply_faces()
	_apply_retro()
	(felt_mesh.material_override as StandardMaterial3D).albedo_color = Settings.FELT_COLORS[Settings.felt_color]
	refresh(false)


func _clear_cards() -> void:
	for key in card_nodes:
		card_nodes[key].queue_free()
	card_nodes.clear()


func refresh(animate := true) -> void:
	if not state.is_empty():
		_on_state_events()
	if state.is_empty():
		_update_hud()
		_update_buttons()
		return
	for c in dynamic_layer.get_children():
		c.queue_free()
	_sync_cards(animate)

	var players: Array = state.players
	var pot_in_middle := 0
	for p in players:
		pot_in_middle += int(p.total) - int(p.bet)
	if state.hand_over:
		pot_in_middle = 0
	_place_chips(pot_in_middle, Vector3(0, TABLE_Y, 0.34))

	for seat in SEATS:
		var p: Dictionary = players[seat]
		var v := _v(seat)
		var empty: bool = kinds[seat] == "empty"
		body_nodes[v].visible = not empty
		if _set_look(v, "human" if empty else str(looks[seat])):
			_apply_faces()
		if not state.hand_over and toons[v] != null and not toons[v].body.visible and not toons[v]._busy:
			toons[v].revive()   # quebrou e ganhou fichas de novo
		var angle := _seat_angle(v)
		var tangent := Vector3(-sin(angle), 0, cos(angle)).normalized()
		_place_chips(p.stack, _ellipse_point(angle, -0.12) + tangent * 0.22 + Vector3(0, TABLE_Y, 0), false)
		_place_chips(p.bet, _ellipse_point(angle, -0.5) + Vector3(0, TABLE_Y, 0))
		if seat == state.button:
			var disc := CylinderMesh.new()
			disc.top_radius = 0.035
			disc.bottom_radius = 0.035
			disc.height = 0.01
			var d := _mesh(disc, Color.WHITE, _ellipse_point(angle, -0.15) - tangent * 0.2 + Vector3(0, TABLE_Y + 0.005, 0), dynamic_layer)
			var dl := _flat_label("D", 0.0006, Color.BLACK)
			dl.position = Vector3(0, 0.006, 0)
			d.add_child(dl)
		if name_tags[v] != null:
			var tag: Label3D = name_tags[v]
			tag.visible = false   # nomes ficam na faixa de cima
			var status: String = "Saiu" if kinds[seat] == "gone" else p.last_action
			tag.text = "%s\n%d\n%s" % [p.name, p.stack, status]
			if seat == state.to_act:
				tag.modulate = UITheme.GOLD
			elif p.folded or not p.in_hand:
				tag.modulate = Color(0.5, 0.5, 0.5)
			else:
				tag.modulate = Color.WHITE
		if toons[v] != null:
			toons[v].cartas = _pe_cartas(v) if p.in_hand and not p.folded and not p.hole.is_empty() and state.street != Table.Street.SHOWDOWN else null
	_update_hud()
	_update_buttons()


var _mexe := {}   # lugar na tela → mexe_cartas.gd


func _mexe_de(v: int) -> MexeCartas:
	if not _mexe.has(v) or _mexe[v].t != toons[v]:
		var m := MexeCartas.new(toons[v])
		m.raio = 0.085
		m.meio = 0.055
		m.alto = 0.125
		m.largo = 0.4
		m.grosso = 0.0045
		_mexe[v] = m
	return _mexe[v]


## Carta j na mão, em descanso (deitada no próprio espaço: por isso o quarto de volta).
func _carta_parada(j: int) -> Transform3D:
	var b := Basis(Vector3.BACK, (0.5 - j) * 0.4)
	return Transform3D(b * Basis(Vector3.RIGHT, PI / 2), b.y * 0.085 + Vector3(0, -0.03, j * 0.0045))


## Depois que as cartas pousam na mão, os dedos passam a mexer nelas.
func _anda_cartas(delta: float) -> void:
	var agora := Time.get_ticks_msec() / 1000.0
	for seat in SEATS:
		var v := _v(seat)
		if toons[v] == null or toons[v].cartas == null:
			continue
		var c0: Node3D = card_nodes.get("h%d_0" % seat)
		var c1: Node3D = card_nodes.get("h%d_1" % seat)
		if c0 == null or c1 == null:
			continue
		var m := _mexe_de(v)
		if agora < maxf(float(c0.get_meta("voa", 0.0)), float(c1.get_meta("voa", 0.0))):
			m.n = 2
			m._abre = 1.0
			continue
		var pe := m.passo(delta, toons[v].pe_das_cartas(_pe_cartas(v), seat_nodes[v].global_position.y + TABLE_Y), 2)
		toons[v].cartas = pe
		for j in 2:
			var n: Node3D = [c0, c1][j]
			n.global_transform = pe * m.carta(j) * Transform3D(Basis(Vector3.RIGHT, PI / 2), Vector3.ZERO)
			n.set_meta("mao", true)


## Quem tem o botão embaralha antes da próxima mão.
func _embaralha(mao: int) -> void:
	if state.is_empty() or not state.hand_over or int(state.hand_number) != mao:
		return
	for d in SEATS:
		var seat := (int(state.button) + d) % SEATS
		var v := _v(seat)
		if kinds[seat] in ["empty", "gone"] or toons[v] == null or not toons[v].body.visible or toons[v]._busy:
			continue
		toons[v].cartas = null
		var e := Embaralha.faz(world, toons[v], seat_nodes[v].global_transform * Transform3D(Basis(), Vector3(0, TABLE_Y + 0.002, -0.6)), Vector2(0.09, 0.125), CardArt.back_texture(Settings.card_skin, Settings.back_color), DECK_POS)
		e.vale = func() -> bool: return state.hand_over and int(state.hand_number) == mao
		e.pronto = _play.bind("card")
		return


## Pé do leque na mão de quem senta em v (y = para cima das cartas, z = lado do rosto).
func _pe_cartas(v: int) -> Transform3D:
	return seat_nodes[v].global_transform * Transform3D(Basis(Vector3.RIGHT, -0.7 if v == 0 else -0.5), Vector3(-0.07, 0.9, -0.42) if v == 0 else Vector3(-0.08, 0.89, -0.36))


## Onde cada carta deve estar: {chave: {xf, code, face}}.
func _card_targets() -> Dictionary:
	var out := {}
	var board: Array = state.board
	for k in board.size():
		var bb := Basis().scaled(Vector3(BOARD_SCALE, 1, BOARD_SCALE))
		out["b%d" % k] = {"xf": Transform3D(bb, Vector3((k - 2) * 0.172, TABLE_Y + 0.003, 0.0)), "code": board[k], "face": true}
	var showdown: bool = state.street == Table.Street.SHOWDOWN
	for seat in SEATS:
		var p: Dictionary = state.players[seat]
		if not p.in_hand or p.folded:
			continue
		var v := _v(seat)
		var angle := _seat_angle(v)
		var tangent := Vector3(-sin(angle), 0, cos(angle)).normalized()
		var hole: Array = p.hole
		for j in hole.size():
			var code: String = hole[j]
			var xf: Transform3D
			if showdown and code != "":
				var pos: Vector3 = _ellipse_point(angle, -0.3) + tangent * (j - 0.5) * 0.14 + Vector3(0, TABLE_Y + 0.003, 0)
				xf = Transform3D(Basis(Vector3.UP, PI / 2 - angle).scaled(Vector3(1.35, 1, 1.35)), pos)
			else:
				# na mão, em leque, virada para o dono; as suas mais baixas e inclinadas para os seus olhos
				xf = _pe_cartas(v) * _carta_parada(j)
			out["h%d_%d" % [seat, j]] = {"xf": xf, "code": code, "face": code != ""}
	return out


## Cria, move (com animação) e recolhe as cartas para bater com o estado da mesa.
func _sync_cards(animate: bool) -> void:
	var targets := _card_targets()
	var deck_xf := Transform3D(Basis(), DECK_POS)
	var delay := 0.0
	for key in targets:
		var t: Dictionary = targets[key]
		var node: Node3D = card_nodes.get(key)
		var start := deck_xf
		var is_new := node == null
		if node != null and node.get_meta("code") != t.code:
			start = node.global_transform   # carta revelada: troca o modelo no mesmo lugar
			node.queue_free()
			node = null
		if node == null:
			node = _make_card(t.code, t.face)
			node.set_meta("code", t.code)
			cards_root.add_child(node)
			node.global_transform = start
			card_nodes[key] = node
		var na_mao: bool = key.begins_with("h") and t.xf.basis.y.y < 0.9
		if na_mao and node.has_meta("mao") and not is_new:   # já está nos dedos: quem move é _anda_cartas
			continue
		node.remove_meta("mao")
		if not animate:
			node.global_transform = t.xf
			continue
		if is_new:   # sai do baralho voando rente à mesa e desliza até o lugar
			var fim: Transform3D = cards_root.global_transform.affine_inverse() * (t.xf as Transform3D)
			var longe := node.transform.origin.distance_to(fim.origin)
			Voo.arremessa(node, fim, 0.24 + longe * 0.16, 0.03 + longe * 0.05, 5.0, delay)
			node.set_meta("voa", Time.get_ticks_msec() / 1000.0 + delay + 0.45 + longe * 0.16)
			Net.after(self, delay, func(): _play("card"))
			delay += 0.09
			continue
		var tw := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(node, "global_transform", t.xf, 0.35)
	for key in card_nodes.keys():
		if not targets.has(key):
			var node: Node3D = card_nodes[key]
			card_nodes.erase(key)
			var tw := create_tween().set_trans(Tween.TRANS_CUBIC)
			tw.tween_property(node, "global_transform", deck_xf, 0.4)
			tw.tween_callback(node.queue_free)


func _update_hud() -> void:
	if state.is_empty():
		info_title.text = ""
		round_title.text = "MESA"
		info_pot.text = ""
		info_stack.text = ""
		log_label.text = ""
		hand_name.text = ""
		for s in tray_hand + tray_board:
			_set_slot(s, "-")
		return
	var me: Dictionary = state.players[my_seat]
	var pot: int = state.pot
	if state.hand_over:
		pot = 0
		for r in state.results:
			pot += int(r.amount)
	if state.hand_number > 0:
		round_title.text = "RODADA %02d" % state.hand_number
		info_title.text = Table.STREET_NAMES[state.street]
		if tournament:
			info_title.text += "  •  Blinds %d/%d" % BLIND_LEVELS[t_level]
	else:
		round_title.text = "RODADA 00"
		info_title.text = "Esperando a primeira mão"
	info_pot.text = "POT:  %d" % pot
	_update_player_bar()
	info_stack.text = "Stack  %d" % me.stack

	# bandeja: suas cartas e as da mesa, grandes e sempre legíveis
	var hole: Array = me.hole
	var has_cards: bool = hole.size() == 2 and hole[0] != ""
	for j in 2:
		_set_slot(tray_hand[j], hole[j] if has_cards else "-", me.folded)
	var board: Array = state.board
	for k in 5:
		_set_slot(tray_board[k], board[k] if k < board.size() else "-")
	if not has_cards:
		hand_name.text = "Fora desta mão"
	elif me.folded:
		hand_name.text = "Fold"
	elif board.size() >= 3:
		hand_name.text = HE.name_of(HE.best_value(hole + board))
	elif Cards.short_label(hole[0]).left(-1) == Cards.short_label(hole[1]).left(-1):
		hand_name.text = "Pocket pair!"
	else:
		hand_name.text = ""

	var h: Array[String] = []
	var hist: Array = state.history
	for k in range(max(0, hist.size() - 7), hist.size()):
		h.append(hist[k])
	log_label.text = "\n".join(h)



func _update_buttons() -> void:
	var my_turn: bool = not state.is_empty() and state.to_act == my_seat and not state.hand_over
	for b in [btn_fold, btn_call, btn_raise, btn_allin]:
		b.visible = my_turn
	raise_row.visible = false
	var over: bool = state.is_empty() or state.hand_over
	btn_next.visible = table != null and over
	if not btn_next.visible:
		_next_deadline = 0.0

	# linha de status: de quem é a vez
	status_label.add_theme_color_override("font_color", UITheme.INK)
	if state.is_empty():
		status_label.text = "Aperte Começar mão" if table != null else "Esperando o host começar..."
	elif state.hand_over:
		status_label.text = "Mão encerrada" if table != null else "Mão encerrada — esperando a próxima..."
	elif my_turn:
		status_label.text = "▶  SUA VEZ"
		status_label.add_theme_color_override("font_color", UITheme.GOLD)
	elif state.to_act >= 0:
		var who: String = state.players[state.to_act].name
		var me: Dictionary = state.players[my_seat]
		status_label.text = ("Você deu fold  •  " if me.folded else "") + "Vez de %s..." % who
	if not my_turn:
		return
	var la: Dictionary = state.legal
	btn_call.text = "Check (C)" if la.check else "Call %d (C)" % la.call
	btn_raise.disabled = not la.raise
	btn_raise.text = "%s (R)" % la.bet_word
	if la.raise:
		raise_row.visible = true
		raise_slider.min_value = la.min_to
		raise_slider.max_value = la.max_to
		raise_slider.step = 5
		if raise_slider.value < la.min_to or raise_slider.value > la.max_to:
			raise_slider.value = la.min_to
		raise_value.text = "%s to %d" % [la.bet_word, int(raise_slider.value)]


## Valor rápido de aposta: fração do pote (½ pote, pote).
func _raise_to_pot(frac: float) -> void:
	if state.is_empty() or not state.legal.get("raise", false):
		return
	var la: Dictionary = state.legal
	var me: Dictionary = state.players[my_seat]
	var call_amt: int = la.call
	var to := int(me.bet) + call_amt + int((int(state.pot) + call_amt) * frac)
	raise_slider.value = clamp(to, la.min_to, la.max_to)


## Um espaço de carta na bandeja: "-" vazio, "" verso, ou o código da carta.
func _set_slot(slot: Panel, code: String, dim := false) -> void:
	var tr: TextureRect = slot.get_child(0)
	var l: Label = slot.get_child(1)
	var old: String = slot.get_meta("code", "-")
	slot.set_meta("code", code)
	slot.modulate = Color(0.45, 0.45, 0.45) if dim else Color.WHITE
	l.text = ""
	l.remove_theme_stylebox_override("normal")
	tr.texture = null
	if code == "-":
		return
	var skin: int = Settings.card_skin
	if code == "":
		tr.texture = CardArt.back_texture(skin, Settings.back_color)
	else:
		tr.texture = CardArt.face_texture(skin, code)
		if tr.texture == null:   # skin preta: desenha o texto
			var sb := StyleBoxFlat.new()
			sb.bg_color = Color(0.05, 0.05, 0.06)
			sb.border_color = CardArt.NEON
			sb.set_border_width_all(2)
			sb.set_corner_radius_all(8)
			l.add_theme_stylebox_override("normal", sb)
			l.text = Cards.short_label(code)
			l.add_theme_color_override("font_color", CardArt.NEON if Cards.is_red(code) else Color(0.92, 0.94, 1.0))
	if old != code:   # carta nova: "pula" na bandeja
		slot.pivot_offset = slot.size / 2
		slot.scale = Vector2(0.7, 0.7)
		create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(slot, "scale", Vector2.ONE, 0.3)


## Pilha de fichas para "amount": uma coluna por valor; a de cima mostra a arte da referência.
func _place_chips(amount: int, base: Vector3, label := true) -> void:
	if amount <= 0:
		return
	var left := amount
	var col := 0
	for v in CHIP_VALUES:
		var n: int = left / v
		left -= n * v
		n = min(n, 20)
		if n == 0:
			continue
		var chip := CylinderMesh.new()
		chip.top_radius = 0.02
		chip.bottom_radius = 0.02
		chip.height = 0.006
		chip.radial_segments = 12
		var x := (col - 1.5) * 0.045
		for k in n:
			_mesh(chip, CHIP_COLORS[v], base + Vector3(x, 0.003 + k * 0.0065, 0), dynamic_layer)
		var tex := CardArt.chip_texture(v)
		if tex != null:
			var q := QuadMesh.new()
			q.size = Vector2(0.04, 0.04)
			var top := MeshInstance3D.new()
			top.mesh = q
			top.rotation_degrees = Vector3(-90, 0, 0)
			top.position = base + Vector3(x, 0.0065 * n + 0.0005, 0)
			var m := StandardMaterial3D.new()
			m.albedo_texture = tex
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			top.material_override = m
			dynamic_layer.add_child(top)
		col += 1
	if not label:
		return
	var lbl := _flat_label(str(amount), 0.0006, Color.WHITE)
	lbl.font_size = 96
	lbl.no_depth_test = true
	lbl.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	lbl.position = base + Vector3(0, 0.07, 0)
	lbl.outline_size = 8
	dynamic_layer.add_child(lbl)


## Usado pelo Claude para conferir o visual: os bots jogam por você e tira um print.
func _screenshot_mode(path: String, args: PackedStringArray) -> void:
	var si := args.find("--size")   # teste: tamanho de janela, ex. 1920x1080
	if si != -1 and si + 1 < args.size():
		var wh := args[si + 1].split("x")
		DisplayServer.window_set_size(Vector2i(int(wh[0]), int(wh[1])))
	if args.has("--cheat"):
		_toggle_cheat()
	if args.has("--third"):   # teste: câmera em terceira pessoa
		_toggle_view()
	if args.has("--mouth"):   # teste: todo mundo de boca aberta
		for s in SEATS:
			heads[s] = [0.0, -0.3, 1.0]
	if Net.is_client():
		for _i in 80:
			await get_tree().create_timer(0.1).timeout
			if not state.is_empty() and state.hand_number > 0:
				break
		await get_tree().create_timer(1.0).timeout
	elif Net.is_host():
		_add_bot()
		_add_bot()
		for _i in 100:   # espera um amigo entrar
			await get_tree().create_timer(0.1).timeout
			if not peer_seat.is_empty():
				break
		new_hand()
		await get_tree().create_timer(4.0).timeout
	else:
		var to_showdown := args.has("--showdown")

		var stop_at: int = Table.Street.SHOWDOWN if to_showdown else Table.Street.FLOP
		var guard := 0
		var my_turn_shot := args.has("--myturn")   # teste: para quando for a sua vez
		while not table.hand_over and (table.street < stop_at or (my_turn_shot and table.to_act != my_seat)) and guard < 200:
			guard += 1
			var i: int = table.to_act
			var d: Array = bot.decide(table, i)
			if d[0] == "fold" or (to_showdown and d[0] == "raise"):
				d = ["call", 0] if table.to_call(i) > 0 else ["check", 0]
			if table.act(i, d[0], d[1]) != "":
				table.act(i, "fold")
		state = table.snapshot_for(my_seat)
		state["kinds"] = kinds
		refresh(false)
	if args.has("--say"):   # teste: três bichos falam ao mesmo tempo
		for _f in 10:
			await get_tree().process_frame
		for s in [2, 4, 6]:
			if kinds[s] == "bot":
				_toon_event(s, "", Chars.line(str(looks[s]), ["greet", "taunt", "idle"][s % 3]))
	var ei := args.find("--end")   # teste: tela de fim de torneio
	if ei != -1 and ei + 1 < args.size():
		Settings.wins -= 1 if args[ei + 1] == "win" else 0
		_end_tournament(args[ei + 1] == "win")
		await get_tree().create_timer(0.6).timeout
	var pi := args.find("--pose")   # teste: todos os bichos fazem uma reação
	if pi != -1 and pi + 1 < args.size():
		for _f in 20:
			await get_tree().process_frame
		for v in range(1, SEATS):
			if toons[v] != null and toons[v].species() != "human":
				toons[v].react(args[pi + 1])
		await get_tree().create_timer(float(args[pi + 2]) if pi + 2 < args.size() else 0.3).timeout
	for _f in 30:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(path)
	get_tree().quit()


# ---------------------------------------------------------------- posições

## Posição visual 0 fica no lado +Z (perto da câmera); as outras seguem em volta.
func _seat_angle(v: int) -> float:
	return PI / 2 + TAU * v / SEATS


func _ellipse_point(angle: float, extra: float) -> Vector3:
	return Vector3(cos(angle) * (TABLE_A + extra), 0, sin(angle) * (TABLE_B + extra))


# ---------------------------------------------------------------- construção

## O 3D fica dentro de um SubViewport desenhado em resolução menor (pixels grandes, estilo PS1/N64).
func _build_view() -> void:
	view3d = SubViewportContainer.new()
	view3d.stretch = false   # o tamanho é ajustado em _fit_view (resolução real do monitor)
	view3d.mouse_filter = Control.MOUSE_FILTER_IGNORE
	view3d.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR
	add_child(view3d)
	var vp := SubViewport.new()
	vp.msaa_3d = Viewport.MSAA_4X   # bordas lisas: só low poly, sem filtro PS1
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA
	view3d.add_child(vp)
	world = Node3D.new()
	vp.add_child(world)



func _apply_retro() -> void:
	_fit_view()


## O 3D é desenhado na resolução REAL da janela (dividida pelo "pixelado retrô", se ligado).
func _fit_view() -> void:
	var shrink := 1   # resolução cheia (filtro retrô removido)
	var k: float = get_viewport().get_final_transform().get_scale().x
	if k <= 0.0:
		k = 1.0
	var vp: SubViewport = view3d.get_child(0)
	var px: Vector2 = get_viewport_rect().size * k
	vp.size = Vector2i(maxi(1, int(px.x / shrink)), maxi(1, int(px.y / shrink)))
	view3d.position = Vector2.ZERO
	view3d.size = Vector2(vp.size)
	view3d.scale = Vector2.ONE * (float(shrink) / k)


func _mat(color: Color, rough := 0.9) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.roughness = rough
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	return m


func _mesh(mesh: Mesh, color: Color, pos: Vector3, parent: Node = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _mat(color)
	mi.position = pos
	mi.layers = _layer
	(parent if parent != null else world).add_child(mi)
	return mi


func _box(size: Vector3, color: Color, pos: Vector3, parent: Node = null) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = size
	return _mesh(b, color, pos, parent)


func _flat_label(text: String, pixel: float, color: Color) -> Label3D:
	var l := Label3D.new()
	l.text = text
	l.font = font
	l.font_size = 64
	l.pixel_size = pixel
	l.outline_size = 0
	l.modulate = color
	l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	l.rotation_degrees = Vector3(-90, 0, 0)
	return l


func _limb(parent: Node3D, a: Vector3, b: Vector3, radius := 0.025, color := Color(0.9, 0.9, 0.9)) -> void:
	var cyl := CylinderMesh.new()
	cyl.top_radius = radius
	cyl.bottom_radius = radius
	cyl.height = a.distance_to(b)
	cyl.radial_segments = 6   # poucos polígonos, estilo retrô
	var mi := _mesh(cyl, color, Vector3.ZERO, parent)
	var y := (b - a).normalized()
	var x := y.cross(Vector3(0, 0, 1))
	if x.length() < 0.01:
		x = y.cross(Vector3(1, 0, 0))
	x = x.normalized()
	var z := x.cross(y)
	mi.transform = Transform3D(Basis(x, y, z), (a + b) / 2)


## Clima de bar escuro: tudo preto em volta, uma lâmpada forte sobre a mesa, névoa.
## Sala pronta (paredes, móveis, luz, jukebox): scripts/sala.gd.
func _build_room() -> void:
	Sala.build(world, {"jogo": "poker", "parede": Color(0.42, 0.12, 0.1), "tapete": "reto", "tapete_tam": Vector2(6.4, 5.2), "mesa_y": TABLE_Y,
		"juke": Vector3(-2.3, 0, -4.5), "juke_giro": 0.15, "cartaz_x": 0.6})


func _build_table() -> void:
	var rail := CylinderMesh.new()
	rail.top_radius = 1.0
	rail.bottom_radius = 1.0
	rail.height = 0.08
	rail.radial_segments = 32
	var r := _mesh(rail, Color(0.12, 0.07, 0.04), Vector3(0, TABLE_Y - 0.06, 0))
	r.scale = Vector3(TABLE_A + 0.18, 1, TABLE_B + 0.18)
	r.material_override = Moveis.Mat.wood(Color(0.3, 0.12, 0.05))
	var felt := CylinderMesh.new()
	felt.top_radius = 1.0
	felt.bottom_radius = 1.0
	felt.height = 0.02
	felt.radial_segments = 32
	var f := _mesh(felt, Settings.FELT_COLORS[Settings.felt_color], Vector3(0, TABLE_Y - 0.01, 0))
	f.material_override = Moveis.Mat.felt(Settings.FELT_COLORS[Settings.felt_color])
	felt_mesh = f
	f.scale = Vector3(TABLE_A, 1, TABLE_B)
	var pad := TorusMesh.new()
	pad.inner_radius = 0.93
	pad.outer_radius = 1.07
	pad.rings = 32
	pad.ring_segments = 8
	var p := _mesh(pad, Color(0.05, 0.05, 0.05), Vector3(0, TABLE_Y, 0))
	p.scale = Vector3(TABLE_A + 0.1, 0.35, TABLE_B + 0.1)
	Moveis.leather(p, Color(0.08, 0.05, 0.04))
	var line := TorusMesh.new()
	line.inner_radius = 0.985
	line.outer_radius = 1.0
	line.rings = 48
	var l := _mesh(line, Color(0.95, 0.85, 0.2), Vector3(0, TABLE_Y + 0.001, 0))
	l.scale = Vector3(TABLE_A * 0.62, 0.05, TABLE_B * 0.55)
	if not Moveis.pedestal(world, TABLE_Y - 0.06, 1.0):   # pé torneado do Blender
		var leg := CylinderMesh.new()
		leg.top_radius = 0.15
		leg.bottom_radius = 0.35
		leg.height = TABLE_Y - 0.06
		_mesh(leg, Color(0.1, 0.06, 0.04), Vector3(0, (TABLE_Y - 0.06) / 2, 0))


func _build_deck_pile() -> void:
	var pile := _make_card("", false)
	pile.scale = Vector3(1, 6, 1)
	pile.position = DECK_POS - Vector3(0, 0.008, 0)
	world.add_child(pile)


func _build_chair(seat: Node3D) -> void:
	if Moveis.chair(seat):   # cadeira estofada do Blender
		return
	var black := Color(0.06, 0.06, 0.06)
	_box(Vector3(0.45, 0.06, 0.45), black, Vector3(0, 0.45, 0), seat)
	_box(Vector3(0.45, 0.6, 0.06), black, Vector3(0, 0.78, 0.22), seat)
	_limb(seat, Vector3(0, 0, 0), Vector3(0, 0.42, 0), 0.03, black)


## Boneco cartoon sentado, olhando para a mesa (frente = -Z local).
func _build_stickman(v: int, s: Node3D) -> void:
	_set_look(v, "human")
	if v == 0:   # a sua câmera fica num pivô fixo (não balança com a respiração do boneco)
		var pivot := Node3D.new()
		pivot.position = Vector3(0, 1.07, 0)
		seat_nodes[v].add_child(pivot)
		head_pivots[0] = pivot
	var vp: Node3D = preload("res://scripts/voice_out.gd").new()
	vp.position = Vector3(0, 1.3, -0.1)
	seat_nodes[v].add_child(vp)
	voices.append(vp)
	if v != 0:
		var tag := Label3D.new()
		tag.font = font
		tag.font_size = 64
		tag.pixel_size = 0.0012
		tag.outline_size = 16
		tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		tag.no_depth_test = true
		tag.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		# nas pontas da mesa o nome fica na frente do boneco (senão sai da tela)
		tag.position = Vector3(0, 1.82, 0) if v in [3, 4, 5] else Vector3(0, 1.05, -0.6)
		seat_nodes[v].add_child(tag)
		name_tags[v] = tag
		tag.add_to_group("rotulo")
		tag.add_to_group("nomes")


## Troca o boneco da posição visual "v" (bicho do clube ou humano). Devolve true se trocou.
func _set_look(v: int, id: String) -> bool:
	var old: Node3D = toons[v]
	if old != null and str(old.get_meta("key", "")) == id:
		return false
	if old != null:
		old.queue_free()
	var t := Toon.new()
	t.setup(Chars.by_id(id), OWN_BODY_LAYER if v == 0 else 1)
	t.mesa = {"y": TABLE_Y, "a": TABLE_A + 0.1, "b": TABLE_B + 0.1, "dentro": 0.11, "fora": 0.11, "topo": 0.025}
	t.auto_olhos = v == 0   # na 1ª pessoa vejo meu corpo e minhas mãos
	t.set_meta("key", id)
	body_nodes[v].add_child(t)
	toons[v] = t
	if v != 0:
		head_pivots[v] = t.head
	face_quads[v] = t.face_quad
	return true

## Rosto de cada cadeira: o seu desenho, o dos amigos (recebido pela rede) ou o padrão dos bots.
func _apply_faces() -> void:
	for seat in SEATS:
		if face_quads[_v(seat)] != null:   # (bicho do clube não tem rosto desenhado)
			face_quads[_v(seat)].material_override = Settings.rosto_mat(null if seat == my_seat else faces.get(seat, PackedByteArray()))


func _sphere(radius: float) -> SphereMesh:
	var sp := SphereMesh.new()
	sp.radius = radius
	sp.height = radius * 2
	return sp


func _build_camera() -> void:
	camera = Camera3D.new()
	camera.fov = 72
	camera.near = 0.02
	camera.position = Vector3(0, 0.36, 0.22)   # logo acima da cabeça do seu boneco: enxerga a mesa toda
	camera.cull_mask = 0xFFFFF & ~OWN_BODY_LAYER
	head_pivots[0].add_child(camera)
	camera.current = true
	olhar = Olhar.novo(self, camera, head_pitch)
	orbit = preload("res://scripts/orbit_cam.gd").new()
	orbit.position = Vector3(0, TABLE_Y, 0)
	world.add_child(orbit)
	_apply_faces()


func _set_layer(n: Node, layer: int) -> void:
	if n is VisualInstance3D:
		(n as VisualInstance3D).layers = layer
	for c in n.get_children():
		_set_layer(c, layer)


## V: alterna entre os olhos do boneco e a câmera em terceira pessoa (gira em volta da mesa).
func _toggle_view() -> void:
	if third_person and orbit.passa():   # em volta da mesa → livre → olhos do boneco
		return
	third_person = not third_person
	if third_person:
		orbit.camera.current = true
	else:
		camera.current = true
	btn_cam.icon = UITheme.icone("record" if third_person else "eye")


func _cam() -> Camera3D:
	return orbit.camera if third_person else camera


func _build_hud() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)

	# --- topo, no meio: RODADA 01 e a rua/blinds embaixo
	var top := VBoxContainer.new()
	top.set_anchors_preset(Control.PRESET_TOP_LEFT)
	top.position = Vector2(18, 122)
	top.add_theme_constant_override("separation", -6)
	top.mouse_filter = Control.MOUSE_FILTER_IGNORE
	round_title = _hud_label(26)
	round_title.add_theme_font_override("font", UITheme.title_font())
	round_title.add_theme_color_override("font_color", UITheme.GOLD)
	round_title.add_theme_constant_override("outline_size", 12)
	top.add_child(round_title)
	info_title = _hud_label(16)
	info_title.add_theme_color_override("font_color", Color(1, 1, 1, 0.8))
	top.add_child(info_title)

	# --- canto de cima à direita: botões do menu
	var right_col := HBoxContainer.new()
	right_col.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	right_col.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	right_col.position = Vector2(-14, 86)
	right_col.add_theme_constant_override("separation", 6)
	layer.add_child(right_col)
	btn_open_room = UITheme.botao_icone("users-three", "Abrir sala para os amigos", _open_room)
	btn_open_room.visible = Net.mode == Net.Mode.SOLO
	btn_copy_ip = UITheme.botao_icone("plug", "Copiar IP", func(): pass)
	btn_copy_ip.visible = false
	btn_add_bot = UITheme.botao_icone("smiley", "Chamar mais um bicho", func():
		_add_bot()
		_after_change())
	btn_add_bot.visible = false
	btn_cam = UITheme.botao_icone("eye", "Trocar a câmera: olhos, em volta da mesa e livre (V)", _toggle_view)
	log_btn = UITheme.botao_icone("info", "", func(): pass)
	for b in [btn_open_room, btn_copy_ip, btn_add_bot, UITheme.botao_icone("cards", "Combinações do poker (H)", _toggle_cheat), log_btn, btn_cam,
			preload("res://scripts/gestos_mesa.gd").botao(), Viva.botao(), UITheme.botao_icone("gear", "Opções (Esc)", func(): options.visible = not options.visible), UITheme.botao_icone("sign-out", "Sair da mesa", _leave_to_menu)]:
		right_col.add_child(b)

	# --- lado direito, acima das jogadas: o que aconteceu (últimas jogadas)
	log_label = _hud_label(14)
	log_label.modulate = Color(1, 1, 1, 0.85)
	log_box = Hud.ao_passar(layer, log_btn, [top, log_label], 130)

	lobby_label = _hud_label(20)
	lobby_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	lobby_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	lobby_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	lobby_label.position.y = 230
	lobby_label.add_theme_color_override("font_color", UITheme.GOLD)
	layer.add_child(lobby_label)

	# --- faixa de cima: cada jogador com nome, jogada e stack (substitui os nomes 3D)
	player_bar = HBoxContainer.new()
	player_bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	player_bar.offset_top = 4
	player_bar.offset_left = 10
	player_bar.offset_right = -10
	player_bar.alignment = BoxContainer.ALIGNMENT_CENTER
	player_bar.add_theme_constant_override("separation", 4)
	player_bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var shade := TextureRect.new()   # sombra escura atrás da faixa (texto sempre legível)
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
	layer.move_child(shade, 0)
	layer.add_child(player_bar)
	layer.move_child(player_bar, 1)
	for side in [0, 1]:   # arabescos nos cantos (desenhados com texto)
		var orn := Label.new()
		orn.text = "❧" if side == 0 else "☙"
		orn.add_theme_font_size_override("font_size", 46)
		orn.add_theme_color_override("font_color", Color(0.95, 0.88, 0.72))
		orn.set_anchors_preset(Control.PRESET_TOP_LEFT if side == 0 else Control.PRESET_TOP_RIGHT)
		orn.position = Vector2(10, 4) if side == 0 else Vector2(-56, 4)
		orn.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(orn)

	# --- faixa de baixo: madeira fina com o POT; board e suas cartas saem por cima dela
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
	var inner := Panel.new()   # filete claro por dentro (moldura)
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
	info_pot = _hud_label(34)
	info_pot.add_theme_font_override("font", UITheme.title_font())
	info_pot.add_theme_color_override("font_color", Color(1, 0.97, 0.9))
	info_pot.add_theme_constant_override("outline_size", 8)
	var pot_box := HBoxContainer.new()
	pot_box.position = Vector2(34, 8)
	pot_box.alignment = BoxContainer.ALIGNMENT_CENTER
	pot_box.add_theme_constant_override("separation", 14)
	ribbon.add_child(pot_box)
	pot_box.add_child(info_pot)
	info_stack = _hud_label(15)
	info_stack.modulate = Color(1, 1, 1, 0.8)
	pot_box.add_child(info_stack)

	var board_row := Control.new()
	board_row.set_anchors_preset(Control.PRESET_BOTTOM_LEFT)
	board_row.position = Vector2(400, -RIBBON_H - 92)
	board_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(board_row)
	for k in 5:
		var sl := _card_slot()
		sl.custom_minimum_size = BOARD_UI
		sl.size = BOARD_UI
		sl.position = Vector2(k * (BOARD_UI.x + 6), 0)
		sl.rotation = deg_to_rad([-1.5, 0.8, -0.6, 1.2, -1.0][k])
		board_row.add_child(sl)
		tray_board.append(sl)

	var hole_row := Control.new()
	hole_row.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	hole_row.position = Vector2(-2 * HOLE_UI.x - 40, -HOLE_UI.y + 30)
	hole_row.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(hole_row)
	for j in 2:
		var sl := _card_slot()
		sl.custom_minimum_size = HOLE_UI
		sl.size = HOLE_UI
		sl.position = Vector2(j * (HOLE_UI.x - 8), -6 if j == 1 else 4)
		sl.rotation = deg_to_rad(-5.0 if j == 0 else 4.0)
		hole_row.add_child(sl)
		tray_hand.append(sl)
	hand_name = _hud_label(18)
	hand_name.add_theme_color_override("font_color", UITheme.GOLD)
	hand_name.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	hand_name.position = Vector2(0, -30)
	hand_name.size = Vector2(2 * HOLE_UI.x, 26)
	hole_row.add_child(hand_name)

	# jogadas: acima das suas cartas, no lado direito
	var act := VBoxContainer.new()
	act.set_anchors_preset(Control.PRESET_BOTTOM_RIGHT)
	act.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	act.grow_vertical = Control.GROW_DIRECTION_BEGIN
	act.position = Vector2(-16, -HOLE_UI.y - 26)
	act.custom_minimum_size = Vector2(470, 0)
	act.alignment = BoxContainer.ALIGNMENT_END
	act.add_theme_constant_override("separation", 6)
	layer.add_child(act)
	status_label = _hud_label(22)
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	act.add_child(status_label)
	raise_row = HBoxContainer.new()
	raise_row.add_theme_constant_override("separation", 8)
	act.add_child(raise_row)
	raise_row.add_child(_small_button("½ Pot", func(): _raise_to_pot(0.5)))
	raise_row.add_child(_small_button("Pot", func(): _raise_to_pot(1.0)))
	raise_slider = HSlider.new()
	raise_slider.custom_minimum_size = Vector2(150, 30)
	raise_slider.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	raise_slider.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	raise_slider.value_changed.connect(func(_v): _update_buttons())
	var track := StyleBoxFlat.new()
	track.bg_color = Color(1, 1, 1, 0.18)
	track.set_corner_radius_all(5)
	track.content_margin_top = 5
	track.content_margin_bottom = 5
	var fill: StyleBoxFlat = track.duplicate()
	fill.bg_color = UITheme.GOLD
	raise_slider.add_theme_stylebox_override("slider", track)
	raise_slider.add_theme_stylebox_override("grabber_area", fill)
	raise_slider.add_theme_stylebox_override("grabber_area_highlight", fill)
	raise_row.add_child(raise_slider)
	raise_value = _hud_label(16)
	raise_value.custom_minimum_size = Vector2(130, 0)
	raise_row.add_child(raise_value)

	var bar := HBoxContainer.new()
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.add_theme_constant_override("separation", 8)
	act.add_child(bar)
	btn_fold = _action_button("Fold (F)", func(): _human("fold"))
	btn_call = _action_button("Call (C)", func():
		_human("check" if state.legal.get("check", false) else "call"))
	btn_raise = _action_button("Raise (R)", func(): _human("raise", int(raise_slider.value)))
	btn_allin = _action_button("All-in (A)", func(): _human("allin"))
	btn_next = _action_button("Próxima mão ▶", func(): new_hand())
	btn_next.custom_minimum_size = Vector2(220, 46)
	for c in [btn_fold, btn_call, btn_raise, btn_allin, btn_next]:
		bar.add_child(c)

	_color_button(btn_fold, Color(0.32, 0.3, 0.34))
	_color_button(btn_call, UITheme.BLUE)
	_color_button(btn_raise, UITheme.GREEN)
	_color_button(btn_allin, UITheme.RED)
	_color_button(btn_next, Color(0.85, 0.55, 0.1))

	# faixa grande de quem ganhou a mão
	banner = Label.new()
	banner.add_theme_font_override("font", UITheme.title_font())
	banner.add_theme_font_size_override("font_size", 44)
	banner.add_theme_color_override("font_color", UITheme.GOLD)
	banner.add_theme_color_override("font_outline_color", Color.BLACK)
	banner.add_theme_constant_override("outline_size", 14)
	banner.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	banner.set_anchors_preset(Control.PRESET_CENTER)
	banner.grow_horizontal = Control.GROW_DIRECTION_BOTH
	banner.grow_vertical = Control.GROW_DIRECTION_BOTH
	banner.position.y -= 150
	banner.visible = false
	layer.add_child(banner)

	# relógio da vez (só com amigos)
	timer_label = _hud_label(26)
	timer_label.set_anchors_preset(Control.PRESET_CENTER_TOP)
	timer_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	timer_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	timer_label.position.y = 180
	layer.add_child(timer_label)

	sfx_player = AudioStreamPlayer.new()
	sfx_player.bus = "SFX"
	sfx_player.max_polyphony = 4
	sfx_player.volume_db = -7.0
	add_child(sfx_player)
	sounds = {"card": Sfx.card(), "chip": Sfx.chip(), "turn": Sfx.turn(), "win": Sfx.win(), "tick": Sfx.tick(),
		"chips": Sfx.chips(), "rake": Sfx.chips_rake(), "fold": Sfx.card_away(), "shuffle": Sfx.shuffle()}

	_build_bubbles(layer)
	options = OptionsMenu.new()
	options.visible = false
	layer.add_child(options)


func _hud_box(bg: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = Color(1, 1, 1, 0.08)
	s.set_border_width_all(1)
	s.set_corner_radius_all(10)
	s.content_margin_left = 14
	s.content_margin_right = 14
	s.content_margin_top = 8
	s.content_margin_bottom = 8
	return s


func _tray_section(parent: Control, title: String) -> VBoxContainer:
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 4)
	parent.add_child(box)
	var l := _hud_label(13)
	l.text = title
	l.add_theme_color_override("font_color", UITheme.MUTED)
	box.add_child(l)
	return box


func _card_slot() -> Panel:
	var p := Panel.new()
	p.custom_minimum_size = CARD_UI
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0, 0, 0, 0)   # sem borda: só a carta aparece
	p.add_theme_stylebox_override("panel", sb)
	var tr := TextureRect.new()
	tr.set_anchors_preset(Control.PRESET_FULL_RECT)
	tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	tr.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	p.add_child(tr)
	var l := Label.new()
	l.set_anchors_preset(Control.PRESET_FULL_RECT)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", 34)
	p.add_child(l)
	return p


func _small_button(text: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 32)
	b.add_theme_font_size_override("font_size", 14)
	b.pressed.connect(on_press)
	_color_button(b, Color(0.22, 0.2, 0.24), 3)
	return b


## Botão colorido com "sombra dura" embaixo (estilo cartinha de jogo).
func _color_button(b: Button, c: Color, depth := 5) -> void:
	b.add_theme_stylebox_override("normal", UITheme._box(c, c.darkened(0.55), 10, 8, depth))
	b.add_theme_stylebox_override("hover", UITheme._box(c.lightened(0.15), c.darkened(0.55), 10, 8, depth))
	b.add_theme_stylebox_override("pressed", UITheme._box(c.darkened(0.15), c.darkened(0.55), 10, 8, 1))
	b.add_theme_stylebox_override("disabled", UITheme._box(c.darkened(0.6), c.darkened(0.7), 10, 8, depth))
	b.add_theme_color_override("font_color", Color.WHITE)
	b.add_theme_color_override("font_hover_color", Color.WHITE)


func _hud_label(size: int) -> Label:
	var l := Label.new()
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	return l


func _action_button(text: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(110, 46)
	b.pressed.connect(on_press)
	UITheme.add_juice(b)
	return b


## Carta: caixa fina com duas faces. Em cima a frente (se conhecida) ou o verso; embaixo o verso.
func _make_card(code: String, face: bool) -> Node3D:
	var skin: int = Settings.card_skin
	var black_skin := skin == CardArt.BLACK_SKIN
	var root := Node3D.new()
	var edge := Color(0.05, 0.05, 0.06) if black_skin else Color(0.96, 0.94, 0.9)
	var back_tex := CardArt.back_texture(skin, Settings.back_color)
	var face_tex: Texture2D = CardArt.face_texture(skin, code) if face and code != "" else null
	var mi := Carta3D.nova(Vector2(CARD_SIZE.x, CARD_SIZE.z), face_tex if face else back_tex, back_tex, edge)
	mi.rotation.x = -PI / 2
	mi.position.y = 0.002
	root.add_child(mi)
	if face and code != "" and face_tex == null:
		var ink: Color
		if black_skin:
			ink = CardArt.NEON if Cards.is_red(code) else Color(0.92, 0.94, 1.0)
		else:
			ink = Color(0.75, 0.1, 0.1) if Cards.is_red(code) else Color(0.08, 0.08, 0.08)
		var label := _flat_label(Cards.short_label(code), 0.0007, ink)
		label.position = Vector3(0, CARD_SIZE.y / 2 + 0.001, 0)
		root.add_child(label)
	return root


# ---------------------------------------------------------------- sons, relógio e vitória

func _play(name: String) -> void:
	if sfx_player == null or not sounds.has(name):
		return
	var now := Time.get_ticks_msec()
	if now - int(_last_sfx.get(name, -9999)) < 90:   # mesmo som em rajada: toca uma vez só
		return
	_last_sfx[name] = now
	sfx_player.stream = sounds[name]
	sfx_player.play()


## Compara o estado novo com o anterior e toca sons / mostra a faixa de vitória.
func _on_state_events() -> void:
	var bets := 0
	for p in state.players:
		bets += int(p.total)
	var fora := 0
	for p in state.players:
		if p.get("folded", false):
			fora += 1
	if state.hand_number != _prev_hand and state.hand_number > 0:
		_play("shuffle")
	elif fora > _prev_fora and not state.hand_over:
		_play("fold")
	elif bets > _prev_bets and not state.hand_over:
		_play("chips" if bets - _prev_bets >= 100 else "chip")
	_prev_hand = state.hand_number
	_prev_fora = fora
	_prev_bets = bets if not state.hand_over else 0
	if state.to_act == my_seat and _prev_to_act != my_seat and not state.hand_over:
		_play("turn")
	_prev_to_act = state.to_act
	if state.hand_over and not _prev_over and state.hand_number > 0:
		Net.after(self, AUTO_NEXT - 3.4, _embaralha.bind(int(state.hand_number)))
		_show_banner()
	elif not state.hand_over:
		banner.visible = false
		if reveal_panel != null:
			reveal_panel.visible = false
	_prev_over = state.hand_over
	var key := "%d/%d/%d" % [state.hand_number, state.to_act, state.history.size()]
	if key != _turn_key:
		_turn_key = key
		_turn_started = Time.get_ticks_msec() / 1000.0
		_last_tick = -1


func _show_banner() -> void:
	var lines: Array[String] = []
	var i_won := false
	for r in state.results:
		var names: Array[String] = []
		for w in r.winners:
			names.append(state.players[w].name)
			if int(w) == my_seat:
				i_won = true
		var how: String = ("\n" + r.hand) if r.hand != "" else ""
		lines.append("%s ganhou %d%s" % [" e ".join(names), r.amount, how])
	if lines.is_empty():
		return
	banner.text = "\n".join(lines)
	banner.visible = true
	_show_winning_hand()
	banner.pivot_offset = banner.size / 2
	banner.scale = Vector2(0.3, 0.3)
	var tw := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(banner, "scale", Vector2.ONE, 0.35)
	if i_won:
		_play("win")
	else:
		_play("rake")


const CHEAT := [
	["Royal Flush", "10 J Q K A do mesmo naipe", ["Th", "Jh", "Qh", "Kh", "Ah"]],
	["Straight Flush", "5 em sequência, mesmo naipe", ["3s", "4s", "5s", "6s", "7s"]],
	["Four of a Kind", "4 cartas iguais", ["7c", "7d", "7h", "7s", "Kd"]],
	["Full House", "trinca + par", ["5d", "5h", "5s", "9c", "9d"]],
	["Flush", "5 do mesmo naipe", ["8d", "5d", "2d", "Kd", "Jd"]],
	["Straight", "5 em sequência", ["7s", "8d", "9h", "Td", "Jc"]],
	["Three of a Kind", "3 cartas iguais", ["8h", "8d", "8s", "Ac", "4d"]],
	["Two Pair", "dois pares", ["6h", "6d", "Qh", "Qs", "2c"]],
	["One Pair", "um par", ["Th", "Tc", "Ks", "7d", "3h"]],
	["High Card", "nada: vale a carta mais alta", ["Kh", "Jd", "9c", "4s", "2h"]],
]


## H: colinha com as combinações do poker (da melhor para a pior).
## Pílula branca com as 5 cartas (valor + naipe colorido), separadas por filetes.
func _cards_pill(five: Array) -> Control:
	var pill := PanelContainer.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.98, 0.96, 0.92)
	sb.border_color = Color(0.55, 0.45, 0.35)
	sb.set_border_width_all(2)
	sb.set_corner_radius_all(14)
	sb.content_margin_left = 8
	sb.content_margin_right = 8
	pill.add_theme_stylebox_override("panel", sb)
	pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 0)
	pill.add_child(row)
	for i in five.size():
		var c: String = five[i]
		if i > 0:
			var sep := ColorRect.new()
			sep.color = Color(0.75, 0.7, 0.62)
			sep.custom_minimum_size = Vector2(1, 0)
			row.add_child(sep)
		var l := Label.new()
		l.text = Cards.short_label(c)
		l.add_theme_font_override("font", font)
		l.add_theme_font_size_override("font_size", 17)
		l.add_theme_color_override("font_color", Color(0.75, 0.08, 0.12) if Cards.is_red(c) else Color(0.1, 0.1, 0.12))
		l.custom_minimum_size = Vector2(30, 0)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		row.add_child(l)
	return pill


func _pill_color(action: String) -> Color:
	var a := action.to_lower()
	if a.begins_with("fold") or a == "saiu":
		return Color(0.42, 0.16, 0.1)
	if a.contains("blind"):
		return Color(0.13, 0.42, 0.48)
	if a.begins_with("all-in"):
		return Color(0.7, 0.12, 0.12)
	if a.begins_with("raise") or a.begins_with("bet"):
		return Color(0.2, 0.5, 0.22)
	return Color(0.55, 0.38, 0.2)


## Faixa de cima: você primeiro, depois a mesa no sentido horário.
func _update_player_bar() -> void:
	if player_bar == null or state.is_empty():
		return
	for c in player_bar.get_children():
		c.queue_free()
	var board: Array = state.board
	var showdown: bool = state.street == Table.Street.SHOWDOWN
	for k in SEATS:
		var seat := (my_seat + k) % SEATS
		if kinds[seat] == "empty" and seat != my_seat:
			continue
		var p: Dictionary = state.players[seat]
		if p.name == "":
			continue
		var box := VBoxContainer.new()
		box.custom_minimum_size = Vector2(178, 0)
		box.add_theme_constant_override("separation", 1)
		box.mouse_filter = Control.MOUSE_FILTER_IGNORE
		player_bar.add_child(box)
		var nm := _hud_label(19)
		nm.text = p.name
		nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if seat == state.to_act and not state.hand_over:
			nm.add_theme_color_override("font_color", UITheme.GOLD)
		elif p.folded or not p.in_hand:
			nm.modulate = Color(1, 1, 1, 0.55)
		box.add_child(nm)
		var hole: Array = p.hole
		var act_text: String = "SAIU" if kinds[seat] == "gone" else str(p.last_action).to_upper()
		var hand_txt := ""
		if showdown and hole.size() == 2 and hole[0] != "" and not p.folded and board.size() + 2 >= 5:
			var five: Array = HE.best_five(hole + board)
			var labels: Array[String] = []
			for c in five:
				labels.append(Cards.short_label(c))
			act_text = ""
			box.add_child(_cards_pill(five))
			hand_txt = HE.name_of(HE.best_value(hole + board)).to_upper()
		if act_text != "" and act_text != "-":
			var pill := PanelContainer.new()
			var sb := StyleBoxFlat.new()
			sb.bg_color = _pill_color(act_text)
			if act_text.begins_with("FOLD") or act_text == "SAIU":
				sb.bg_color.a = 0.6
			sb.set_corner_radius_all(14)
			sb.content_margin_left = 22
			sb.content_margin_right = 22
			sb.content_margin_top = 1
			sb.content_margin_bottom = 2
			pill.add_theme_stylebox_override("panel", sb)
			pill.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
			var pl := _hud_label(17)
			pl.text = act_text
			if act_text.begins_with("FOLD") or act_text == "SAIU":
				pl.modulate = Color(1, 1, 1, 0.55)
			if hand_txt != "":
				pl.add_theme_color_override("font_color", Color(0.15, 0.1, 0.08))
				pl.add_theme_constant_override("outline_size", 0)
			pill.add_child(pl)
			box.add_child(pill)
		if hand_txt != "":
			var hn := _hud_label(17)
			hn.text = hand_txt
			hn.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			box.add_child(hn)
		var st := _hud_label(24)
		st.add_theme_font_override("font", UITheme.title_font())
		st.text = "%d" % p.stack
		st.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if p.folded or kinds[seat] == "gone":
			st.modulate = Color(1, 1, 1, 0.5)
			nm.modulate = Color(1, 1, 1, 0.5)
		box.add_child(st)


func _toggle_cheat() -> void:
	if cheat_panel == null:
		cheat_panel = PanelContainer.new()
		cheat_panel.add_theme_stylebox_override("panel", _hud_box(Color(0.04, 0.03, 0.05, 0.93)))
		cheat_panel.set_anchors_preset(Control.PRESET_CENTER_LEFT)
		cheat_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
		cheat_panel.position.x = 12
		cheat_panel.position.y -= 60
		cheat_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		banner.get_parent().add_child(cheat_panel)
		var box := VBoxContainer.new()
		box.add_theme_constant_override("separation", 2)
		cheat_panel.add_child(box)
		var head := _hud_label(16)
		head.text = "HAND RANKINGS  (H fecha)"
		head.add_theme_color_override("font_color", UITheme.GOLD)
		box.add_child(head)
		for i in CHEAT.size():
			var e: Array = CHEAT[i]
			var row := HBoxContainer.new()
			row.add_theme_constant_override("separation", 3)
			box.add_child(row)
			var n := _hud_label(14)
			n.text = "%d. %s" % [i + 1, e[0]]
			n.custom_minimum_size = Vector2(150, 0)
			row.add_child(n)
			for code in e[2]:
				var tr := TextureRect.new()
				tr.texture = CardArt.face_texture(Settings.card_skin, code)
				tr.custom_minimum_size = Vector2(22, 31)
				tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				row.add_child(tr)
			var d := _hud_label(12)
			d.text = "  " + e[1]
			d.modulate = Color(1, 1, 1, 0.7)
			row.add_child(d)
		cheat_panel.visible = false
	cheat_panel.visible = not cheat_panel.visible


func _show_winning_hand() -> void:
	if reveal_panel == null:
		reveal_panel = PanelContainer.new()
		reveal_panel.add_theme_stylebox_override("panel", _hud_box(Color(0.04, 0.03, 0.04, 0.9)))
		reveal_panel.set_anchors_preset(Control.PRESET_CENTER)
		reveal_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
		reveal_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
		reveal_panel.position.y += 10
		reveal_panel.mouse_filter = Control.MOUSE_FILTER_IGNORE
		banner.get_parent().add_child(reveal_panel)
	for c in reveal_panel.get_children():
		c.queue_free()
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 6)
	reveal_panel.add_child(box)
	var board: Array = state.board
	var shown := 0
	for r in state.results:
		for w in r.winners:
			var hole: Array = state.players[w].hole
			var title := _hud_label(17)
			title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			box.add_child(title)
			if hole.size() < 2 or hole[0] == "":
				title.text = "%s levou sem mostrar (todos deram fold)" % state.players[w].name
				continue
			title.text = "%s  •  %s" % [state.players[w].name, r.hand]
			var used: Array = HE.best_five(hole + board) if board.size() + hole.size() >= 5 else []
			var row := HBoxContainer.new()
			row.alignment = BoxContainer.ALIGNMENT_CENTER
			row.add_theme_constant_override("separation", 4)
			box.add_child(row)
			for k in hole.size() + board.size():
				var code: String = hole[k] if k < hole.size() else board[k - hole.size()]
				if k == hole.size():
					var gap := Control.new()
					gap.custom_minimum_size = Vector2(14, 0)
					row.add_child(gap)
				var tr := TextureRect.new()
				tr.texture = CardArt.face_texture(Settings.card_skin, code)
				tr.custom_minimum_size = Vector2(56, 79)
				tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
				tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
				tr.modulate = Color.WHITE if used.has(code) else Color(0.4, 0.4, 0.4)
				if used.has(code):
					tr.position.y -= 6
				row.add_child(tr)
			shown += 1
		if shown >= 2:
			break
	reveal_panel.visible = true


## Relógio: só com amigos. Mostra o tempo de quem está jogando; o host faz a jogada automática.
func _tick_turn_timer() -> void:
	if timer_label == null:
		return
	if Net.mode == Net.Mode.SOLO or state.is_empty() or state.hand_over or state.to_act < 0 or kinds[state.to_act] == "bot":
		timer_label.text = ""
		return
	var left := TURN_TIME - (Time.get_ticks_msec() / 1000.0 - _turn_started)
	var secs := int(ceil(max(left, 0.0)))
	var who: String = "Sua vez" if state.to_act == my_seat else state.players[state.to_act].name
	timer_label.text = "%s — %ds" % [who, secs]
	timer_label.modulate = Color(1, 0.35, 0.3) if secs <= 10 else Color.WHITE
	if state.to_act == my_seat and secs <= 5 and secs != _last_tick:
		_last_tick = secs
		_play("tick")
	if Net.is_host() and left <= 0.0 and table != null and not table.hand_over:
		var i: int = table.to_act
		var la: Dictionary = table.legal_actions(i)
		table.act(i, "check" if la.check else "fold")
		_after_action(i, "check" if la.check else "fold")
		table.history.append("%s demorou demais" % table.players[i].name)
		_after_change()

## Boca de cada boneco: abre conforme o microfone (o seu local, os dos amigos pela rede).
func _update_mouths(delta: float) -> void:
	for seat in SEATS:
		var level := 0.0
		if seat == my_seat:
			level = Settings.mic_level
		else:
			level = voices[_v(seat)].level
			if heads.has(seat) and heads[seat].size() > 2:
				level = maxf(level, float(heads[seat][2]))
		var t: Node3D = toons[_v(seat)]
		if t != null:
			t.mic_level = level

# ---------------------------------------------------------------- chat de voz

## Sua voz: cliente manda para o host; o host manda direto para todos.
func _on_my_voice(data: PackedByteArray) -> void:
	if Net.is_client():
		Net.send_voice(data)
	elif Net.is_host():
		Net.broadcast_voice(my_seat, data, 0)


## Toca a voz de alguém saindo da cabeça do boneco dele (som 3D: vem do lado certo da mesa).
func _play_voice(seat: int, data: PackedByteArray) -> void:
	if seat == my_seat or seat < 0 or seat >= SEATS or state.is_empty():
		return
	voices[_v(seat)].push(data, Settings.player_volume(str(state.players[seat].name)))



## Painel (Tab): volume e mudo de cada jogador — fica salvo só no SEU PC.
func _toggle_players_panel() -> void:
	if players_panel != null:
		players_panel.queue_free()
		players_panel = null
		return
	players_panel = PanelContainer.new()
	players_panel.set_anchors_preset(Control.PRESET_CENTER)
	players_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	players_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	players_panel.custom_minimum_size = Vector2(460, 0)
	options.get_parent().add_child(players_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 8)
	players_panel.add_child(box)
	var title := Label.new()
	title.text = "Jogadores — volume da voz (só para você)"
	title.add_theme_color_override("font_color", UITheme.GOLD)
	box.add_child(title)
	var any := false
	for seat in SEATS:
		if seat == my_seat or state.is_empty() or (kinds[seat] != "peer" and kinds[seat] != "you"):
			continue
		any = true
		var pname := str(state.players[seat].name)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 8)
		box.add_child(row)
		var l := Label.new()
		l.text = pname
		l.custom_minimum_size = Vector2(130, 0)
		row.add_child(l)
		var s := HSlider.new()
		s.min_value = 0
		s.max_value = 200
		s.value = float(Settings.player_volumes.get(pname, 1.0)) * 100
		s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		s.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		row.add_child(s)
		var pct := Label.new()
		pct.custom_minimum_size = Vector2(52, 0)
		pct.text = "%d%%" % int(s.value)
		row.add_child(pct)
		s.value_changed.connect(func(v):
			pct.text = "%d%%" % int(v)
			Settings.player_volumes[pname] = v / 100.0
			Settings.save_settings())
		var mute := CheckBox.new()
		mute.text = "Mudo"
		mute.button_pressed = Settings.player_muted.get(pname, false)
		mute.toggled.connect(func(on):
			Settings.player_muted[pname] = on
			Settings.save_settings())
		row.add_child(mute)
	if not any:
		var l := Label.new()
		l.text = "Nenhum amigo na mesa ainda (bots não falam)."
		l.add_theme_color_override("font_color", UITheme.MUTED)
		box.add_child(l)
	var close := Button.new()
	close.text = "Fechar (Tab)"
	close.pressed.connect(_toggle_players_panel)
	box.add_child(close)

# ---------------------------------------------------------------- bichos do clube: falas e reações

const SAY_CHANCE := {"allin": 0.9, "raise": 0.5, "fold": 0.3, "call": 0.2, "check": 0.12}

var bubbles: Array = []       # por posição visual: balão de fala (2D)
var _bubble_until: Array = []
var _blip_player: AudioStreamPlayer
var _next_talk := 0.0
var _last_sfx := {}
var _toon_hand := -1
var _idle_said := ""


func _talk_mult() -> float:
	return [0.0, 0.35, 0.7][clampi(Settings.talk_level, 0, 2)]


func _build_bubbles(layer: CanvasLayer) -> void:
	_blip_player = AudioStreamPlayer.new()
	_blip_player.bus = "SFX"
	_blip_player.max_polyphony = 4
	add_child(_blip_player)
	for v in SEATS:
		var p := PanelContainer.new()
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(1, 0.98, 0.92)
		sb.border_color = Color(0.08, 0.06, 0.06)
		sb.set_border_width_all(3)
		sb.set_corner_radius_all(14)
		sb.content_margin_left = 12
		sb.content_margin_right = 12
		sb.content_margin_top = 6
		sb.content_margin_bottom = 8
		p.add_theme_stylebox_override("panel", sb)
		var l := Label.new()
		l.add_theme_font_override("font", font)
		l.add_theme_font_size_override("font_size", 17)
		l.add_theme_color_override("font_color", Color(0.1, 0.07, 0.07))
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		p.add_child(l)
		p.visible = false
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(p)
		bubbles.append(p)
		_bubble_until.append(0.0)


## Posiciona os balões em cima da cabeça de quem fala.
func _update_bubbles() -> void:
	var now := Time.get_ticks_msec() / 1000.0
	for v in bubbles.size():
		var p: PanelContainer = bubbles[v]
		if not p.visible:
			continue
		if now > _bubble_until[v] or toons[v] == null:
			p.visible = false
			continue
		var head_pos: Vector3 = toons[v].head.global_position + Vector3(0, 0.42, 0)
		if _cam().is_position_behind(head_pos):
			p.modulate.a = 0.0
			continue
		p.modulate.a = 1.0
		var sp: Vector2 = _cam().unproject_position(head_pos) * view3d.scale.x
		var vr := get_viewport_rect().size
		p.position = Vector2(clampf(sp.x - p.size.x / 2, 8, vr.x - p.size.x - 8), clampf(sp.y - p.size.y, 8, vr.y - TRAY_H - p.size.y))


## Mostra uma reação/fala (todo mundo chama isto; o host também manda para os amigos).
func _toon_event(seat: int, kind: String, text: String) -> void:
	if seat < 0 or seat >= SEATS:
		return
	var v := _v(seat)
	var t: Node3D = toons[v]
	if t == null:
		return
	if kind != "":
		t.react(kind)
	if text == "" or v >= bubbles.size():
		return
	var p: PanelContainer = bubbles[v]
	var l: Label = p.get_child(0)
	l.text = _wrap(preload("res://scripts/idioma.gd").t(text), 26)
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	p.size = Vector2.ZERO
	p.reset_size()
	p.visible = true
	var secs := clampf(1.6 + text.length() * 0.055, 2.0, 4.5)
	_bubble_until[v] = Time.get_ticks_msec() / 1000.0 + secs
	p.pivot_offset = Vector2(p.size.x / 2, p.size.y)
	p.scale = Vector2(0.3, 0.3)
	create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(p, "scale", Vector2.ONE, 0.22)
	var syll := clampi(text.length() / 4, 2, 10)
	t.talk(syll * 0.11)
	var pitch: float = Chars.by_id(str(looks[seat])).get("pitch", 1.0)
	Fala.speak(self, text, pitch, syll * 0.11, str(looks[seat]), t)


## Host/solo: decide a fala (pela "conversa dos bichos") e manda para todos.
func _toon(seat: int, kind: String, event: String, chance := 1.0) -> void:
	if table == null or kinds[seat] != "bot":
		return
	var text := ""
	var now := Time.get_ticks_msec() / 1000.0
	if event != "" and now >= _next_talk and randf() < chance * _talk_mult():
		text = Chars.line(str(looks[seat]), event)
		_next_talk = now + randf_range(2.5, 4.5)   # não deixa os bichos falarem um em cima do outro
	if kind == "" and text == "":
		return
	_toon_event(seat, kind, text)
	Net.broadcast_toon(seat, kind, text)
	BichoFalaMesa.plateia(self, seat, kind, kinds, func(quem: int, r: String):
		if kinds[quem] == "bot":
			_toon_event(quem, r, "")
			Net.broadcast_toon(quem, r, ""))


func _random_bot(except_seat := -1) -> int:
	var opts: Array = []
	for i in SEATS:
		if kinds[i] == "bot" and i != except_seat and table.players[i].stack > 0:
			opts.append(i)
	return -1 if opts.is_empty() else int(opts[randi() % opts.size()])


## Depois de qualquer jogada (bot, você, amigo): reações dos bichos.
func _after_action(seat: int, action: String) -> void:
	if table == null:
		return
	var p: Dictionary = table.players[seat]
	var kind := action
	if action != "fold" and p.stack == 0:
		kind = "allin"
	if kinds[seat] == "bot":
		_toon(seat, kind, kind, SAY_CHANCE.get(kind, 0.2))
	elif kind == "raise" or kind == "allin":
		var b := _random_bot()
		if b != -1:
			_toon(b, "", "taunt", 0.5)
	if kind == "allin":   # todo mundo leva um susto
		var talker := _random_bot(seat)
		for i in SEATS:
			if kinds[i] == "bot" and i != seat and not table.players[i].folded:
				_toon(i, "shock", "shock" if i == talker else "", 0.6)


## Fim da mão: quem ganhou comemora, quem perdeu muito solta fumaça, quem quebrou vê estrelas.
func _toon_hand_end() -> void:
	if table == null or _toon_hand == table.hand_number:
		return
	_toon_hand = table.hand_number
	var winners := {}
	for r in table.results:
		for w in r.winners:
			winners[int(w)] = true
	bot.hand_finished(table, winners)   # humor dos bichos muda com fichas e sequência
	for i in SEATS:
		if kinds[i] != "bot":
			continue
		var p: Dictionary = table.players[i]
		if winners.has(i):
			_toon(i, "win", "win", 0.8)
		elif p.stack == 0:
			_toon(i, "bust", "bust", 1.0)
			if tournament and winners.has(my_seat):
				_win_item(i)
		elif not p.folded and int(p.total) >= 60:
			_toon(i, "lose", "lose", 0.6)
	if tournament and not tournament_over:
		var alive := 0
		for i in SEATS:
			if kinds[i] == "bot" and table.players[i].stack > 0:
				alive += 1
		if table.players[my_seat].stack == 0:
			tournament_over = true
			Net.after(self, 3.0, func(): _end_tournament(false))
		elif alive == 0:
			tournament_over = true
			Net.after(self, 3.5, func(): _end_tournament(true))


## Cumprimentos no começo e conversa fiada enquanto você pensa.
func _toon_greet() -> void:
	var said := 0
	for i in SEATS:
		if kinds[i] == "bot" and said < 2 and randf() < 0.6:
			said += 1
			var seat := i
			Net.after(self, 0.8 + said * 1.6, func(): _toon(seat, "", "greet", 1.0))


func _toon_idle() -> void:
	if table == null or state.is_empty() or state.hand_over or state.to_act != my_seat:
		return
	var key := "%d/%d" % [state.hand_number, state.history.size()]
	if key == _idle_said or Time.get_ticks_msec() / 1000.0 - _turn_started < 9.0:
		return
	_idle_said = key
	var b := _random_bot()
	if b != -1:
		_toon(b, "think", "idle", 0.7)

## Quebra o texto em linhas de até "n" letras (sem cortar palavras).
func _wrap(text: String, n: int) -> String:
	var lines: Array[String] = []
	var cur := ""
	for w in text.split(" "):
		if cur != "" and cur.length() + 1 + w.length() > n:
			lines.append(cur)
			cur = w
		else:
			cur = w if cur == "" else cur + " " + w
	if cur != "":
		lines.append(cur)
	return "\n".join(lines)

# ---------------------------------------------------------------- torneio

## Você quebrou um bicho: ele tinha apostado o item pessoal, que vai para a sua estante de troféus.
func _win_item(seat: int) -> void:
	var c := Chars.by_id(str(looks[seat]))
	var item := "%s (%s)" % [c.get("item", "um troco"), c.get("name", "?")]
	if not Settings.trophies.has(item):
		Settings.trophies.append(item)
		Settings.save_settings()
	table.history.append("Você ganhou %s!" % item)
	Net.after(self, 2.6, func():
		lobby_label.text = "🏆 Troféu novo: %s" % item
		_play("win"))
	Net.after(self, 6.0, func():
		if lobby_label.text.begins_with("🏆"):
			lobby_label.text = "")


func _end_tournament(won: bool) -> void:
	btn_next.visible = false
	var lines: Array[String] = []
	if won:
		Settings.wins += 1
		Settings.save_settings()
		lines.append("Você limpou a mesa do clube em %d mãos!" % table.hand_number)
		if Settings.wins < Settings.FELT_NAMES.size():
			lines.append("Mesa nova liberada nas Opções: %s" % Settings.FELT_NAMES[Settings.wins])
		_play("win")
	else:
		lines.append("Os bichos levaram todas as suas fichas.")
		var leader := -1
		for i in SEATS:
			if kinds[i] == "bot" and (leader == -1 or table.players[i].stack > table.players[leader].stack):
				leader = i
		if leader != -1:
			_toon(leader, "win", "win", 1.0)
	lines.append("Torneios vencidos: %d   •   Troféus: %d" % [Settings.wins, Settings.trophies.size()])
	end_panel = PanelContainer.new()
	end_panel.set_anchors_preset(Control.PRESET_CENTER)
	end_panel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	end_panel.grow_vertical = Control.GROW_DIRECTION_BOTH
	end_panel.position.y -= 60
	var esb := _hud_box(Color(0.07, 0.05, 0.06, 0.97))
	esb.border_color = UITheme.GOLD
	esb.set_border_width_all(3)
	esb.content_margin_left = 40
	esb.content_margin_right = 40
	esb.content_margin_top = 24
	esb.content_margin_bottom = 24
	end_panel.add_theme_stylebox_override("panel", esb)
	options.get_parent().add_child(end_panel)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 14)
	box.alignment = BoxContainer.ALIGNMENT_CENTER
	end_panel.add_child(box)
	var title := Label.new()
	title.text = "CAMPEÃO DO CLUBE!" if won else "Você quebrou!"
	title.add_theme_font_override("font", UITheme.title_font())
	title.add_theme_font_size_override("font_size", 48)
	title.add_theme_color_override("font_color", UITheme.GOLD if won else UITheme.RED)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)
	var body := Label.new()
	body.text = "\n".join(lines)
	body.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(body)
	var row := HBoxContainer.new()
	row.alignment = BoxContainer.ALIGNMENT_CENTER
	row.add_theme_constant_override("separation", 10)
	box.add_child(row)
	var again := _action_button("Novo torneio", func(): get_tree().reload_current_scene())
	again.custom_minimum_size = Vector2(200, 50)
	_color_button(again, UITheme.GREEN)
	row.add_child(again)
	var menu := _action_button("Menu", _leave_to_menu)
	menu.custom_minimum_size = Vector2(140, 50)
	row.add_child(menu)
	end_panel.pivot_offset = end_panel.size / 2
	end_panel.scale = Vector2(0.4, 0.4)
	create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(end_panel, "scale", Vector2.ONE, 0.35)