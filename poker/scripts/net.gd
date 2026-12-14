## Rede: hospedar e entrar numa mesa (autoload "Net").
## Quem hospeda (host) é a autoridade: guarda o baralho e as regras.
## Cada cliente só recebe as próprias cartas (o resto chega como "" até o showdown).
extends Node

const Chars := preload("res://scripts/characters.gd")

signal joined(seat: int)                         # cliente: o host aceitou e deu uma cadeira
signal join_failed(reason: String)
signal disconnected(reason: String)
signal state_received(snap: Dictionary)          # cliente: estado novo da mesa
var last_state := {}     # cliente: último estado recebido (para a cena que acabou de carregar)
var last_faces := {}
signal heads_received(heads: Dictionary)         # {cadeira: [yaw, pitch]}
signal faces_received(faces: Dictionary)         # {cadeira: PackedByteArray PNG}
signal peer_joined(peer_id: int, name: String, face_png: PackedByteArray, look: String)   # host
signal peer_left(peer_id: int)                   # host
signal look_from_peer(peer_id: int, face_png: PackedByteArray, look: String)    # host: amigo trocou o visual
signal action_requested(peer_id: int, action: String, amount: int)          # host
signal head_moved(peer_id: int, yaw: float, pitch: float, mouth: float)                  # host
signal voice_from_peer(peer_id: int, data: PackedByteArray)               # host
signal voice_received(seat: int, data: PackedByteArray)                     # todos
var voice_rx := 0   # pedaços de voz recebidos (diagnóstico)
var _seq_min := -1
var _seq_max := -1

func _count_seq(data: PackedByteArray) -> void:
	var s := data.decode_u32(0)
	if _seq_min == -1 or s < _seq_min: _seq_min = s
	_seq_max = maxi(_seq_max, s)
signal toon_event(seat: int, kind: String, text: String)                   # cliente: bicho reagiu/falou
signal rooms_changed(rooms: Array)
# mundo (lobby em rede, igual a um mundo aberto no Minecraft)
signal lobby_states(states: Dictionary)          # todos: {peer_id: [x, y, z, yaw, andar, braçoE, braçoD, emote]}; "npc": [...]
signal lobby_roster(roster: Dictionary)          # todos: {peer_id: [nome, visual]}; "npcs": [ids]
signal lobby_event(kind: String, data: Array, from: int)   # garrafa, queda de bicho, pedido de mesa
signal lobby_up(peer_id: int, state: Array)      # host: estado de um amigo
var world := false          # true = esta sessão começou num mundo (ao sair da mesa, o host volta ao lobby)
var _regroup_game := ""     # cliente: trocando junto com o host para outra cena (mesa ↔ lobby)
const SCENES := {"lobby": "res://scenes/lobby.tscn", "poker": "res://scenes/main.tscn", "domino": "res://scenes/domino.tscn", "blackjack": "res://scenes/blackjack.tscn", "roulette": "res://scenes/roulette.tscn", "cartada": "res://scenes/cartada.tscn", "sinuca": "res://scenes/sinuca.tscn"}               # menu: salas achadas na rede [{ip, name, players, port}]

const DEFAULT_PORT := 7777
const MAX_CLIENTS := 11
const DISCOVERY_PORT := 7778    # o host avisa "tem mesa aqui" nesta porta (UDP), 1x por segundo
const QUERY_PORT := 7779        # quem procura PERGUNTA aqui e o host responde (passa pelo firewall)
var _query_timer := 0.0
const ROOM_TIMEOUT := 4.0       # some da lista se parar de avisar

enum Mode { SOLO, HOST, CLIENT }
var mode := Mode.SOLO
var join_address := "127.0.0.1"
var my_seat := 0          # cliente: cadeira dada pelo host
var port := DEFAULT_PORT
var room_players := 1      # host: quantos estão sentados (vai no aviso)
var game := "poker"         # "poker" ou "domino": qual jogo esta sala é
var room_max := 8

var _announce: PacketPeerUDP
var _announce_timer := 0.0
var _listen: PacketPeerUDP
var _rooms := {}           # id da sala → {ip, name, players, port, seen}
var _room_id := str(randi())   # o mesmo PC aparece por vários IPs; o id junta tudo numa sala só


func is_host() -> bool:
	return mode == Mode.HOST


func is_client() -> bool:
	return mode == Mode.CLIENT


