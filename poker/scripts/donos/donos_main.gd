## Mesa do Donos da Praça (até 6): comprar, trocar e construir em volta de um tabuleiro, numa mesa redonda.
## O que fica em cima da mesa e as animações: donos_tabuleiro.gd. Interface da partida: donos_tela.gd. Regras: donos_game.gd.
## Modos (Net.mode): SOLO, HOST ou CLIENT. O host roda o jogo e manda o estado; os outros pedem ações por texto ("donos:[nome, arg]").
extends Control
const Teclas := preload("res://scripts/teclas.gd")

const Viva := preload("res://scripts/mesa_viva.gd")
const Moveis := preload("res://scripts/moveis.gd")
const Sala := preload("res://scripts/sala.gd")
const BichoFala := preload("res://scripts/bicho_fala.gd")
const Toon := preload("res://scripts/toon.gd")
const Chars := preload("res://scripts/characters.gd")
const UITheme := preload("res://scripts/ui/ui_theme.gd")
const Hud := preload("res://scripts/ui/hud.gd")
const OptionsMenu := preload("res://scripts/ui/options_menu.gd")
const Sfx := preload("res://scripts/sfx.gd")
const Olhar := preload("res://scripts/olhar.gd")
const Tab := preload("res://scripts/donos/donos_tabuleiro.gd")
const Jogo := preload("res://scripts/donos/donos_game.gd")
const Bot := preload("res://scripts/donos/donos_bot.gd")
const Tela := preload("res://scripts/donos/donos_tela.gd")

const SEATS := 6
const TABLE_Y := 0.64
const RAIO := 0.98               # raio da mesa
const CADEIRA := 1.38
const OWN_LAYER := 2
const SEAT_PREF := [3, 2, 4, 1, 5]
const MAIS_ALTO := 0.13          # sentado, a câmera sobe isto acima dos olhos: o tabuleiro fica no meio de uma mesa grande
const T_LEILAO := 6.0
const T_PROPOSTA := 20.0
const T_SUMIU := 90.0            # online, sem tempo da vez: quem some por tanto tempo tem a jogada feita
const MODOS := ["olhos", "peao", "cima"]
const DICAS := {"olhos": "Câmera: sentado (C)", "peao": "Câmera: seguindo o peão (C)", "cima": "Câmera: de cima (C)"}
## campo → [nome, [[valor, texto]...]]
const REGRAS := {
	"notas": ["Notas de cada um", [[1000, "1000"], [1500, "1500"], [2500, "2500"]]],
	"rodadas": ["Rodadas", [[10, "10"], [20, "20"], [30, "30"], [0, "Sem limite"]]],
	"vez": ["Tempo da vez", [[30, "30 s"], [60, "60 s"], [90, "90 s"], [0, "Livre"]]],
	"salario": ["Passar na Largada", [[100, "+100"], [200, "+200"], [300, "+300"]]],
	"leilao": ["Leilão", [[true, "Sim"], [false, "Não"]]],
	"descanso": ["Multas na Rede", [[true, "Sim"], [false, "Não"]]]}

var kinds: Array = ["you", "empty", "empty", "empty", "empty", "empty"]   # empty | you | peer | bot
var names: Array = ["", "", "", "", "", ""]
var looks: Array = ["human", "human", "human", "human", "human", "human"]
var faces := {}
var peer_seat := {}
var game: RefCounted
var order: Array = []            # número no jogo → cadeira
var my_seat := 0
var state := {}
var regras: Dictionary = Jogo.limpa({})
var _bots_running := false
var _relogio := 0.0

# --- (host) tempo
var _pronto_em := 0.0            # quando a mesa de todo mundo já mostrou a última jogada
var _ev_contado := -1
var _limite := -1.0              # até quando vale esta espera
var _chave: Array = []           # o que está sendo esperado: mudou, o tempo recomeça
var _sumiu := -1                 # quem deixou o tempo acabar nesta vez: o resto dela é rápido

# --- fila do que chegou e ainda não foi mostrado
var _chegando: Array = []
var _mostrando := false
var _ultimo_ev := -1
var _pulos := 0                  # (teste) estados que faltaram no meio da partida
var _prazo := -1.0               # até quando vale esta vez, no relógio desta tela
var _dito := -2
var _premiado := false

