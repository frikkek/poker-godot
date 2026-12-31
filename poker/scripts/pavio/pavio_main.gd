## Mesa do Pavio Curto (até 4): uma espingarda no meio, cartuchos cheios e secos embaralhados e itens na frente de cada um.
## Como cada item é usado (mãos, peças, sons): usos.gd.
## Modos (Net.mode): SOLO, HOST ou CLIENT. O host roda pavio_game.gd; ninguém mais recebe a ordem dos cartuchos.
extends Control
const Teclas := preload("res://scripts/teclas.gd")

const Viva := preload("res://scripts/mesa_viva.gd")
const Moveis := preload("res://scripts/moveis.gd")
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

const Usos := preload("res://scripts/pavio/usos.gd")
const Porao := preload("res://scripts/pavio/porao.gd")
const Mira := preload("res://scripts/pavio/mira.gd")
const Regras := preload("res://scripts/pavio/regras.gd")
const SEATS := 4
const TABLE_Y := 0.6425
const TABLE_R := 0.9            # meio lado do pano (a mesa é quadrada; a moldura vai até 1,0)
const CADEIRA := 1.35
const OWN_LAYER := 2
const SEAT_PREF := [2, 1, 3]
const NEXT_ROUND := 7.0
const IDLE_SECS := 45.0          # online: quem some por tanto tempo tem a vez jogada sozinha
const T_TIRO := 3.4              # quanto dura cada cena na mesa (as dos itens: usos.gd)
const T_QUEDA := 1.35            # a mais quando o tiro pega: cair para trás, levantar e sentar de novo
const T_CARGA := 7.0
const JA_MIROU := 1.05            # quem já estava apontando atira logo: a cena é mais curta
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
var porao: Node3D

# --- o que está acontecendo na mesa (cada tela anima a sua)
var _chegando: Array = []        # estados que ainda não foram mostrados
var _mostrando := false
var _ultimo_ev := -1
var _cena := {}                  # {de, em, t, fase}: alguém com a espingarda na mão
var _coice := 0.0
var _pos_arma := Transform3D()
var _vira_para_si := 0.0
var _segura: Node3D               # quem está com as mãos na espingarda
var arma_treme := 0.0
var usos: Node
var regras: Dictionary = PG.limpa({})
var regras_painel: PanelContainer
var regras_btn: Button
var mira: Control
var _apontando: Array = []        # (host) [jogador, alvo]: quem está com a espingarda na mão; alvo -1 = ainda não escolheu
var _mira := {}                  # {de, em, t}: o mesmo, em cadeiras, para desenhar
var _prazo := -1.0               # até quando vale esta vez (relógio desta tela)
var _bipe := -1
var _setas: Node3D               # para que lado a vez anda
var _escondido := {}             # "jogador:vaga" → item que já saiu da mesa para a mão
var _ja_tinha: Array = []        # quantos itens cada um tinha antes desta carga (os novos caem na mesa)
var _na_carga := false
var _pendente := ""              # item esperando eu escolher em quem
var _pend_dono := -1             # adrenalina: de quem é o item escolhido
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
var cadeiras: Array = []         # o modelo da cadeira de cada lugar (cai junto com quem leva o tiro)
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
var paineis := {}
var vida_anterior := {}
var fila_box: HBoxContainer
var alvos_box: HBoxContainer
var lobby_panel: PanelContainer
var lobby_list: GridContainer
var lobby_buttons: HBoxContainer
var banner: Label
var options: PanelContainer
var sfx: AudioStreamPlayer


func _ready() -> void:
	Settings.sem_filtro(true)
	tree_exiting.connect(func(): Settings.sem_filtro(false))
	set_anchors_preset(Control.PRESET_FULL_RECT)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	font = UITheme.body_font()
	if Net.is_client():
		my_seat = Net.my_seat
	world = Node3D.new()
	add_child(world)
	_build_room()
	_build_table()
	usos = Usos.new()
	usos.m = self
	usos.process_priority = -5   # as mãos são decididas antes de os bonecos se mexerem
	add_child(usos)
	process_priority = -6
	for s in SEATS:
		var a := _seat_angle(s)
		var n := Node3D.new()
		n.position = Vector3(cos(a) * CADEIRA, 0, sin(a) * CADEIRA)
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
		regras = PG.limpa(Settings.pavio_regras)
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
	game = PG.new(ns, -1, regras)
	var args := OS.get_cmdline_user_args()
	if args.has("--shot") and args.has("--cartuchos"):
		var n := clampi(int(args[args.find("--cartuchos") + 1]), 2, 8)
		game.cheios = n / 2
		game.secos = n - game.cheios
		game.fila.clear()
		for k in n:
			game.fila.append(k < game.cheios)
		game._mistura(game.fila)
	_after_change()


func _agora() -> float:
	return _relogio


func _after_change() -> void:
	Viva.sem_repetir(self)
	var seated := 0
	for k in kinds:
		if k != "empty":
			seated += 1
	Net.room_players = seated
	if game != null:   # os bichos e a rodada seguinte esperam a cena acabar
		var dura := 0.0
		if int(game.evento.n) != int(state.get("evento", {}).get("n", -1)) or not _chegando.is_empty():
			dura = (T_TIRO + (T_QUEDA if game.evento.cheio else 0.0) - (JA_MIROU if game.evento.get("mirou", false) else 0.0) + _drama(game.evento)) if game.evento.tipo == "tiro" else (Usos.dura(game.evento) if game.evento.tipo == "truque" else 0.0)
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
	if game == null or game.phase != "play" or kinds[order[game.turn]] == "bot" or peer_seat.is_empty() and int(regras.tempo) == 0:
		return
	var secs := float(regras.tempo) if int(regras.tempo) > 0 else IDLE_SECS
	var mine := _idle
	await get_tree().create_timer(secs + maxf(0.0, _pronto_em - _agora())).timeout
	if mine != _idle or game == null or game.phase != "play":
		return
	var gi: int = game.turn
	var mv: Array = game.tiro(gi)   # sem gastar os itens dela
	_do(gi, mv[0], mv[1], mv[2])
	_after_change()


func _snap_for(seat: int) -> Dictionary:
	var s := {"kinds": kinds.duplicate(), "names": names.duplicate(), "looks": looks.duplicate(), "order": order.duplicate(), "lobby": game == null, "regras": regras, "mira": _apontando}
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
		if mv[0] == "atira" and not await _bicho_mira(gi, int(mv[2])):
			if not is_inside_tree():
				return
			continue   # a mesa mudou no meio: vê de novo de quem é a vez
		if _do(gi, mv[0], mv[1], mv[2]) != "":   # nunca deveria: mas a mesa não pode travar
			_do(gi, "atira", "", mv[2] if mv[0] == "atira" else gi)
		_after_change()
	_bots_running = false


## O bicho pega a espingarda, às vezes passeia com ela por outra pessoa e só então escolhe. false = a mesa mudou no meio.
func _bicho_mira(gi: int, alvo: int) -> bool:
	var passos: Array = [-1]
	if randf() < 0.45:
		var outros: Array = game.vivos().filter(func(i): return i != alvo)
		passos.append(outros.pick_random())
	if randf() < 0.3:
		_toon(order[gi], "think")
	if alvo != gi:
		passos.append(alvo)
	elif passos.size() == 1 and randf() < 0.7:   # vai atirar em si mesmo: finge que é em outro e ninguém sabe até a hora
		passos.append(game.vivos().filter(func(i): return i != gi).pick_random())
	for k in passos:
		aponta(gi, k)
		await get_tree().create_timer(0.7 if k == -1 else randf_range(0.8, 1.4)).timeout
		if not is_inside_tree() or game == null or gi >= order.size() or game.phase != "play" or game.turn != gi or kinds[order[gi]] != "bot":
			if is_inside_tree() and game != null and gi < order.size():
				aponta(gi, -2)   # alguém sentou no lugar dele: a arma volta para a mesa
			return false
	return true


