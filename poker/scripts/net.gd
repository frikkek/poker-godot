## Rede: hospedar e entrar numa mesa (autoload "Net").
## Quem hospeda (host) é a autoridade: guarda o baralho e as regras.
## Cada cliente só recebe as próprias cartas (o resto chega como "" até o showdown).
extends Node

const Chars := preload("res://scripts/characters.gd")
const Salao := preload("res://scripts/rede_salao.gd")
const PROTOCOL := 26   # muda quando as mensagens da rede mudam: versões diferentes não se misturam

signal joined(seat: int)                         # cliente: o host aceitou e deu uma cadeira
signal join_failed(reason: String)
signal disconnected(reason: String)
signal state_received(snap: Dictionary)          # cliente: estado novo da mesa
var last_state := {}     # cliente: último estado recebido (para a cena que acabou de carregar)
var last_faces := {}
signal heads_received(heads: Dictionary)         # {cadeira: [yaw, pitch]}
signal anda(seat: int, dados: PackedFloat32Array)                 # todos: quem levantou da cadeira (levanta.gd)
signal anda_de(peer_id: int, dados: PackedFloat32Array)           # host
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
	if data.is_empty():
		return
	var s := data[0]
	if _seq_max != -1:   # o número dá a volta em 256: escolhe a volta mais perto do último
		s += roundi((_seq_max - s) / 256.0) * 256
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
var members := {}           # host: {peer_id: true} quem já foi aceito NESTA cena (só eles recebem o jogo)
var uids := {}              # host: {peer_id: uid} quem é cada conexão (para reconhecer quem voltou)
var _chat_em := {}         # host: quando cada um mandou o último recado do chat
var nomes := {}              # host: como cada um se apresentou (id da rede → nome)
var _away := {}             # host: quem caiu no meio do jogo → o lugar guardado dele
var _uid := Crypto.new().generate_random_bytes(24).hex_encode()
var _cancelar: Button
var _mouse_anterior := Input.MOUSE_MODE_VISIBLE
var _switching := false     # host: trocando de cena
var _welcomed := false      # cliente: o host já me aceitou alguma vez nesta conexão
var _attempt := 0           # cliente: número da tentativa (uma nova cancela a anterior)
var _try_failed := false
var _toast: Label
const SCENES := {"lobby": "res://scenes/lobby.tscn", "poker": "res://scenes/main.tscn", "domino": "res://scenes/domino.tscn", "blackjack": "res://scenes/blackjack.tscn", "roulette": "res://scenes/roulette.tscn", "cartada": "res://scenes/cartada.tscn", "sinuca": "res://scenes/sinuca.tscn", "pavio": "res://scenes/pavio.tscn", "donos": "res://scenes/donos.tscn", "arena": "res://scenes/arena.tscn"}               # menu: salas achadas na rede [{ip, name, players, port}]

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
var correio: Node           # correio.gd: fotos e clipes entre amigos


func _ready() -> void:
	correio = preload("res://scripts/correio.gd").new()
	correio.name = "Correio"
	add_child(correio)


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
	if p == DEFAULT_PORT and OS.get_environment("PORCARIA_PORTA").is_valid_int():   # testes com o jogo de verdade aberto
		p = int(OS.get_environment("PORCARIA_PORTA"))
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
	if p == DEFAULT_PORT and OS.get_environment("PORCARIA_PORTA").is_valid_int():   # testes com o jogo de verdade aberto
		p = int(OS.get_environment("PORCARIA_PORTA"))
	leave()
	_welcomed = false
	return _open_client(address, p)


func _open_client(address: String, p: int) -> String:
	_close()
	_vez = 0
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


## Sai da rede de propósito (o host avisa os amigos, para eles não ficarem tentando reconectar).
func leave() -> void:
	if is_host() and _online():
		for k in 3 if not members.is_empty() else 1:   # três vezes, com um respiro: com a rede perdendo pacote, um só não chegava
			_xau.rpc()
			(multiplayer.multiplayer_peer as ENetMultiplayerPeer).host.flush()
			if not members.is_empty():
				OS.delay_msec(55)
	_attempt += 1
	_fim_aviso()
	_regroup_game = ""
	_welcomed = false
	_away.clear()
	_close()