# --- cena
var font: Font
var world: Node3D
var tab: Node3D
var mesa: Node3D
var _cores_lugar := ""
var camera: Camera3D
var cam_jogo: Camera3D           # de cima ou seguindo o peão
var modo := "olhos"
var head_pivot: Node3D
var head_yaw := 0.0
var head_pitch := -0.68
var olhar: Node
var orbit: Node3D
var third_person := false
var btn_cam: Button
var btn_modo: Button
var seat_nodes: Array = []
var body_nodes: Array = []
var toons: Array = []
var tags: Array = []
var voices: Array = []

# --- interface
var layer: CanvasLayer
var tela: Control
var status_label: Label
var lobby_panel: PanelContainer
var lobby_list: GridContainer
var lobby_buttons: HBoxContainer
var regras_grade: GridContainer
var options: PanelContainer
var sfx: AudioStreamPlayer


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE   # o clique tem de chegar ao tabuleiro
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	font = UITheme.body_font()
	if Net.is_client():
		my_seat = Net.my_seat
	world = Node3D.new()
	add_child(world)
	_build_room()
	_build_table()
	for s in SEATS:
		var n := Node3D.new()
		n.position = Vector3(-sin(s * TAU / SEATS), 0, cos(s * TAU / SEATS)) * CADEIRA   # sentido do relógio, visto de cima
		n.rotation.y = atan2(n.position.x, n.position.z)
		world.add_child(n)
		seat_nodes.append(n)
		Moveis.chair(n)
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
		tag.position = Vector3(0, 1.72, 0)
		tag.visible = s != my_seat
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
	seat_nodes[maxi(my_seat, 0)].add_child(head_pivot)
	camera = Camera3D.new()
	camera.fov = 70
	camera.position = Vector3(0, 0.42, 0.3)
	camera.cull_mask = 0xFFFFF & ~OWN_LAYER
	camera.v_offset = MAIS_ALTO
	head_pivot.add_child(camera)
	camera.current = true
	olhar = Olhar.novo(self, camera, head_pitch)
	orbit = preload("res://scripts/orbit_cam.gd").new()
	orbit.position = Vector3(0, TABLE_Y, 0)
	orbit.dist = 3.0
	world.add_child(orbit)
	cam_jogo = Camera3D.new()
	cam_jogo.fov = 60
	cam_jogo.near = 0.03
	world.add_child(cam_jogo)
	tab.bonecos = func(gi: int) -> Variant: return toons[order[gi]] if gi < order.size() and is_instance_valid(toons[order[gi]]) else null
	tab.olho = func() -> Camera3D: return get_viewport().get_camera_3d()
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
		_diz("Conectado! Esperando o host começar...")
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
	_diz("Desconectado: %s" % reason)
	await _espera(2.5)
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
		if kinds[s] == "bot" and not Viva.ausentes(self).has(s):
			_esvazia(s)
			return


func _esvazia(s: int) -> void:
	kinds[s] = "empty"
	names[s] = ""
	looks[s] = "human"
	faces.erase(s)


func _gi(seat: int) -> int:
	return order.find(seat)


func _start_match() -> void:
	if game != null:
		return
	order = []
	var ns: Array = []
	for s in SEATS:   # ordem da mesa (sentido do relógio)
		if kinds[s] != "empty":
			order.append(s)
			ns.append(names[s])
	if order.size() < 2:
		order = []
		_diz("Precisa de pelo menos 2 na mesa")
		return
	Net.after(self, 1.5, _greet)   # um bicho cumprimenta a mesa
	game = Jogo.new(ns, 0, regras)
	_ev_contado = int(game.evento.n)
	_pronto_em = _relogio + 0.6
	_chave = []
	_sumiu = -1
	_after_change()


## Acabou: volta para a sala de espera, com as mesmas pessoas e regras.
func _nova_partida() -> void:
	game = null
	order = []
	_limite = -1.0
	_after_change()


func _after_change() -> void:
	Viva.sem_repetir(self)
	var seated := 0
	for k in kinds:
		if k != "empty":
			seated += 1
	Net.room_players = seated
	if game != null and int(game.evento.n) != _ev_contado:   # os bichos e o tempo esperam a cena acabar
		_ev_contado = int(game.evento.n)
		var espera := maxf(0.0, _pronto_em - _relogio)
		_pronto_em = _relogio + espera + Tab.dura(game.evento.lista)
		_reage(game.evento.lista, espera)
	_marca_tempo()
	for id in peer_seat:
		Net.send_state(id, _snap_for(peer_seat[id]))
	Viva.mostra(self)
	_set_state(_snap_for(my_seat))
	_run_bots()