## (host) Alguém pegou a espingarda (-1), apontou para um jogador ou devolveu (-2). Só aparência: quem decide é o tiro.
func aponta(gi: int, alvo: int) -> void:
	if alvo == gi:   # em si mesmo é segredo
		alvo = -1
	if game == null or game.phase != "play" or gi != game.turn or alvo >= game.players.size() or alvo >= 0 and game.players[alvo].vidas <= 0:
		return
	var novo: Array = [] if alvo < -1 else [gi, alvo]
	if novo == _apontando:
		return
	_apontando = novo
	for id in peer_seat:
		Net.send_state(id, _snap_for(peer_seat[id]))
	Viva.mostra(self)
	if order[gi] != my_seat or kinds[my_seat] == "bot":
		if state.is_empty() or not _chegando.is_empty() or _mostrando:   # na ordem certa, depois da cena que está passando
			_set_state(_snap_for(my_seat))
		else:
			state["mira"] = _apontando
			_recebe_mira(_apontando)


## Eu, com a mira: já mostro aqui e conto para os outros.
func manda_mira(alvo: int) -> void:
	var gi := _gi(my_seat)
	_recebe_mira([] if alvo < -1 else [gi, alvo])
	if Net.is_client():
		Net.request_action("mira::%d" % alvo, 0)
	else:
		aponta(gi, alvo)


func _recebe_mira(q: Array) -> void:
	if q.size() != 2 or int(q[0]) < 0 or int(q[0]) >= order.size() or int(q[1]) >= order.size():
		_mira = {}
		return
	var de: int = order[int(q[0])]
	var em: int = order[int(q[1])] if int(q[1]) >= 0 else -1
	if _mira.get("de", -1) == de:
		if _mira.em != em:
			_mira.erase("cara")
		_mira.em = em
	else:
		_mira = {"de": de, "em": em, "t": 0.0, "bum": false}


func minha_vez() -> bool:
	if state.is_empty() or state.get("lobby", true) or _mostrando or state.phase != "play":
		return false
	var gi := order.find(my_seat)
	return gi >= 0 and gi == int(state.turn) and int(state.players[gi].vidas) > 0 and kinds[my_seat] != "bot"


## A mira escolheu quem vai de algema.
func prende(gi: int) -> void:
	var q := _pendente
	mira.desliga(false)
	if q.contains(">"):
		_mine("usa", "%s>%d" % [q, gi], _pend_dono)
	else:
		_mine("usa", q, gi)


func muda_regras(q: Dictionary) -> void:
	regras = q
	Settings.pavio_regras = q
	Settings.save_settings()
	_after_change()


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
	if action == "atira" and not _apontando.is_empty() and _apontando[0] == gi and (int(_apontando[1]) == alvo or alvo == gi):
		game.evento["mirou"] = true
	_apontando = []
	var espera := maxf(0.0, _pronto_em - _agora())
	var ev: Dictionary = game.evento
	if action == "usa":
		var faz := str(ev.get("levou", ev.truque))
		if ev.has("dono"):
			_depois(espera + 1.9, order[ev.dono], "shock")   # ei, isso era meu!
			espera += Usos.ADRENALINA
		if faz == "algemas":
			_depois(espera + 1.6, order[ev.em], "shock")
		elif faz == "cerveja":
			_depois(espera + 3.6, order[gi], "raise" if ev.cheio else "check")
		elif faz == "remedio":
			_depois(espera + 3.4, order[gi], "bust" if ev.caiu else ("win" if ev.bom else "lose"))
		if game.phase != "play":
			_depois(espera + 4.6, order[game.winner], "win")
		return ""
	var leva: int = order[ev.em]
	var de: int = order[ev.de]
	espera += 1.55 - (JA_MIROU if ev.get("mirou", false) else 0.0) + _drama(ev)
	if ev.cheio:
		_depois(espera, leva, "bust" if ev.caiu else "shock")
		if leva != de:
			_depois(espera + 0.4, de, "raise")
	elif leva == de:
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
			if not c.id in Chars.ids_de(looks):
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
	if parts.size() == 3 and parts[0] == "mira":
		aponta(_gi(peer_seat[id]), int(parts[2]) if parts[2].is_valid_int() else -2)
		return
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
	if not _chegando.is_empty() and not snap.get("lobby", true) and not _chegando[-1].get("lobby", true) and snap.evento.n == _chegando[-1].evento.n and snap.carga == _chegando[-1].carga:
		_chegando[-1] = snap   # só a mira passeou: vale a última
	else:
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
		elif novo and ev.tipo == "truque" and int(ev.de) < order.size() and int(ev.em) < order.size():
			_mira = {}
			usos.comeca(order[ev.de])
			refresh()
			await usos.usa(ev, s)
		if not is_inside_tree():
			return
		_escondido = {}
		var cena: bool = carregou and s.get("phase") == "play" and _chegando.size() < 3 and s.get("gastos", []).is_empty()
		_ja_tinha = []
		if cena:
			for p in s.players:   # os itens novos ficam guardados até caírem na mesa
				_ja_tinha.append(maxi(0, p.truques.size() - int(p.get("novos", 2))) if int(p.vidas) > 0 else 9)
		_na_carga = cena
		_aplica(s)
		if cena:
			await _cena_carga(s)
			if not is_inside_tree():
				return
			_na_carga = false
			_ja_tinha = []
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
	_acorda()
	if snap.has("regras"):
		regras = snap.regras
	if _pendente != "" and not minha_vez_em(snap):
		_pendente = ""
	var q: Array = snap.get("mira", [])
	if q.is_empty() and mira.modo == "arma":
		if not minha_vez_em(snap):
			mira.modo = ""
			_mira = {}
	elif q.is_empty() or order[int(q[0])] != my_seat or kinds[my_seat] == "bot":   # a minha mira quem manda sou eu
		_recebe_mira(q)
	Viva.aviso(self)
	refresh()


func minha_vez_em(s: Dictionary) -> bool:
	return not s.get("lobby", true) and s.phase == "play" and order.find(my_seat) == int(s.turn)


## Quanto dura o suspense de atirar em si mesmo: igual em todos os computadores, diferente a cada tiro.
static func _drama(ev: Dictionary) -> float:
	return 0.0 if int(ev.de) != int(ev.em) else 1.7 + fposmod(int(ev.n) * 0.618, 1.0) * 1.9


## Cano na cara: treme cada vez mais, o coração acelera e a vista fecha. Às vezes o gatilho faz um clique falso no meio:
## parece que era seco... e ainda não atirou.
func _suspense(ev: Dictionary) -> void:
	var dura := _drama(ev)
	if dura <= 0.0:
		return
	var eu: bool = int(ev.de) < order.size() and order[ev.de] == my_seat
	var t0 := _relogio
	var bate := 0.0
	var falso := dura * 0.55 if posmod(int(ev.n) * 7, 5) < 2 else INF
	var fov := camera.fov
	if toons[order[ev.de]] != null:
		toons[order[ev.de]].humor("susto", dura + 0.5)
	while is_inside_tree() and not _cena.is_empty() and _relogio - t0 < dura:
		var f := (_relogio - t0) / dura
		_cena.medo = f
		if eu and not third_person:
			camera.fov = fov - 14.0 * f * f
		if _relogio - t0 >= bate:   # tum-tum
			_som("coracao", arma.global_position, -4.0 + 8.0 * f)
			bate += lerpf(0.72, 0.3, f)
		if _relogio - t0 >= falso:
			falso = INF
			_som("clique", arma.global_position, -7.0)
		await get_tree().process_frame
	camera.fov = fov