func _close() -> void:
	last_state = {}
	last_faces = {}
	members.clear()
	uids.clear()
	_lugar.clear()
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


## Fechou a janela no X: avisa os amigos antes de sair.
func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and mode != Mode.SOLO:
		leave()


## Conexão ruim por alguns segundos não derruba ninguém; sumiu de vez, cai em até 20 s (o padrão era 30).
func _tune(id: int) -> void:
	var e := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if e != null and e.get_peer(id) != null:
		e.get_peer(id).set_timeout(32, 8000, 20000)
		# de fábrica, quando o ping treme o ENet começa a jogar fora voz e posições ANTES de mandar (piora justo quem joga de longe)
		e.get_peer(id).throttle_configure(5000, 32, 0)
		# carregar uma sala trava a leitura da rede e o ENet passa a achar que o ping é de segundos: um aviso perdido só voltava
		# depois de 5, 10, 18 s. Medindo 8 vezes por segundo ele se corrige logo
		e.get_peer(id).ping_interval(125)


## Ida e volta até o host, em milissegundos (-1 = não se aplica).
func ping_ms() -> int:
	if not is_client() or not _online():
		return -1
	var e := (multiplayer.multiplayer_peer as ENetMultiplayerPeer).get_peer(1)
	return int(minf(e.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME), e.get_statistic(ENetPacketPeer.PEER_LAST_ROUND_TRIP_TIME))) if e != null else -1


## Aviso no alto da tela, em qualquer cena (conexão caiu, voltou, mesa cheia...).
## canto = pequeno, no alto à esquerda (coisa do jogo, que não pode passar na frente de ninguém).
func toast(text: String, secs := 4.0, canto := false) -> void:
	if _toast == null:
		var layer := CanvasLayer.new()
		layer.layer = 100
		add_child(layer)
		_toast = Label.new()
		_toast.set_anchors_preset(Control.PRESET_CENTER_TOP)
		_toast.grow_horizontal = Control.GROW_DIRECTION_BOTH
		_toast.position.y = 90
		_toast.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		_toast.add_theme_font_size_override("font_size", 22)
		_toast.add_theme_color_override("font_color", Color(1, 0.85, 0.4))
		_toast.add_theme_constant_override("outline_size", 8)
		_toast.mouse_filter = Control.MOUSE_FILTER_IGNORE
		layer.add_child(_toast)
	_toast.set_anchors_and_offsets_preset(Control.PRESET_TOP_LEFT if canto else Control.PRESET_CENTER_TOP)
	_toast.grow_horizontal = Control.GROW_DIRECTION_END if canto else Control.GROW_DIRECTION_BOTH
	_toast.position = Vector2(20, 96) if canto else Vector2(_toast.position.x, 90)
	_toast.add_theme_font_size_override("font_size", 16 if canto else 22)
	_toast.text = text
	_toast.visible = true
	after(self, secs, func():
		if _toast.text == text:
			_toast.visible = false)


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
	if mode != Mode.SOLO:
		_mede_saude(delta)
		_insiste(delta)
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

func _on_peer_connected(id: int) -> void:
	_tune(id)   # o resto espera o "hello" com nome e rosto


func _on_peer_disconnected(id: int) -> void:
	if uids.has(id):
		peer_left.emit(id)
	uids.erase(id)
	members.erase(id)


func _on_connected() -> void:
	_tune(1)
	_send_hello()


var _vez := 0               # número da troca de sala: chamada repetida ou atrasada não vale
var _lugar := {}            # host: cadeira que dei a cada um nesta cena
var _insiste_t := 0.0