## Começa a hospedar. Retorna "" ou a mensagem de erro.
func host(p := DEFAULT_PORT) -> String:
	leave()
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_server(p, MAX_CLIENTS)
	if err != OK:
		return "não deu para abrir a porta %d (erro %d)" % [p, err]
	multiplayer.multiplayer_peer = peer
	multiplayer.peer_connected.connect(_on_peer_connected)
	multiplayer.peer_disconnected.connect(_on_peer_disconnected)
	mode = Mode.HOST
	port = p
	_announce = PacketPeerUDP.new()
	_announce.set_broadcast_enabled(true)
	_announce.bind(QUERY_PORT)   # também escuta perguntas "tem mesa aí?"
	return ""


## Entra na mesa de alguém. O resultado chega pelos sinais joined/join_failed.
func join(address: String, p := DEFAULT_PORT) -> String:
	leave()
	var peer := ENetMultiplayerPeer.new()
	var err := peer.create_client(address, p)
	if err != OK:
		return "endereço inválido (erro %d)" % err
	multiplayer.multiplayer_peer = peer
	multiplayer.connected_to_server.connect(_on_connected)
	multiplayer.connection_failed.connect(_on_failed)
	multiplayer.server_disconnected.connect(_on_server_gone)
	mode = Mode.CLIENT
	join_address = address
	port = p
	return ""


func leave() -> void:
	last_state = {}
	last_faces = {}
	for pair in [
		[multiplayer.peer_connected, _on_peer_connected], [multiplayer.peer_disconnected, _on_peer_disconnected],
		[multiplayer.connected_to_server, _on_connected], [multiplayer.connection_failed, _on_failed],
		[multiplayer.server_disconnected, _on_server_gone]]:
		if pair[0].is_connected(pair[1]):
			pair[0].disconnect(pair[1])
	if multiplayer.multiplayer_peer != null:
		multiplayer.multiplayer_peer.close()
	multiplayer.multiplayer_peer = OfflineMultiplayerPeer.new()
	mode = Mode.SOLO
	if _announce != null:
		_announce.close()
		_announce = null


# ---------------------------------------------------------------- achar salas na rede (LAN / Radmin)

## Para onde o host manda o aviso: broadcast geral, o broadcast de cada rede deste PC e o próprio PC.
func _broadcast_targets() -> Array:
	var out := ["255.255.255.255", "127.0.0.1"]
	for a in local_addresses():
		var p: PackedStringArray = a.split(".")
		if p.size() != 4:
			continue
		if p[0] == "26":    # Radmin VPN usa a rede 26.0.0.0/8
			out.append("26.255.255.255")
		out.append("%s.%s.%s.255" % [p[0], p[1], p[2]])
	return out


func _process(delta: float) -> void:
	if _announce != null and is_host():
		_announce_timer -= delta
		if _announce_timer <= 0.0:
			_announce_timer = 1.0
			var msg := _room_msg()
			for t in _broadcast_targets():
				_announce.set_dest_address(t, DISCOVERY_PORT)
				_announce.put_packet(msg)
		# respondem quem perguntou (a resposta volta pelo mesmo caminho: o firewall dele deixa passar)
		while _announce.get_available_packet_count() > 0:
			var q := _announce.get_packet().get_string_from_utf8()
			if q == "tem mesa?":
				_announce.set_dest_address(_announce.get_packet_ip(), _announce.get_packet_port())
				_announce.put_packet(_room_msg())
	if _listen != null:
		_query_timer -= delta
		if _query_timer <= 0.0:
			_query_timer = 1.5
			for t in _broadcast_targets():
				_listen.set_dest_address(t, QUERY_PORT)
				_listen.put_packet("tem mesa?".to_utf8_buffer())
		var changed := false
		while _listen.get_available_packet_count() > 0:
			var data := _listen.get_packet().get_string_from_utf8()
			var ip := _listen.get_packet_ip()
			var info = JSON.parse_string(data)
			if typeof(info) != TYPE_DICTIONARY or not info.has("poker"):
				continue
			var key := str(info.get("id", ip))
			if not _rooms.has(key):
				changed = true
			elif _ip_rank(_rooms[key].ip) > _ip_rank(ip):
				ip = _rooms[key].ip   # já tem um IP melhor guardado
			_rooms[key] = {"ip": ip, "name": str(info.get("name", "?")), "players": int(info.get("players", 1)),
				"port": int(info.get("port", DEFAULT_PORT)), "seen": Time.get_ticks_msec(),
				"game": str(info.get("game", "poker")), "max": int(info.get("max", 8))}
		var now := Time.get_ticks_msec()
		for key in _rooms.keys():
			if now - int(_rooms[key].seen) > ROOM_TIMEOUT * 1000:
				_rooms.erase(key)
				changed = true
		if changed:
			rooms_changed.emit(rooms())