## Todo o estado é público: a mesma foto da mesa vai para todos.
func _snap_for(_seat: int) -> Dictionary:
	var s := {"kinds": kinds.duplicate(), "names": names.duplicate(), "looks": looks.duplicate(), "order": order.duplicate(), "lobby": game == null,
		"regras": regras.duplicate(), "resta": -1.0 if _limite < 0.0 else maxf(0.0, _limite - _relogio)}
	if game != null:
		s.merge(game.snapshot().duplicate(true))
	return s


## De quem o jogo está esperando uma decisão (-1 = de todos, no leilão, ou de ninguém).
func _da_vez() -> int:
	match game.phase:
		"leilao", "fim": return -1
		"proposta": return int(game.proposta.para)
		"divida": return int(game.divida.quem)
	return int(game.turn)


func _marca_tempo() -> void:
	if game == null or game.phase == "fim":
		_limite = -1.0
		return
	var quem := _da_vez()
	var secs := 0.0
	var chave: Array = [game.phase, quem, game.turn, game.rodada]
	if not _chave.is_empty() and int(_chave[2]) != int(game.turn):
		_sumiu = -1
	if game.phase == "leilao":
		secs = T_LEILAO
		chave.append(int(game.leilao.lance))
	elif kinds[order[quem]] == "bot":
		secs = 0.0
	elif game.phase == "proposta":
		secs = T_PROPOSTA
	elif quem == _sumiu:
		secs = 1.5
	else:
		secs = float(regras.vez)
		if secs <= 0.0 and not peer_seat.is_empty():
			secs = T_SUMIU
	if secs <= 0.0:
		_limite = -1.0
	elif chave != _chave:
		_limite = maxf(_relogio, _pronto_em) + secs
	elif _limite >= 0.0:
		_limite = maxf(_limite, _pronto_em + 4.0)
	else:   # um bicho jogava por esta pessoa e ela voltou
		_limite = maxf(_relogio, _pronto_em) + secs
	_chave = chave


## Acabou o tempo: fecha o leilão ou faz a jogada mais mansa por quem ficou parado.
func _estourou() -> void:
	_limite = -1.0
	_chave = []
	if game.phase == "leilao":
		game.fecha_leilao()
		_after_change()
		return
	var quem := _da_vez()
	if game.phase != "proposta":
		_sumiu = quem
	_mansa(quem)


func _mansa(gi: int) -> void:
	var m: Array = Bot.no_tempo(game, gi)
	if m.is_empty() or _do(gi, m[0], m[1] if m.size() > 1 else null) != "":
		if game.phase != "divida" or _do(gi, "desistir") != "":   # nunca deveria: mas a mesa não pode travar
			return
	_after_change()


func _run_bots() -> void:
	if _bots_running or game == null:
		return
	_bots_running = true
	var vez := -1
	var feitas := 0
	while game != null and game.phase != "fim":
		if _bichos_prontos().is_empty():
			break
		await _espera(maxf(0.0, _pronto_em - _relogio) + float({"leilao": randf_range(0.6, 1.5), "acoes": randf_range(0.35, 0.8), "proposta": randf_range(1.3, 2.2)}.get(game.phase, randf_range(0.7, 1.3))))
		if _pronto_em > _relogio + 0.05:
			continue
		var quem := _bichos_prontos()   # a mesa pode ter mudado enquanto ele pensava
		if quem.is_empty():
			continue
		var q: Array = quem.pick_random()
		if int(game.turn) != vez:
			vez = int(game.turn)
			feitas = 0
		feitas += 1
		if feitas > 60 or _do(q[0], q[1], q[2]) != "":   # nunca deveria: mas a mesa não pode travar
			_mansa(q[0])
			continue
		_after_change()
	_bots_running = false


## [jogador, ação, arg] de cada bicho que tem o que fazer agora.
func _bichos_prontos() -> Array:
	var l: Array = []
	if game == null or game.phase == "fim":
		return l
	for gi in order.size():
		if kinds[order[gi]] == "bot":
			var m: Array = Bot.decide(game, gi)
			if not m.is_empty():
				l.append([gi, m[0], m[1] if m.size() > 1 else null])
	return l


func _do(gi: int, nome: String, arg: Variant = null) -> String:
	if game == null or gi < 0:
		return "a partida não começou"
	return game.acao(gi, nome, arg)