## Pega a espingarda, mira tremendo, clique ou KABUM; depois bombeia e o cartucho usado pula.
func _cena_tiro(ev: Dictionary) -> void:
	if int(ev.de) >= order.size() or int(ev.em) >= order.size():
		return
	var de: int = order[ev.de]
	var em: int = order[ev.em]
	var ja: bool = ev.get("mirou", false) and _mira.get("de", -1) == de
	_cena = {"de": de, "em": em, "t": 0.0, "bum": false}
	if _mira.get("de", -1) == de:   # já estava com ela na mão
		_cena.t = _mira.t
		if _mira.em == em and _mira.has("cara"):
			_cena.cara = _mira.cara
	else:
		_som("sacar", arma.global_position)
	_mira = {}
	refresh()
	await _espera(1.5 - (JA_MIROU if ja else 0.0))
	await _suspense(ev)
	if not is_inside_tree() or toons[de] == null:
		_cena = {}
		return
	_cena.bum = true
	_coice = 1.0 if ev.cheio else 0.15
	if not ev.cheio:
		_som("clique", _boca(), 4.0)
		Pistola.fumaca(world, _boca(), 0.02, Color(0.9, 0.9, 0.88, 0.5), Vector3(0, 0.16, 0))
	else:
		var cara: Vector3 = toons[em].olhos_mundo() if em != my_seat or third_person else camera.global_position - camera.global_basis.z * 0.3
		Pistola.efeito(world, _boca(), cara, de != my_seat, camera, func() -> Variant: return _boca() if is_inside_tree() else null, "escopeta")
		porao.susto(1.6 if int(ev.dano) > 1 else 1.0)
		var foi: Vector3 = seat_nodes[em].global_position - (seat_nodes[de].global_position if de != em else Vector3.ZERO)
		foi = foi.normalized() * 0.5 + seat_nodes[em].global_position.normalized()   # sempre mais para trás da própria cadeira do que de lado
		_cena.largou = de == em   # atirou em si mesmo: a espingarda cai na mesa
		var fica: bool = ev.get("caiu", false)   # última vida: não levanta mais nesta rodada
		var d: Node3D = toons[em].tomba(foi, _limite_do_tombo, 4.2, fica)
		if d == null:
			toons[em].scorch(3.6)
		else:
			_tomba_cadeira(em, fica)
			if fica:
				_caidos[em] = d
		_pancada_no_chao(em)
		_som("bonk", toons[em].olhos_mundo())
		_grita(em, "-%d" % int(ev.dano), Color(1, 0.4, 0.3))
	await _espera(0.55)
	if not is_inside_tree():
		return
	bombeia(bool(ev.cheio))
	await _espera(T_TIRO - 1.5 - 0.55 - 0.35 + (T_QUEDA if ev.cheio else 0.0))
	_cena = {}


## A telha corre para trás e para a frente e o cartucho pula pela janela.
func bombeia(cheio: bool) -> void:
	var b := arma.find_child("Bomba", true, false) as Node3D
	_som("bomba", arma.global_position, 3.0)
	var tw := b.create_tween()
	tw.tween_property(b, "position:z", -0.1, 0.11)
	tw.tween_callback(func():
		_coice = maxf(_coice, 0.12)
		_pula_cartucho(cheio))
	tw.tween_interval(0.07)
	tw.tween_property(b, "position:z", -0.17, 0.1)


func _pula_cartucho(cheio: bool) -> void:
	var c := _modelo("cheio" if cheio else "seco", world, 1.35)
	var x := arma.global_basis.orthonormalized()
	var de: Vector3 = (arma.find_child("Janela", true, false) as Node3D).global_position
	c.global_transform = Transform3D(x * Basis(Vector3.RIGHT, -PI / 2) * Basis.from_scale(Vector3.ONE * 1.35), de)
	Pistola.fumaca(world, de, 0.014, Color(0.8, 0.8, 0.78, 0.5), Vector3(0, 0.12, 0))
	# quica no pano, rola para fora e cai no chão: ninguém fica contando os que já saíram
	var lado := Vector3(x.x.x, 0, x.x.z).normalized()
	var na_mesa := de + lado * 0.22
	na_mesa.y = TABLE_Y + 0.02
	var tw := c.create_tween()
	var gira := func(k: float, a: Vector3, b: Vector3, alto: float) -> void:
		c.global_position = a.lerp(b, k) + Vector3.UP * alto * 4.0 * k * (1.0 - k)
		c.rotate(Vector3(0.8, 0.3, 0.5).normalized(), 0.26)
	tw.tween_method(gira.bind(de, na_mesa, 0.2), 0.0, 1.0, 0.4)
	tw.tween_callback(func(): _som("tinido", na_mesa, -5.0))
	var fora := na_mesa + lado * 0.5
	tw.tween_method(gira.bind(na_mesa, fora, 0.07), 0.0, 1.0, 0.4)
	var chao := Vector3(fora.x + lado.x * 0.7, 0.02, fora.z + lado.z * 0.7)
	tw.tween_method(gira.bind(fora, chao, 0.05), 0.0, 1.0, 0.4)
	tw.tween_callback(func(): _som("tinido", chao, -12.0))
	tw.tween_property(c, "scale", Vector3.ONE * 0.01, 0.2)
	tw.tween_callback(c.queue_free)


## Onde cada item descansa, na frente do dono (no espaço da cadeira).
static func _vaga(k: int) -> Transform3D:
	var x := (0.315 if k % 4 < 2 else 0.46) * (-1 if k % 2 == 0 else 1)
	return Transform3D(Basis.IDENTITY, Vector3(x, TABLE_Y, -0.715 if k < 4 else -0.565))


func _pos_item(gi: int, k: int) -> Transform3D:
	var p: Dictionary = state.players[gi]
	var vagas: Array = p.get("vagas", [])
	var lugar := _vaga(vagas[k] if vagas.size() == p.truques.size() and k < vagas.size() else k)
	var tipo := str(p.truques[k])
	if tipo in Usos.DE_FRENTE:
		lugar.basis = Basis(Vector3.UP, PI)
	if tipo in ["lupa", "serra"]:
		lugar.basis = Basis(Vector3.UP, -0.42 * signf(lugar.origin.x)).scaled(Vector3.ONE * 0.78)
	return lugar


func lugar_item(gi: int, k: int) -> Transform3D:
	return seat_nodes[order[gi]].global_transform * _pos_item(gi, k)


## Este já está na mão de alguém: não aparece mais na mesa.
func some_item(gi: int, k: int) -> void:
	_escondido["%d:%d" % [gi, k]] = true
	_draw_center()


## Onde a espingarda fica nas mãos de quem só bombeia (na âncora de usos.gd).
func pose_arma(giro: float) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, 0.55 + giro) * Basis(Vector3.RIGHT, 0.25), Vector3(0.12, -0.24, -0.42))


