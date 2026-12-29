## Mesa de Sinuca (bola 8): 1x1 ou 2x2. Quem está na vez fica em pé atrás da branca segurando o taco.
## Controles (os que os jogos de bilhar 3D costumam usar):
## - mouse para os lados = mira (Shift = fina; A/D também); mouse para cima/baixo e roda = câmera mais alta ou mais perto;
## - segurar o clique e PUXAR o mouse para trás = força, como puxar o taco; soltar = taca (soltar sem puxar cancela).
##   Espaço também serve: segure e solte;
## - botão direito + mouse (ou clique na bolinha do canto) = onde o taco pega: em cima segue, embaixo volta, lado faz curva na tabela. X = centro;
## - V troca a câmera: mira / de cima / em volta da mesa (com o botão direito gira e dá para ver a cara de todo mundo). Modos SOLO, HOST e CLIENT como nas outras mesas:
## o host valida a tacada, todo mundo anima igual e o host manda as posições finais.
extends Control
const Teclas := preload("res://scripts/teclas.gd")

const Viva := preload("res://scripts/mesa_viva.gd")
const Moveis := preload("res://scripts/moveis.gd")
const Sala := preload("res://scripts/sala.gd")
const BichoFala := preload("res://scripts/bicho_fala.gd")
const SG := preload("res://scripts/sinuca/sinuca_game.gd")
const Toon := preload("res://scripts/toon.gd")
const Chars := preload("res://scripts/characters.gd")
const UITheme := preload("res://scripts/ui/ui_theme.gd")
const Hud := preload("res://scripts/ui/hud.gd")
const Passeio := preload("res://scripts/sinuca/passeio.gd")
const OptionsMenu := preload("res://scripts/ui/options_menu.gd")
const Sfx := preload("res://scripts/sfx.gd")

const SEATS := 4
const BONECO := 1.65          # a mesa tem o tamanho de uma de verdade: o boneco fica na proporção de gente de verdade ao lado dela
const TABLE_Y := 0.62         # altura do pano: um pouco abaixo do quadril
const OrbitCam := preload("res://scripts/orbit_cam.gd")
const STROKE := 0.11             # segundos do taco indo até a bola
const PUXA := 0.2                # quanto o taco recua na força máxima (a ponta não passa da mão da frente)
const PONTE := 0.27              # da branca até a mão da frente, que fica parada no pano
const PONTE_LONGE := 0.62        # bola longe: a mão apoia mais perto do corpo e o taco faz o resto
const BRACADA := 0.62            # do meio do corpo até onde a mão apoia sem se deitar na mesa
const PULL_PX := 260.0           # quanto puxar o mouse para a força máxima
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
var aim := 0.0
var power := 0.0
var charging := false
var _charge_t := 0.0

# --- cena
var font: Font
var world: Node3D
var aim_cam: Camera3D
var top_cam: Camera3D
var use_top := false             # câmera de cima
var use_orbit := false           # câmera em volta da mesa
var orbit: Node3D
var cam_h := 0.34                # altura e distância da câmera da mira
var cam_d := 0.95
var _solta_ad := true            # A/D ainda apertados de quando eu passeava
var tip := Vector2.ZERO          # onde o taco pega na branca (efeito)
var tip_pad: Control
var _pull := 0.0
var _by_key := false             # carregando com o Espaço
var _stroke_t := -1.0            # tacada em andamento: o taco vai até a bola, bate e segue um pouco
var _stroke_from := Vector3.ZERO
var _last_moving := false
var _antes: Array = []           # posições no passo anterior: a tela desenha entre os dois (sem tranco em monitor de 75/144 Hz)
var _shooter_cam := false
var _ve := Vector2(0, 0.62)      # vendo a minha tacada correr: giro e altura da câmera em volta da branca
var _ve_foco := Vector3.ZERO
var _olha_para := Vector3.ZERO
var _aim_sent := 0.0
var guide2: MeshInstance3D       # para onde vai a bola acertada
var guide3: MeshInstance3D       # para onde vai a branca depois
var _hit_ball := -1
var _voices3: Array = []         # tocadores das batidas (várias ao mesmo tempo)
var _voice_i := 0
var balls: Array = []
var cue: Node3D
var guide: MeshInstance3D
var ghost: MeshInstance3D
var toons: Array = [null, null, null, null]
var tags: Array = [null, null, null, null]
var holders: Array = []
var voices: Array = []

# --- interface
var info_title: Label
var log_label: Label
var status_label: Label
var guias_btn: Button
var forca: Control            # barra de força em pé, ao lado do efeito
var lobby_panel: PanelContainer
var lobby_list: GridContainer
var lobby_buttons: HBoxContainer
var banner: Label
var options: PanelContainer
var sfx: AudioStreamPlayer
var passeio: Node3D         # andar e atirar enquanto espera a vez


const IDLE_SECS := 60.0
var placing := false        # branca na mão: escolhendo onde pôr
var _placed_for := -1       # tacada para a qual já pus a branca
var _idle := 0
var _sink := {}             # bolas caindo na caçapa: {bola: segundos}
var balls_row: HBoxContainer
var _row_key := ""


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE   # senão a tela inteira engole o mouse e a tacada nunca recebe nada
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	font = UITheme.body_font()
	if Net.is_client():
		my_seat = Net.my_seat
	world = Node3D.new()
	add_child(world)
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
		tag.position = Vector3(0, 1.72, 0)
		h.add_child(tag)
		tags[s] = tag
		tag.add_to_group("rotulo")
		tag.add_to_group("nomes")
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
	top_cam.position = Vector3(0, 2.75, 0.5)
	world.add_child(top_cam)
	top_cam.look_at(Vector3(0, TABLE_Y, 0.1))
	top_cam.current = true
	orbit = OrbitCam.new()
	orbit.position = Vector3(0, TABLE_Y + 0.1, 0)
	orbit.pitch = -0.42
	orbit.dist = 3.1
	world.add_child(orbit)
	for k in 8:
		var vp := AudioStreamPlayer3D.new()
		vp.bus = "SFX"
		vp.unit_size = 4.0
		world.add_child(vp)
		_voices3.append(vp)
	_build_hud()
	Net.heads_received.connect(_on_heads)
	Net.head_moved.connect(_on_head_moved)
	Net.hook(self, Settings.changed, _on_settings)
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
	for s in [1, 2, 3]:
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
	if game.phase == "over" and _over_shown != game.shot_id:
		_over_shown = game.shot_id
		var sid: int = game.shot_id
		Net.after(self, 7.0, func():
			if game != null and game.shot_id == sid and game.phase == "over":
				Viva.entre_rodadas(self, false)   # quem chegou no meio entra agora
				game.new_game()
				_after_change())
	_watch_idle()
	_run_bot()