## As caras e falas dos bichos saem junto com a animação do que aconteceu.
func _reage(lista: Array, espera: float) -> void:
	var soma := Tab._soma(lista)
	var f := 1.0 if soma <= 0.0 else Tab.dura(lista) / soma
	var falou := false
	for ev: Dictionary in lista:
		var t := espera
		espera += Tab.dura_ev(ev) * f
		var faz: Array = []
		match str(ev.t):
			"fim": faz = [ev.quem, "win"]
			"faliu": faz = [ev.quem, "lose"]
			"preso": faz = [ev.quem, "shock"]
			"compra": faz = [ev.quem, "check"] if randf() < 0.25 else []
			"paga":
				if ev.porque == "aluguel" and int(ev.valor) >= 100:
					faz = [ev.de, "lose" if int(ev.valor) >= 300 else "shock"]
		if faz.is_empty() or int(faz[0]) < 0 or falou and ev.t != "fim":
			continue
		falou = true
		var seat: int = order[int(faz[0])]
		var kind: String = faz[1]
		Net.after(self, t + 0.2, func(): _toon(seat, kind))


## Um bicho da mesa cumprimenta no começo da partida (com o sotaque dele).
func _greet() -> void:
	var bots: Array = range(SEATS).filter(func(s): return kinds[s] == "bot")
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
	peer_seat.erase(id)
	faces.erase(s)
	if game == null or not order.has(s):
		_esvazia(s)
	else:   # um bicho joga por ele até ele voltar
		Net.keep_seat(id, str(names[s]), s)
		kinds[s] = "bot"
		for c in Chars.LIST:
			if not c.id in Chars.ids_de(looks):
				looks[s] = c.id
				break
	_after_change()
	Viva.vagou(self)


## Cliente manda "donos:" + JSON de [ação, arg]. Tudo vem da rede: aqui só passa texto curto e bem formado; o resto quem confere é o jogo.
func _on_action_requested(id: int, action: String, _amount: int) -> void:
	if not peer_seat.has(id):
		return
	var s: int = peer_seat[id]
	if action == "assistir":
		Viva.troca(self, s)
		return
	if game == null or kinds[s] == "bot" or not action.begins_with("donos:") or action.length() > 1500:
		return
	var j := JSON.new()
	if j.parse(action.substr(6)) != OK or not j.data is Array or j.data.size() != 2 or not j.data[0] is String:
		return
	_joga(_gi(s), j.data[0], j.data[1])


func _joga(gi: int, nome: String, arg: Variant) -> String:
	var err := _do(gi, nome, arg)
	if err == "":
		if _sumiu == gi:
			_sumiu = -1
		_after_change()
	return err


## Um botão da tela.
func _mine(nome: String, arg: Variant = null) -> void:
	if state.is_empty() or state.get("lobby", true) or my_seat < 0 or kinds[my_seat] == "bot":
		return
	var err := ""
	if Net.is_client():
		if not _mostrando:   # só para explicar na hora por que não dá; quem decide é o host
			err = Jogo.de_snapshot(state.duplicate(true)).acao(_gi(my_seat), nome, arg)
		if err == "":
			Net.request_action("donos:" + JSON.stringify([nome, arg]), 0)
	else:
		err = _joga(_gi(my_seat), nome, arg)
	if err != "":
		var t := tr(err)
		tela.erro(t[0].to_upper() + t.substr(1))


func _leave() -> void:
	if Net.world and Net.is_host():
		Net.start_group("lobby")
		return
	Net.world = false
	Net.leave()
	Net.vai("res://scenes/menu.tscn")


# ---------------------------------------------------------------- mostrar uma jogada de cada vez

## O estado novo espera a vez dele: primeiro a mesa vê os dados e o peão, só depois a tela muda.
func _set_state(snap: Dictionary) -> void:
	if not is_inside_tree():   # já estou saindo da mesa
		return
	snap["_prazo"] = -1.0 if float(snap.get("resta", -1.0)) < 0.0 else _relogio + float(snap.resta)
	_chegando.append(snap)
	_apressa()
	if not _mostrando:
		_consome()


func _apressa() -> void:   # fiquei para trás: mostra tudo, só que mais depressa
	tab.pressa = [1.0, 1.0, 1.6, 2.6, 5.0, 9.0][mini(_chegando.size(), 5)]