func _room_msg() -> PackedByteArray:
	return JSON.stringify({"poker": 1, "id": _room_id, "name": Settings.player_name, "players": room_players, "port": port, "game": game, "max": room_max}).to_utf8_buffer()


## Detecta a rede virtual (Radmin, ZeroTier, Tailscale, Hamachi) pelos adaptadores do PC.
## Devolve {"name": "Radmin VPN", "ip": "26.x.x.x"} ou {} se não achar nenhuma.
func virtual_network() -> Dictionary:
	var found := {}   # nome → ip
	for iface in IP.get_local_interfaces():
		var label := (str(iface.get("friendly", "")) + " " + str(iface.get("name", ""))).to_lower()
		for a in iface.get("addresses", []):
			var ip := str(a)
			if not ip.contains(".") or ip.begins_with("169.254.") or ip.begins_with("127."):
				continue
			var second := int(ip.split(".")[1])
			if label.contains("radmin") or ip.begins_with("26."):
				found["Radmin VPN"] = ip
			elif label.contains("zerotier"):
				found["ZeroTier"] = ip
			elif label.contains("tailscale") or (ip.begins_with("100.") and second >= 64 and second < 128):
				found["Tailscale"] = ip
			elif label.contains("hamachi") or ip.begins_with("25."):
				found["Hamachi"] = ip
	for n in ["Radmin VPN", "ZeroTier", "Tailscale", "Hamachi"]:
		if found.has(n):
			return {"name": n, "ip": found[n]}
	return {}


## Qual IP mostrar quando a sala chega por vários: Radmin > rede de casa > o próprio PC.
func _ip_rank(ip: String) -> int:
	if ip.begins_with("26."):
		return 3
	if ip.begins_with("127."):
		return 1
	return 2


## Menu: começa a escutar os avisos das salas. Retorna "" ou erro.
func start_discovery() -> String:
	stop_discovery()
	_listen = PacketPeerUDP.new()
	_listen.set_broadcast_enabled(true)
	_query_timer = 0.0
	var err := _listen.bind(DISCOVERY_PORT)
	if err != OK:   # porta ocupada (ex.: outro jogo aberto no PC): usa qualquer porta e só pergunta
		err = _listen.bind(0)
	if err != OK:
		_listen = null
		return "não deu para procurar salas (porta %d ocupada)" % DISCOVERY_PORT
	return ""


func stop_discovery() -> void:
	if _listen != null:
		_listen.close()
		_listen = null
	_rooms.clear()


## Salas achadas; se o mesmo host aparecer por 127.0.0.1 e por outro IP, mostra o outro.
func rooms() -> Array:
	var out: Array = []
	for r in _rooms.values():
		out.append(r)
	return out


## Endereços deste PC para passar aos amigos (rede local / Tailscale / ZeroTier / Radmin).
func local_addresses() -> Array:
	var out: Array = []
	for a in IP.get_local_addresses():
		if a.contains(".") and not a.begins_with("127.") and not a.begins_with("169.254."):
			out.append(a)
	# o IP do Radmin (26.x) primeiro: é o que os amigos vão usar
	out.sort_custom(func(x, y): return x.begins_with("26.") and not y.begins_with("26."))
	return out


# ---------------------------------------------------------------- eventos

func _on_peer_connected(_id: int) -> void:
	pass   # espera o "hello" com nome e rosto


func _on_peer_disconnected(id: int) -> void:
	peer_left.emit(id)


func _on_connected() -> void:
	var face := Settings.load_face()
	_hello.rpc_id(1, Settings.player_name, face.save_png_to_buffer(), Settings.look_key())


func _on_failed() -> void:
	leave()
	join_failed.emit("não conectou. Confira: o IP está certo? o host clicou em Hospedar? o Radmin está ligado nos dois? o firewall do host deu Permitir?")


func _on_server_gone() -> void:
	if _regroup_game != "":
		return
	leave()
	disconnected.emit("o host fechou a mesa")


# ---------------------------------------------------------------- mensagens

## cliente → host: "oi, meu nome é ... e esse é o meu rosto"
@rpc("any_peer", "reliable")
func _hello(name: String, face_png: PackedByteArray, look: String) -> void:
	if is_host():
		peer_joined.emit(multiplayer.get_remote_sender_id(), name.substr(0, 16), face_png, Chars.sanitize(look))