## Mudou as opções: quem manda na mesa avisa todo mundo da escolha das guias.
func _on_settings() -> void:
	if not Net.is_client() and int(state.get("guias", 0)) != Settings.sinuca_guias:
		state["guias"] = Settings.sinuca_guias
		if game == null or game.phase != "moving":   # com as bolas correndo, vai junto com o próximo estado
			var snap := _snap()
			for id in peer_seat:
				Net.send_state(id, snap)
	refresh()


## Linhas de mira: 0 = completas, 1 = só a direção, 2 = nenhuma. Quem cria a mesa escolhe e vale para todos.
func _guias() -> int:
	return int(state.get("guias", 0))


func _snap() -> Dictionary:
	var s := {"kinds": kinds, "names": names, "looks": looks, "order": order, "lobby": game == null, "guias": Settings.sinuca_guias}
	if game != null:
		s.merge(game.snapshot())
	return s


## Bicho da vez: mira um pouco (o taco gira na tela) e taca.
func _run_bot() -> void:
	if _bot_busy or game == null or game.phase != "aim" or kinds[order[game.turn]] != "bot":
		return
	_bot_busy = true
	var gi: int = game.turn
	if game.ball_in_hand:   # branca na mão: põe no melhor lugar
		await get_tree().create_timer(randf_range(0.8, 1.3)).timeout
		if game == null or game.phase != "aim" or game.turn != gi or kinds[order[gi]] != "bot":
			_bot_busy = false
			return
		game.place(gi, game.bot_place(gi))
		_after_change()
	var shot: Array = game.bot_shot(gi)
	await get_tree().create_timer(randf_range(0.9, 1.7)).timeout   # bicho estuda a mesa antes de mirar
	if game == null or game.phase != "aim" or game.turn != gi or kinds[order[gi]] != "bot":
		_bot_busy = false
		return
	var tw := create_tween()
	var from := aim
	var to: float = from + wrapf(float(shot[0]) - from, -PI, PI)
	var dele := func() -> bool: return game != null and game.phase == "aim" and game.turn == gi and kinds[order[gi]] == "bot"   # um amigo pegou o lugar no meio: o taco agora é dele
	tw.tween_method(func(a: float): if dele.call(): aim = a, from, to, 1.7).set_trans(Tween.TRANS_SINE)
	tw.tween_interval(0.35)
	tw.tween_method(func(p: float): if dele.call(): power = p, 0.0, float(shot[1]), 0.9)
	await tw.finished
	_bot_busy = false
	if game == null or game.phase != "aim" or game.turn != gi or kinds[order[gi]] != "bot":
		power = 0.0
		return
	_do(gi, float(shot[0]), float(shot[1]))
	_after_change()


## Online: quem some na vez tem a tacada feita sozinha (ninguém trava a mesa).
func _watch_idle() -> void:
	_idle += 1
	if peer_seat.is_empty() or game == null or game.phase != "aim" or kinds[order[game.turn]] == "bot":
		return
	var mine := _idle
	await get_tree().create_timer(IDLE_SECS).timeout
	if mine != _idle or game == null or game.phase != "aim":
		return
	var shot: Array = game.bot_shot(game.turn)
	_do(game.turn, float(shot[0]), float(shot[1]))
	_after_change()


func _do(gi: int, angle: float, pw: float, tp := Vector2.ZERO) -> String:
	var err: String = game.shoot(gi, angle, pw, tp)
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


## Mira ao vivo: quem está na vez manda ângulo e força do taco, todo mundo vê ele se mexendo.
func _on_head_moved(id: int, a: float, pw: float, marca: float) -> void:
	if marca > Passeio.MARCA / 2:   # quem não está na vez manda onde está andando
		if peer_seat.has(id):
			passeio.recebe(int(peer_seat[id]), a, pw, marca - Passeio.MARCA)
			Net.broadcast_heads({int(peer_seat[id]): [a, pw, marca]})
		return
	if game != null and peer_seat.has(id) and game.phase == "aim" and order[game.turn] == int(peer_seat[id]):
		_show_aim(a, pw)
		Net.broadcast_heads({int(peer_seat[id]): [a, pw, 0.0]})


func _on_heads(h: Dictionary) -> void:
	for s in h:
		if h[s].size() == 3 and float(h[s][2]) > Passeio.MARCA / 2:
			passeio.recebe(int(s), float(h[s][0]), float(h[s][1]), float(h[s][2]) - Passeio.MARCA)
			return
	if game != null and game.phase == "aim" and not _my_turn() and h.has(order[game.turn]):
		_show_aim(float(h[order[game.turn]][0]), float(h[order[game.turn]][1]))


func _show_aim(a: float, pw: float) -> void:
	aim = lerp_angle(aim, a, 0.6)
	power = clampf(pw, 0.0, 1.0)


func _send_aim(delta: float) -> void:
	_aim_sent += delta
	if _aim_sent < 0.08 or Net.mode == Net.Mode.SOLO or game == null or game.phase != "aim":
		return
	_aim_sent = 0.0
	if Net.is_client() and _my_turn():
		Net.send_head(aim, power, 0.0)
	elif Net.is_host() and (_my_turn() or kinds[order[game.turn]] == "bot"):
		Net.broadcast_heads({order[game.turn]: [aim, power, 0.0]})


## Cliente manda "shoot:ângulo:força:lado:altura".
func _on_action_requested(id: int, action: String, _amount: int) -> void:
	if action == "assistir" and peer_seat.has(id):
		Viva.troca(self, peer_seat[id])
		return
	if game == null or not peer_seat.has(id):
		return
	var p := action.split(":")
	if p.size() in [3, 5] and p[0] == "shoot":
		if _do(_gi(peer_seat[id]), float(p[1]), float(p[2]), Vector2(float(p[3]), float(p[4])) if p.size() == 5 else Vector2.ZERO) == "":
			_after_change()
	elif p.size() == 3 and p[0] == "place":
		game.place(_gi(peer_seat[id]), Vector2(float(p[1]), float(p[2])))
		_after_change()   # (mesmo se recusou: devolve a posição certa)


## Solta a branca onde está o cursor.
func _place_mine() -> void:
	if not game.spot_free(game.pos[0]):
		return
	placing = false
	_placed_for = int(state.shot_id)
	if Net.is_client():
		Net.request_action("place:%f:%f" % [game.pos[0].x, game.pos[0].y], 0)
	else:
		game.place(_gi(my_seat), game.pos[0])
		_after_change()
	_play3(Sfx.get_sound("pedra"), _cue_ball_world(), -8.0)
	_update_hud()


func _shoot_mine() -> void:
	if state.is_empty() or state.get("lobby", true):
		return
	if Net.is_client():
		Net.request_action("shoot:%f:%f:%f:%f" % [aim, power, tip.x, tip.y], 0)
		tip = Vector2.ZERO
		return
	var err := _do(_gi(my_seat), aim, power, tip)
	tip = Vector2.ZERO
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


