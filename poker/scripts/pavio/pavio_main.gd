## Mesa do Pavio Curto (até 4): um bacamarte de fuligem no meio, cartuchos cheios e secos embaralhados e truques na frente de cada um.
## Modos (Net.mode): SOLO, HOST ou CLIENT. O host roda pavio_game.gd; ninguém mais recebe a ordem dos cartuchos.
extends Control
const Teclas := preload("res://scripts/teclas.gd")

const Viva := preload("res://scripts/mesa_viva.gd")
const Moveis := preload("res://scripts/moveis.gd")
const Sala := preload("res://scripts/sala.gd")
const BichoFala := preload("res://scripts/bicho_fala.gd")
const PG := preload("res://scripts/pavio/pavio_game.gd")
const Toon := preload("res://scripts/toon.gd")
const Chars := preload("res://scripts/characters.gd")
const Roupas := preload("res://scripts/roupas.gd")
const Pistola := preload("res://scripts/pistola.gd")
const UITheme := preload("res://scripts/ui/ui_theme.gd")
const Hud := preload("res://scripts/ui/hud.gd")
const OptionsMenu := preload("res://scripts/ui/options_menu.gd")
const Sfx := preload("res://scripts/sfx.gd")
const Olhar := preload("res://scripts/olhar.gd")

const SEATS := 4
const TABLE_Y := 0.7625
const TABLE_R := 1.0
const OWN_LAYER := 2
const SEAT_PREF := [2, 1, 3]
const NEXT_ROUND := 7.0
const IDLE_SECS := 45.0          # online: quem some por tanto tempo tem a vez jogada sozinha
const T_TIRO := 2.7              # quanto dura cada cena na mesa
const T_TRUQUE := 1.1
const T_CARGA := 3.4
const CHEIO := Color(0.86, 0.16, 0.13)
const SECO := Color(0.78, 0.76, 0.69)

var kinds: Array = ["you", "empty", "empty", "empty"]
var names: Array = ["", "", "", ""]
var looks: Array = ["human", "human", "human", "human"]
var faces := {}
var peer_seat := {}
var game: RefCounted
var order: Array = []
var my_seat := 0
var state := {}
var _bots_running := false
var _round_scheduled := -1
var _last_round := -1
var _idle := 0
var _pronto_em := 0.0            # (host) quando a mesa de todo mundo já mostrou a última jogada
var _carga_vista := -1
var _relogio := 0.0

# --- o que está acontecendo na mesa (cada tela anima a sua)
var _chegando: Array = []        # estados que ainda não foram mostrados
var _mostrando := false
var _ultimo_ev := -1
var _cena := {}                  # {de, em, t, fase}: alguém com o bacamarte na mão
var _coice := 0.0
var _pos_arma := Transform3D()
var _segura: Node3D               # quem está com as mãos no bacamarte
var _pendente := ""              # truque esperando eu escolher em quem
var _ultima_vez := ""

# --- cena
var font: Font
var world: Node3D
var camera: Camera3D
var head_pivot: Node3D
var head_yaw := 0.0
var olhar: Node
var head_pitch := -0.5
var orbit: Node3D
var third_person := false
var btn_cam: Button
var seat_nodes: Array = []
var body_nodes: Array = []
var toons: Array = []
var tags: Array = []
var voices: Array = []
var center: Node3D               # truques, ferraduras e cartuchos em cima da mesa
var arma: Node3D

# --- interface
var info_title: Label
var log_label: Label
var status_label: Label
var faixa: HBoxContainer
var fila_box: HBoxContainer
var truques_box: HBoxContainer
var alvos_box: HBoxContainer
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
		tag.position = Vector3(0, 1.5, 0)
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
	orbit.dist = 2.7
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
	for k in range(SEAT_PREF.size() - 1, -1, -1):
		var s: int = SEAT_PREF[k]
		if kinds[s] == "bot":
			kinds[s] = "empty"
			names[s] = ""
			looks[s] = "human"
			return


func _gi(seat: int) -> int:
	return order.find(seat)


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
	game = PG.new(ns)
	_after_change()


func _agora() -> float:
	return _relogio


func _after_change() -> void:
	var seated := 0
	for k in kinds:
		if k != "empty":
			seated += 1
	Net.room_players = seated
	if game != null:   # os bichos e a rodada seguinte esperam a cena acabar
		var dura := 0.0
		if int(game.evento.n) != int(state.get("evento", {}).get("n", -1)) or not _chegando.is_empty():
			dura = T_TIRO if game.evento.tipo == "tiro" else (T_TRUQUE if game.evento.tipo == "truque" else 0.0)
		if game.carga != _carga_vista:
			_carga_vista = game.carga
			dura += T_CARGA
		_pronto_em = maxf(_agora(), _pronto_em) + dura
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
		Net.after(self, NEXT_ROUND * (1.5 if was_match else 1.0) + maxf(0.0, _pronto_em - _agora()), func():
			if game != null and game.round_number == rn and game.phase != "play":
				Viva.entre_rodadas(self)   # quem chegou no meio entra agora
				game.next_round()
				_after_change())
	_watch_idle()
	_run_bots()