## O controle inverteu a vez: as setas de giz rodam e viram.
func vira_setas(sentido: int) -> void:
	if _setas == null:
		return
	var tw := _setas.create_tween()
	tw.tween_property(_setas, "rotation:y", _setas.rotation.y - sentido * PI / 2, 0.5).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	for q in _setas.get_children():
		var tq := (q as Node3D).create_tween()
		tq.tween_property(q, "scale:x", 0.01, 0.2)
		tq.tween_property(q, "scale:x", float(sentido), 0.25)


## Uma linha do tempo local, sem esperar confirmações dos clientes.
var apresentando := false
var camera_carga: Camera3D


func _cena_carga(s: Dictionary) -> void:
	apresentando = true
	arma.visible = false
	var malas := []
	var entregas := []
	for gi in s.players.size():
		if _ja_tinha[gi] >= s.players[gi].truques.size():
			continue
		var cadeira: Node3D = seat_nodes[order[gi]]
		var mala := _modelo("maleta", cadeira, 0.94)
		mala.position = Vector3(0, TABLE_Y + 0.85, -0.85)
		malas.append([mala, mala.find_child("Tampa", true, false)])
		for k in range(_ja_tinha[gi], s.players[gi].truques.size()):
			var item := _modelo(s.players[gi].truques[k], cadeira)
			item.visible = false
			entregas.append([item, _pos_item(gi, k), k - _ja_tinha[gi]])
	var eixo: Basis = seat_nodes[my_seat].global_basis.orthonormalized() if my_seat >= 0 else Basis.IDENTITY
	var foco := Vector3(0, TABLE_Y + 0.32, 0)
	var pose := Transform3D(eixo * Basis(Vector3.UP, PI / 2), foco + eixo * Vector3(0.075, 0.07, 0))
	var perto := Transform3D(eixo, foco + eixo * Vector3(0, 0.27, 0.60)).looking_at(foco, Vector3.UP)
	var cartuchos := []
	if regras.conta:
		var total := int(s.cheios) + int(s.secos)
		for k in total:
			var c := _modelo("cheio" if k < int(s.cheios) else "seco", world)
			c.visible = false
			cartuchos.append([c, foco + eixo * Vector3((k - (total - 1) * 0.5) * 0.072, -0.145, 0.09)])
	else:
		Net.toast("Carregada. Ninguém sabe com o quê.", 2.6)
	if s.get("subita", false):
		Net.toast("MORTE SÚBITA: ninguém mais se cura", 3.4)
	camera_carga = Camera3D.new()
	world.add_child(camera_carga)
	camera_carga.cull_mask = camera.cull_mask
	camera_carga.fov = camera.fov
	var bomba := arma.find_child("Bomba", true, false) as Node3D
	var fechado := bomba.position.z
	var inicio := _relogio
	var antes := -1.0
	var destino := _descanso()
	while _relogio - inicio < T_CARGA and _chegando.size() < 3:
		var t := _relogio - inicio
		if t >= 0.44 and antes < 0.44 and not malas.is_empty():
			_som("pedra", foco)
		for par in malas:
			var mala: Node3D = par[0]
			mala.position.y = TABLE_Y + 0.006 + 0.84 * (1.0 - smoothstep(0, 0.46, t) + smoothstep(2.05, 2.57, t))
			mala.visible = t < 2.57
			par[1].rotation.x = -1.85 * (smoothstep(0.48, 0.88, t) - smoothstep(1.72, 2.04, t))
		for entrega in entregas:
			var obj: Node3D = entrega[0]
			var fim: Transform3D = entrega[1]
			var u := smoothstep(0.87, 1.45, t - 0.075 * int(entrega[2]))
			obj.visible = u > 0
			obj.position = Vector3(0, TABLE_Y + 0.06, -0.85).lerp(fim.origin, u) + Vector3.UP * sin(PI * u) * 0.22
			obj.basis = fim.basis.scaled(Vector3.ONE * maxf(0.01, smoothstep(0, 0.42, u)))
		var zoom := smoothstep(2.42, 3.49, t) - smoothstep(5.98, 6.91, t)
		if zoom > 0 and not third_person:
			camera_carga.global_transform = camera.global_transform.orthonormalized().interpolate_with(perto, zoom)
			camera_carga.current = true
		elif camera_carga.current:
			_cam_normal().current = true
		arma.visible = t > 2.37
		arma.global_transform = destino.interpolate_with(pose, zoom)
		bomba.position.z = fechado + 0.07 * (smoothstep(3.1, 3.42, t) - smoothstep(5.77, 5.94, t))
		if antes < 3.35 and t >= 3.35:
			_som("clique", foco)
		for par in cartuchos:
			var c: Node3D = par[0]
			var entra := smoothstep(5.35, 5.77, t)
			c.visible = t >= 3.32 and t < 5.77
			c.global_position = (par[1] as Vector3).lerp(pose.origin, entra)
			c.scale = Vector3.ONE * maxf(0.01, 1.9 * smoothstep(3.32, 3.58, t) * (1.0 - entra))
		if antes < 5.85 and t >= 5.85:
			_som("bomba", foco, 3.0)
		antes = t
		await get_tree().process_frame
		if not is_inside_tree():
			return
	for grupo in [malas, entregas, cartuchos]:
		for par in grupo:
			par[0].queue_free()
	bomba.position.z = fechado
	arma.visible = true
	_pos_arma = destino
	arma.global_transform = destino
	if camera_carga.current:
		_cam_normal().current = true
	camera_carga.queue_free()
	apresentando = false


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


## Levei um tiro: a câmera é a cabeça do meu corpo mole, voando e caindo, sempre virada para a mesa de onde veio o tiro.
## De volta à cadeira, escorrega para o lugar dela. Quem perdeu a última vida fica olhando do chão.
func _camera_caida(delta: float) -> void:
	var d: Node3D = toons[my_seat].duble if toons[my_seat] != null else null
	if d != null and d.has_meta("tombo") and d.is_inside_tree():
		if _queda < 0.0:
			_cam_t = camera.global_transform.orthonormalized()
			olhar.set_process(false)
		_queda = 1.0
		var l := Porao.LADO / 2.0 - 0.3
		var p: Vector3 = d.olhos_mundo() + Vector3(0, 0.12, 0)
		p = Vector3(clampf(p.x, -l, l), maxf(p.y, 0.3), clampf(p.z, -l, l))
		var b := Basis.looking_at(Vector3(0, TABLE_Y + 0.55, 0) - p)
		b = b * Basis(Vector3.BACK, clampf(d.head.global_basis.orthonormalized().x.y, -1.0, 1.0) * 0.45)   # a cabeça deitada entorta a vista
		_cam_t.origin = _cam_t.origin.lerp(p, 1.0 - exp(-delta * 20.0))
		_cam_t.basis = _cam_t.basis.slerp(b, 1.0 - exp(-delta * 6.0)).orthonormalized()
		camera.global_transform = _cam_t
	elif _queda >= 0.0:
		_queda -= delta * 3.0
		olhar._nos_olhos()
		camera.rotation = Vector3.ZERO
		if _queda <= 0.0:
			_queda = -1.0
			olhar.set_process(true)
		else:
			camera.global_transform = camera.global_transform.orthonormalized().interpolate_with(_cam_t, smoothstep(0.0, 1.0, _queda))


var _queda := -1.0        # 1 = caindo ou no chão; descendo até 0 = voltando para a cadeira
var _cam_t := Transform3D()
var _caidos := {}         # cadeira -> dublê de quem perdeu a última vida: fica no chão até a rodada seguinte