## Estado novo. No cliente: tacada nova = anima; resultado final = espera a animação acabar.
func _set_state(snap: Dictionary) -> void:
	if not is_inside_tree():   # já estou saindo da mesa
		return
	if Net.is_client() and not snap.get("lobby", true):
		if game == null:
			game = SG.new(snap.names)
		if snap.phase == "moving" and int(snap.shot_id) != _anim_shot:
			_anim_shot = int(snap.shot_id)
			game.load_snapshot(snap)
			game.phase = "aim"
			game.replay_shot(float(snap.shot[0]), float(snap.shot[1]), Vector2(float(snap.shot[2]), float(snap.shot[3])) if snap.shot.size() >= 4 else Vector2.ZERO)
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
	Viva.aviso(self)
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
	t.scale = Vector3.ONE * BONECO
	holders[s].add_child(t)
	toons[s] = t


func _apply_faces() -> void:
	for s in SEATS:
		var t: Node3D = toons[s]
		if t == null or t.face_quad == null:
			continue
		t.face_quad.material_override = Settings.rosto_mat(null if s == my_seat else faces.get(s, PackedByteArray()))


func _my_turn() -> bool:
	return game != null and not state.get("lobby", true) and game.phase == "aim" and order.find(my_seat) == game.turn


func _update_hud() -> void:
	var lobby: bool = state.get("lobby", true)
	lobby_panel.visible = lobby
	var hosting := not Net.is_client()
	lobby_buttons.visible = hosting
	Hud.enche_vagas(lobby_list, kinds, names, my_seat, looks, faces, range(SEATS).map(func(s): return "Time A" if s % 2 == 0 else "Time B"), range(SEATS).map(func(s): return UITheme.BLUE if s % 2 == 0 else UITheme.RED))
	for s in SEATS:
		tags[s].text = names[s] if kinds[s] != "empty" and s != my_seat else ""
		tags[s].modulate = Color.WHITE
	if lobby or game == null:
		log_label.text = "Mouse: mira (Shift = fina)  •  Segure o clique e puxe: força  •  Solte: taca\nBotão direito: efeito na branca  •  V: câmera  •  Roda: zoom"
		info_title.visible = false
		balls_row.get_parent().visible = false
		guias_btn.text = "Guias da mira: " + Settings.GUIAS_SINUCA[_guias()]
		guias_btn.disabled = not hosting
		status_label.text = "Chame bichos ou amigos e clique em Começar" if hosting else "Esperando o host começar..."
		Hud.aviso(status_label, false)
		return
	var st: Dictionary = state
	var turn: int = int(st.turn)
	var team_names := ["A", "B"]
	info_title.visible = false
	log_label.text = str(st.log[0]) if not st.log.is_empty() else ""
	for gi in order.size():
		var seat: int = order[gi]
		if seat != my_seat:
			tags[seat].text = "%s  (time %s)" % [names[seat], team_names[gi % 2]]
			tags[seat].modulate = UITheme.GOLD if gi == turn else Color.WHITE
	balls_row.get_parent().visible = true
	placing = _my_turn() and bool(st.ball_in_hand) and _placed_for != int(st.shot_id)
	_fill_balls_row(st)
	status_label.add_theme_color_override("font_color", UITheme.INK)
	if st.phase == "over":
		var wt := int(st.winner_team)
		var my_team := order.find(my_seat) % 2
		status_label.text = "Time %s venceu! Nova partida já já" % team_names[wt]
		if _over_shown != int(st.shot_id) or Net.is_client():
			if banner.get_meta("shown", -1) != int(st.shot_id):
				banner.set_meta("shown", int(st.shot_id))
				_show_banner(("VITÓRIA!\n+%s fichas" % Settings.fmt(Settings.premio("sinuca"))) if wt == my_team else "Time %s venceu" % team_names[wt], wt == my_team)
	elif st.phase == "moving" or (game != null and game.phase == "moving"):
		status_label.text = ""
	elif _my_turn():
		status_label.add_theme_color_override("font_color", UITheme.GOLD)
		status_label.text = "SUA VEZ" + ("  •  B: mudar a branca de lugar" if st.ball_in_hand else "")
		if placing:
			status_label.text = "SUA VEZ  •  Clique onde quer pôr a branca"
	else:
		status_label.text = "Vez de %s..." % names[order[turn]]
	Hud.aviso(status_label, _my_turn() and st.phase != "over")


## Bolinhas no alto: o que cada time ainda precisa derrubar.
func _fill_balls_row(st: Dictionary) -> void:
	var g: Array = st.group
	var key := "%s%s%s%s" % [g, st.potted, st.turn, st.names]
	if key == _row_key:
		return
	_row_key = key
	for c in balls_row.get_children():
		c.queue_free()
	var sets: Array = [["A", range(1, 8) if g[0] != "listradas" else range(9, 16)], ["", [8]], ["B", range(9, 16) if g[0] != "listradas" else range(1, 8)]]
	var fim: Label = null
	for s in sets:
		var ti := 0 if s[0] == "A" else 1
		if s[0] == "":
			var esp := Control.new()
			esp.custom_minimum_size = Vector2(14, 0)
			balls_row.add_child(esp)
		else:   # quem é o time; aceso quando é a vez dele
			var nomes := PackedStringArray()
			for gi in order.size():
				if gi % 2 == ti:
					nomes.append(str(names[order[gi]]).left(14))
			var tl := _label(" & ".join(nomes), 17)
			tl.add_theme_color_override("font_color", UITheme.GOLD if int(st.turn) % 2 == ti else UITheme.INK)
			tl.set_meta("time", ti)
			if ti == 0:
				balls_row.add_child(tl)
			else:
				fim = tl
		if g[0] == "" and s[0] != "":   # mesa aberta: ninguém tem grupo ainda
			for b in 7:
				var o := Panel.new()
				o.custom_minimum_size = Vector2(24, 24)
				var ob := StyleBoxFlat.new()
				ob.set_corner_radius_all(12)
				ob.bg_color = Color(1, 1, 1, 0.07)
				ob.border_color = Color(1, 1, 1, 0.25)
				ob.set_border_width_all(2)
				o.add_theme_stylebox_override("panel", ob)
				o.tooltip_text = "Mesa aberta: a primeira bola que cair decide quem é lisas e quem é listradas"
				balls_row.add_child(o)
			continue
		for b in s[1]:
			balls_row.add_child(_bolinha(b, st.potted[b]))
		if s[0] == "":
			var esp2 := Control.new()
			esp2.custom_minimum_size = Vector2(14, 0)
			balls_row.add_child(esp2)
	if fim != null:
		balls_row.add_child(fim)