## Online: ninguém trava a mesa. Quem fica parado na vez tem a jogada feita sozinha.
func _watch_idle() -> void:
	_idle += 1
	if peer_seat.is_empty() or game == null or game.phase != "play" or kinds[order[game.turn]] == "bot":
		return
	var mine := _idle
	await get_tree().create_timer(IDLE_SECS + maxf(0.0, _pronto_em - _agora())).timeout
	if mine != _idle or game == null or game.phase != "play":
		return
	var gi: int = game.turn
	var mv: Array = game.bot_move(gi)
	_do(gi, mv[0], mv[1], mv[2])
	_after_change()


func _snap_for(seat: int) -> Dictionary:
	var s := {"kinds": kinds.duplicate(), "names": names.duplicate(), "looks": looks.duplicate(), "order": order.duplicate(), "lobby": game == null}
	if game != null:
		s.merge(game.snapshot(_gi(seat)))
	return s


func _run_bots() -> void:
	if _bots_running or game == null:
		return
	_bots_running = true
	while game != null and game.phase == "play" and kinds[order[game.turn]] == "bot":
		await get_tree().create_timer(maxf(0.0, _pronto_em - _agora()) + randf_range(0.9, 1.9)).timeout
		if game == null or game.phase != "play" or kinds[order[game.turn]] != "bot":
			break
		var gi: int = game.turn
		var mv: Array = game.bot_move(gi)
		if mv[0] == "atira" and randf() < 0.3:
			_toon(order[gi], "think")
		if _do(gi, mv[0], mv[1], mv[2]) != "":   # nunca deveria: mas a mesa não pode travar
			_do(gi, "atira", "", mv[2] if mv[0] == "atira" else gi)
		_after_change()
	_bots_running = false


## A cara e a fala de cada um saem junto com o estouro, não antes: por isso esperam a cena.
func _do(gi: int, action: String, truque := "", alvo := -1) -> String:
	if game == null or gi < 0:
		return "a partida não começou"
	var err := ""
	match action:
		"usa": err = game.usa(gi, truque, alvo)
		"atira": err = game.atira(gi, alvo)
		_: err = "ação desconhecida"
	if err != "":
		return err
	var espera := maxf(0.0, _pronto_em - _agora())
	var ev: Dictionary = game.evento
	if action == "usa":
		if truque in PG.COM_ALVO:
			_depois(espera + 0.5, order[alvo], "shock")
		return ""
	var leva: int = order[ev.leva]
	var de: int = order[ev.de]
	espera += 1.55
	if ev.cheio:
		if int(ev.dano) > 0:
			_depois(espera, leva, "bust" if ev.caiu else "shock")
			if leva != de:
				_depois(espera + 0.4, de, "raise")
		else:
			_depois(espera, leva, "win")
	elif int(ev.em) == int(ev.de):
		_depois(espera, de, "check")
	else:
		_depois(espera, de, "lose")
	if game.phase != "play":
		_depois(espera + 1.4, order[game.winner], "win")
	return ""


func _depois(secs: float, seat: int, kind: String) -> void:
	Net.after(self, secs, func(): _toon(seat, kind))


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
			if not looks.has(c.id):
				looks[s] = c.id
				break
	_after_change()
	Viva.vagou(self)


## Cliente manda "usa:truque:alvo" ou "atira::alvo" (alvo = número do jogador na mesa).
func _on_action_requested(id: int, action: String, _amount: int) -> void:
	if action == "assistir" and peer_seat.has(id):
		Viva.troca(self, peer_seat[id])
		return
	if game == null or not peer_seat.has(id):
		return
	var parts := action.split(":")
	if parts.size() != 3 or not parts[0] in ["usa", "atira"]:
		return
	if _do(_gi(peer_seat[id]), parts[0], parts[1], int(parts[2]) if parts[2].is_valid_int() else -1) == "":
		_after_change()


func _mine(action: String, truque := "", alvo := -1) -> void:
	if state.is_empty() or state.get("lobby", true):
		return
	_pendente = ""
	if Net.is_client():
		Net.request_action("%s:%s:%d" % [action, truque, alvo], 0)
		return
	var err := _do(_gi(my_seat), action, truque, alvo)
	if err != "":
		Net.toast(err.capitalize() if err.length() < 3 else err[0].to_upper() + err.substr(1), 2.0)
		return
	_after_change()


func _leave() -> void:
	if Net.world and Net.is_host():
		Net.start_group("lobby")
		return
	Net.world = false
	Net.leave()
	Net.vai("res://scenes/menu.tscn")


# ---------------------------------------------------------------- mostrar uma jogada de cada vez

## O estado novo espera a vez dele: primeiro a mesa vê o tiro, só depois as ferraduras somem.
func _set_state(snap: Dictionary) -> void:
	if not is_inside_tree():   # já estou saindo da mesa
		return
	_chegando.append(snap)
	if not _mostrando:
		_consome()