## Os três avisos de trocar de sala ("venham", "oi", "sua cadeira é...") vão pelo caminho garantido, mas esse caminho PARA quando
## um pacote se perde. Enquanto falta resposta, eles vão também soltos, de tempo em tempo: o que chegar primeiro vale.
func _insiste(delta: float) -> void:
	_insiste_t += delta
	if _insiste_t < 0.7:
		return
	_insiste_t = 0.0
	if is_client() and _regroup_game != "" and _online():
		var rosto := Settings.load_face().save_png_to_buffer()
		if rosto.size() < 12000:
			_hello2.rpc_id(1, Settings.player_name, rosto, Settings.look_key(), PROTOCOL, _uid)
	elif is_host() and world and not _switching and _online() and _vez > 0:
		for id in multiplayer.get_peers():
			if not members.has(id) and uids.has(id):
				_go2.rpc_id(id, game, _vez)


@rpc("any_peer", "unreliable", "call_remote", 4)
func _hello2(name: String, face_png: PackedByteArray, look: String, protocol := 1, uid := "") -> void:
	_hello(name, face_png, look, protocol, uid)


@rpc("authority", "unreliable", "call_remote", 4)
func _go2(g: String, vez: int) -> void:
	_go(g, vez)


@rpc("authority", "unreliable", "call_remote", 4)
func _welcome2(seat: int, g: String, vez: int) -> void:
	_welcome(seat, g, vez)


func _send_hello() -> void:
	_hello.rpc_id(1, Settings.player_name, Settings.load_face().save_png_to_buffer(), Settings.look_key(), PROTOCOL, _uid)


## O motivo mais provável de não ter conectado, em vez de uma lista de coisas para conferir.
func _por_que_falhou(ip: String) -> String:
	var rede := virtual_network()
	if ip.begins_with("26.") and not str(rede.get("ip", "")).begins_with("26."):
		return "esse endereço é do Radmin, e o Radmin deste PC está desligado. Ligue ele e tente de novo"
	if (ip.begins_with("192.168.") or ip.begins_with("10.")) and not local_addresses().any(func(a: String) -> bool: return a.get_slice(".", 0) + a.get_slice(".", 1) == ip.get_slice(".", 0) + ip.get_slice(".", 1)):
		return "esse endereço só funciona dentro da casa de quem hospeda. Peça o endereço do Radmin (começa com 26)"
	return "ninguém respondeu nesse endereço. Quem hospeda já está com o mundo aberto? O Windows dele deu Permitir para o jogo?"


func _on_failed() -> void:
	if _regroup_game != "":   # tentando reconectar: o laço tenta de novo
		_try_failed = true
		return
	var por := _por_que_falhou(join_address)
	leave()
	join_failed.emit(por)


func _on_server_gone() -> void:
	if _regroup_game != "" and not _welcomed:
		_try_failed = true
		return
	if _welcomed:
		_reconnect()
		return
	leave()
	join_failed.emit("o host derrubou a conexão. Vocês dois estão na mesma versão do jogo?")


## A conexão caiu sem o host ter fechado (internet piscou, VPN caiu): tenta voltar sozinho.
## O host guarda o lugar de quem caiu, então a pessoa volta para a mesma cadeira.
func _fim_aviso() -> void:
	if is_instance_valid(_cancelar):
		_cancelar.queue_free()
		_cancelar = null
		_toast.hide()
		Input.mouse_mode = _mouse_anterior


func _desistir() -> void:
	if not _welcomed and _regroup_game != "":
		leave()
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		disconnected.emit("a conexão caiu e não deu para voltar")


func _reconnect() -> void:
	_attempt += 1
	var mine := _attempt
	_welcomed = false
	for k in 12:   # uns 60 s: dá tempo de o roteador ou o Radmin voltarem
		toast("A conexão caiu. Reconectando... (%d de 12)" % (k + 1), 6.0)
		if not is_instance_valid(_cancelar):
			_mouse_anterior = Input.mouse_mode
			_cancelar = Button.new()
			_cancelar.text = "Desistir"
			_cancelar.custom_minimum_size = Vector2(152, 44)
			_toast.get_parent().add_child(_cancelar)
			_cancelar.set_anchors_and_offsets_preset(Control.PRESET_CENTER_TOP)
			_cancelar.position.y = 140
			_cancelar.pressed.connect(_desistir)
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
		_try_failed = false
		_regroup_game = game
		_open_client(join_address, port)
		for _t in 20:   # até 5 s por tentativa
			await get_tree().create_timer(0.25).timeout
			if mine != _attempt:
				return   # a pessoa desistiu ou entrou em outra sala
			if _welcomed:
				toast("Voltou!", 2.5)
				return
			if _try_failed and _t >= 11:   # recusou na hora: espera um pouco antes de bater de novo
				break
	leave()
	disconnected.emit("a conexão caiu e não deu para voltar")