## Bola redonda de verdade, com a mesma textura da mesa (listra e número), girando de leve.
const BOLINHA := "shader_type canvas_item;
uniform sampler2D pele : filter_linear_mipmap, repeat_enable;
uniform float caiu = 0.0;
uniform float fase = 0.0;
void fragment() {
	vec2 p = (UV - 0.5) * 2.12;
	float r = length(p);
	vec3 n = vec3(p.x, -p.y, sqrt(max(0.0, 1.0 - r * r)));
	float a = sin(TIME * 0.7 + fase) * 0.42;
	float b = 0.2 + sin(TIME * 0.5 + fase * 1.7) * 0.12;
	vec3 q = vec3(n.x, n.y * cos(b) - n.z * sin(b), n.y * sin(b) + n.z * cos(b));
	q = vec3(q.x * cos(a) + q.z * sin(a), q.y, q.z * cos(a) - q.x * sin(a));
	vec2 uv = vec2(0.25 + atan(q.x, q.z) / 6.28318, acos(clamp(q.y, -1.0, 1.0)) / 3.14159);
	vec3 c = textureLod(pele, uv, 1.5).rgb;
	float luz = 0.5 + 0.62 * max(0.0, dot(n, normalize(vec3(-0.45, 0.7, 0.65))));
	c = c * luz + pow(max(0.0, dot(n, normalize(vec3(-0.36, 0.5, 0.9)))), 40.0) * 0.75;
	c = mix(c, vec3(dot(c, vec3(0.33))) * 0.6, caiu);
	COLOR = vec4(c, (1.0 - smoothstep(0.97, 1.03, r)) * mix(1.0, 0.3, caiu));
}"
static var _sh_bola: Shader


func _bolinha(b: int, caiu: bool) -> Control:
	if _sh_bola == null:
		_sh_bola = Shader.new()
		_sh_bola.code = BOLINHA
	var c := ColorRect.new()
	c.custom_minimum_size = Vector2(32, 32)
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var mt := ShaderMaterial.new()
	mt.shader = _sh_bola
	mt.set_shader_parameter("pele", load("res://assets/bolas/%d.png" % b))
	mt.set_shader_parameter("caiu", 1.0 if caiu else 0.0)
	mt.set_shader_parameter("fase", b * 1.3)
	c.material = mt
	return c


func _show_banner(text: String, won: bool) -> void:
	banner.text = text
	banner.visible = true
	banner.pivot_offset = banner.size / 2
	banner.scale = Vector2(0.3, 0.3)
	var tw := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_property(banner, "scale", Vector2.ONE, 0.35)
	tw.tween_interval(2.5)
	tw.tween_callback(func(): banner.visible = false)
	sfx.stream = Sfx.win() if won else Sfx.get_sound("cacapa")
	sfx.play()


# ---------------------------------------------------------------- quadro a quadro

func _physics_process(_delta: float) -> void:
	if game == null or game.phase != "moving":
		_last_moving = false
		return
	if not _last_moving:   # tacada nova: primeiro o taco vai até a bola
		_antes = []
		_last_moving = true
		_stroke_t = 0.0
		aim = game.last_angle
		power = maxf(game.last_power, 0.12)
		_stroke_from = _cue_ball_world()
		_shooter_cam = order.find(my_seat) == game.turn
		_ve = Vector2(aim, maxf(cam_h, 0.62))
		_ve_foco = _stroke_from
	if _stroke_t >= 0.0 and _stroke_t < STROKE:
		_stroke_t += _delta
		if _stroke_t >= STROKE:
			_play3(Sfx.get_sound("taco"), _stroke_from, linear_to_db(0.25 + 0.75 * game.last_power))
		return
	var moving := true
	_antes = game.pos.duplicate()
	for k in STEPS_PER_FRAME:
		moving = game.step()
		if not moving:
			break
	_play_hits()
	if not moving:
		power = 0.0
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


## Batidas que aconteceram na física: som de bola, tabela ou caçapa, no lugar certo e no volume da pancada.
func _play_hits() -> void:
	var played := 0
	for h in game.hits:
		if played >= 4:
			break
		played += 1
		var at := Vector3(h[2].x, TABLE_Y + 0.05, h[2].y)
		var v: float = h[1]
		match h[0]:
			"bola":
				if v > 3.0 and bool(state.get("breaking", false)):
					_play3(Sfx.get_sound("abertura"), at, 2.0)
				else:
					_play3(Sfx.get_sound("bola"), at, clampf(linear_to_db(v / 2.6), -26.0, 2.0))
			"tabela": _play3(Sfx.get_sound("tabela"), at, clampf(linear_to_db(v / 3.5) - 3.0, -28.0, -1.0))
			"cacapa": _play3(Sfx.get_sound("cacapa"), at, 1.0)
	game.hits.clear()


func _play3(s: AudioStream, at: Vector3, db: float) -> void:
	var p: AudioStreamPlayer3D = _voices3[_voice_i]
	_voice_i = (_voice_i + 1) % _voices3.size()
	p.position = at
	p.stream = s
	p.volume_db = db
	p.play()