func _consome() -> void:
	_mostrando = true
	while not _chegando.is_empty():
		var s: Dictionary = _chegando.pop_front()
		var ev: Dictionary = s.get("evento", {})
		var n := int(ev.get("n", -1))
		var novo: bool = not state.is_empty() and not state.get("lobby", true) and n != _ultimo_ev and n >= 0
		var carregou: bool = not s.get("lobby", true) and int(s.carga) != int(state.get("carga", -1))
		if _chegando.size() > 3:   # fiquei para trás (internet lenta): pula as cenas velhas
			novo = false
		_ultimo_ev = n
		if novo and ev.tipo == "tiro":
			await _cena_tiro(ev)
			if not is_inside_tree():
				return
		_aplica(s)
		if novo and ev.tipo == "truque":
			await _cena_truque(ev, s)
			if not is_inside_tree():
				return
		if carregou and _chegando.size() < 3:
			await _cena_carga(s)
			if not is_inside_tree():
				return
	_mostrando = false
	refresh()


func _espera(secs: float) -> void:
	await get_tree().create_timer(secs).timeout


func _aplica(snap: Dictionary) -> void:
	state = snap
	kinds = snap.kinds.duplicate()
	names = snap.names.duplicate()
	looks = snap.looks.duplicate()
	order = snap.order.duplicate()
	Viva.aviso(self)
	refresh()


## Pega o bacamarte, mira tremendo, clique ou KABUM.
func _cena_tiro(ev: Dictionary) -> void:
	if int(ev.de) >= order.size() or int(ev.em) >= order.size():
		return
	var de: int = order[ev.de]
	var em: int = order[ev.em]
	_cena = {"de": de, "em": em, "t": 0.0, "bum": false}
	refresh()
	_som("sacar", arma.global_position)
	await _espera(1.5)
	if not is_inside_tree() or toons[de] == null:
		_cena = {}
		return
	_cena.bum = true
	_coice = 1.0 if ev.cheio else 0.15
	var cao := arma.find_child("Cao", true, false) as Node3D
	if cao != null:
		var tw := cao.create_tween()
		tw.tween_property(cao, "rotation:x", -0.7, 0.04)
		tw.tween_property(cao, "rotation:x", 0.0, 0.3).set_delay(0.25)
	if not ev.cheio:
		_som("clique", _boca(), 4.0)
		Pistola.fumaca(world, _boca(), 0.02, Color(0.9, 0.9, 0.88, 0.5), Vector3(0, 0.16, 0))
	else:
		var leva: int = order[ev.leva]
		var cara: Vector3 = toons[em].olhos_mundo() if em != my_seat or third_person else camera.global_position - camera.global_basis.z * 0.3
		Pistola.efeito(world, _boca(), cara, de != my_seat, camera, func() -> Variant: return _boca() if is_inside_tree() else null, "escopeta")
		if str(ev.como).begins_with("espelho"):
			_som("tinido", cara, 2.0)
			_grita(em, "DEVOLVEU!", Color(0.6, 0.9, 1))
			await _espera(0.35)
			if not is_inside_tree():
				return
			Pistola.efeito(world, cara, _boca(), true, camera, func() -> Variant: return null, "pistola")
		if str(ev.como).ends_with("panela"):
			_som("bonk", toons[leva].olhos_mundo(), 3.0)
			_grita(leva, "TÓIM!", Color(0.85, 0.88, 0.95))
		else:
			toons[leva].scorch(3.6)
			_som("grito" if randf() < 0.4 else "bonk", toons[leva].olhos_mundo())
			_grita(leva, "-%d" % int(ev.dano), Color(1, 0.4, 0.3))
			if leva == my_seat:
				_balanca()
	await _espera(T_TIRO - 1.5 - 0.5)
	_cena = {}