## host → clientes: "fechei a mesa". (O nome começa com X para ser a última mensagem em ordem
## alfabética: o Godot numera as mensagens assim, e as versões antigas continuam entendendo a recusa.)
@rpc("authority", "reliable")
func _xau() -> void:
	leave()
	disconnected.emit("o host fechou a mesa")


# ---------------------------------------------------------------- mensagens

## cliente → host: "oi, meu nome é ... e esse é o meu rosto"
@rpc("any_peer", "reliable")
func _hello(name: String, face_png: PackedByteArray, look: String, protocol := 1, uid := "") -> void:
	var id := multiplayer.get_remote_sender_id()
	if is_host() and not _switching and members.has(id) and _lugar.has(id):   # repetiu o "oi": a minha resposta ainda não chegou lá
		_welcome2.rpc_id(id, _lugar[id], game, _vez)
	if not is_host() or _switching or members.has(id):
		return   # trocando de cena: daqui a pouco eu chamo todo mundo de novo
	if protocol != PROTOCOL:
		_reject.rpc_id(id, "as versões do jogo são diferentes (o host está na v%s). Atualizem os dois pelo menu." % ProjectSettings.get_setting("application/config/version", "?"))
		return
	for old in uids.keys():   # a mesma pessoa voltou antes de a conexão velha cair
		if uid != "" and old != id and uids[old] == uid:
			_on_peer_disconnected(old)
			if multiplayer.get_peers().has(old):
				multiplayer.multiplayer_peer.disconnect_peer(old)
	uids[id] = uid
	if face_png.size() > 300000:
		face_png = PackedByteArray()
	nomes[id] = name.substr(0, 16)
	peer_joined.emit(id, name.substr(0, 16), face_png, Chars.sanitize(look))


## Host: guarda o lugar de quem caiu no meio do jogo ("data" é o que a mesa quiser lembrar).
const PRAZO_LUGAR := 75000


func keep_seat(id: int, _nome: String, data: Variant) -> void:
	var chave := str(uids.get(id, ""))
	if chave != "":
		_away[chave] = [Time.get_ticks_msec() + PRAZO_LUGAR, data]


func _expira_lugares() -> void:
	for chave in _away.keys():
		if Time.get_ticks_msec() >= _away[chave][0]:
			_away.erase(chave)


func reservado(s: int) -> bool:
	_expira_lugares()
	for valor in _away.values():
		var dado: Variant = valor[1]
		if (dado is int and dado == s) or (dado is Array and dado[0] == s):
			return true
	return false


func take_seat(id: int, _nome: String) -> Variant:
	_expira_lugares()
	var chave := str(uids.get(id, ""))
	if chave.is_empty() or not _away.has(chave):
		return null
	var dado: Variant = _away[chave][1]
	_away.erase(chave)
	return dado


## host → cliente: "sua cadeira é X"
## Cliente: troquei boneco/rosto/chapéu no meio do jogo.
func send_look() -> void:
	if is_client() and _online():
		_look_up.rpc_id(1, Settings.load_face().save_png_to_buffer(), Settings.look_key())


@rpc("any_peer", "reliable")
func _look_up(face_png: PackedByteArray, look: String) -> void:
	if is_host() and face_png.size() < 300000:
		look_from_peer.emit(multiplayer.get_remote_sender_id(), face_png, Chars.sanitize(look))


func send_welcome(peer_id: int, seat: int) -> void:
	members[peer_id] = true
	_lugar[peer_id] = seat
	_welcome.rpc_id(peer_id, seat, game, _vez)