## Rodada nova (ou a pessoa saiu): quem estava estirado volta para a cadeira.
func _acorda() -> void:
	for s in _caidos.keys():
		var gi := order.find(s)
		var d: Variant = _caidos[s]
		var mesmo: bool = is_instance_valid(d) and toons[s] != null and toons[s].duble == d
		if mesmo and kinds[s] != "empty" and gi >= 0 and not state.get("lobby", true) and int(state.players[gi].vidas) <= 0:
			continue
		if is_instance_valid(d):
			d.queue_free()
		_caidos.erase(s)
		if cadeiras[s] != null and cadeiras[s].has_meta("casa"):
			cadeiras[s].transform = cadeiras[s].get_meta("casa")




## A cadeira vai para trás junto com a pessoa, quica no encosto e, enquanto ela se levanta, volta para o lugar.
func _tomba_cadeira(s: int, fica := false) -> void:
	var c: Node3D = cadeiras[s]
	if c == null:
		return
	if not c.has_meta("casa"):
		c.set_meta("casa", c.transform)
	var casa: Transform3D = c.get_meta("casa")
	var pe := Vector3(0, 0, 0.21)   # gira nos pés de trás
	var poe := func(a: float) -> void: c.transform = Transform3D(Basis(Vector3.RIGHT, a), pe) * Transform3D(Basis(), -pe) * casa
	var tw := c.create_tween()
	tw.tween_method(poe, 0.0, 1.5, 0.4).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_method(poe, 1.5, 1.32, 0.09).set_ease(Tween.EASE_OUT)
	tw.tween_method(poe, 1.32, 1.5, 0.1).set_ease(Tween.EASE_IN)
	if fica:
		return
	tw.tween_interval(1.05)
	tw.tween_method(poe, 1.5, 0.0, 0.5).set_trans(Tween.TRANS_SINE)
	tw.tween_callback(func(): c.transform = casa)


func _pancada_no_chao(s: int) -> void:
	var em: Vector3 = seat_nodes[s].global_position * 1.6
	Net.after(self, 0.6, func(): _som("queda", em))
	if not _caidos.has(s):
		Net.after(self, 1.5, func(): _som("levanta", em, -20.0))


## O que segura o corpo que cai: a mesa e as paredes do porão.
func _limite_do_tombo(p: Vector3, r: float) -> Vector3:
	var l := Porao.LADO / 2.0 - 0.15 - r
	p.x = clampf(p.x, -l, l)
	p.z = clampf(p.z, -l, l)
	var b := TABLE_R + 0.06 + r
	if p.y < TABLE_Y + r and absf(p.x) < b and absf(p.z) < b:
		if p.y > TABLE_Y - 0.1:
			p.y = TABLE_Y + r
		elif absf(p.x) > absf(p.z):
			p.x = b * signf(p.x)
		else:
			p.z = b * signf(p.z)
	return p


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
		_set_look(s, id)
	_apply_faces()
	_draw_center()
	_update_hud()


static func _modelo(nome: String, pai: Node3D, tam := 1.0) -> Node3D:
	var n := Moveis.model("pavio_" + nome)
	n.scale = Vector3.ONE * tam
	pai.add_child(n)
	return n


func _placa(pai: Node3D, tam: Vector3, pos: Vector3, cor: Color) -> MeshInstance3D:
	var caixa := MeshInstance3D.new()
	var forma := QuadMesh.new()
	forma.size = Vector2(tam.x, tam.y)
	var mat := StandardMaterial3D.new()
	mat.albedo_color = cor
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	caixa.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	forma.material = mat
	caixa.mesh = forma
	pai.add_child(caixa)
	caixa.position = pos
	return caixa


func _painel(base: Node3D, gi: int, p: Dictionary) -> void:
	var tela := Node3D.new()
	base.add_child(tela)
	paineis[order[gi]] = tela
	tela.position = Vector3(0, TABLE_Y + 0.002, -0.83)
	tela.rotation.x = -PI / 2
	_placa(tela, Vector3(0.432, 0.184, 0), Vector3.ZERO, Color("b58447"))
	_placa(tela, Vector3(0.424, 0.176, 0), Vector3(0, 0, 0.0004), Color("100f0d"))
	var voz := _placa(tela, Vector3(0.009, 0.052, 0), Vector3(-0.199, 0.04, 0.001), Color.GREEN)
	voz.name = "Voz"
	voz.visible = false
	var nome := Label3D.new()
	tela.add_child(nome)
	nome.position = Vector3(0, 0.041, 0.001)
	nome.font = UITheme.title_font()
	nome.font_size = 64
	nome.text = str(p.name).left(15) + "  " + (tr("FORA") if p.vidas <= 0 else (tr("PRESO") if p.preso else "★%d" % int(p.score)))
	nome.pixel_size = minf(0.001, 0.375 / nome.font.get_string_size(nome.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 64).x)
	nome.modulate = Color("ffba33") if gi == state.turn and state.phase == "play" else Color("ffebcc")
	var anterior := int(vida_anterior.get(gi, p.vidas))
	vida_anterior[gi] = p.vidas
	for k in 6:
		var f := MeshInstance3D.new()
		tela.add_child(f)
		f.position = Vector3((k - 2.5) * 0.067, -0.041, 0.001)
		f.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var arco := ImmediateMesh.new()
		arco.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		for j in 25:
			var ang := lerpf(-2.42, 2.42, j / 24.0)
			for raio in [0.028, 0.017]:
				arco.surface_add_vertex(Vector3(sin(ang), -cos(ang), 0) * raio)
		arco.surface_end()
		f.mesh = arco
		var mat := StandardMaterial3D.new()
		mat.cull_mode = BaseMaterial3D.CULL_DISABLED
		mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		mat.albedo_color = Color("ffac32") if k < p.vidas else Color("503928")
		f.material_override = mat
		if k >= p.vidas and k < anterior:
			var tw := f.create_tween().set_loops(3)
			tw.tween_property(mat, "albedo_color", Color("ff6422"), 0.09)
			tw.tween_property(mat, "albedo_color", Color("503928"), 0.13)


func _draw_center() -> void:
	paineis.clear()
	if state.get("lobby", true):
		vida_anterior.clear()
	for c in center.get_children():
		center.remove_child(c)
		c.queue_free()
	if state.get("lobby", true):
		return
	for gi in state.players.size():
		var p: Dictionary = state.players[gi]
		var base := Node3D.new()
		base.name = "J%d" % gi
		center.add_child(base)
		base.transform = seat_nodes[order[gi]].transform
		_painel(base, gi, p)
		for pos in 8:
			var aro := MeshInstance3D.new()
			var giz := TorusMesh.new()
			giz.inner_radius = 0.057
			giz.outer_radius = 0.059
			giz.rings = 24
			giz.ring_segments = 4
			var tinta := StandardMaterial3D.new()
			tinta.albedo_color = Color("bcaa80")
			giz.material = tinta
			aro.mesh = giz
			aro.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			base.add_child(aro)
			aro.position = _vaga(pos).origin + Vector3.UP * 0.002
		var n: int = p.truques.size()
		for k in n:
			if _escondido.has("%d:%d" % [gi, k]) or _na_carga and gi < _ja_tinha.size() and k >= int(_ja_tinha[gi]):
				continue
			var m := _modelo(str(p.truques[k]), base)
			m.name = "I%d" % k
			m.transform = _pos_item(gi, k)
	(arma.find_child("Ponta", true, false) as Node3D).visible = not state.serrada
	usos.confere_presos(state.players)
	_setas.visible = state.players.filter(func(p): return int(p.vidas) > 0).size() > 2
	for q in _setas.get_children():
		q.scale.x = float(state.sentido)