## host → cliente: "sua cadeira é X"
## Cliente: troquei boneco/rosto/chapéu no meio do jogo.
func send_look() -> void:
	if is_client():
		_look_up.rpc_id(1, Settings.load_face().save_png_to_buffer(), Settings.look_key())


@rpc("any_peer", "reliable")
func _look_up(face_png: PackedByteArray, look: String) -> void:
	if is_host() and face_png.size() < 300000:
		look_from_peer.emit(multiplayer.get_remote_sender_id(), face_png, Chars.sanitize(look))


func send_welcome(peer_id: int, seat: int) -> void:
	_welcome.rpc_id(peer_id, seat, game)


@rpc("authority", "reliable")
func _welcome(seat: int, g: String) -> void:
	game = g
	if _regroup_game != "":   # voltou a conectar depois que o host trocou de cena: vai junto
		_regroup_game = ""
		my_seat = seat
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE   # o salão prende o mouse; a mesa precisa dele solto
		get_tree().change_scene_to_file(SCENES.get(g, SCENES.lobby))
		return
	joined.emit(seat)


## host → cliente: "mesa cheia"
func send_reject(peer_id: int, reason: String) -> void:
	_reject.rpc_id(peer_id, reason)


@rpc("authority", "reliable")
func _reject(reason: String) -> void:
	join_failed.emit(reason)
	leave()


## host → cliente: estado da mesa (já filtrado para aquela cadeira)
func send_state(peer_id: int, snap: Dictionary) -> void:
	_state.rpc_id(peer_id, snap)


@rpc("authority", "reliable")
func _state(snap: Dictionary) -> void:
	last_state = snap   # o 1º estado pode chegar antes da cena da mesa carregar: a cena lê daqui
	state_received.emit(snap)


## cliente → host: "quero fazer esta jogada"
func request_action(action: String, amount: int) -> void:
	_action.rpc_id(1, action, amount)


@rpc("any_peer", "reliable")
func _action(action: String, amount: int) -> void:
	if is_host():
		action_requested.emit(multiplayer.get_remote_sender_id(), action, amount)


## cliente → host: para onde a minha cabeça está virada (várias vezes por segundo)
func send_head(yaw: float, pitch: float, mouth: float) -> void:
	if not _online():
		return
	_head.rpc_id(1, yaw, pitch, mouth)


## Conectado de verdade (evita erro de RPC depois que o host fechou).
func _online() -> bool:
	var p := multiplayer.multiplayer_peer
	return p != null and not (p is OfflineMultiplayerPeer) and p.get_connection_status() == MultiplayerPeer.CONNECTION_CONNECTED


@rpc("any_peer", "unreliable_ordered")
func _head(yaw: float, pitch: float, mouth: float) -> void:
	if is_host():
		head_moved.emit(multiplayer.get_remote_sender_id(), yaw, pitch, mouth)


## host → todos: cabeças de todo mundo
func broadcast_heads(heads: Dictionary) -> void:
	_heads.rpc(heads)


@rpc("authority", "unreliable_ordered")
func _heads(heads: Dictionary) -> void:
	heads_received.emit(heads)


## host → todos: rostos desenhados
## Host: um bicho do clube reagiu (pulo, susto...) e/ou falou algo.
func broadcast_toon(seat: int, kind: String, text: String) -> void:
	if is_host():
		_toon.rpc(seat, kind, text)


@rpc("authority", "reliable")
func _toon(seat: int, kind: String, text: String) -> void:
	toon_event.emit(seat, kind, text)


func broadcast_faces(faces: Dictionary) -> void:
	_faces.rpc(faces)


@rpc("authority", "reliable")
func _faces(faces: Dictionary) -> void:
	last_faces = faces
	faces_received.emit(faces)


# ---------------------------------------------------------------- voz (canal 2, para não atrasar o jogo)

## cliente → host: pedaço da minha voz
func send_voice(data: PackedByteArray) -> void:
	if not _online():
		return
	_voice_up.rpc_id(1, data)


@rpc("any_peer", "unreliable_ordered", "call_remote", 2)
func _voice_up(data: PackedByteArray) -> void:
	voice_rx += 1
	_count_seq(data)
	if is_host() and data.size() <= 2000:
		voice_from_peer.emit(multiplayer.get_remote_sender_id(), data)


## host → todos (menos quem falou): voz da cadeira X
func broadcast_voice(seat: int, data: PackedByteArray, except_peer: int) -> void:
	for id in multiplayer.get_peers():
		if id != except_peer:
			_voice_down.rpc_id(id, seat, data)