@rpc("authority", "reliable")
func _welcome(seat: int, g: String, vez := 0) -> void:
	if vez < _vez or _welcomed and _regroup_game == "":   # de uma troca antiga, ou repetida
		return
	_fim_aviso()
	_vez = vez
	game = g
	_welcomed = true
	if _regroup_game != "":   # o host trocou de cena (ou eu reconectei): vou junto
		_regroup_game = ""
		my_seat = seat
		Input.mouse_mode = Input.MOUSE_MODE_VISIBLE   # o salão prende o mouse; a mesa precisa dele solto
		vai(SCENES.get(g, SCENES.lobby))
		return
	joined.emit(seat)


## host → cliente: "mesa cheia"
func send_reject(peer_id: int, reason: String) -> void:
	_reject.rpc_id(peer_id, reason)


@rpc("authority", "reliable")
func _reject(reason: String) -> void:
	if _regroup_game != "" and _welcomed:   # não coube nesta mesa: fico conectado e vou na próxima
		_regroup_game = ""
		toast("Você ficou de fora: %s.\nContinue no salão: quando o host voltar, você volta junto." % reason, 12.0)
		return
	if _regroup_game != "":   # reconectando, mas a mesa não me quer mais
		leave()
		disconnected.emit(reason)
		return
	join_failed.emit(reason)
	leave()


## host → cliente: estado da mesa (já filtrado para aquela cadeira)
func send_state(peer_id: int, snap: Dictionary) -> void:
	if members.has(peer_id):
		_state.rpc_id(peer_id, snap)


@rpc("authority", "reliable")
func _state(snap: Dictionary) -> void:
	last_state = snap   # o 1º estado pode chegar antes da cena da mesa carregar: a cena lê daqui
	state_received.emit(snap)


## cliente → host: "quero fazer esta jogada"
func request_action(action: String, amount: int) -> void:
	if _online():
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
	for id in members:
		_heads.rpc_id(id, heads)


@rpc("authority", "unreliable_ordered")
func _heads(heads: Dictionary) -> void:
	heads_received.emit(heads)


## Quem levantou da cadeira: o cliente manda para o host, e o host repassa para os outros com o número da cadeira.
func manda_anda(seat: int, d: PackedFloat32Array) -> void:
	if is_client():
		if _online():
			_anda_up.rpc_id(1, d)
		return
	for id in members:
		_anda.rpc_id(id, seat, d)


@rpc("any_peer", "unreliable_ordered")
func _anda_up(d: PackedFloat32Array) -> void:
	var id := multiplayer.get_remote_sender_id()
	if is_host() and members.has(id) and d.size() == 6:
		anda_de.emit(id, d)


@rpc("authority", "unreliable_ordered")
func _anda(seat: int, d: PackedFloat32Array) -> void:
	anda.emit(seat, d)


## host → todos: rostos desenhados
## Host: um bicho do clube reagiu (pulo, susto...) e/ou falou algo.
func broadcast_toon(seat: int, kind: String, text: String) -> void:
	for id in members:
		_toon.rpc_id(id, seat, kind, text)


@rpc("authority", "reliable")
func _toon(seat: int, kind: String, text: String) -> void:
	toon_event.emit(seat, kind, text)


func broadcast_faces(faces: Dictionary) -> void:
	for id in members:
		_faces.rpc_id(id, faces)


@rpc("authority", "reliable")
func _faces(faces: Dictionary) -> void:
	last_faces = faces
	faces_received.emit(faces)


# ---------------------------------------------------------------- voz (canal 2, para não atrasar o jogo)

## cliente → host: pedaço da minha voz
var _voz_antes := PackedByteArray()
var _voz_de := {}           # host: último pedaço de voz de cada um
var _saude := {}            # {conexão: [ida e volta (ms), tremida (ms), parte perdida (0..1)]}, medido uma vez por segundo
var _saude_t := 0.0
var _ruim := 0              # segundos seguidos de conexão ruim
var _avisei := -100000