func _consome() -> void:
	_mostrando = true
	while not _chegando.is_empty():
		var s: Dictionary = _chegando.pop_front()
		_apressa()
		var jogando: bool = not s.get("lobby", true)
		var n := int(s.evento.n) if jogando else -1
		var antes: bool = not state.is_empty() and not state.get("lobby", true)
		if jogando and antes and n == _ultimo_ev + 1 and not s.evento.lista.is_empty():   # senão (cheguei agora): direto ao estado final
			var lista: Array = s.evento.lista
			if Tab.dura(lista) > 0.1:
				tela.trava(true)
			await tab.toca(lista)
		if jogando and antes and n > _ultimo_ev + 1:
			_pulos += 1
		_ultimo_ev = n
		_aplica(s)
	_mostrando = false
	tab.pressa = 1.0
	tela.trava(false)
	refresh()


func _aplica(snap: Dictionary) -> void:
	state = snap
	kinds = snap.kinds.duplicate()
	names = snap.names.duplicate()
	looks = snap.looks.duplicate()
	order = snap.order.duplicate()
	regras = snap.regras
	_prazo = snap._prazo
	_dito = -2
	if snap.get("lobby", true):
		tab.limpa()
		_premiado = false
	else:
		tab.monta(snap, order.map(func(s): return seat_nodes[s]), _gi(my_seat))
	Viva.aviso(self)
	refresh()
	if not snap.get("lobby", true):
		tela.mostra(snap, _gi(my_seat), order.map(func(s): return str(looks[s])))
		if snap.phase == "fim" and not _premiado:
			_premiado = true
			if my_seat >= 0 and int(snap.winner) == _gi(my_seat):
				Settings.premio("donos")
				sfx.stream = Sfx.win()
				sfx.play()


## Espera com relógio próprio: some junto com a cena.
func _espera(secs: float) -> void:
	var tm := Timer.new()
	tm.one_shot = true
	tm.wait_time = maxf(secs, 0.01)
	add_child(tm)
	tm.start()
	await tm.timeout
	tm.queue_free()


# ---------------------------------------------------------------- desenho

func _diz(t: String) -> void:
	status_label.text = t
	status_label.visible = t != ""


func refresh() -> void:
	for s in SEATS:
		var vazio: bool = kinds[s] == "empty"
		body_nodes[s].visible = not vazio
		_set_look(s, "human" if vazio else str(looks[s]))
		tags[s].text = "" if vazio or not state.get("lobby", true) else str(names[s])   # na partida, os nomes ficam na faixa do alto
	_apply_faces()
	_pinta_lugares()
	var lobby: bool = state.get("lobby", true)
	lobby_panel.visible = lobby
	lobby_buttons.visible = not Net.is_client()
	tela.visible = not lobby
	btn_modo.visible = not lobby
	if not lobby:
		_diz("")
	else:
		Hud.enche_vagas(lobby_list, kinds, names, my_seat, looks, faces)
		_desenha_regras()


## A luzinha da mesa na frente de cada um tem a cor do peão dele. (No modelo os lugares giram para o outro lado.)
func _pinta_lugares() -> void:
	if str(order) == _cores_lugar:
		return
	_cores_lugar = str(order)
	for k in SEATS:
		var n := mesa.find_child("lugar_%d" % k, true, false) as Node3D
		if n != null:
			var gi := order.find((SEATS - k) % SEATS)
			Tab._pinta_cor(n, Tab.CORES[gi] if gi >= 0 else Color(0.25, 0.2, 0.18))


func _desenha_regras() -> void:
	var chave := str(regras)
	if regras_grade.get_meta("chave", "") == chave:
		return
	regras_grade.set_meta("chave", chave)
	Hud.limpa(regras_grade)
	for campo in REGRAS:
		var ops: Array = REGRAS[campo][1]
		var k := 0
		for i in ops.size():
			if ops[i][0] == regras[campo]:
				k = i
		var b := Button.new()
		b.focus_mode = Control.FOCUS_NONE
		b.custom_minimum_size = Vector2(174, 54)
		b.disabled = Net.is_client()
		for st in ["normal", "hover", "pressed", "disabled"]:
			b.add_theme_stylebox_override(st, Hud.caixa(Color(1, 1, 1, 0.16 if st == "hover" else 0.08), 10, 8, 4))
		var col := VBoxContainer.new()
		col.add_theme_constant_override("separation", -2)
		col.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		col.alignment = BoxContainer.ALIGNMENT_CENTER
		col.mouse_filter = Control.MOUSE_FILTER_IGNORE
		b.add_child(col)
		for q in [[REGRAS[campo][0], 13, UITheme.MUTED], [ops[k][1], 18, UITheme.INK]]:
			var l := Hud.texto(q[0], q[1], q[2])
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			l.mouse_filter = Control.MOUSE_FILTER_IGNORE
			col.add_child(l)
		b.pressed.connect(func():
			var novas: Dictionary = regras.duplicate()
			novas[campo] = ops[(k + 1) % ops.size()][0]
			regras = Jogo.limpa(novas)
			_after_change())
		regras_grade.add_child(b)