## Quem usou levanta o truque no ar; os que têm alvo voam até ele.
func _cena_truque(ev: Dictionary, s: Dictionary) -> void:
	if int(ev.de) >= order.size() or int(ev.em) >= order.size():
		return
	var de: int = order[ev.de]
	var em: int = order[ev.em]
	var k := str(ev.truque)
	var n := _modelo(k, world, 1.7)
	var a: Vector3 = seat_nodes[de].global_transform * Vector3(0.1, TABLE_Y + 0.06, -0.5)
	var topo := a + Vector3(0, 0.3, 0)
	var fim: Vector3 = seat_nodes[em].global_transform * Vector3(0, TABLE_Y + 0.55, -0.35) if em != de else topo
	n.global_position = a
	n.rotation.y = seat_nodes[de].global_rotation.y
	var tw := n.create_tween()
	tw.tween_property(n, "global_position", topo, 0.25).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(n, "rotation:y", n.rotation.y + TAU, 0.6)
	tw.tween_property(n, "global_position", fim, 0.25)
	tw.tween_property(n, "scale", Vector3.ONE * 0.01, 0.2)
	tw.tween_callback(n.queue_free)
	_som({"olho": "vidro", "manivela": "tambor", "pimenta": "chama", "panela": "tinido", "bolo": "cel_come", "ima": "ficha", "espelho": "tinido", "sineta": "sino"}.get(k, "clique"), a)
	if k == "ima" and ev.has("levou"):
		_grita(de, PG.TRUQUES[str(ev.levou)][0].to_upper() + "!", Color(1, 0.6, 0.55))
	elif k == "sineta":
		_grita(em, "Zzz...", Color(0.75, 0.85, 1))
	if k == "olho" and de == my_seat:   # conta o que vi
		var ja: int = s.gastos.size()
		var falas: Array = []
		var visto: Array = s.sabe.keys()
		visto.sort()
		for i in visto:
			falas.append("%dº: %s" % [int(i) - ja + 1, "CHEIO" if s.sabe[i] else "seco"])
		Net.toast("O olho de vidro viu, contando do próximo:\n" + "   ".join(falas), 4.0)
	await _espera(T_TRUQUE - 0.2)