func _perda(id: int) -> float:
	return _saude[id][2] if _saude.has(id) else 0.0


## Mede cada conexão uma vez por segundo e conta para a pessoa quando a dela está ruim (é a internet, não o jogo).
func _mede_saude(delta: float) -> void:
	_saude_t += delta
	if _saude_t < 1.0:
		return
	_saude_t = 0.0
	_saude.clear()
	var e := multiplayer.multiplayer_peer as ENetMultiplayerPeer
	if e == null or not _online():
		return
	for id in multiplayer.get_peers() if is_host() else PackedInt32Array([1]):
		var c := e.get_peer(id)
		if c != null:
			# (a média demora a esquecer a travadinha de carregar uma sala: vale a menor das duas)
			_saude[id] = [minf(c.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME), c.get_statistic(ENetPacketPeer.PEER_LAST_ROUND_TRIP_TIME)), c.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME_VARIANCE),
				c.get_statistic(ENetPacketPeer.PEER_PACKET_LOSS) / 65536.0]
	if not is_client() or not _welcomed or not _saude.has(1):
		_ruim = 0
		return
	var s: Array = _saude[1]
	_ruim = _ruim + 1 if s[0] > 300.0 or s[1] > 130.0 or s[2] > 0.08 else 0
	if _ruim >= 5 and Time.get_ticks_msec() - _avisei > 60000:
		_avisei = Time.get_ticks_msec()
		toast("Conexão ruim com quem hospeda (%d ms)" % int(s[0]), 6.0, true)


func send_voice(data: PackedByteArray) -> void:
	if not _online():
		return
	if _perda(1) > 0.02 and not _voz_antes.is_empty():   # rede perdendo pacote: o pedaço de voz anterior vai de novo, junto
		_voice_up.rpc_id(1, _voz_antes)
	_voice_up.rpc_id(1, data)
	_voz_antes = data


@rpc("any_peer", "unreliable_ordered", "call_remote", 2)
func _voice_up(data: PackedByteArray) -> void:
	voice_rx += 1
	_count_seq(data)
	if is_host() and data.size() <= 2000:
		voice_from_peer.emit(multiplayer.get_remote_sender_id(), data)


## host → todos (menos quem falou): voz da cadeira X
func broadcast_voice(seat: int, data: PackedByteArray, except_peer: int) -> void:
	for id in members:
		if id != except_peer:
			if _perda(id) > 0.02 and _voz_de.has(seat):
				_voice_down.rpc_id(id, seat, _voz_de[seat])
			_voice_down.rpc_id(id, seat, data)
	_voz_de[seat] = data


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
	if is_client() and _online():
		_lb_up.rpc_id(1, Salao.pack_player(state))


@rpc("any_peer", "unreliable_ordered")
func _lb_up(data: PackedByteArray) -> void:
	var id := multiplayer.get_remote_sender_id()
	if not is_host() or not members.has(id):
		return
	var state := Salao.unpack_player(data)
	if not state.is_empty():
		lobby_up.emit(id, state)


## Host → todos: onde está todo mundo.
func lobby_broadcast(states: Dictionary) -> void:
	if members.is_empty():
		return
	var data := Salao.pack_world(states)
	for id in members:
		_lb_down.rpc_id(id, data)


@rpc("authority", "unreliable_ordered")
func _lb_down(data: PackedByteArray) -> void:
	lobby_states.emit(Salao.unpack_world(data))


func lobby_send_roster(roster: Dictionary) -> void:
	for id in members:
		if id in multiplayer.get_peers():   # dois saíram juntos: um deles já não existe mais
			_lb_roster.rpc_id(id, roster)


@rpc("authority", "reliable")
func _lb_roster(roster: Dictionary) -> void:
	lobby_roster.emit(roster)


## Evento (garrafa, pedido de mesa...). Cliente manda pro host, o host repassa pra todos.
func lobby_event_send(kind: String, data: Array) -> void:
	if is_client():
		if _online():
			_lb_ev_up.rpc_id(1, kind, data)
		return
	var so := _so_para(kind, data)
	for id in members:
		if so == 0 or so == id:
			_lb_ev.rpc_id(id, kind, data, 1)