func _set_look(s: int, id: String) -> void:
	var old: Node3D = toons[s]
	if old != null and str(old.get_meta("key", "")) == id:
		return
	if old != null:
		old.queue_free()
	var t := Toon.new()
	t.setup(Chars.by_id(id), OWN_LAYER if s == my_seat else 1)
	t.mesa = {"y": TABLE_Y, "a": RAIO, "b": RAIO, "dentro": 0.0, "fora": 0.0, "tabuleiro": [0.66, 0.03], "topo": 0.0, "abre": 0.03}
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


# ---------------------------------------------------------------- câmeras

## V: em volta da mesa → livre → de volta.
func _toggle_view() -> void:
	if third_person and orbit.passa():
		return
	third_person = not third_person
	_liga_camera()
	if btn_cam != null:
		btn_cam.icon = UITheme.icone("record" if third_person else "eye")


## C (ou a tela): sentado → seguindo o peão → de cima.
func troca_camera(qual := "") -> void:
	if qual == "mesa":
		qual = "olhos"
	modo = qual if qual in MODOS else str(MODOS[(MODOS.find(modo) + 1) % MODOS.size()])
	if third_person:
		third_person = false
		orbit.livre = false
		btn_cam.icon = UITheme.icone("eye")
	if modo != "olhos" and not cam_jogo.current:   # sai de onde eu estava olhando
		cam_jogo.global_transform = get_viewport().get_camera_3d().global_transform
	btn_modo.tooltip_text = DICAS[modo]
	_liga_camera()


func _liga_camera() -> void:
	if third_person:
		orbit.camera.current = true
	elif modo != "olhos" and not state.get("lobby", true):
		cam_jogo.current = true
	else:
		camera.current = true


func _anda_camera(delta: float) -> void:
	if state.get("lobby", true) and cam_jogo.current:
		modo = "olhos"
		_liga_camera()
	if not cam_jogo.current:
		return
	var alvo := Transform3D()
	var frente: Vector3 = -seat_nodes[maxi(my_seat, 0)].global_basis.z   # o meu lado fica sempre embaixo
	if modo == "cima":   # o tabuleiro sempre reto na tela
		frente = Vector3(signf(frente.x), 0, 0) if absf(frente.x) > absf(frente.z) else Vector3(0, 0, signf(frente.z))
		alvo = Transform3D(Basis.looking_at(Vector3.DOWN, frente), Vector3(0, TABLE_Y + 1.5, 0) + frente * 0.03)
	else:
		var gi: int = tab.quem_anda if tab.quem_anda >= 0 else tab._vez
		if gi < 0 or gi >= tab.peoes.size():
			gi = maxi(0, _gi(my_seat))
		var p: Vector3 = tab.peoes[gi].position * Vector3(1, 0, 1)
		var fora := Vector3(signf(p.x), 0, 0) if absf(p.x) > absf(p.z) else Vector3(0, 0, signf(p.z))
		var olha := Vector3(p.x, TABLE_Y + 0.05, p.z) - fora * 0.06
		var de := olha + fora * 0.4 + Vector3(0, 0.44, 0)
		alvo = Transform3D(Basis.looking_at(olha - de), de)
	cam_jogo.global_transform = cam_jogo.global_transform.interpolate_with(alvo, 1.0 - exp(-delta * 5.0)).orthonormalized()