func _nome(gi: int) -> String:
	return "Você" if order[gi] == my_seat else str(state.players[gi].name)


func _update_hud() -> void:
	var lobby: bool = state.get("lobby", true)
	lobby_panel.visible = lobby and not regras_painel.visible
	var hosting := not Net.is_client()
	lobby_buttons.visible = hosting
	regras_btn.text = "%s: %s" % [tr("Regras"), tr(Regras.resumo(regras))]
	if not lobby:
		regras_painel.visible = false
	regras_painel.desenha()
	Hud.enche_vagas(lobby_list, kinds, names, my_seat, looks, faces)
	for s in SEATS:
		tags[s].text = names[s] if lobby and kinds[s] != "empty" and s != my_seat else ""
		tags[s].modulate = Color.WHITE
	for b in [fila_box, alvos_box]:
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
	_desenha_fila()
	var livre: bool = play and turn == my_gi and not _mostrando and my_gi >= 0 and int(ps[my_gi].vidas) > 0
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
		status_label.text = ""   # a arma já mostra em quem é
	elif livre:
		status_label.text = ("Pegar qual item?" if _pendente == "adrenalina" else "Prender quem?") if _pendente != "" else ""
		var chave := "%d:%d" % [int(state.round_number), int(state.evento.n)]
		if _ultima_vez != chave:
			_ultima_vez = chave
			_prazo = _relogio + float(regras.tempo) if int(regras.tempo) > 0 else -1.0
			_bipe = -1
			sfx.stream = Sfx.turn()
			sfx.play()
	elif my_gi >= 0 and int(ps[my_gi].vidas) <= 0:
		status_label.text = "Você saiu desta rodada. Vez de %s" % _nome(turn)
	else:
		status_label.text = "Vez de %s..." % _nome(turn) if turn != my_gi else ""
	Hud.aviso(status_label, livre)


## Quantos cartuchos faltam ninguém conta na tela: lembrar é parte do jogo. Aqui só o que se vê na espingarda.
func _desenha_fila() -> void:
	if state.serrada:
		fila_box.add_child(Hud.texto("CANO SERRADO: tira 2", 17, Color(1, 0.6, 0.4)))


func clicar_item(gi: int, t: String) -> void:
	if not minha_vez() or not _serve(t):
		return
	if _pendente == "adrenalina":
		if t == "algemas":
			_pendente = "adrenalina>algemas"
			_pend_dono = gi
			_liga_mira_do_item()
		elif t != "adrenalina":
			_mine("usa", "adrenalina>" + t, gi)
	elif t in PG.COM_ALVO:
		_pendente = t
		_liga_mira_do_item()
	else:
		_mine("usa", t)


## O item faz alguma coisa agora? (quem manda é o host; isto só apaga o botão)
func _serve(t: String) -> bool:
	var ps: Array = state.players
	var eu := order.find(my_seat)
	match t:
		"lupa": return not state.sabe.has(state.gastos.size())
		"serra": return not state.serrada
		"controle": return ps.filter(func(p): return int(p.vidas) > 0).size() > 2
		"algemas": return range(ps.size()).any(func(i): return i != eu and int(ps[i].vidas) > 0 and not ps[i].preso)
		"adrenalina": return range(ps.size()).any(func(i): return i != eu and int(ps[i].vidas) > 0 and ps[i].truques.any(func(q): return q != "adrenalina" and _serve(q)))
	return true


func _botao_voltar() -> void:
	var b := UITheme.botao("Voltar", "x", Color(0.36, 0.34, 0.39), 18)
	b.focus_mode = Control.FOCUS_NONE
	b.size_flags_vertical = Control.SIZE_SHRINK_END
	b.pressed.connect(_desiste)
	alvos_box.add_child(b)


func _desenha_alvos(my_gi: int) -> void:
	if _pendente == "adrenalina":
		_botao_voltar()
		return
	if mira.modo != "" or _pendente != "":
		if mira.modo == "arma":
			var e := UITheme.botao("Em mim mesmo", "skull", UITheme.RED, 18)
			e.focus_mode = Control.FOCUS_NONE
			e.size_flags_vertical = Control.SIZE_SHRINK_END
			e.tooltip_text = "Ninguém vê antes do tiro"
			e.pressed.connect(func():
				mira.modo = ""
				mira.alvo = -1
				_mine("atira", "", my_gi)
				refresh())
			alvos_box.add_child(e)
		_botao_voltar()
		return
	var b := UITheme.botao("Pegar a espingarda", "target", UITheme.RED, 18)
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = "Ou clique nela na mesa. Depois, clique em quem vai levar o tiro"
	b.pressed.connect(func(): mira.liga("arma"))
	alvos_box.add_child(b)


## Algema (minha ou roubada): a mesma mira, sem a espingarda.
func _liga_mira_do_item() -> void:
	if _pendente.ends_with("algemas"):
		mira.liga("prende")
	else:
		mira.modo = ""
		refresh()


func _desiste() -> void:
	_pendente = ""
	mira.desliga()
	refresh()


func _set_look(s: int, id: String) -> void:
	var old: Node3D = toons[s]
	if old != null and str(old.get_meta("key", "")) == id:
		return
	if old != null:
		old.queue_free()
	var t := Toon.new()
	t.setup(Chars.by_id(id), OWN_LAYER if s == my_seat else 1)
	t.mesa = {"y": TABLE_Y, "a": TABLE_R - 0.02, "b": TABLE_R - 0.02, "dentro": 0.0, "fora": 0.14, "topo": 0.016, "quadrada": true, "abre": -0.025}
	t.sem_mortal = true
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


var vista_mesa: Camera3D


func _vista_roubo() -> void:
	if _pendente == "adrenalina" and not third_person and not _mostrando:
		if not is_instance_valid(vista_mesa):
			vista_mesa = Camera3D.new()
			world.add_child(vista_mesa)
			vista_mesa.fov = 58
			vista_mesa.near = 1.38
		var lado: Vector3 = seat_nodes[my_seat].position
		lado.y = 0
		vista_mesa.global_position = Vector3(0, TABLE_Y + 2.35, 0) + lado.normalized() * 0.32
		vista_mesa.look_at(Vector3(0, TABLE_Y, 0))
		vista_mesa.current = true
	elif is_instance_valid(vista_mesa) and vista_mesa.current:
		_cam_normal().current = true


func _cam() -> Camera3D:
	if is_instance_valid(camera_carga) and camera_carga.current:
		return camera_carga
	if is_instance_valid(vista_mesa) and vista_mesa.current:
		return vista_mesa
	return _cam_normal()


func _cam_normal() -> Camera3D:
	return orbit.camera if third_person else camera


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
	_camera_caida(delta)
	_vista_roubo()
	if not apresentando:
		_anda_arma(delta)
	var alvo := -1   # todo mundo olha para quem está jogando; quem joga olha para o alvo
	var actor := -1
	var ce := _na_mao()
	if not ce.is_empty():
		actor = ce.de
		alvo = ce.em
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
		if paineis.has(s):
			var painel: Node3D = paineis[s]
			var frente := _cam().global_position - painel.global_position
			var base: Node3D = painel.get_parent()
			painel.basis = Basis(Vector3.UP, PI if frente.dot(base.global_basis.z) < 0 else 0.0) * Basis(Vector3.RIGHT, -PI / 2)
			painel.get_node("Voz").visible = voices[s].talking() if s != my_seat else false