func _process(delta: float) -> void:
	_send_aim(delta)
	if _stroke_t >= STROKE:   # depois de bater o taco ainda segue um pouco
		_stroke_t += delta
		if _stroke_t > 0.6 or game == null:
			_stroke_t = -1.0
	if charging and _by_key:
		_charge_t += delta
		power = clampf(_charge_t / CHARGE_TIME, 0.0, 1.0)   # enche até o máximo e fica lá
	if _my_turn() and not charging:   # A/D (ou setas) giram a mira; Shift = devagar
		var turn_dir := Input.get_axis("ui_left", "ui_right")
		if Teclas.segura(KEY_A, "mesa"):
			turn_dir -= 1.0
		if Teclas.segura(KEY_D, "mesa"):
			turn_dir += 1.0
		if turn_dir == 0.0:
			_solta_ad = false
		elif not _solta_ad:   # a vez chegou com o A ou o D apertado (estava passeando): só vale depois de soltar
			aim = wrapf(aim + turn_dir * delta * (0.15 if Teclas.segura(KEY_SHIFT, "mesa") else 0.9), -PI, PI)
	elif not _my_turn():
		_solta_ad = true
	_update_mouse_mode()
	tip_pad.visible = _my_turn() and not placing
	tip_pad.queue_redraw()
	forca.visible = tip_pad.visible
	forca.queue_redraw()
	# de cima, o seu boneco não tapa a mesa
	top_cam.cull_mask = (0xFFFFF & ~2) if _my_turn() else 0xFFFFF
	# bolas
	if game != null and not state.get("lobby", true):
		for b in 16:
			var mi: MeshInstance3D = balls[b]
			var p: Vector2 = game.pos[b]
			if game.phase == "moving" and _antes.size() == 16 and (_antes[b] as Vector2).distance_squared_to(p) < 0.04:
				p = (_antes[b] as Vector2).lerp(p, Engine.get_physics_interpolation_fraction())
			if game.potted[b]:   # caindo na caçapa: escorrega para o buraco e some
				if mi.visible and mi.position.y > 0.0:
					_sink[b] = float(_sink.get(b, 0.0)) + delta
					var f: float = _sink[b] / 0.3
					var hole := mi.position
					for pk in SG.pockets():
						if Vector2(mi.position.x, mi.position.z).distance_to(pk) < 0.16:
							hole = Vector3(pk.x, 0, pk.y)
					mi.position = Vector3(lerpf(mi.position.x, hole.x, minf(delta * 14.0, 1.0)), TABLE_Y + SG.R - f * f * 0.12, lerpf(mi.position.z, hole.z, minf(delta * 14.0, 1.0)))
					mi.visible = f < 1.0
				continue
			_sink.erase(b)
			mi.visible = true
			var np := Vector3(p.x, TABLE_Y + SG.R, p.y)
			if game.phase == "moving" and _stroke_t != 0.0:   # gira pelo giro de verdade (dá para ver a puxada patinando)
				var v: Vector2 = game.roll[b]
				if v.length() > 0.001:
					mi.rotate(Vector3(v.y, 0, -v.x).normalized(), v.length() * delta / SG.R)
				if absf(game.side[b]) > 0.01:
					mi.rotate(Vector3.UP, -game.side[b] * delta / SG.R)
			mi.position = np
	passeio.tick(delta)
	_place_players(delta)
	_place_cue_and_cameras()
	for s in SEATS:   # quem passeia na frente da câmera da mira não tapa a visão de quem joga
		var hp: Vector3 = holders[s].position - aim_cam.position
		holders[s].visible = kinds[s] != "empty" and (s == my_seat or not aim_cam.current or Vector2(hp.x, hp.z).length() > 0.75)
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
		if passeio.caido(s):   # levou tiro: fica no chão (o taco segue no lugar)
			if t != null:
				t.hold = [null, null]
				t.lean = 0.0
				t.walk_speed = 0.0
			if s == my_seat and passeio.ativo:
				passeio.pos = h.position
			continue
		if s == my_seat and passeio.ativo or passeio.remoto(s):
			var giro: float = passeio.yaw if s == my_seat else passeio.outros[s][1]
			var vai: Vector3 = passeio.pos if s == my_seat else h.position.lerp(passeio.outros[s][0], clampf(delta * 10.0, 0.0, 1.0))
			if t != null:
				t.hold = [null, t.hold[1] if passeio.armas.has(s) else null]   # a arma fica na mão
				t.lean = lerpf(t.lean, 0.0, clampf(delta * 6.0, 0.0, 1.0))
				t.rotation.y = lerp_angle(t.rotation.y, giro, clampf(delta * 14.0, 0.0, 1.0))
				t.walk_speed = passeio.vel if s == my_seat else lerpf(t.walk_speed, h.position.distance_to(vai) / maxf(delta, 0.001), 0.2)
			h.position = vai
			continue
		if s == shooter:
			var back := Vector3(-cos(aim), 0, -sin(aim))
			var d := 0.4   # anda para trás até sair da mesa
			while d < 3.0:
				var q := Vector3(cb.x, 0, cb.z) + back * d
				if absf(q.x) > SG.W / 2 + 0.4 or absf(q.z) > SG.H / 2 + 0.4:
					break
				d += 0.05
			if game.phase == "moving":   # já tacou: fica onde estava, olhando as bolas
				target = h.position
				look = Vector3(cb.x, 0, cb.z)
			else:   # do lado do taco, inclinado sobre a mesa
				target = Vector3(cb.x, 0, cb.z) + back * maxf(d, 0.62) + Vector3(sin(aim), 0, -cos(aim)) * (0.2 if t == null else t.vao_do_taco())
				look = target - back
			if t != null:
				var on_cue := cue.visible and h.position.distance_to(target) < 0.35
				if on_cue:   # a esquerda faz a ponte no pano, do lado do taco; a direita fecha no cabo
					var lado_d := Vector3(back.z, 0, -back.x)   # direita de quem taca
					var ponte := (cb if game.phase == "aim" else _stroke_from) + back * clampf(maxf(d, 0.62) - BRACADA, PONTE, PONTE_LONGE)   # parada: só o taco corre por ela
					t.agarra(0, Vector3(ponte.x, TABLE_Y + 0.012, ponte.z) - lado_d * 0.05, -back + lado_d * 0.22, Vector3.DOWN, "ponte")
					var cabo := cue.to_global(Vector3(0, 0, minf(1.02, maxf(d, 0.62) + 0.32)))
					t.agarra(1, cabo + lado_d * 0.014, Vector3.DOWN - back * 0.15, -lado_d, "taco")
				else:
					t.hold = [null, null]
				t.lean = lerpf(t.lean, 0.36 if on_cue else 0.0, clampf(delta * 6.0, 0.0, 1.0))
		elif t != null:
			t.hold = [null, null]
			t.lean = lerpf(t.lean, 0.0, clampf(delta * 6.0, 0.0, 1.0))
		h.position = Passeio.passo(h.position, target, delta)   # dá a volta na mesa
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
	var playing: bool = game != null and not state.get("lobby", true)
	var show_cue: bool = playing and ((game.phase == "aim" and not placing) or _stroke_t >= 0.0)
	cue.visible = show_cue
	guide.visible = show_cue and _my_turn() and _guias() < 2
	ghost.visible = guide.visible and _guias() == 0
	guide2.visible = false
	guide3.visible = false
	if placing:   # aro na branca: claro = cabe, vermelho = não cabe
		ghost.visible = true
		ghost.position = cb
		ghost.scale = Vector3.ONE * 1.5
		(ghost.material_override as StandardMaterial3D).albedo_color = Color(0.5, 1, 0.6, 0.35) if game.spot_free(game.pos[0]) else Color(1, 0.2, 0.15, 0.6)
	else:
		ghost.scale = Vector3.ONE
		(ghost.material_override as StandardMaterial3D).albedo_color = Color(1, 1, 1, 0.25)
	if show_cue:
		var from := cb
		var pull := 0.03 + power * PUXA + (0.0 if _my_turn() else sin(Time.get_ticks_msec() * 0.004) * 0.006)   # os outros respiram na mira; o meu taco só mexe comigo
		var tp := tip if _my_turn() else Vector2.ZERO
		if _stroke_t >= 0.0:
			from = _stroke_from
			tp = game.last_tip
			var f := _stroke_t / STROKE
			pull = lerpf(0.03 + power * PUXA, 0.0, f * f) if f < 1.0 else -minf((_stroke_t - STROKE) * 1.2, 0.03 + power * 0.1)
		cue.position = from - dir * (SG.R + pull) + Vector3(-sin(aim), 0, cos(aim)) * tp.x * SG.R * SG.MAX_TIP + Vector3(0, tp.y * SG.R * SG.MAX_TIP, 0)
		cue.look_at(cue.position + dir + Vector3(0, -0.085, 0), Vector3.UP)
	if guide.visible:
		# linha-guia até a primeira bola (ou tabela), e para onde a bola acertada e a branca saem
		var d2 := Vector2(cos(aim), sin(aim))
		var hit := _first_contact(Vector2(cb.x, cb.z), d2)
		if _guias() == 1:   # só um risco curto saindo da branca
			hit = Vector2(cb.x, cb.z) + d2 * minf(0.3, Vector2(cb.x, cb.z).distance_to(hit))
			_hit_ball = -1
		_line(guide, Vector2(cb.x, cb.z), hit)
		ghost.position = Vector3(hit.x, TABLE_Y + SG.R, hit.y)
		if _hit_ball != -1:
			var n: Vector2 = (game.pos[_hit_ball] - hit).normalized()
			var fwd := d2.dot(n)
			guide2.visible = true
			var v0 := SG.speed_of(power if power > 0.05 else 0.5)
			var sai := SG.saida(d2, n, SG.velocidade_em(v0, Vector2(cb.x, cb.z).distance_to(hit)), -v0 * 2.5 * tip.x * SG.MAX_TIP)   # já com o atrito do corte e o efeito
			_line(guide2, game.pos[_hit_ball] + sai * SG.R, game.pos[_hit_ball] + sai * (SG.R + 0.05 + 0.3 * fwd))
			var side_v := d2 - n * fwd
			if side_v.length() > 0.08:
				guide3.visible = true
				_line(guide3, hit, hit + side_v.normalized() * (0.05 + 0.2 * side_v.length()))
	# câmera: atrás da branca na minha vez (e enquanto a minha tacada corre), de cima, ou em volta
	var mine: bool = playing and not use_top and not use_orbit and not placing and (_my_turn() or (game.phase == "moving" and _shooter_cam))
	if mine:
		var mira: bool = game.phase == "aim"
		var dt := get_process_delta_time()
		if not mira and not game.potted[0]:   # a câmera vai atrás da branca, e o mouse gira em volta dela
			_ve_foco = _ve_foco.lerp(cb, 1.0 - exp(-dt * 3.0))
		var focus := cb if mira else _ve_foco
		var para := dir if mira else Vector3(cos(_ve.x), 0, sin(_ve.x))
		var cam_pos := focus - para * (cam_d + (power * 0.1 if mira else 0.25)) + Vector3(0, cam_h if mira else _ve.y, 0)
		if aim_cam.current:
			aim_cam.position = aim_cam.position.lerp(cam_pos, 1.0 - exp(-dt * (17.0 if mira else 9.0)))
		else:
			aim_cam.position = cam_pos
			_olha_para = focus + para * 0.6
		_olha_para = _olha_para.lerp(focus + para * (0.6 if mira else 0.35), 1.0 - exp(-dt * 14.0))
		aim_cam.look_at(_olha_para, Vector3.UP)
		aim_cam.current = true
	elif use_top or placing or not playing:
		top_cam.current = true
	elif passeio.ativo and not use_orbit:
		passeio.cam.current = true
	else:
		orbit.camera.current = true