@rpc("authority", "unreliable_ordered", "call_remote", 2)
func _voice_down(seat: int, data: PackedByteArray) -> void:
	voice_rx += 1
	_count_seq(data)
	voice_received.emit(seat, data)

func _exit_tree() -> void:
	if "--fake-voice" in OS.get_cmdline_user_args() or "--voice-log" in OS.get_cmdline_user_args():
		print("VOZ t=%.1fs enviados=%d recebidos=%d faixa=%d..%d (esperado %d)" % [Time.get_ticks_msec() / 1000.0, Settings.voice_sent, voice_rx, _seq_min, _seq_max, _seq_max - _seq_min + 1])


# ---------------------------------------------------------------- mundo (lobby em rede)

## Cliente → host: minha posição, braços e emote (várias vezes por segundo).
func lobby_send(state: Array) -> void:
	if is_client():
		_lb_up.rpc_id(1, state)


@rpc("any_peer", "unreliable_ordered")
func _lb_up(state: Array) -> void:
	if is_host() and state.size() == 8:
		lobby_up.emit(multiplayer.get_remote_sender_id(), state)


## Host → todos: onde está todo mundo.
func lobby_broadcast(states: Dictionary) -> void:
	if is_host():
		_lb_down.rpc(states)


@rpc("authority", "unreliable_ordered")
func _lb_down(states: Dictionary) -> void:
	lobby_states.emit(states)


func lobby_send_roster(roster: Dictionary) -> void:
	if is_host():
		_lb_roster.rpc(roster)


@rpc("authority", "reliable")
func _lb_roster(roster: Dictionary) -> void:
	lobby_roster.emit(roster)


## Evento (garrafa, pedido de mesa...). Cliente manda pro host, o host repassa pra todos.
func lobby_event_send(kind: String, data: Array) -> void:
	if is_client():
		_lb_ev_up.rpc_id(1, kind, data)
	elif is_host():
		_lb_ev.rpc(kind, data, 1)


@rpc("any_peer", "reliable")
func _lb_ev_up(kind: String, data: Array) -> void:
	if not is_host() or data.size() > 12:
		return
	var from := multiplayer.get_remote_sender_id()
	lobby_event.emit(kind, data, from)
	for id in multiplayer.get_peers():
		if id != from:
			_lb_ev.rpc_id(id, kind, data, from)


@rpc("authority", "reliable")
func _lb_ev(kind: String, data: Array, from: int) -> void:
	lobby_event.emit(kind, data, from)


## Host: leva todo mundo junto para outra cena ("poker", "domino" ou "lobby").
## Os amigos desconectam e reconectam sozinhos no mesmo IP quando o host reabre.
func start_group(g: String) -> String:
	world = true
	if is_host():
		_go.rpc(g)
		await get_tree().create_timer(0.4).timeout   # dá tempo do aviso chegar
	leave()
	game = g
	room_max = {"lobby": 12, "domino": 4, "blackjack": 5, "roulette": 5, "cartada": 8, "sinuca": 4}.get(g, 8)
	var err := host()
	if err != "":
		return err
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file(SCENES[g])
	return ""


@rpc("authority", "reliable")
func _go(g: String) -> void:
	world = true
	_regroup_game = g
	var ip := join_address
	leave()
	for attempt in 10:   # o host leva um instante para reabrir
		await get_tree().create_timer(1.0).timeout
		if _regroup_game == "":
			return
		join(ip)
		_regroup_game = g
		await get_tree().create_timer(2.0).timeout
		if _regroup_game == "":
			return   # entrou (o _welcome trocou a cena)
	_regroup_game = ""
	leave()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	get_tree().change_scene_to_file("res://scenes/menu.tscn")


## Liga um sinal de autoload (Net/Settings) a uma função que vive só enquanto "owner" existe.
## Funções anônimas ligadas a autoloads não se desligam sozinhas quando a cena troca: continuavam
## rodando com a cena antiga já apagada (erros, voz e telas trocando sozinhas).
func hook(owner: Node, sig: Signal, c: Callable) -> void:
	sig.connect(c)
	owner.tree_exiting.connect(func():
		if sig.is_connected(c):
			sig.disconnect(c))


## Chama "c" daqui a "secs" segundos, mas só se "owner" ainda existir (o Timer morre junto com ele).
func after(owner: Node, secs: float, c: Callable) -> void:
	var tm := Timer.new()
	tm.one_shot = true
	tm.wait_time = maxf(secs, 0.001)
	tm.timeout.connect(func():
		tm.queue_free()
		c.call())
	owner.add_child(tm)
	tm.start()