## Quem está com a espingarda na mão agora: atirando ou só apontando.
func _na_mao() -> Dictionary:
	if _cena.get("largou", false):
		return {}
	return _cena if not _cena.is_empty() else _mira


## Deitada na mesa, de lado, com o cano para quem é a vez.
func _descanso() -> Transform3D:
	var giro := 0.6
	if not state.is_empty() and not state.get("lobby", true) and int(state.turn) < order.size():
		var p: Vector3 = seat_nodes[order[int(state.turn)]].position
		giro = atan2(-p.x, -p.z) + 0.58
	if giro != _giro_mesa:
		if not state.is_empty() and state.get("phase", "") == "play":
			_som("fecha_arma", arma.global_position, -14.0)
		_giro_mesa = giro
	return Transform3D(Basis(Vector3.UP, giro) * Basis(Vector3.BACK, PI / 2), Basis(Vector3.UP, giro) * Vector3(-0.03, TABLE_Y + 0.045, 0.06))


var _giro_mesa := 0.6


## Descansa deitado no meio; na cena, vai para as mãos de quem atira e aponta (para o próprio focinho, virado ao contrário).
func _anda_arma(delta: float) -> void:
	_coice = move_toward(_coice, 0.0, delta * 2.2)
	var alvo := _descanso()
	if mira._na_arma and mira.modo == "":   # mouse em cima: ela se levanta um pouquinho da mesa
		alvo.origin.y += 0.035
		alvo.basis = Basis(Vector3.UP, 0.05) * alvo.basis
	var t: Node3D = null
	var ce := _na_mao()
	var para_si: bool = not ce.is_empty() and ce.de == ce.em
	_vira_para_si = move_toward(_vira_para_si, 1.0 if para_si else 0.0, delta * 2.4)
	if not ce.is_empty() and toons[ce.de] != null and (ce.em < 0 or toons[ce.em] != null):
		ce.t = float(ce.t) + delta
		t = toons[ce.de]
		var eu: bool = ce.de == my_seat and not third_person
		var b := camera.global_basis.orthonormalized() if eu else t.global_basis.orthonormalized()
		var p := Vector3()
		var olha := Vector3()
		if ce.de == ce.em:   # no próprio focinho
			if not ce.has("cara"):   # o rosto como estava antes: senão ele se curva para a arma e a arma foge dele
				ce.cara = t.olhos_mundo() - Vector3(0, 0.05, 0)
			var cara: Vector3 = camera.global_position if eu else ce.cara
			var fuca: Array = Toon.FOCINHO.get(str(t.look.get("id", "")), [])
			var longe := 0.5 + (0.08 if fuca.is_empty() else maxf(0.0, fuca[1].z - fuca[0].z - 0.16) * 1.25)   # focinho comprido: o cano para antes dele
			p = cara - b.z * (0.69 if eu else longe * 0.9) - b.y * (0.17 if eu else 0.1) + b.x * (0.29 if eu else 0.22)
			olha = cara - b.y * 0.02 - b.x * (0.23 if eu else 0.035)
			var arco := sin(PI * _vira_para_si)
			p += (b.x * 0.08 - b.y * 0.09) * arco
			olha -= b.x * 0.45 * arco
		else:
			if eu:
				p = camera.global_transform * Vector3(0.16, -0.2, -0.52)
			else:
				var o: Vector3 = t.body.global_transform * (t._shoulder[1] as Vector3)
				p = o + b * Vector3(0.02, -0.06, -0.24) * float(t.body.global_basis.get_scale().x)
			olha = p - b.z + b.y * 0.5 - b.x * 0.45 if ce.em < 0 else toons[ce.em].olhos_mundo() - Vector3(0, 0.08, 0)   # sem alvo: cano para cima
		var medo := 0.004 + 0.009 * float(ce.get("medo", 0.0)) if ce.de == ce.em and not ce.bum else 0.002
		p += Vector3(sin(ce.t * 57.0), cos(ce.t * 49.0), sin(ce.t * 41.0)) * medo
		var z := (p - olha).normalized()   # o cano aponta para -Z
		p += z * 0.12 * _coice
		var x := Vector3.UP.cross(z).normalized()
		alvo = Transform3D(Basis(x, z.cross(x), z) * Basis(Vector3.RIGHT, 0.45 * _coice), p)
	elif usos.usando() and usos.arma != null:   # alguém usando um item nela
		alvo = usos.ancora.global_transform.orthonormalized() * (usos.arma as Transform3D)
		alvo.basis = alvo.basis * Basis(Vector3.RIGHT, 0.45 * _coice)
	arma_treme = move_toward(arma_treme, 0.0, delta * 0.8)
	if arma_treme > 0.0:
		alvo.origin += Vector3(randf_range(-1, 1), randf_range(0, 1), randf_range(-1, 1)) * 0.02 * arma_treme
	_pos_arma = _pos_arma.interpolate_with(alvo, clampf(delta * (9.0 if t != null else 5.0), 0.0, 1.0)).orthonormalized()
	arma.global_transform = _pos_arma
	# a mão só pega quando a arma chega perto: ela ainda vem voando do meio da mesa
	if t != null and float(ce.t) > 0.12 and (_segura == t or t.nos_olhos or float(ce.t) > 1.2 and _pos_arma.origin.distance_to(alvo.origin) < 0.1 or _pos_arma.origin.distance_to(t.ombro_mundo(1)) < 0.6):   # as duas mãos: cabo e guarda-mão
		if is_instance_valid(_segura) and _segura != t:
			_segura.hold = [null, null]
			_segura.de_perfil = false
		_segura = t
		t._pousada = [false, false]   # as mãos largam a mesa
		segura_arma(t, true, true)
		if not t.nos_olhos:   # braço curto: tronco de perfil e a arma mais perto, em vez de a mão ficar no ar
			t.de_perfil = ce.de != ce.em
			for k in 3:
				var f: Vector3 = t.falta_braco(1) + t.falta_braco(0)
				if f.length() < 0.002:
					break
				_pos_arma.origin += f
				segura_arma(t, true, true)
			arma.global_transform = _pos_arma
	elif t == null and _segura != null:   # devolveu a arma: as mãos voltam para a mesa
		if is_instance_valid(_segura):
			_segura.hold = [null, null]
			_segura.de_perfil = false
		_segura = null


## Mão direita no gatilho, esquerda na telha (anda junto com ela).
func segura_arma(t: Node3D, direita: bool, esquerda: bool) -> void:
	var g := _pos_arma.basis
	var lateral := g.x.rotated(g.z, PI * smoothstep(0.0, 1.0, _vira_para_si))
	if direita:
		t.agarra_gatilho(1, _pos_arma * Vector3(0, -0.012, 0.036), -g.z, -lateral, 0.019, Toon.MAO.arma, 0.35 if not _cena.is_empty() and _cena.bum else 0.0)
	if esquerda:
		var z: float = (arma.find_child("Bomba", true, false) as Node3D).position.z
		t.agarra(0, _pos_arma * Vector3(-0.004, 0.004, z), lateral * 0.75 - g.z * 0.7, g.y, "segura")


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey and event.pressed and not event.echo:
		match Teclas.de(event, "mesa"):
			KEY_ESCAPE:
				if _pendente != "" or mira.modo != "":
					_desiste()
				else:
					options.visible = not options.visible
			KEY_V: _toggle_view()
		return
	if third_person and orbit.handle(event):
		return


# ---------------------------------------------------------------- construção

## Sala pronta (paredes, móveis, luz, jukebox): scripts/sala.gd.
func _build_room() -> void:
	porao = Porao.new()   # tijolo, caldeira, luz dura e filtro: pavio/porao.gd
	world.add_child(porao)