func _process(delta: float) -> void:
	_relogio += delta
	if _limite >= 0.0 and game != null and _relogio > _limite:
		_estourou()
	if not state.get("lobby", true):   # os segundos que faltam, de um em um
		var falta := -1 if _prazo < 0.0 else maxi(0, int(ceil(_prazo - _relogio)))
		if falta != _dito:
			_dito = falta
			tela.tempo(float(falta))
	olhar.pausado = options.visible
	head_yaw = olhar.yaw
	head_pitch = olhar.pitch
	head_pivot.rotation = Vector3(head_pitch, head_yaw, 0)
	_anda_camera(delta)
	tab.acende(_casa_no_mouse() if get_viewport().gui_get_hovered_control() == null and not state.get("lobby", true) else -1)
	var actor := -1   # todo mundo olha para quem está jogando; quem joga olha para o tabuleiro
	if not state.is_empty() and not state.get("lobby", true) and state.phase != "fim" and int(state.turn) < order.size():   # recomeçou com cena ainda na fila: a lista já esvaziou
		actor = order[int(state.turn)]
	var rostos := [camera.global_position]
	for t in toons:
		if t != null and t.head != null and (my_seat < 0 or t != toons[my_seat]):
			rostos.append(t.olhos_mundo())
	for s in SEATS:
		var t: Node3D = toons[s]
		if t == null:
			continue
		if s != my_seat:
			var target := Vector3(0, TABLE_Y, 0)
			if tab.quem_anda >= 0 and tab.quem_anda < tab.peoes.size():
				target = tab.peoes[tab.quem_anda].global_position
			elif actor >= 0 and actor != s:
				target = seat_nodes[actor].global_position + Vector3(0, 1.2, 0)
			Olhar.vira(t, seat_nodes[s], target, rostos, delta, 5.0)
		t.mic_level = Settings.mic_level if s == my_seat else voices[s].level
		tags[s].modulate = Color(0.55, 1, 0.6) if s != my_seat and voices[s].talking() else Color.WHITE


## Casa do tabuleiro embaixo do mouse (-1 = nenhuma).
func _casa_no_mouse(ponto := Vector2.INF) -> int:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return -1
	var m := ponto if ponto != Vector2.INF else get_viewport().get_mouse_position()
	var hit: Variant = Plane(Vector3.UP, TABLE_Y + Tab.TOPO).intersects_ray(cam.project_ray_origin(m), cam.project_ray_normal(m))
	return -1 if hit == null else Tab.casa_em(tab.to_local(hit as Vector3))


func _unhandled_input(event: InputEvent) -> void:
	if event is InputEventKey:
		if event.pressed and not event.echo:
			match Teclas.de(event, "mesa"):
				KEY_ESCAPE: options.visible = not options.visible
				KEY_V: _toggle_view()
				KEY_C:
					if not state.get("lobby", true):
						troca_camera()
		return
	if event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_LEFT and not state.get("lobby", true):
		var c := _casa_no_mouse(event.position)
		if c >= 0:
			tela.casa_clicada(c)
			get_viewport().set_input_as_handled()
			return
	if third_person:
		orbit.handle(event)


# ---------------------------------------------------------------- construção

func _build_room() -> void:
	Sala.build(world, {"jogo": "donos" if ResourceLoader.exists("res://assets/sala/cartaz_donos.png") else "roleta", "parede": Color(0.16, 0.36, 0.34), "tapete": "redondo", "tapete_tam": Vector2(5.0, 5.0), "mesa_y": TABLE_Y,
		"juke": Vector3(-2.3, 0, -4.5), "juke_giro": 0.15, "cartaz_x": 0.7})


func _build_table() -> void:
	var m := Moveis.na_altura(Moveis.model("donos_mesa"), TABLE_Y)
	if m == null or Tab._caixa(m).size.x < RAIO * 1.9:   # provisória, até o modelo existir
		if m != null:
			m.free()
		m = MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 1.13
		cm.bottom_radius = 1.11
		cm.height = 0.05
		cm.radial_segments = 64
		m.rotation.y = PI / 6
		m.mesh = cm
		m.material_override = Tab._tinta(Color(0.3, 0.16, 0.08), 0.0)
		m.position.y = TABLE_Y - 0.025
		Moveis.pedestal(world, TABLE_Y - 0.05, 1.0)
	world.add_child(m)
	mesa = m
	tab = Tab.new()
	tab.position.y = TABLE_Y
	world.add_child(tab)