func _line(m: MeshInstance3D, a: Vector2, b: Vector2) -> void:
	var mid := (a + b) / 2.0
	m.position = Vector3(mid.x, TABLE_Y + 0.003, mid.y)
	m.scale = Vector3(1, 1, maxf(a.distance_to(b), 0.01))
	m.rotation = Vector3(0, -(b - a).angle() + PI / 2, 0)


## Onde a branca vai encostar primeiro andando na direção "d" (bola fantasma ou tabela).
func _first_contact(from: Vector2, d: Vector2) -> Vector2:
	var best := INF
	_hit_ball = -1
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
			if t - back < best:
				best = t - back
				_hit_ball = b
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


## Troca a câmera: mira → de cima → em volta da mesa.
func _next_view() -> void:
	if passeio.ativo and not use_top and not use_orbit and not passeio.terceira:   # passeando: olhos → atrás do boneco → de cima → em volta
		passeio.terceira = true
		return
	passeio.terceira = false
	if use_top:
		use_top = false
		use_orbit = true
	elif use_orbit:
		use_orbit = orbit.passa()   # em volta → livre → mira
	else:
		use_top = true


func _cancel_shot() -> void:
	charging = false
	power = 0.0


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and not event.echo:
		if event.pressed:
			match Teclas.de(event, "mesa"):
				KEY_ESCAPE:
					if charging:
						_cancel_shot()
					else:
						options.visible = not options.visible
				KEY_V: _next_view()
				KEY_X: tip = Vector2.ZERO
				KEY_B:
					if _my_turn() and game.ball_in_hand and not charging:
						placing = true
						_placed_for = -1
				KEY_SPACE:
					if _my_turn() and not charging and not placing:
						charging = true
						_by_key = true
						_charge_t = 0.0
		elif Teclas.de(event, "mesa") == KEY_SPACE and charging and _by_key:
			charging = false
			if _my_turn():
				_shoot_mine()
		return
	if orbit.camera.current and orbit.handle(event):
		return
	if passeio.entrada(event):
		return
	if _vendo() and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:   # as bolas correndo: dá para olhar em volta
		if event is InputEventMouseMotion:
			var g := 0.0035 * (0.4 + Settings.mouse_sensitivity)
			_ve.x = wrapf(_ve.x + event.relative.x * g, -PI, PI)
			_ve.y = clampf(_ve.y + event.relative.y * g * 0.7, 0.15, 1.7)
			return
		if event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			cam_d = clampf(cam_d + (-0.08 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 0.08), 0.5, 1.6)
			return
	if not _my_turn():
		return
	if placing:
		if event is InputEventMouse:
			var spot: Variant = _cursor_on_table(event.position)
			if spot != null:
				game.pos[0] = SG.clamp_spot(spot)
			if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT:
				_place_mine()
		return
	var captured := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED
	if event is InputEventMouseMotion:
		var rel: Vector2 = event.relative
		if charging:
			if not _by_key:   # puxar para trás = força; empurrar de volta = tira força
				_pull = clampf(_pull + rel.y, 0.0, PULL_PX)
				power = _pull / PULL_PX
		elif captured and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
			tip = (tip + Vector2(rel.x, -rel.y) * 0.006).limit_length(1.0)
		elif captured:
			var k := (0.0006 if Teclas.segura(KEY_SHIFT, "mesa") else 0.0035) * (0.4 + Settings.mouse_sensitivity)
			aim = wrapf(aim + rel.x * k, -PI, PI)
			if not Teclas.segura(KEY_SHIFT, "mesa"):
				cam_h = clampf(cam_h + rel.y * 0.0012, 0.12, 1.1)
		elif use_top:   # vista de cima: a mira aponta para o cursor
			_aim_at_cursor(event.position)
	elif event is InputEventMouseButton:
		if event.pressed and event.button_index == MOUSE_BUTTON_RIGHT and charging:
			_cancel_shot()
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_UP:
			cam_d = maxf(0.5, cam_d - 0.08)
		elif event.pressed and event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			cam_d = minf(1.6, cam_d + 0.08)
		elif event.button_index == MOUSE_BUTTON_LEFT:
			if event.pressed and not charging:
				if use_top:
					_aim_at_cursor(event.position)
				charging = true
				_by_key = false
				_pull = 0.0
			elif not event.pressed and charging and not _by_key:
				charging = false
				if power < 0.05:   # soltou sem puxar: não taca
					_cancel_shot()
				else:
					_shoot_mine()