func _build_table() -> void:
	world.add_child(Moveis.na_altura(Moveis.model("pavio_mesa"), TABLE_Y, 0.7625))
	arma = Moveis.model("pavio_escopeta")
	world.add_child(arma)
	_pos_arma = Transform3D(Basis(Vector3.UP, 0.6) * Basis(Vector3.BACK, PI / 2), Vector3(-0.03, TABLE_Y + 0.045, 0.0))
	arma.global_transform = _pos_arma
	_setas = Node3D.new()
	_setas.position.y = TABLE_Y + 0.006
	world.add_child(_setas)
	var giz := StandardMaterial3D.new()
	giz.albedo_color = Color(0.86, 0.82, 0.7, 0.5)
	giz.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	giz.cull_mode = BaseMaterial3D.CULL_DISABLED
	giz.roughness = 1.0
	for k in 4:   # quatro setas curvas, nos cantos livres da mesa
		var gira := Node3D.new()
		gira.rotation.y = PI / 4 + k * PI / 2
		var mi := MeshInstance3D.new()
		mi.mesh = _seta_giz()
		mi.material_override = giz
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		gira.add_child(mi)
		_setas.add_child(gira)


## Um arco com ponta, deitado, a 0,83 m do centro (a vez anda de X para Z positivo).
func _seta_giz() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var p := func(a: float, raio: float) -> Vector3: return Vector3(sin(a) * raio, 0, cos(a) * raio)
	for k in 8:
		var a := lerpf(-0.13, 0.06, k / 8.0)
		var b := lerpf(-0.13, 0.06, (k + 1) / 8.0)
		for q in [p.call(a, 0.823), p.call(b, 0.823), p.call(b, 0.843), p.call(a, 0.823), p.call(b, 0.843), p.call(a, 0.843)]:
			st.add_vertex(q)
	for q in [p.call(0.06, 0.8), p.call(0.06, 0.866), p.call(0.13, 0.833)]:
		st.add_vertex(q)
	return st.commit()


func _build_chair(seat: Node3D) -> void:
	cadeiras.append(seat.get_child(-1) if Moveis.chair(seat, "pavio_cadeira") else null)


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
	mira = Mira.new()
	mira.m = self
	layer.add_child(mira)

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
	right.add_child(OptionsMenu.vozes(self))
	right.add_child(preload("res://scripts/ui/leitor.gd").botao_manual(self, "pavio"))
	right.add_child(UITheme.botao_icone("gear", "Opções (Esc)", func(): options.visible = not options.visible))
	right.add_child(UITheme.botao_icone("sign-out", "Sair da mesa", func(): preload("res://scripts/ui/sair.gd").pede(self, _leave)))

	var tray := PanelContainer.new()
	tray.set_anchors_preset(Control.PRESET_BOTTOM_WIDE)
	tray.add_to_group("barra_de_baixo")   # o chat e o microfone ficam em cima dela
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
	for k in 2:
		var h := HBoxContainer.new()
		h.alignment = BoxContainer.ALIGNMENT_CENTER
		h.add_theme_constant_override("separation", 5 if k == 0 else 8)
		h.mouse_filter = Control.MOUSE_FILTER_IGNORE
		col.add_child(h)
		linhas.append(h)
	fila_box = linhas[0]
	alvos_box = linhas[1]

	var sg := Hud.saguao(layer, "Pavio Curto", "target", "Tiro cheio tira uma ferradura. Seco em você mesmo, joga de novo. O último com ferradura ganha.",
		[func():
			_add_bot()
			_after_change(),
		func():
			_remove_bot()
			_after_change(),
		_start_match], func(): return looks)
	lobby_panel = sg.painel
	regras_btn = UITheme.botao("Regras", "sliders", Color(0.3, 0.27, 0.32), 17)
	regras_btn.focus_mode = Control.FOCUS_NONE
	regras_btn.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	regras_btn.pressed.connect(func(): regras_painel.abre())
	sg.corpo.add_child(regras_btn)
	sg.corpo.move_child(regras_btn, 2)
	regras_painel = Regras.new(self)
	layer.add_child(regras_painel)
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
	regras = PG.limpa({})
	if args.has("--regras"):
		regras_painel.abre()
	if args.has("--third"):
		_toggle_view()
	if args.has("--deal") and not Net.is_client():
		seed(5)
		_add_bot()
		_bots_running = true
		_start_match()
		game.turn = _gi(my_seat)
		for p in game.players:
			p.truques = ["lupa", "cerveja", "cigarro", "algemas", "serra", "remedio", "telefone", "adrenalina"]
			p.vagas = range(8)
		_after_change()
		if args.has("--etapas"):
			var anterior := 0.0
			for tempo in [0.4, 1.19, 1.7, 3.05, 4.3, 5.64, 6.3]:
				await _espera(tempo - anterior)
				anterior = tempo
				get_viewport().get_texture().get_image().save_png(path.replace(".png", "_%d.png" % roundi(tempo * 100)))
		while _mostrando:
			await get_tree().process_frame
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
	var u := args.find("--usa")   # "--usa serra 0 1.5 [2.5 ...]": quem (0 = eu) usa; uma foto em cada segundo pedido
	if u != -1:
		var quem := int(args[u + 2])
		while _mostrando:
			await get_tree().process_frame
		game.turn = quem
		game.players[quem].truques = [args[u + 1].split(">")[0], "cerveja", "serra"]
		if args[u + 1].contains(">"):
			game.players[(quem + 1) % 4].truques = ["cigarro", args[u + 1].split(">")[1]]
		state = _snap_for(my_seat)
		printerr("uso: ", _do(quem, "atira", "", int(args[u + 1].get_slice(">", 1))) if args[u + 1].begins_with("atira") else ("" if args[u + 1] == "carga" else _do(quem, "usa", args[u + 1], (quem + 1) % 4)))
		if args[u + 1] == "carga":
			game._carrega()
		_after_change()
		var ja := 0.0
		for q in range(u + 3, args.size()):
			if not args[q].is_valid_float():
				break
			await get_tree().create_timer(float(args[q]) - ja).timeout
			ja = float(args[q])
			get_viewport().get_texture().get_image().save_png(path.replace(".png", "_%d.png" % (q - u - 3)))
		get_tree().quit()
		return
	if args.has("--roubo"):   # escolhendo o item da adrenalina, com o tempo acabando
		regras.tempo = 10
		game.regras.tempo = 10
		game.turn = _gi(my_seat)
		_after_change()
		while _mostrando:
			await get_tree().process_frame
		_pendente = "adrenalina"
		refresh()
	if args.has("--aponta"):   # "--aponta 0.5 0.3": eu com a espingarda, mouse neste ponto da tela
		game.turn = _gi(my_seat)
		_after_change()
		while _mostrando:
			await get_tree().process_frame
		mira.liga("arma")
		var z := args.find("--aponta")
		mira.teste = get_viewport().get_visible_rect().size * Vector2(float(args[z + 1]), float(args[z + 2]))
		await _espera(1.3)
	var m := args.find("--mira")
	if m != -1:
		var q: Array = {"outro": [0, 1], "eu": [0, 0], "bicho": [1, 1], "em_mim": [2, 0]}[args[m + 1]]
		_cena = {"de": order[q[0]], "em": order[q[1]], "t": 0.0, "bum": false}
		await get_tree().create_timer(1.2).timeout
	for _f in (150 if Net.is_client() else 40):
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(path)
	get_tree().quit()