func _build_hud() -> void:
	layer = CanvasLayer.new()
	add_child(layer)
	sfx = AudioStreamPlayer.new()
	sfx.bus = "SFX"
	sfx.volume_db = -7.0
	add_child(sfx)
	tela = Tela.new()
	layer.add_child(tela)
	tela.monta(self)
	tela.visible = false
	tela.pode_de_novo = not Net.is_client()
	tela.acao.connect(_mine)
	tela.sair.connect(_leave)
	tela.camera.connect(troca_camera)
	tela.de_novo.connect(_nova_partida)
	tab.na_carta = tela.carta

	var right := HBoxContainer.new()
	right.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	right.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	right.position = Vector2(-12, 12)
	right.add_theme_constant_override("separation", 6)
	layer.add_child(right)
	preload("res://scripts/ui/sair.gd").livra(tela._faixa, right)
	btn_modo = UITheme.botao_icone("target", DICAS.olhos, func(): troca_camera())
	right.add_child(btn_modo)
	btn_cam = UITheme.botao_icone("eye", "Trocar a câmera: olhos, em volta da mesa e livre (V)\nPara olhar em volta: botão direito, setas do teclado ou o mouse na lateral", _toggle_view)
	right.add_child(btn_cam)
	right.add_child(preload("res://scripts/gestos_mesa.gd").botao())
	right.add_child(Viva.botao())
	right.add_child(OptionsMenu.vozes(self))
	right.add_child(preload("res://scripts/ui/leitor.gd").botao_manual(self, "donos"))
	right.add_child(UITheme.botao_icone("gear", "Opções (Esc)", func(): options.visible = not options.visible))
	right.add_child(UITheme.botao_icone("sign-out", "Sair da mesa", func(): preload("res://scripts/ui/sair.gd").pede(self, _leave)))

	var sg := Hud.saguao(layer, "Donos da Praça", "dice-five", "Compre, troque e construa. Quem para na sua casa paga aluguel. Vence quem juntar mais.",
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
	regras_grade = GridContainer.new()
	regras_grade.columns = 3
	regras_grade.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	regras_grade.add_theme_constant_override("h_separation", 8)
	regras_grade.add_theme_constant_override("v_separation", 8)
	sg.corpo.add_child(regras_grade)
	sg.corpo.move_child(regras_grade, sg.vagas.get_index() + 1)
	if Net.is_host():
		var ips: Array = Net.local_addresses()
		var ip: String = ips[0] if not ips.is_empty() else "127.0.0.1"
		var ipb := UITheme.botao("Copiar IP", "plug", Color(0.36, 0.34, 0.39), 19)
		ipb.tooltip_text = "Sala aberta! Os amigos acham na lista do menu ou pelo IP %s" % ip
		ipb.pressed.connect(func():
			DisplayServer.clipboard_set(ip)
			ipb.text = "IP copiado!")
		lobby_buttons.add_child(ipb)
	status_label = Hud.texto("", 18)
	status_label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status_label.visible = false
	sg.corpo.add_child(status_label)

	options = OptionsMenu.new()
	options.visible = false
	layer.add_child(options)


# ---------------------------------------------------------------- teste (fotos)

## "-- --shot arquivo.png [--bots N] [--deal] [--jogadas N] [--cima | --peao | --third] [--mostra dados|carta|preso|compra quem s1 s2...]"
## --jogadas: os bichos jogam N lances (por mim também), sem animação. --mostra: uma foto em cada segundo pedido da animação.
func _screenshot_mode(path: String, args: PackedStringArray) -> void:
	seed(5)
	var b := args.find("--bots")
	for k in (int(args[b + 1]) - 3 if b != -1 else 0):
		_add_bot()
	_after_change()
	if args.has("--deal") or args.has("--jogadas") or args.has("--mostra"):
		_bots_running = true
		_start_match()
		game.rng.seed = 11
		var j := args.find("--jogadas")
		for k in (int(args[j + 1]) if j != -1 else 0):
			for gi in order.size():
				var m: Array = Bot.decide(game, gi)
				if not m.is_empty():
					_do(gi, m[0], m[1] if m.size() > 1 else null)
					break
			if game.phase == "leilao" and randf() < 0.1:
				game.fecha_leilao()
		_chegando.clear()
		state = {}
		_ev_contado = int(game.evento.n)
		_after_change()
	if args.has("--cima"):
		troca_camera("cima")
	if args.has("--peao"):
		troca_camera("peao")
	if args.has("--third"):
		_toggle_view()
	await _espera(2.0)
	var u := args.find("--mostra")
	if u != -1:
		var q := int(args[u + 2])
		var casa: int = game.players[q].casa
		tab.toca({"dados": [{"t": "dados", "quem": q, "a": 3, "b": 5}, {"t": "anda", "quem": q, "de": casa, "para": (casa + 8) % 32, "frente": true, "direto": false}],
			"carta": [{"t": "carta", "quem": q, "qual": 2}], "preso": [{"t": "preso", "quem": q}],
			"compra": [{"t": "compra", "quem": q, "casa": 12, "valor": 160}]}[args[u + 1]])
		var ja := 0.0
		for k in range(u + 3, args.size()):
			if not args[k].is_valid_float():
				break
			await _espera(float(args[k]) - ja)
			ja = float(args[k])
			get_viewport().get_texture().get_image().save_png(path.replace(".png", "_%d.png" % (k - u - 3)))
		get_tree().quit()
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(path)
	get_tree().quit()