## Recado de celular: só quem é o dono recebe (0 = todos).
func _so_para(kind: String, data: Array) -> int:
	return int(data[0]) if kind == "cel" and data.size() == 3 and data[0] is int else 0


@rpc("any_peer", "reliable")
func _lb_ev_up(kind: String, data: Array) -> void:
	if not is_host() or data.size() > 12:
		return
	var from := multiplayer.get_remote_sender_id()
	if not members.has(from):
		return
	if kind == "chat":   # o nome é o que ele deu ao entrar, não o que mandou; e no máximo 2 recados por segundo
		var agora := Time.get_ticks_msec()
		if data.is_empty() or agora - int(_chat_em.get(from, -9999)) < 500:
			return
		_chat_em[from] = agora
		data = [str(data[0]).left(160), str(nomes.get(from, "Amigo"))]
	var so := _so_para(kind, data)
	if so == 0 or so == 1:
		lobby_event.emit(kind, data, from)
	if kind == "ready" or kind == "table" or kind == "papo":   # pedidos só para o host
		return
	for id in members:
		if id != from and (so == 0 or so == id):
			_lb_ev.rpc_id(id, kind, data, from)


@rpc("authority", "reliable")
func _lb_ev(kind: String, data: Array, from: int) -> void:
	lobby_event.emit(kind, data, from)


## Host: leva todo mundo junto para outra cena ("poker", "domino", "lobby"...).
## Ninguém desconecta: o host troca de cena e, quando ela está pronta, chama os amigos;
## cada um se apresenta de novo (_hello) e a cena nova dá um lugar para ele.
func start_group(g: String) -> String:
	if _switching:
		return ""
	world = true
	if not (is_host() and _online()):
		var err := host()
		if err != "":
			return err
	game = g
	room_max = {"lobby": 12, "domino": 4, "blackjack": 5, "roulette": 5, "cartada": 8, "sinuca": 4, "pavio": 4, "donos": 6, "arena": 12}.get(g, 8)
	_switching = true
	members.clear()
	_away.clear()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_call_friends(g)
	vai(SCENES[g])
	return ""


## Troca de tela com cortina e carregamento em segundo plano.
var porta: CanvasLayer


var sem_bichos := false   # quem criou o mundo tirou os bichos que andam nele (volta ao abrir outro mundo)
var veio_de := ""   # último jogo aberto: ao voltar, apareço na sala dele


func vai(cena: String) -> void:
	for g in SCENES:
		if SCENES[g] == cena and g != "lobby":
			veio_de = g
	if cena.ends_with("menu.tscn"):
		sem_bichos = false
		veio_de = ""
	_porta().vai(cena)


## No salão: vai lendo os outros jogos aos poucos, para entrar neles ser na hora.
func adianta_cenas() -> void:
	_porta().adianta(SCENES.values().filter(func(c): return ResourceLoader.exists(c)))


func _porta() -> CanvasLayer:
	if porta == null:
		porta = preload("res://scripts/ui/porta.gd").new()
		get_tree().root.add_child(porta)
	return porta


## Vagou uma cadeira: chama de novo quem só assistia (a cena dele recarrega já sentado).
func rechama(id: int) -> void:
	if is_host() and _online() and multiplayer.get_peers().has(id):
		members.erase(id)
		_vez += 1
		_go.rpc_id(id, game, _vez)


func _call_friends(g: String) -> void:
	await get_tree().scene_changed
	await get_tree().process_frame
	_switching = false
	if is_host() and _online():
		_vez += 1
		_go.rpc(g, _vez)


## host → todos: "mudei de cena, venham".
@rpc("authority", "reliable")
func _go(g: String, vez := 0) -> void:
	if vez <= _vez:   # chamada repetida (ver _insiste)
		return
	_vez = vez
	world = true
	_regroup_game = g
	last_state = {}
	last_faces = {}
	_send_hello()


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