## Carga nova: os cartuchos aparecem em pé no meio da mesa, todo mundo conta, e eles somem para dentro do cano.
func _cena_carga(s: Dictionary) -> void:
	var l: Array = []
	var n: int = int(s.cheios) + int(s.secos)
	Net.toast("%d %s e %d %s" % [int(s.cheios), "CHEIO" if int(s.cheios) == 1 else "CHEIOS", int(s.secos), "seco" if int(s.secos) == 1 else "secos"], 2.6)
	for k in n:
		var c := _modelo("cheio" if k < int(s.cheios) else "seco", world, 1.9)
		var a := -PI / 2 + (k + 0.5) * TAU / n
		c.global_position = Vector3(cos(a) * 0.27, TABLE_Y, sin(a) * 0.27)
		c.scale = Vector3.ONE * 0.01
		var tw := c.create_tween()
		tw.tween_interval(k * 0.1)
		tw.tween_property(c, "scale", Vector3.ONE * 1.9, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_callback(func(): _som("pedra", c.global_position, -4.0))
		l.append(c)
	await _espera(2.1)
	if not is_inside_tree():
		return
	l.shuffle()
	for k in l.size():
		var c: Node3D = l[k]
		var tw := c.create_tween()
		tw.tween_interval(k * 0.07)
		tw.tween_property(c, "global_position", arma.global_position + Vector3(0, 0.05, 0), 0.2)
		tw.parallel().tween_property(c, "scale", Vector3.ONE * 0.3, 0.2)
		tw.tween_callback(c.queue_free)
	_som("fecha_arma", arma.global_position)
	await _espera(T_CARGA - 2.1 - 0.4)


func _som(nome: String, em: Vector3, db := 0.0) -> void:
	Pistola.toca(world, Sfx.get_sound(nome), em, 0.0, db)


func _boca() -> Vector3:
	return (arma.find_child("Boca", true, false) as Node3D).global_position


## Palavra que pula em cima de alguém.
func _grita(seat: int, texto: String, c: Color) -> void:
	var l := Label3D.new()
	l.text = texto
	l.font = UITheme.title_font()
	l.font_size = 90
	l.pixel_size = 0.0016
	l.outline_size = 22
	l.modulate = c
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	world.add_child(l)
	var em: Vector3 = seat_nodes[seat].global_position + Vector3(0, 1.5, 0)
	if seat == my_seat and not third_person:
		em = camera.global_transform * Vector3(0, 0.12, -1.0)
	l.global_position = em
	l.scale = Vector3.ONE * 0.2
	var tw := l.create_tween()
	tw.tween_property(l, "scale", Vector3.ONE, 0.15).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.parallel().tween_property(l, "global_position", em + Vector3(0, 0.12, 0), 0.9)
	tw.tween_property(l, "modulate:a", 0.0, 0.3)
	tw.tween_callback(l.queue_free)


## Levei um tiro: a câmera pula para trás e volta.
func _balanca() -> void:
	var tw := camera.create_tween()
	tw.tween_property(camera, "rotation", Vector3(0.3, randf_range(-0.12, 0.12), randf_range(-0.15, 0.15)), 0.07)
	tw.tween_property(camera, "rotation", Vector3.ZERO, 0.7).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


# ---------------------------------------------------------------- desenho

## Cadeira "s" fica num círculo; quem olha sempre está embaixo (v = 0 fica de frente para a câmera).
func _seat_angle(s: int) -> float:
	return PI / 2 + ((s - my_seat + SEATS) % SEATS) * TAU / SEATS


func refresh() -> void:
	for s in SEATS:
		body_nodes[s].visible = kinds[s] != "empty"
		seat_nodes[s].visible = kinds[s] != "empty" or state.get("lobby", true)
		var id := "human" if kinds[s] == "empty" else str(looks[s])
		var gi := order.find(s)
		if gi >= 0 and not state.get("lobby", true) and gi < state.players.size() and state.players[gi].panela:
			id = _de_panela(id)
		_set_look(s, id)
	_apply_faces()
	_draw_center()
	_update_hud()


## O mesmo bicho com a panela na cabeça (campo "hat" do visual).
static func _de_panela(id: String) -> String:
	var p := id.split("#")
	while p.size() < 2:
		p.append("")
	p[1] = "panela"
	return "#".join(p)


static func _modelo(nome: String, pai: Node3D, tam := 1.0) -> Node3D:
	var n := Moveis.model("pavio_" + nome)
	n.scale = Vector3.ONE * tam
	pai.add_child(n)
	return n


func _draw_center() -> void:
	for c in center.get_children():
		c.queue_free()
	if state.get("lobby", true):
		return
	for gi in state.players.size():
		var p: Dictionary = state.players[gi]
		var base := Node3D.new()
		center.add_child(base)
		base.transform = seat_nodes[order[gi]].transform
		for k in int(p.vidas):
			_modelo("ferradura", base, 1.15).position = Vector3((k - 1.5) * 0.095, TABLE_Y, -0.83)
		var n: int = p.truques.size()
		for k in n:
			var m := _modelo(str(p.truques[k]), base, 1.05)
			m.position = Vector3((k - (n - 1) / 2.0) * 0.125, TABLE_Y, -0.6 - (0.03 if k % 2 else 0.0))
			m.rotation.y = PI + (k * 1.7 - n) * 0.09   # de frente para o dono
		if p.espelho:   # armado: em pé na borda, virado para a mesa
			var e := _modelo("espelho", base, 1.5)
			e.position = Vector3(0.36, TABLE_Y + 0.13, -0.7)
			e.rotation = Vector3(-PI / 2 + 0.2, 0, 0)
	var g: Array = state.gastos
	for k in g.size():   # os que já saíram ficam deitados em volta do meio: dá para contar
		var c := _modelo("cheio" if g[k] else "seco", center, 1.25)
		var a := -PI / 2 + (k + 0.5) * TAU / 8.0
		c.position = Vector3(cos(a) * 0.38, TABLE_Y + 0.019, sin(a) * 0.38)
		c.rotation = Vector3(PI / 2, -a + 0.6, 0)
	if state.pimenta:
		_modelo("pimenta", center, 1.5).position = Vector3(0.14, TABLE_Y, 0.12)


func _nome(gi: int) -> String:
	return "Você" if order[gi] == my_seat else str(state.players[gi].name)


func _update_hud() -> void:
	var lobby: bool = state.get("lobby", true)
	lobby_panel.visible = lobby
	var hosting := not Net.is_client()
	lobby_buttons.visible = hosting
	Hud.enche_vagas(lobby_list, kinds, names, my_seat)
	for s in SEATS:
		tags[s].text = names[s] if lobby and kinds[s] != "empty" and s != my_seat else ""
		tags[s].modulate = Color.WHITE
	for b in [fila_box, truques_box, alvos_box, faixa]:
		Hud.limpa(b)
	info_title.get_parent().get_parent().visible = not lobby
	if lobby:
		log_label.text = ""
		status_label.text = "Chame bichos ou amigos e clique em Começar" if hosting else "Esperando o host começar..."
		Hud.aviso(status_label, false)
		return
	var ps: Array = state.players
	var my_gi := order.find(my_seat)
	var turn := int(state.turn)
	var play: bool = state.phase == "play"
	info_title.text = "RODADA %d  •  ganha quem levar %d" % [int(state.round_number), int(state.target)]
	log_label.text = "\n".join(state.log.slice(0, 4))
	for k in ps.size():   # você primeiro, depois na ordem da mesa
		var gi := (maxi(my_gi, 0) + k) % ps.size()
		var p: Dictionary = ps[gi]
		var et := "%d %s" % [int(p.score), "vitória" if int(p.score) == 1 else "vitórias"]
		var cor := Color(0.3, 0.28, 0.34, 0.9)
		var fora := int(p.vidas) <= 0
		if fora:
			et = "FORA"
		elif p.cochila:
			et = "COCHILANDO"
			cor = Color(0.25, 0.4, 0.75)
		elif p.panela and p.espelho:
			et = "PANELA + ESPELHO"
			cor = Color(0.35, 0.5, 0.55)
		elif p.panela:
			et = "PANELA"
			cor = Color(0.42, 0.44, 0.5)
		elif p.espelho:
			et = "ESPELHO"
			cor = Color(0.2, 0.5, 0.62)
		Hud.jogador(faixa, order[gi], str(p.name), et, cor, "%d / %d" % [int(p.vidas), PG.VIDAS], gi == turn and play, fora)
	_desenha_fila()
	var livre: bool = play and turn == my_gi and not _mostrando and my_gi >= 0 and int(ps[my_gi].vidas) > 0
	if my_gi >= 0:
		_desenha_truques(ps[my_gi], livre)
	if livre:
		_desenha_alvos(my_gi)
	if not play:
		var w := int(state.winner)
		var fim: bool = state.phase == "match_over"
		status_label.text = "%s ganhou a %s!" % [_nome(w), "PARTIDA" if fim else "rodada"]
		if _last_round != int(state.round_number):
			_last_round = int(state.round_number)
			var extra := ""
			if fim and w == my_gi:
				extra = "\n+%s fichas" % Settings.fmt(Settings.premio("pavio"))
			_show_banner(("VOCÊ GANHOU!" + extra) if w == my_gi else "%s ganhou" % str(ps[w].name), w == my_gi)
	elif not _cena.is_empty():
		var e: int = _cena.em
		status_label.text = "%s mira em %s..." % [_nome(order.find(_cena.de)), "si mesmo" if e == _cena.de else _nome(order.find(e)).to_lower() if e == my_seat else str(names[e])]
	elif livre:
		status_label.text = "Usar %s em quem?" % PG.TRUQUES[_pendente][0] if _pendente != "" else "SUA VEZ: use truques e depois atire"
		var chave := "%d:%d" % [int(state.round_number), int(state.evento.n)]
		if _ultima_vez != chave:
			_ultima_vez = chave
			sfx.stream = Sfx.turn()
			sfx.play()
	elif my_gi >= 0 and int(ps[my_gi].vidas) <= 0:
		status_label.text = "Você saiu desta rodada. Vez de %s" % _nome(turn)
	else:
		status_label.text = "Vez de %s..." % _nome(turn) if turn != my_gi else ""
	Hud.aviso(status_label, livre)


## A fila de cartuchos: os que já saíram, coloridos e apagados; os que faltam, "?"; o que você espiou, aceso.
func _desenha_fila() -> void:
	var g: Array = state.gastos
	var n: int = g.size() + int(state.restam)
	for k in n:
		var saiu := k < g.size()
		var sei: bool = not saiu and state.sabe.has(k)
		var cor := Color(0.16, 0.14, 0.18, 0.92)
		if saiu or sei:
			cor = CHEIO if (g[k] if saiu else state.sabe[k]) else SECO
		var p := PanelContainer.new()
		var sb := Hud.caixa(cor.darkened(0.55) if saiu else cor, 6, 0, 0)
		sb.set_border_width_all(3 if k == g.size() else 1)
		sb.border_color = UITheme.GOLD if k == g.size() else Color(1, 1, 1, 0.25)
		p.add_theme_stylebox_override("panel", sb)
		p.custom_minimum_size = Vector2(24, 36)
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var l := Hud.texto("" if saiu or sei else "?", 18)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		p.add_child(l)
		fila_box.add_child(p)
	var c: int = int(state.cheios) - g.count(true)
	var t := Hud.texto("  faltam  %d %s  e  %d %s%s" % [c, "cheio" if c == 1 else "cheios", int(state.restam) - c, "seco" if int(state.restam) - c == 1 else "secos",
		"   •   APIMENTADO: tira 2" if state.pimenta else ""], 17, Color(1, 0.6, 0.4) if state.pimenta else UITheme.INK)
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	fila_box.add_child(t)


func _desenha_truques(eu: Dictionary, livre: bool) -> void:
	for k in eu.truques:
		var t: String = k
		var b := Button.new()
		b.custom_minimum_size = Vector2(104, 92)
		b.text = PG.TRUQUES[t][0]
		b.icon = load("res://assets/icons/item_pavio_%s.png" % t)
		b.expand_icon = true
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.add_theme_font_size_override("font_size", 14)
		b.tooltip_text = PG.TRUQUES[t][1]
		b.focus_mode = Control.FOCUS_NONE
		b.disabled = not livre
		for st in ["normal", "hover", "pressed", "disabled"]:
			var sb := Hud.caixa(Color(0.2, 0.13, 0.09, 0.92) if st != "hover" else Color(0.36, 0.23, 0.13, 0.96), 12, 6, 6)
			sb.set_border_width_all(2)
			sb.border_color = UITheme.GOLD if _pendente == t else Color(0.6, 0.42, 0.22, 0.8)
			b.add_theme_stylebox_override(st, sb)
		if livre:
			UITheme.add_juice(b)
		b.pressed.connect(func():
			if t in PG.COM_ALVO:
				_pendente = "" if _pendente == t else t
				refresh()
			else:
				_mine("usa", t))
		truques_box.add_child(b)


func _desenha_alvos(my_gi: int) -> void:
	var ps: Array = state.players
	for k in range(1, ps.size() + 1):   # os outros primeiro, você por último
		var gi := (my_gi + k) % ps.size()
		if int(ps[gi].vidas) <= 0 or (_pendente != "" and gi == my_gi):
			continue
		var g := gi
		var b := UITheme.botao("Em mim mesmo" if gi == my_gi else str(ps[gi].name), "target" if _pendente == "" else "hand",
			Color(0.42, 0.34, 0.3) if gi == my_gi else (UITheme.RED if _pendente == "" else UITheme.BLUE), 18)
		b.custom_minimum_size = Vector2(150, 46)
		b.focus_mode = Control.FOCUS_NONE
		b.tooltip_text = "Se for seco, você joga de novo" if gi == my_gi else ("Atirar em %s" % ps[gi].name if _pendente == "" else "")
		var tr := _pendente
		b.pressed.connect(func():
			if tr != "":
				_mine("usa", tr, g)
			else:
				_mine("atira", "", g))
		alvos_box.add_child(b)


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


func _process(delta: float) -> void:
	_relogio += delta
	olhar.pausado = options.visible
	head_yaw = olhar.yaw
	head_pitch = olhar.pitch
	head_pivot.rotation = Vector3(head_pitch, head_yaw, 0)
	_anda_arma(delta)
	var alvo := -1   # todo mundo olha para quem está jogando; quem joga olha para o alvo
	var actor := -1
	if not _cena.is_empty():
		actor = _cena.de
		alvo = _cena.em
	elif not state.is_empty() and not state.get("lobby", true) and state.phase == "play":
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
			var olha := alvo if s == actor else actor
			if olha >= 0 and olha != s:
				target = seat_nodes[olha].global_position + Vector3(0, 1.2, 0)
			elif s == actor and alvo == s:
				target = arma.global_position
			Olhar.vira(t, seat_nodes[s], target, rostos, delta, 5.0)
		t.mic_level = Settings.mic_level if s == my_seat else voices[s].level
		if tags[s] != null and s != my_seat and voices[s].talking():
			tags[s].modulate = Color(0.55, 1, 0.6)
		Hud.falando(faixa, s, s != my_seat and voices[s].talking())


## Descansa deitado no meio; na cena, vai para as mãos de quem atira e aponta (para o próprio focinho, virado ao contrário).
func _anda_arma(delta: float) -> void:
	_coice = move_toward(_coice, 0.0, delta * 2.2)
	var alvo := Transform3D(Basis(Vector3.UP, 0.6) * Basis(Vector3.BACK, PI / 2), Vector3(-0.03, TABLE_Y + 0.045, 0.0))
	var t: Node3D = null
	if not _cena.is_empty() and toons[_cena.de] != null and toons[_cena.em] != null:
		_cena.t = float(_cena.t) + delta
		t = toons[_cena.de]
		var eu: bool = _cena.de == my_seat and not third_person
		var b := camera.global_basis.orthonormalized() if eu else t.global_basis.orthonormalized()
		var p := Vector3()
		var olha := Vector3()
		if _cena.de == _cena.em:   # no próprio focinho
			if not _cena.has("cara"):   # o rosto como estava antes: senão ele se curva para a arma e a arma foge dele
				_cena.cara = t.olhos_mundo() - Vector3(0, 0.05, 0)
			var cara: Vector3 = camera.global_position if eu else _cena.cara
			p = cara - b.z * (0.95 if eu else 0.5) - b.y * (0.17 if eu else 0.1) + b.x * 0.03
			olha = cara - b.y * 0.02
		else:
			olha = toons[_cena.em].olhos_mundo() - Vector3(0, 0.08, 0)
			if eu:
				p = camera.global_transform * Vector3(0.16, -0.24, -0.5)
			else:
				var o: Vector3 = t.body.global_transform * (t._shoulder[1] as Vector3)
				p = o + b * Vector3(0.02, -0.06, -0.24) * float(t.body.global_basis.get_scale().x)
		var medo := 0.006 if _cena.de == _cena.em and not _cena.bum else 0.002
		p += Vector3(sin(_cena.t * 57.0), cos(_cena.t * 49.0), sin(_cena.t * 41.0)) * medo
		var z := (p - olha).normalized()   # o cano aponta para -Z
		p += z * 0.12 * _coice
		var x := Vector3.UP.cross(z).normalized()
		alvo = Transform3D(Basis(x, z.cross(x), z) * Basis(Vector3.RIGHT, 0.45 * _coice), p)
	_pos_arma = _pos_arma.interpolate_with(alvo, clampf(delta * (9.0 if t != null else 5.0), 0.0, 1.0)).orthonormalized()
	arma.global_transform = _pos_arma
	if t != null and float(_cena.t) > 0.12:   # as duas mãos: cabo e guarda-mão
		var g := _pos_arma.basis
		_segura = t
		t._pousada = [false, false]   # as mãos largam a mesa
		t.agarra(1, _pos_arma * Vector3(0.014, -0.006, 0.13), -g.z - g.y * 0.35, -g.x, "arma")
		t.agarra(0, _pos_arma * Vector3(-0.004, -0.004, -0.09), g.x * 0.75 - g.z * 0.7, g.y, "tubo")
	elif t == null and _segura != null:   # devolveu a arma: as mãos voltam para a mesa
		if is_instance_valid(_segura):
			_segura.hold = [null, null]
		_segura = null


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match Teclas.de(event, "mesa"):
			KEY_ESCAPE:
				if _pendente != "":
					_pendente = ""
					refresh()
				else:
					options.visible = not options.visible
			KEY_V: _toggle_view()
		return
	if third_person and orbit.handle(event):
		return


# ---------------------------------------------------------------- construção

## Sala pronta (paredes, móveis, luz, jukebox): scripts/sala.gd.
func _build_room() -> void:
	Sala.build(world, {"jogo": "pavio", "parede": Color(0.36, 0.2, 0.11), "tapete_tam": Vector2(4.4, 4.4), "mesa_y": TABLE_Y, "cartaz_x": -0.9,
		"destaque": Color(1, 0.55, 0.25)})


func _build_table() -> void:
	world.add_child(Moveis.model("pavio_mesa"))
	arma = Moveis.model("pavio_bacamarte")
	world.add_child(arma)
	_pos_arma = Transform3D(Basis(Vector3.UP, 0.6) * Basis(Vector3.BACK, PI / 2), Vector3(-0.03, TABLE_Y + 0.045, 0.0))
	arma.global_transform = _pos_arma


func _build_chair(seat: Node3D) -> void:
	Moveis.chair(seat)


# ---------------------------------------------------------------- interface

func _label(text: String, size: int) -> Label:
	var l := Label.new()
	l.text = text
	l.add_theme_font_override("font", font)
	l.add_theme_font_size_override("font_size", size)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	return l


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

	var right := HBoxContainer.new()
	right.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	right.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	right.position = Vector2(-12, 12)
	right.add_theme_constant_override("separation", 6)
	layer.add_child(right)
	btn_cam = UITheme.botao_icone("eye", "Trocar a câmera: olhos, em volta da mesa e livre (V)\nPara olhar em volta: botão direito, setas do teclado ou o mouse na lateral", _toggle_view)
	right.add_child(btn_cam)
	var info_btn := UITheme.botao_icone("info", "", func(): pass)
	right.add_child(info_btn)
	Hud.ao_passar(layer, info_btn, [info], 60)
	right.add_child(preload("res://scripts/gestos_mesa.gd").botao())
	right.add_child(Viva.botao())
	right.add_child(UITheme.botao_icone("gear", "Opções (Esc)", func(): options.visible = not options.visible))
	right.add_child(UITheme.botao_icone("sign-out", "Sair da mesa", _leave))

	var tray := PanelContainer.new()
	tray.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	tray.grow_vertical = Control.GROW_DIRECTION_BEGIN
	tray.add_theme_stylebox_override("panel", Hud.fundo_bandeja())
	tray.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(tray)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 8)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	tray.add_child(col)
	status_label = _label("", 18)
	status_label.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	col.add_child(status_label)
	var linhas: Array = []
	for k in 3:
		var h := HBoxContainer.new()
		h.alignment = BoxContainer.ALIGNMENT_CENTER
		h.add_theme_constant_override("separation", 5 if k == 0 else 8)
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(h)
		linhas.append(h)
	fila_box = linhas[0]
	alvos_box = linhas[1]
	truques_box = linhas[2]

	var sg := Hud.saguao(layer, "Pavio Curto", "target", "O bacamarte é carregado com cartuchos cheios e secos, embaralhados. Atire em alguém ou em você mesmo: seco em você, joga de novo; cheio, perde uma ferradura. Antes de atirar, use seus truques. O último com ferradura ganha. (É só fuligem: ninguém se machuca.)",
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

## "-- --shot arquivo.png [--deal] [--third] [--mira outro|eu|bicho] [--fim]": começa com 4 na mesa.
func _screenshot_mode(path: String, args: PackedStringArray) -> void:
	if args.has("--deal") and not Net.is_client():
		seed(5)
		_add_bot()
		_bots_running = true
		_start_match()
		game.turn = _gi(my_seat)
		game.players[1].panela = true
		game.players[2].espelho = true
		game.gastos = [true, false]
		game.players[0].sabe = {3: true}
		game.carga += 0
		_after_change()
		await get_tree().create_timer(4.5).timeout
	var j := args.find("--joga")   # "--joga 7": partida correndo; a foto sai aos 7 s
	if j != -1:
		_add_bot()
		_add_bot()
		_start_match()
		if args.has("--carga"):
			seed(3)
		else:
			game.turn = 1
			_run_bots()
		await get_tree().create_timer(float(args[j + 1])).timeout
	if args.has("--third"):
		_toggle_view()
	var m := args.find("--mira")
	if m != -1:
		var q: Array = {"outro": [0, 1], "eu": [0, 0], "bicho": [1, 1], "em_mim": [2, 0]}[args[m + 1]]
		_cena = {"de": order[q[0]], "em": order[q[1]], "t": 0.0, "bum": false}
		await get_tree().create_timer(1.2).timeout
	for _f in (150 if Net.is_client() else 40):
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(path)
	get_tree().quit()