## A minha tacada está correndo e eu olho por trás dela.
func _vendo() -> bool:
	return game != null and game.phase == "moving" and _shooter_cam and not use_top and not use_orbit


## Mouse preso só quando dá para mirar com ele (sua vez, câmera atrás da branca, sem menu aberto).
func _update_mouse_mode() -> void:
	var want: bool = (_my_turn() or passeio.ativo or _vendo()) and not use_top and not use_orbit and not placing and not options.visible and not lobby_panel.visible
	var mode := Input.MOUSE_MODE_CAPTURED if want else Input.MOUSE_MODE_VISIBLE
	if Input.mouse_mode != mode:
		Input.mouse_mode = mode


## Bolinha do canto: mostra (e muda, com clique) onde o taco pega na branca.
func _build_tip_pad(layer: CanvasLayer) -> void:
	tip_pad = Control.new()
	tip_pad.custom_minimum_size = Vector2(84, 84)
	tip_pad.size = Vector2(84, 84)
	tip_pad.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT)
	tip_pad.position += Vector2(-24, -24)
	tip_pad.tooltip_text = "Efeito: em cima a branca segue, embaixo ela volta, dos lados muda a volta na tabela (X = centro)"
	tip_pad.draw.connect(func():
		var c := tip_pad.size / 2.0
		tip_pad.draw_circle(c + Vector2(2, 3), 40, Color(0, 0, 0, 0.4))
		tip_pad.draw_circle(c, 40, Color(0.97, 0.96, 0.9))
		tip_pad.draw_arc(c, 40 * SG.MAX_TIP + 4, 0, TAU, 40, Color(0, 0, 0, 0.15), 1.5, true)
		tip_pad.draw_line(c - Vector2(6, 0), c + Vector2(6, 0), Color(0, 0, 0, 0.2), 1.0)
		tip_pad.draw_line(c - Vector2(0, 6), c + Vector2(0, 6), Color(0, 0, 0, 0.2), 1.0)
		tip_pad.draw_circle(c + Vector2(tip.x, -tip.y) * 40.0 * SG.MAX_TIP, 6, Color(0.2, 0.45, 0.85)))
	tip_pad.gui_input.connect(func(e: InputEvent):
		if (e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT) or (e is InputEventMouseMotion and e.button_mask & MOUSE_BUTTON_MASK_LEFT):
			var d: Vector2 = (e.position - tip_pad.size / 2.0) / (40.0 * SG.MAX_TIP)
			tip = Vector2(d.x, -d.y).limit_length(1.0)
			tip_pad.accept_event())
	layer.add_child(tip_pad)
	forca = Control.new()
	forca.size = Vector2(26, 190)
	forca.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_RIGHT, Control.PRESET_MODE_KEEP_SIZE)
	forca.position += Vector2(-53, -124)
	forca.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var fundo := Hud.caixa(Color(0, 0, 0, 0.55), 13)
	fundo.border_color = Color(1, 1, 1, 0.25)
	fundo.set_border_width_all(2)
	forca.draw.connect(func():
		var z := forca.size
		forca.draw_style_box(fundo, Rect2(Vector2.ZERO, z))
		var h := (z.y - 8.0) * power
		if h > 1.0:   # verde = fraca, amarela = média, vermelha = forte
			var c := Color(0.3, 0.8, 0.35).lerp(Color(1, 0.8, 0.2), minf(power * 2.0, 1.0)).lerp(Color(0.95, 0.25, 0.15), clampf(power * 2.0 - 1.0, 0.0, 1.0))
			forca.draw_style_box(Hud.caixa(c, 9), Rect2(4, z.y - 4 - h, z.x - 8, h))
		for k in [0.25, 0.5, 0.75]:
			forca.draw_line(Vector2(5, z.y * (1.0 - k)), Vector2(z.x - 5, z.y * (1.0 - k)), Color(1, 1, 1, 0.3), 1.0)
		var txt := "%d%%" % roundi(power * 100.0) if power > 0.0 else tr("Força")
		var f := font
		var w := f.get_string_size(txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x
		forca.draw_string_outline(f, Vector2(z.x / 2 - w / 2, -8), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, 6, Color.BLACK)
		forca.draw_string(f, Vector2(z.x / 2 - w / 2, -8), txt, HORIZONTAL_ALIGNMENT_LEFT, -1, 16, UITheme.INK))
	layer.add_child(forca)


## Ponto do pano embaixo do cursor (ou null).
func _cursor_on_table(screen: Vector2) -> Variant:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return null
	var o := cam.project_ray_origin(screen)
	var d := cam.project_ray_normal(screen)
	if absf(d.y) < 0.0001:
		return null
	var k := (TABLE_Y + SG.R - o.y) / d.y
	if k <= 0.0:
		return null
	var hit := o + d * k
	return Vector2(hit.x, hit.z)


func _aim_at_cursor(screen: Vector2) -> void:
	var hit: Variant = _cursor_on_table(screen)
	var cb := _cue_ball_world()
	if hit != null and (hit - Vector2(cb.x, cb.z)).length() > 0.02:
		aim = atan2(hit.y - cb.z, hit.x - cb.x)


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


## Sala pronta (paredes, móveis, luz, jukebox): scripts/sala.gd.
func _build_room() -> void:
	Sala.build(world, {"jogo": "sinuca", "parede": Color(0.13, 0.34, 0.2), "tapete": "reto", "tapete_tam": Vector2(5.2, 3.9), "mesa_y": TABLE_Y,
		"lampadas": [-0.62, 0.62], "tamanho": Vector2(9, 8), "cartaz_x": 0.6})
	for k in 6:   # tacos do Blender em pé na parede, num suporte de madeira
		var rack := Moveis.model("taco")
		rack.rotation = Vector3(-PI / 2, 0, 0.03)
		rack.position = Vector3(-1.45 + k * 0.13, 0.2, -3.86)
		world.add_child(rack)
	for y in [0.55, 1.35]:
		_box(Vector3(0.95, 0.07, 0.07), Color(0.24, 0.1, 0.05), Vector3(-1.12, y, -3.9))


## Mesa do Blender (tools/blender_sinuca.py), feita nas medidas exatas da física.
func _build_table() -> void:
	var table := Moveis.model("sinuca_mesa")
	table.position.y = TABLE_Y
	world.add_child(table)
	var felt: Color = Settings.FELT_COLORS[Settings.felt_color]
	for mi in table.find_children("*", "MeshInstance3D", true, false):
		for s in mi.mesh.get_surface_count():
			var nm: String = mi.mesh.surface_get_material(s).resource_name
			if nm.begins_with("feltro"):
				mi.set_surface_override_material(s, Moveis.Mat.felt(felt))
			elif nm.begins_with("tabela"):
				mi.set_surface_override_material(s, Moveis.Mat.felt(felt.darkened(0.12)))
	for sx in [-1.0, 1.0]:
		for sz in [-1.0, 1.0]:
			Moveis.leg(world, TABLE_Y - 0.215, 0.24, Vector3(sx * (SG.W / 2 + 0.04), 0, sz * (SG.H / 2 + 0.04)))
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
	guide2 = guide.duplicate()
	world.add_child(guide2)
	guide3 = guide.duplicate()
	guide3.material_override = gm.duplicate()
	(guide3.material_override as StandardMaterial3D).albedo_color = Color(0.6, 0.85, 1, 0.4)
	world.add_child(guide3)
	var gs := SphereMesh.new()
	gs.radius = SG.R
	gs.height = SG.R * 2
	ghost = MeshInstance3D.new()
	ghost.mesh = gs
	var ghm := gm.duplicate()
	ghm.albedo_color = Color(1, 1, 1, 0.25)
	ghost.material_override = ghm
	world.add_child(ghost)


## Bolas numeradas (tools/gerar_bolas.py), com brilho de resina.
func _build_balls() -> void:
	for b in 16:
		var s := SphereMesh.new()
		s.radius = SG.R
		s.height = SG.R * 2
		s.radial_segments = 32
		s.rings = 16
		var mi := MeshInstance3D.new()
		mi.mesh = s
		var m := _mat(Color(0.9, 0.88, 0.8) if b == 0 else Color(0.86, 0.86, 0.86), 0.3)
		if b != 0:
			m.albedo_texture = load("res://assets/bolas/%d.png" % b)
			m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		m.clearcoat_enabled = true
		m.clearcoat = 0.45
		m.clearcoat_roughness = 0.12
		mi.material_override = m
		world.add_child(mi)
		mi.position = Vector3(0, -1, 0)
		mi.basis = Basis.from_euler(Vector3(randf() * TAU, randf() * TAU, randf() * TAU))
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
	passeio = Passeio.new()
	add_child(passeio)
	passeio.setup(self, layer)
	sfx = AudioStreamPlayer.new()
	sfx.bus = "SFX"
	sfx.volume_db = -7.0
	add_child(sfx)
	var info := PanelContainer.new()
	info.add_theme_stylebox_override("panel", _panel_box(0.45))
	info.position = Vector2(14, 66)
	info.mouse_filter = Control.MOUSE_FILTER_IGNORE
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
	right.add_child(UITheme.botao_icone("eye", "Trocar a câmera (V)", _next_view))
	right.add_child(preload("res://scripts/gestos_mesa.gd").botao())
	right.add_child(Viva.botao())
	right.add_child(OptionsMenu.vozes(self))
	right.add_child(preload("res://scripts/ui/leitor.gd").botao_manual(self, "sinuca"))
	right.add_child(UITheme.botao_icone("gear", "Opções (Esc)", func(): options.visible = not options.visible))
	right.add_child(UITheme.botao_icone("sign-out", "Sair da mesa", func(): preload("res://scripts/ui/sair.gd").pede(self, _leave)))

	status_label = _label("", 18)
	status_label.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	status_label.grow_horizontal = Control.GROW_DIRECTION_BOTH
	status_label.grow_vertical = Control.GROW_DIRECTION_BEGIN
	status_label.offset_top = -18
	status_label.offset_bottom = -18
	layer.add_child(status_label)
	var bp := PanelContainer.new()   # placar de bolinhas no alto
	bp.add_theme_stylebox_override("panel", _panel_box(0.8))
	bp.set_anchors_preset(Control.PRESET_CENTER_TOP)
	bp.grow_horizontal = Control.GROW_DIRECTION_BOTH
	bp.position.y = 12
	layer.add_child(bp)
	balls_row = HBoxContainer.new()
	balls_row.add_theme_constant_override("separation", 4)
	balls_row.alignment = BoxContainer.ALIGNMENT_CENTER
	bp.add_child(balls_row)
	var sg := Hud.saguao(layer, "Sinuca — bola 8", "number-circle-eight", "Encaçape o seu grupo (lisas ou listradas) e depois a 8. Com 2 na mesa é 1 contra 1; com 3 ou 4, duplas.",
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
	guias_btn = UITheme.botao("", "target", Color(0.36, 0.34, 0.39), 16)
	guias_btn.tooltip_text = "Linhas que mostram para onde a bola vai. O dono da mesa escolhe e vale para todos."
	guias_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	guias_btn.focus_mode = Control.FOCUS_NONE
	guias_btn.pressed.connect(func():
		Settings.sinuca_guias = (Settings.sinuca_guias + 1) % Settings.GUIAS_SINUCA.size()
		Settings.save_settings())
	(sg.corpo as VBoxContainer).add_child(guias_btn)
	(sg.corpo as VBoxContainer).move_child(guias_btn, 3)

	_build_tip_pad(layer)
	banner = _label("", 40)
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
		if args.has("--mao"):   # teste: branca na mão
			game.ball_in_hand = true
			game.group = ["lisas", "listradas"]
			for b in [3, 11, 12]:
				game.potted[b] = true
			_after_change()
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
		var drag := InputEventMouseMotion.new()
		drag.position = mm.position
		drag.relative = Vector2(0, 40)
		for _f in 4:
			Input.parse_input_event(drag)
			await get_tree().process_frame
		await get_tree().process_frame
		print("FORÇA segurando: ", power)
		var rel := press.duplicate()
		rel.pressed = false
		Input.parse_input_event(rel)
		for _f in 3:
			await get_tree().process_frame
		print("TACOU: ", game.shot_id > 0, "  fase: ", game.phase)
	if args.has("--taco"):   # fotos do boneco no taco: de lado e de frente, sem força e com força
		_start_match()
		game.turn = order.find(my_seat)
		_set_look(my_seat, args[args.find("--taco") + 1])
		looks[my_seat] = args[args.find("--taco") + 1]
		aim = 0.0 if not args.has("--ang") else float(args[args.find("--ang") + 1])
		_after_change()
		var c := Camera3D.new()
		c.fov = 40
		world.add_child(c)
		for f in 4:
			power = 0.0 if f % 2 == 0 else 1.0
			charging = true
			for _k in 45:
				await get_tree().process_frame
			var alvo := holders[my_seat].position as Vector3
			var lado := Vector3(-sin(aim), 0, cos(aim))
			var fr := Vector3(cos(aim), 0, sin(aim))
			c.position = alvo + Vector3(0, 0.95, 0) + (lado * 2.3 + fr * 0.4 if f < 2 else fr * 2.2 + lado * 0.5)
			c.look_at(alvo + fr * 0.35 + Vector3(0, 0.62, 0))
			c.cull_mask = 0xFFFFF
			for _k in 3:
				c.current = true
				set_process(false)
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(path.replace(".png", "_%d.png" % f))
			set_process(true)
		get_tree().quit()
		return
	if args.has("--volta"):
		use_orbit = true
		orbit.yaw = float(args[args.find("--volta") + 1])
		orbit.pitch = float(args[args.find("--volta") + 2])
		orbit.dist = float(args[args.find("--volta") + 3])
	if args.has("--top"):
		use_top = true
	for _f in (150 if Net.is_client() else 40):
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(path)
	get_tree().quit()
