## Mata-mata: a cena, a rede e quem manda. O host guarda vida, pontos e munição (arena_regras.gd); cada um anda e atira na
## sua tela, e o host confere cada tiro antes de tirar vida. Os bichos moram só no host.
## Rede: canais lobby_* do net.gd. Pedido de cliente vai só para o host ("cel" com destino 1); resposta do host é evento "ar_*".
extends Node3D

const Alvo := preload("res://scripts/arena/arena_alvo.gd")
const Regras := preload("res://scripts/arena/arena_regras.gd")
const Dados := preload("res://scripts/arena/arena_armas.gd")
const Arma := preload("res://scripts/arena/arena_arma.gd")
const Jogador := preload("res://scripts/arena/arena_jogador.gd")
const Outro := preload("res://scripts/arena/arena_outro.gd")
const Bicho := preload("res://scripts/arena/arena_bicho.gd")
const Ondas := preload("res://scripts/arena/arena_ondas.gd")
const Esconde := preload("res://scripts/arena/arena_esconde.gd")
const Chars := preload("res://scripts/characters.gd")
const Teclas := preload("res://scripts/teclas.gd")
const OptionsMenu := preload("res://scripts/ui/options_menu.gd")
const UITema := preload("res://scripts/ui/ui_theme.gd")
const MAPA := "res://scripts/arena/arena_mapa.gd"
const TELA := "res://scripts/arena/arena_tela.gd"
const HZ := 20.0
const CAIXA_VOLTA := 20.0
const DEPOIS_DO_FIM := 15.0
const CAMPOS := ["time", "arma", "vivo", "abates", "quedas", "ajudas", "pontos", "ping", "vidas", "classe", "pares"]

static var mapa_de_teste := Callable()   # testes sem o mapa pronto: func(nome) -> Node3D com o mesmo contrato

var O: Ondas                      # as ondas de esqueletos
var E: Esconde                    # o esconde-esconde de objetos
var R := Regras.new()             # no cliente é só uma cópia do que o host contou
var mapa: Node3D
var mapa_nome := ""
var tela: Control
var eu := 1
var jogador: Jogador
var corpos := {}                  # id → corpo (o meu também)
var bichos := {}                  # id → arena_bicho (só no host)
var prende_mouse := true
var faces := {}
var pausa: PanelContainer
var options: PanelContainer
var _camada: CanvasLayer
var _camera: Camera3D             # sala de espera, morte e quem assiste
var _estados := {}                # host: último estado aceito de cada amigo
var _folga := {}                  # host: metros que cada um ainda pode ter andado
var _rastro := {}                 # host: [hora, posição] recentes de todo mundo, para conferir tiro atrasado
var _prontos := {}
var _abacaxis: Array = []
var _n_abacaxi := 0
var _caixas: Array = []           # [{no, p, volta}]
var _envia := 0.0
var _suja := false                # a lista mudou
var _suja_t := 0.0
var _placar_sujo := false
var _placar_t := 0.0
var _hud_t := 0.0
var _hud_placar: Array = []
var _lotacao := 0                 # quantos começaram: bichos saem e entram para manter
var _fim_t := 0.0
var _morto_por := 0
var _morto_t := 0.0
var _assisto := 0
var _giro := 0.0
var _abrindo := true              # ainda não nasci nenhuma vez nesta partida
var _saindo := false
var _planta: Texture2D
var _prontos_modelos: Array = []  # segura os modelos na memória: sem engasgo no primeiro abacaxi


func _ready() -> void:
	add_to_group("arena")
	for n in Regras.NOMES + ["abacaxi", "capsula", "caixa"]:
		var amostra: Node3D = Arma.faz(n)
		_prontos_modelos.append(amostra)
	eu = multiplayer.get_unique_id() if Net.mode != Net.Mode.SOLO else 1
	prende_mouse = DisplayServer.get_name() != "headless" and not OS.get_cmdline_user_args().has("--shot") and not Settings.teste()
	_camera = Camera3D.new()
	_camera.fov = 62.0
	add_child(_camera)
	_camera.make_current()
	jogador = Jogador.new()
	add_child(jogador)
	jogador.prepara(Settings.look_key())
	jogador.atirou.connect(_meu_tiro)
	jogador.recarregou.connect(func(tipo: String, truque: int): pede("rec", [Regras.NOMES.find(tipo), truque]))
	jogador.jogou.connect(func(de: Vector3, v: Vector3): pede("joga", [de.x, de.y, de.z, v.x, v.y, v.z]))
	corpos[eu] = jogador
	_monta_tela()
	O = Ondas.new()
	add_child(O)
	O.monta(self)
	E = Esconde.new()
	add_child(E)
	E.monta(self)
	Net.hook(self, Settings.voice_chunk, _minha_voz)
	Net.hook(self, Net.voice_received, _ouve)
	Net.hook(self, Net.lobby_event, _on_evento)
	if Net.is_client():
		R.fase = ""
		Net.hook(self, Net.lobby_roster, _on_lista)
		Net.hook(self, Net.lobby_states, _on_estados)
		Net.hook(self, Net.faces_received, func(f: Dictionary):
			faces = f
			_poe_rostos())
		Net.hook(self, Net.disconnected, _on_caiu)
		faces = Net.last_faces
		pede("ready", [])
		return
	troca_mapa(str(R.regras.mapa))
	R.entra(1, Settings.player_name, Settings.look_key())
	_prontos[1] = true
	faces[1] = Settings.load_face().save_png_to_buffer()
	if Net.is_host():
		Net.hook(self, Net.peer_joined, _on_entrou)
		Net.hook(self, Net.peer_left, _on_saiu)
		Net.hook(self, Net.lobby_up, _on_estado)
		Net.hook(self, Net.voice_from_peer, func(id: int, data: PackedByteArray):
			_ouve(id, data)
			Net.broadcast_voice(id, data, id))
		Net.hook(self, Net.look_from_peer, func(id: int, face: PackedByteArray, look: String):
			if R.gente.has(id):
				R.gente[id].visual = look
				_sem_repetir()
				faces[id] = face
				Net.broadcast_faces(faces)
				_mudou())
	_acerta_bichos()
	_mudou()


func _exit_tree() -> void:
	for n in _prontos_modelos:
		n.free()
	_prontos_modelos.clear()


func manda() -> bool:
	return not Net.is_client()


# ---------------------------------------------------------------- cena

## Desmonta o mapa que está e monta outro. "sorteio" só vira nome na hora de começar.
func troca_mapa(nome: String) -> void:
	if nome == mapa_nome and mapa != null:
		return
	if nome == "sorteio" or not nome in Regras.MAPAS:
		if mapa != null:
			return
		nome = Regras.MAPAS[0]
	mapa_nome = nome
	if mapa != null:
		remove_child(mapa)
		mapa.queue_free()
		mapa = null
	for c in _caixas:
		c.no.queue_free()
	_caixas.clear()
	_planta = null
	if mapa_de_teste.is_valid():
		mapa = mapa_de_teste.call(nome)
	elif ResourceLoader.exists(MAPA):
		var s: GDScript = load(MAPA)
		mapa = s.cria(nome) if s.has_method("cria") else s.new()
	if mapa == null:
		push_error("arena sem mapa")
		mapa_nome = ""
		return
	if mapa.get_parent() == null:
		add_child(mapa)
	if mapa.has_method("monta") and (mapa.get("nascer") as Array).is_empty():
		mapa.monta()
	if mapa.has_method("luz"):
		mapa.luz()
	if mapa.has_method("planta"):
		_planta = mapa.planta()
	for p in mapa.caixas:
		var no: Node3D = Arma.faz("caixa")
		add_child(no)
		no.global_position = p
		_caixas.append({"no": no, "p": p, "volta": 0.0})
	for b in bichos.values():
		b.ronda = mapa.pontos_de_ronda()
		b.renasce()


func _monta_tela() -> void:
	_camada = CanvasLayer.new()
	add_child(_camada)
	if ResourceLoader.exists(TELA):
		tela = (load(TELA) as GDScript).new()
		_camada.add_child(tela)
		tela.monta(self)
		tela.escolheu_time.connect(func(t: int): pede("time", [t]))
		tela.escolheu_arma.connect(func(n: String): pede("classe" if n in ["sobrevivente", "pistoleiro"] else "arma", [n]))
		tela.regra.connect(_regra)
		tela.bicho.connect(func(n: int): _regra("bichos", n))
		tela.comeca.connect(comeca)
		tela.equilibra.connect(func():
			if manda() and R.fase != "jogo":
				R.equilibra()
				_mudou())
		tela.sair.connect(sair)
	pausa = PanelContainer.new()
	pausa.set_anchors_preset(Control.PRESET_CENTER)
	pausa.grow_horizontal = Control.GROW_DIRECTION_BOTH
	pausa.grow_vertical = Control.GROW_DIRECTION_BOTH
	pausa.visible = false
	_camada.add_child(pausa)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 10)
	col.custom_minimum_size = Vector2(300, 0)
	pausa.add_child(col)
	for q in [["Continuar", "check", UITema.GREEN, func(): _pausa(false)], ["Configurações", "gear", UITema.BTN, func():
			pausa.visible = false
			options.visible = true], ["Voltar ao salão" if Net.world and Net.is_host() else "Voltar ao menu", "sign-out", Color(0.27, 0.25, 0.29), func(): preload("res://scripts/ui/sair.gd").pede(self, sair, "Quer sair da partida?")]]:
		var b := UITema.botao(q[0], q[1], q[2], 18)
		b.custom_minimum_size = Vector2(0, 42)
		b.pressed.connect(q[3])
		col.add_child(b)
	options = OptionsMenu.new()
	options.visible = false
	options.closed.connect(func(): pausa.visible = true)
	_camada.add_child(options)


func _pausa(sim: bool) -> void:
	pausa.visible = sim
	options.visible = false


func _t(metodo: String, args: Array = []) -> void:
	if tela != null:
		tela.callv(metodo, args)


func aviso(texto: String) -> void:
	_t("aviso", [texto])


func sair() -> void:
	if _saindo:
		return
	_saindo = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	if Net.world and Net.is_host():
		Net.start_group("lobby")
		return
	Net.world = false
	Net.leave()
	Net.vai("res://scenes/menu.tscn")


func _on_caiu(motivo: String) -> void:
	aviso(motivo)
	R.fase = "caiu"
	jogador.travado = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	Net.after(self, 2.5, func():
		if not _saindo:
			_saindo = true
			Net.vai("res://scenes/menu.tscn"))


# ---------------------------------------------------------------- quem está (host)

func _gente_de_verdade() -> int:
	return R.gente.values().filter(func(f): return not f.bicho).size()


func _on_entrou(id: int, nome: String, face: PackedByteArray, look: String) -> void:
	if not R.gente.has(id) and _gente_de_verdade() >= Regras.LOTACAO:
		Net.send_reject(id, "a arena está cheia")
		return
	if R.gente.has(id):
		_tira(id)
	if R.gente.size() >= Regras.LOTACAO or (R.fase == "jogo" and R.gente.size() >= _lotacao):
		_tira_bicho()
	var f := R.entra(id, nome, look)
	if R.fase == "jogo":
		f.volta = INF   # nasce quando a cena dele carregar
		f.time = _time_que_falta(id) if not E.ativa else 0
	_sem_repetir()
	faces[id] = face
	Net.send_welcome(id, 0)
	Net.broadcast_faces(faces)
	_mudou()


## Bicho com o mesmo personagem de um jogador: sai e entra outro no lugar.
func _sem_repetir() -> void:
	var gente: Array = R.gente.values().filter(func(f): return not f.bicho).map(func(f): return str(f.visual).get_slice("#", 0))
	for id in R.gente.keys():
		if R.gente[id].bicho and str(R.gente[id].visual).get_slice("#", 0) in gente:
			var time: int = R.gente[id].time
			_tira(id)
			_poe_bicho(time)


func _on_saiu(id: int) -> void:
	if not R.gente.has(id):
		return
	var time: int = R.gente[id].time
	_tira(id)
	if R.fase == "jogo":
		if R.gente.size() < _lotacao and bichos.size() < int(R.regras.bichos):
			_poe_bicho(time if not E.ativa else 0)
		if not R.pode_comecar() and not (E.ativa and E.fase == "pausa"):   # sobrou um lado só
			_acaba()
	_mudou()


## Entrou no meio de uma partida de times: vai para o menor.
func _time_que_falta(menos := 0) -> int:
	var n := {}
	for id in R.gente:
		var t: int = R.gente[id].time
		if t >= 0 and id != menos:
			n[t] = int(n.get(t, 0)) + 1
	if n.size() < 2:
		return -1
	var melhor: int = n.keys()[0]
	for k in n:
		if n[k] < n[melhor]:
			melhor = k
	return melhor


func _tira(id: int) -> void:
	R.sai(id)
	for d in [_estados, _folga, _rastro, _prontos, faces]:
		d.erase(id)
	if bichos.has(id):
		bichos[id].queue_free()
		bichos.erase(id)
	if corpos.has(id) and id != eu:
		corpos[id].queue_free()
		corpos.erase(id)


func _poe_bicho(time := -1) -> void:
	var c := Chars.sorteia(R.gente.values().map(func(f): return f.visual), ["human"])
	if c.is_empty():
		c = Chars.LIST.pick_random()
	var id := -1
	while R.gente.has(id):
		id -= 1
	var f := R.entra(id, str(c.get("name", "Bicho")), str(c.id), true, time)
	f.arma = Dados.PRINCIPAIS.pick_random()
	_prontos[id] = true
	_sincroniza()


func _tira_bicho() -> void:
	if bichos.is_empty():
		return
	var pior: int = bichos.keys()[0]
	for id in bichos:   # sai o que tem menos pontos
		if R.gente[id].pontos < R.gente[pior].pontos:
			pior = id
	_tira(pior)


func _acerta_bichos() -> void:
	var quer := mini(int(R.regras.bichos), Regras.LOTACAO - _gente_de_verdade())
	while bichos.size() > quer:
		_tira_bicho()
	while bichos.size() < quer:
		_poe_bicho()


func _regra(nome: String, valor: Variant) -> void:
	if not manda() or R.fase == "jogo":
		return
	var d := R.regras.duplicate()
	d[nome] = valor
	R.regras = Regras.limpa(d)
	if nome in ["mapa", "modo"]:
		troca_mapa(R.regras.mapa)
	_acerta_bichos()
	for b in bichos.values():
		b.nivel = int(R.regras.nivel)
	_mudou()


func comeca() -> void:
	if not manda() or R.fase == "jogo":
		return
	_acerta_bichos()
	if R.ondas():
		R.sem_times()
	elif not R.esconde():
		R.completa_times()
	if not R.pode_comecar():
		aviso("Falta alguém para enfrentar")
		return
	troca_mapa((Regras.MAPAS.slice(0, 3) + (["ossos"] if not R.esconde() else ["casa"])).pick_random() if R.regras.mapa == "sorteio" else str(R.regras.mapa))
	R.comeca()
	_fim_t = 0.0
	_lotacao = R.gente.size()
	for id in R.gente:
		R.gente[id].volta = 0.3 if _prontos.has(id) else INF
	for b in bichos.values():
		b.nivel = int(R.regras.nivel)
		b.parado = false
	for c in _caixas:
		c.volta = 0.0
		c.no.visible = true
	if R.ondas():   # todo mundo só com o revólver: o resto se compra. Os bichos já trazem a deles
		for id in R.gente:
			R.gente[id].pares = ["pistola"] if R.gente[id].classe == "pistoleiro" else []
			R.gente[id].vidas = 0
			R.gente[id].pente = {}
			if not R.gente[id].bicho:
				R.gente[id].arma = "pistola"
	_mudou(true)
	_conta("ar_comeca", [])
	if R.ondas():
		O.comeca()
	elif R.esconde():
		E.comeca()


func _acaba() -> void:
	if R.fase == "jogo":
		R.fase = "fim"
		_terminou()


func _para_a_espera() -> void:
	R.fase = "espera"
	O.limpa()
	E.limpa()
	for f in R.gente.values():
		f.vivo = false
		if f.bicho or R.esconde():
			f.time = -1
		elif not f.arma in Dados.PRINCIPAIS:
			f.arma = "fuzil"
	_acerta_bichos()
	_mudou(true)


# ---------------------------------------------------------------- mandar

## Pedido meu para quem manda.
func pede(nome: String, args: Array) -> void:
	if Net.is_client():
		Net.lobby_event_send("cel", [1, nome, args])
	else:
		_pedido(1, nome, args)


## Host: aconteceu isto, para todo mundo (e para mim).
func _conta(kind: String, data: Array) -> void:
	if Net.is_host():
		Net.lobby_event_send(kind, data)
	_acontece(kind, data)


func _so_para(id: int, kind: String, data: Array) -> void:
	if id == eu:
		_acontece(kind, data)
	elif Net.is_host() and id > 1:
		Net.lobby_event_send("cel", [id, kind, data])


func _mudou(ja := false) -> void:
	_suja = true
	if ja:
		_manda_lista()
	_sincroniza()
	_mostra_fase()


func _manda_lista() -> void:
	_suja = false
	_suja_t = 0.25
	if not Net.is_host():
		return
	var g := {}
	for id in R.gente:
		var f: Dictionary = R.gente[id]
		g[id] = [f.nome, f.visual, f.bicho] + _linha(f)
	Net.lobby_send_roster({"arena": 1, "ondas": O.pacote() if O.ativa else {}, "esconde": E.pacote() if E.ativa and E.rodada > 0 else {}, "fase": R.fase, "tempo": R.tempo, "regras": R.regras, "mapa": mapa_nome, "g": g, "cx": _caixas.map(func(c): return c.volta <= 0.0)})
	Net.room_players = _gente_de_verdade()


static func _linha(f: Dictionary) -> Array:
	return CAMPOS.map(func(c): return f[c])


func _manda_placar() -> void:
	_placar_sujo = false
	_placar_t = 0.0
	if not Net.is_host():
		return
	var g := {}
	for id in R.gente:
		g[id] = _linha(R.gente[id])
	Net.lobby_event_send("ar_placar", [R.tempo, R.fase, g])


# ---------------------------------------------------------------- receber (cliente)

func _on_lista(p: Dictionary) -> void:
	if not p.has("arena"):
		return
	R.regras = Regras.limpa(p.get("regras"))
	R.fase = str(p.get("fase", "espera"))
	R.tempo = float(p.get("tempo", 0.0))
	troca_mapa(str(p.get("mapa", "")))
	var g: Dictionary = p.get("g", {})
	for id in R.gente.keys():
		if not g.has(id):
			_tira(id)
	for id in g:
		var l: Array = g[id]
		if not R.gente.has(id):
			R.entra(id, str(l[0]), str(l[1]), bool(l[2]))
		R.gente[id].nome = str(l[0])
		R.gente[id].visual = str(l[1])
		_le_linha(id, l.slice(3))
	var cx: Array = p.get("cx", [])
	for k in mini(cx.size(), _caixas.size()):
		_caixas[k].no.visible = bool(cx[k])
	if R.ondas() and R.fase == "jogo" and not (p.get("ondas", {}) as Dictionary).is_empty():
		O.le(p.ondas)
	elif R.fase == "espera" and O.ativa:
		O.limpa()
	if R.esconde() and R.fase == "jogo" and not (p.get("esconde", {}) as Dictionary).is_empty():
		E.le(p.esconde)
	elif R.fase == "espera" and E.ativa:
		E.limpa()
	_sincroniza()
	_mostra_fase()


func _le_linha(id: int, l: Array) -> void:
	for k in mini(CAMPOS.size(), l.size()):
		if CAMPOS[k] in ["vivo", "vidas"] and corpos.has(id) and corpos[id].vivo:   # quem mata e quem faz nascer são os eventos, na ordem certa
			continue
		R.gente[id][CAMPOS[k]] = l[k]


func _on_estados(s: Dictionary) -> void:
	if s.get("z") is PackedFloat32Array:
		O.recebe(s.z)
	var p: Dictionary = s.get("p", {})
	for id in p:
		if not R.gente.has(id):
			continue
		var st: Array = p[id]
		if st[12] is Vector3:
			R.gente[id].vida = st[12].x * 4.0
			R.gente[id].protegido = st[12].y
		if id != eu and corpos.has(id) and corpos[id].vivo and int(st[5]) == int(R.gente[id].vidas) & 15:
			corpos[id].recebe(st)


## Cria, tira e pinta os corpos conforme a lista (host e cliente).
func _sincroniza() -> void:
	for id in corpos.keys():
		if id != eu and not R.gente.has(id):
			corpos[id].queue_free()
			corpos.erase(id)
	var meu_time: int = R.gente[eu].time if R.gente.has(eu) else -1
	for id in R.gente:
		var f: Dictionary = R.gente[id]
		if id == eu:
			jogador.arma.define_pares(f.pares if R.ondas() else [])
			continue
		if corpos.has(id) and corpos[id].visual != f.visual and not corpos[id].vivo and not bichos.has(id):
			corpos[id].queue_free()
			corpos.erase(id)
		if not corpos.has(id):
			var c := Outro.new()
			add_child(c)
			c.prepara(id, f.nome, f.visual)
			corpos[id] = c
			_poe_rostos()
			if f.bicho and manda():
				c.local = true
				_liga_bicho(id, c)
			elif not manda() and f.vivo and R.fase == "jogo":   # já estava jogando quando eu cheguei: aparece com o próximo estado
				c.nasce(Vector3(0, -50, 0), 0.0, f.arma)
				if E.ativa:   # e já como o objeto que ele é
					E._poe_veste(id)
		corpos[id].arma.define_pares(f.pares if R.ondas() else [])
		corpos[id].pinta(int(f.time), R.ondas() or (meu_time >= 0 and int(f.time) == meu_time))


func _poe_rostos() -> void:
	for id in corpos:
		var t: Node3D = corpos[id].toon
		if id != eu and t != null and t.face_quad != null and faces.get(id) is PackedByteArray:
			t.face_quad.material_override = Settings.rosto_mat(faces[id])


func _on_evento(kind: String, data: Array, de: int) -> void:
	if kind == "cel":
		if data.size() != 3 or not data[1] is String or not data[2] is Array or (data[2] as Array).size() > 12:
			return
		if Net.is_host():
			if data[0] is int and int(data[0]) == 1 and R.gente.has(de):
				_pedido(de, data[1], data[2])
		elif de == 1 and (data[1] as String).begins_with("ar_"):
			_acontece(data[1], data[2])
		return
	if kind.begins_with("ar_") and Net.is_client() and de == 1:   # só o host conta o que aconteceu
		_acontece(kind, data)


# ---------------------------------------------------------------- pedidos (host): nada daqui é de confiança

static func _numeros(a: Array, de: int, n: int) -> bool:
	if a.size() < de + n:
		return false
	for k in range(de, de + n):
		if not (a[k] is int or a[k] is float) or not is_finite(float(a[k])) or absf(float(a[k])) > 100000.0:
			return false
	return true


static func _v3(a: Array, k: int) -> Vector3:
	return Vector3(a[k], a[k + 1], a[k + 2])


func _pedido(id: int, nome: String, a: Array) -> void:
	if not R.gente.has(id):
		return
	var f: Dictionary = R.gente[id]
	match nome:
		"z_ajuda", "z_compra", "z_porta", "z_prega":
			O.pedido(id, nome, a)
		"e_vira", "e_provoca":
			E.pedido(id, nome, a)
		"ready":
			if _prontos.has(id):
				return
			_prontos[id] = true
			_manda_lista()
			if R.fase == "jogo":
				f.volta = 0.6
		"time":
			if R.fase != "jogo" and _numeros(a, 0, 1):
				R.escolhe_time(id, int(a[0]))
				_mudou()
		"classe":
			if R.ondas() and R.fase == "espera" and a.size() == 1 and a[0] in ["sobrevivente", "pistoleiro"]:
				f.classe = a[0]
				_mudou(true)
		"arma":
			if a.size() == 1 and a[0] is String and (R.fase != "jogo" or not f.vivo) and R.escolhe_arma(id, a[0]):   # jogando, só muda na hora de voltar
				_mudou()
		"rec":
			if _numeros(a, 0, 1) and int(a[0]) >= 0 and int(a[0]) < Regras.NOMES.size() and R.recarrega(id, Regras.NOMES[int(a[0])]):
				_conta("ar_rec", [id, int(a[0]), clampi(int(a[1]), 0, 2) if _numeros(a, 1, 1) else 0, f.rec, f.pente[f.rec_arma], f.reserva[f.rec_arma]])
		"joga":
			if _numeros(a, 0, 6):
				_joga(id, _v3(a, 0), _v3(a, 3))
		"tiro":
			if _numeros(a, 0, 7) and (a.size() == 8 or (a.size() == 10 and _numeros(a, 8, 2) and int(a[0]) == Regras.NOMES.find("escopeta"))) and a[7] is Array and int(a[0]) >= 0 and int(a[0]) < Regras.NOMES.size():
				_tiro(id, Regras.NOMES[int(a[0])], _v3(a, 1), _v3(a, 4), a[7], Vector2(clampf(a[8], 0.0, 0.6), fposmod(a[9], TAU)) if a.size() == 10 else Vector2.ZERO)


## Posição de um amigo: tem que estar vivo, nesta vida, dentro do mapa e na velocidade de quem anda.
func _on_estado(id: int, st: Array) -> void:
	if not R.gente.has(id) or not corpos.has(id) or st.size() < 13:
		return
	var f: Dictionary = R.gente[id]
	if not f.vivo or int(st[5]) != int(f.vidas) & 15:
		return
	var p := Vector3(st[0], st[1], st[2])
	if not _tam().grow(4.0).has_point(Vector2(p.x, p.z)) or p.y < -30.0 or p.y > 30.0:
		return
	var c: Outro = corpos[id]
	var d := Vector2(p.x - c.alvo_pos.x, p.z - c.alvo_pos.z).length()
	if d > float(_folga.get(id, 3.0)):
		return
	_folga[id] = float(_folga.get(id, 3.0)) - d
	var n := str(st[9])
	if not n.is_valid_int() or int(n) < 0 or int(n) >= Regras.NOMES.size() or not R.tem_arma(id, Regras.NOMES[int(n)]):
		st[9] = "0"
	st[7] = ""
	st[10] = clampf(float(st[10]), 0.0, 1.0)
	c.recebe(st)
	_estados[id] = st


func _tam() -> Rect2:
	if mapa != null and mapa.has_method("tam"):
		return mapa.tam()
	return Rect2(-30, -22, 60, 44)


func livre(de: Vector3, ate: Vector3) -> bool:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(de, ate, 1)).is_empty()


func _olho_de(id: int) -> Vector3:
	var c: Node3D = corpos[id]
	if c is Outro and not c.local:
		return c.alvo_pos + Vector3(0, 0.95 if c.quer_agachar else 1.13, 0)
	return c.olho()


## Um tiro que alguém diz que deu: alvos = [[id, cabeça, x, y, z, bagos]...]. O dano sai da tabela, nunca do pacote.
func _tiro(id: int, nome: String, de: Vector3, dir: Vector3, alvos: Array, cone := Vector2.ZERO) -> void:
	if not corpos.has(id) or dir.length() < 0.5 or dir.length() > 1.5 or (E.ativa and not E.pode_atirar(id)):
		return
	var erro := R.gasta(id, nome)
	if erro != "":
		if erro != "morto":
			_corrige(id, nome)
		return
	dir = dir.normalized()
	var olho := _olho_de(id)
	if de.distance_to(olho) > 2.4 or not livre(olho, de):
		de = olho
	var evento := [id, Regras.NOMES.find(nome), de.x, de.y, de.z, dir.x, dir.y, dir.z]
	if nome == "escopeta":
		evento.append_array([cone.x, cone.y])
	_conta("ar_tiro", evento)
	_barulho(id, de, 5.0 if nome == "frigideira" else 34.0)
	var a: Dictionary = Dados.ARMAS[nome]
	var restam := int(a.bagos)
	for q in alvos.slice(0, 9):
		if restam <= 0:
			break
		if not q is Array or q.size() != 6 or not (q[0] is int) or not (q[1] is bool) or not _numeros(q, 2, 4):
			continue
		var alvo: int = q[0]
		if O.ativa and O.ossos.has(alvo):
			var pz := _v3(q, 2)
			var dz := pz - de
			var bz := clampi(int(q[5]), 1, restam)
			if dz.length() > (float(a.alcance) + 1.4 if nome == "frigideira" else 220.0) or (dz.length() > 1.5 and dz.normalized().dot(dir) < cos(deg_to_rad(float(a.abre[0]) * 2.6 + (55.0 if nome == "frigideira" else 5.0)))) or not (livre(de, pz) or livre(olho, pz + Vector3(0, 0.25, 0))):
				continue
			restam -= bz
			O.tiro(alvo, id, Regras.dano_de(nome, dz.length(), q[1] and nome != "frigideira") * bz, nome, q[1] and nome != "frigideira", dir, pz)
			continue
		if not R.gente.has(alvo) or not corpos.has(alvo) or alvo == id or not R.gente[alvo].vivo or not R.machuca(id, alvo):
			continue
		var p := _v3(q, 2)
		var bagos := clampi(int(q[5]), 1, restam)
		var onde: Variant = _estava_em(alvo, p)
		if onde == null:
			continue
		var d := p - de
		var longe := d.length()
		if longe > (float(a.alcance) + 1.2 if nome == "frigideira" else 220.0):
			continue
		if longe > 1.5 and d.normalized().dot(dir) < cos(deg_to_rad(float(a.abre[0]) * 2.6 + (55.0 if nome == "frigideira" else 5.0))):
			continue
		if not (livre(de, p) or livre(olho, p + Vector3(0, 0.25, 0))):
			continue
		restam -= bagos
		var cabeca: bool = q[1] and p.y - (onde as Vector3).y > 0.6 and nome != "frigideira"
		if E.ativa:
			cabeca = false
		_fere(alvo, id, Regras.dano_de(nome, longe, cabeca) * bagos * R.vale(nome, cabeca), nome, cabeca, dir * clampf(float(a.dano) * bagos * 0.09, 2.5, 9.0) + Vector3(0, 1.4, 0), p)
	if E.ativa and restam == int(a.bagos):
		E.errou(id, nome)


## O alvo passou por este ponto no último meio segundo? (quem atira vê os outros um pouco atrasados)
func _estava_em(alvo: int, p: Vector3) -> Variant:
	var l: Array = _rastro.get(alvo, [])
	for k in range(l.size() - 1, -1, -1):
		var o: Vector3 = l[k][1]
		if R.agora - float(l[k][0]) > 0.6:
			break
		if Vector2(p.x - o.x, p.z - o.z).length() < (0.78 if not E.ativa else 1.1) and p.y - o.y > -0.35 and p.y - o.y < (1.75 if not E.ativa else 2.4):
			return o
	return null


func _corrige(id: int, nome: String) -> void:
	var f: Dictionary = R.gente[id]
	if f.pente.has(nome):
		_so_para(id, "ar_muni", [Regras.NOMES.find(nome), int(f.pente[nome]), int(f.reserva[nome]), int(f.abacaxis)])


func _fere(alvo: int, autor: int, quanto: float, arma: String, cabeca: bool, golpe: Vector3, onde: Vector3) -> void:
	var r := R.fere(alvo, autor, quanto)
	if float(r.dano) <= 0.0:
		return
	var de: Vector3 = corpos[autor].global_position if corpos.has(autor) else onde
	_conta("ar_dano", [alvo, autor, float(r.dano), cabeca, de.x, de.z, onde.x, onde.y, onde.z])
	if bichos.has(alvo) and autor != alvo:
		bichos[alvo].levou(de)
	if bool(r.morreu) and O.ativa:
		O.caiu(alvo, golpe, onde)
	elif bool(r.morreu):
		_placar_sujo = true
		_conta("ar_morte", [alvo, autor, arma, cabeca, golpe.x, golpe.y, golpe.z, onde.x, onde.y, onde.z, Regras.VOLTA])
		if E.ativa:
			E.caiu(alvo, autor)


func _barulho(id: int, em: Vector3, alcance: float) -> void:
	for b in bichos:
		if b != id and R.inimigos(b, id):
			bichos[b].escuta(em, alcance)


func _joga(id: int, de: Vector3, v: Vector3) -> void:
	if E.ativa or not corpos.has(id) or v.length() > 22.0 or de.distance_to(_olho_de(id)) > 2.5 or not R.joga_abacaxi(id):
		return
	if not livre(_olho_de(id), de):
		de = _olho_de(id)
	_n_abacaxi += 1
	_conta("ar_joga", [_n_abacaxi, id, de.x, de.y, de.z, v.x, v.y, v.z])


func _estoura(b: Node3D) -> void:
	var em: Vector3 = b.global_position
	var autor: int = b.autor
	_conta("ar_bum", [b.id, em.x, em.y, em.z])
	_barulho(autor, em, 40.0)
	if O.ativa:
		O.fere_em_volta(em, float(Dados.ABACAXI.raio), 260.0 + O.onda * 25.0, autor)
	for id in R.gente.keys():
		if not R.gente[id].vivo or not corpos.has(id) or not (R.machuca(autor, id) or not R.gente.has(autor)):
			continue
		var pe: Vector3 = corpos[id].alvo_pos if corpos[id] is Outro and not corpos[id].local else corpos[id].global_position
		var peito := pe + Vector3(0, 0.7, 0)
		var quanto := Regras.dano_abacaxi(maxf(0.0, em.distance_to(peito) - 0.3))
		if quanto <= 0.0 or not (livre(em + Vector3(0, 0.25, 0), peito) or livre(em + Vector3(0, 0.25, 0), pe + Vector3(0, 1.2, 0))):
			continue
		var fora := (peito - em).normalized()
		_fere(id, autor, quanto * R.vale("abacaxi", false), "abacaxi", false, fora * 6.5 + Vector3(0, 3.5, 0), peito - fora * 0.2)


## Longe dos inimigos e, se der, fora da vista deles.
func _lugar(id: int) -> Dictionary:
	if O.ativa:
		return O.lugar(id)
	if E.ativa:
		return E.lugar(id)
	var melhor := {"p": Vector3(0, 0.1, 0), "giro": 0.0}
	var nota := -INF
	for l in mapa.nascer:
		var n := randf() * 4.0
		var perto := 24.0
		for o in R.gente:
			if o == id or not R.gente[o].vivo or not corpos.has(o):
				continue
			var d: float = corpos[o].global_position.distance_to(l.p)
			if d < 1.2:
				n -= 30.0
			if R.inimigos(id, o):
				perto = minf(perto, d)
				if d < 25.0 and livre(corpos[o].olho(), (l.p as Vector3) + Vector3(0, 1, 0)):
					n -= 8.0
			else:
				n += maxf(0.0, 6.0 - d * 0.3)   # perto do time
		n += perto
		if n > nota:
			nota = n
			melhor = l
	return melhor


# ---------------------------------------------------------------- bichos (host)

func _liga_bicho(id: int, c: Outro) -> void:
	var b := Bicho.new()
	b.corpo = c
	b.nivel = int(R.regras.nivel)
	b.ficha = R.gente[id]
	b.arma = R.gente[id].arma
	b.vizinhos = _inimigos_de.bind(id)
	b.caminho = func(de: Vector3, ate: Vector3) -> PackedVector3Array: return mapa.caminho(de, ate)
	b.ronda = mapa.pontos_de_ronda()
	b.quer_atirar.connect(_bicho_atira.bind(id))
	b.quer_recarregar.connect(func(tipo: String):
		if R.recarrega(id, tipo):
			_conta("ar_rec", [id, Regras.NOMES.find(tipo), preload("res://scripts/arena/arena_arma.gd").sorteia_rara(tipo), R.gente[id].rec, R.gente[id].pente[tipo], R.gente[id].reserva[tipo]]))
	b.quer_jogar.connect(func(de: Vector3, v: Vector3): _joga(id, de, v))
	add_child(b)
	bichos[id] = b


func _inimigos_de(id: int) -> Array:
	if O.ativa:
		return O.lista()
	if E.ativa:
		return E.inimigos_de(id)
	var out: Array = []
	for o in R.gente:
		if R.gente[o].vivo and corpos.has(o) and float(R.gente[o].protegido) <= 0.0 and R.inimigos(id, o):
			out.append({"id": o, "no": corpos[o]})
	return out


func _bicho_atira(tipo: String, de: Vector3, dir: Vector3, id: int) -> void:
	var cone := Vector2(deg_to_rad(float(Dados.ARMAS.escopeta.abre[0])), randf() * TAU) if tipo == "escopeta" else Vector2.ZERO
	_tiro(id, tipo, de, dir, _acha_alvos(corpos[id], tipo, de, dir, cone.x, [], cone.y), cone)


## O que um tiro acerta: devolve os alvos no formato da rede; "batidas" recebe [ponto, raio no mundo ou {}] de cada bago.
func _acha_alvos(corpo: CollisionObject3D, tipo: String, de: Vector3, dir: Vector3, abre: float, batidas: Array, giro := 0.0) -> Array:
	var junta := {}
	var esp := get_world_3d().direct_space_state
	var a: Dictionary = Dados.ARMAS[tipo]
	var b := Basis.looking_at(dir, Vector3.UP if absf(dir.y) < 0.99 else Vector3.RIGHT)
	var raios: Array = []
	if tipo == "frigideira":
		for g in [Vector2.ZERO, Vector2(0.22, 0), Vector2(-0.22, 0), Vector2(0, -0.3), Vector2(0.42, -0.1), Vector2(-0.42, -0.1)]:
			raios.append((dir + b.x * g.x + b.y * g.y).normalized())
	elif tipo == "escopeta":
		raios = Dados.cone_escopeta(dir, abre, giro)
	else:
		for k in int(a.bagos):
			var r := abre * sqrt(randf()) if k > 0 or int(a.bagos) == 1 else 0.0
			var g := randf() * TAU
			raios.append((dir + (b.x * cos(g) + b.y * sin(g)) * tan(r)).normalized())
	# gente se acerta nas cápsulas dos ossos (arena_alvo.gd); o raio da física fica com parede, esqueleto e disfarce
	var fora: Array[RID] = [corpo.get_rid()]
	var bonecos := []
	for id in corpos:
		var c: Node3D = corpos[id]
		if c != corpo and R.gente.has(id) and R.gente[id].vivo and c.get("disfarce") == null:
			fora.append(c.get_rid())
			bonecos.append([id, c, []])
	for d in raios:
		var ate: Vector3 = de + d * (float(a.alcance) if tipo == "frigideira" else 200.0)
		var h := esp.intersect_ray(PhysicsRayQueryParameters3D.create(de, ate, 1 | Outro.CAMADA | Esconde.CAMADA, fora))
		var fim: Vector3 = ate if h.is_empty() else h.position
		var pego := []
		for k in bonecos:
			if not Alvo.perto(de, fim, (k[1] as Node3D).global_position):
				continue
			if (k[2] as Array).is_empty():
				k[2] = Alvo.capsulas(k[1].toon)
			var q := Alvo.bate(k[2], de, fim, 0.06 if tipo == "frigideira" else 0.0)
			if not q.is_empty() and (pego.is_empty() or q[0] < pego[0]):
				pego = q + [k[0]]
		if not pego.is_empty():
			batidas.append([pego[1], {}])
			var ch := [pego[3], pego[2]]
			if not junta.has(ch):
				junta[ch] = [pego[3], pego[2], pego[1].x, pego[1].y, pego[1].z, 0]
			junta[ch][5] += 1
			if tipo == "frigideira":
				break
			continue
		if h.is_empty():
			batidas.append([ate, {}])
			continue
		var quem: Variant = int(h.collider.get_meta("osso")) if h.collider.has_meta("osso") else (int(h.collider.get_meta("quem")) if h.collider.has_meta("quem") else corpos.find_key(h.collider))
		batidas.append([h.position, h if quem == null else {}])
		if quem == null:
			continue
		var cabeca: bool = int(h.shape) == 1 and not h.collider.has_meta("quem")
		var ch := [quem, cabeca]
		if not junta.has(ch):
			junta[ch] = [quem, cabeca, h.position.x, h.position.y, h.position.z, 0]
		junta[ch][5] += 1
		if tipo == "frigideira":
			break
	return junta.values()


# ---------------------------------------------------------------- o meu tiro

func _meu_tiro(tipo: String, de: Vector3, dir: Vector3, _resta: int) -> void:
	var batidas: Array = []
	var abre := deg_to_rad(jogador.abertura())
	var giro := randf() * TAU if tipo == "escopeta" else 0.0
	var alvos := _acha_alvos(jogador, tipo, de, dir, abre, batidas, giro)
	var boca: Vector3 = jogador.arma.boca() if not jogador.na_luneta() else jogador.camera.global_transform * Vector3(0.03, -0.08, -0.4)
	if tipo != "frigideira":
		for k in batidas.size():
			Arma.tiro_fx(self, tipo, boca, batidas[k][0], batidas[k][1], true, k == 0)
	elif alvos.is_empty() and not batidas[0][1].is_empty():
		Arma.toca(self, "panela", batidas[0][0], -8.0, 1.25)
	var valeu := false
	var cabeca := false
	for q in alvos:
		if O.ossos.has(q[0]):
			valeu = true
			cabeca = cabeca or q[1]
			Arma.faiscas(self, Vector3(q[2], q[3], q[4]), -dir, 5, Color(0.96, 0.9, 0.74))
		if R.gente.has(q[0]) and R.machuca(eu, q[0]) and float(R.gente[q[0]].protegido) <= 0.0 and R.gente[q[0]].vivo:
			valeu = true
			cabeca = cabeca or q[1]
			Arma.faiscas(self, Vector3(q[2], q[3], q[4]), -dir, 4, Color(1, 0.95, 0.75))
	if valeu:   # marca na hora; quem tira a vida é o host
		_t("acertei", [cabeca, false])
		Arma.toca(self, "panela" if tipo == "frigideira" else "tique", jogador.camera.global_position - jogador.camera.global_basis.z, 0.0 if tipo == "frigideira" else (-5.0 if cabeca else -10.0), 1.6 if cabeca and tipo != "frigideira" else 1.0)
	var pedido := [Regras.NOMES.find(tipo), de.x, de.y, de.z, dir.x, dir.y, dir.z, alvos]
	if tipo == "escopeta":
		pedido.append_array([abre, giro])
	pede("tiro", pedido)


# ---------------------------------------------------------------- o que aconteceu (todos)

func _acontece(kind: String, d: Array) -> void:
	if kind.begins_with("ar_z_"):
		O.acontece(kind, d)
		return
	if kind.begins_with("ar_e_"):
		E.acontece(kind, d)
		return
	match kind:
		"ar_comeca":
			_limpa_abacaxis()
			_some_todos()
			_morto_por = 0
			_abrindo = true
			_t("comecou")
			_mostra_fase()
		"ar_placar":
			if d.size() == 3:
				R.tempo = float(d[0])
				R.fase = str(d[1])
				for id in d[2]:
					if R.gente.has(id):
						_le_linha(id, d[2][id])
				_mostra_fase()
		"ar_nasce":
			_nasceu(int(d[0]), _v3(d, 1), float(d[4]), str(d[5]), int(d[6]))
		"ar_tiro":
			if int(d[0]) != eu and corpos.has(int(d[0])):
				_tiro_dos_outros(corpos[int(d[0])], Regras.NOMES[int(d[1])], _v3(d, 2), _v3(d, 5), Vector2(d[8], d[9]) if d.size() == 10 else Vector2.ZERO)
		"ar_rec":
			if int(d[0]) != eu and corpos.has(int(d[0])):
				var c: Outro = corpos[int(d[0])]
				c.arma.troca(Regras.NOMES[int(d[1])])
				var tempo := float(d[3]) if d.size() >= 6 else float(Dados.ARMAS[Regras.NOMES[int(d[1])]].recarga)
				c.arma.recarrega(tempo, int(d[2]) if d.size() > 2 else 0, int(d[4]) if d.size() >= 6 else 0, int(d[5]) if d.size() >= 6 else 2)
		"ar_dano":
			_doeu(int(d[0]), int(d[1]), float(d[2]), Vector2(d[4], d[5]), _v3(d, 6))
		"ar_morte":
			_morreu(int(d[0]), int(d[1]), str(d[2]), bool(d[3]), _v3(d, 4), _v3(d, 7), float(d[10]))
		"ar_muni":
			jogador.municao(Regras.NOMES[int(d[0])], int(d[1]), int(d[2]), int(d[3]))
		"ar_joga":
			var b := Arma.Abacaxi.new()
			b.id = int(d[0])
			b.autor = int(d[1])
			b.v = _v3(d, 5)
			b.pavio = float(Dados.ABACAXI.pavio)
			add_child(b)
			b.global_position = _v3(d, 2)
			_abacaxis.append(b)
			if b.autor != eu and corpos.has(b.autor) and corpos[b.autor].vivo:
				corpos[b.autor].arma.joga()
		"ar_bum":
			for b in _abacaxis:
				if b.id == int(d[0]):
					b.queue_free()
			_abacaxis = _abacaxis.filter(func(b): return b.id != int(d[0]))
			var em := _v3(d, 1)
			Arma.bum(self, em)
			if jogador.vivo:
				jogador.treme(clampf(9.0 - em.distance_to(jogador.global_position), 0.0, 6.0) * 0.6)
		"ar_caixa":
			var k := int(d[0])
			if k >= 0 and k < _caixas.size() and not O.ativa:
				_caixas[k].no.visible = bool(d[1])
				if not bool(d[1]):
					Arma.toca(self, "guardar", _caixas[k].p, -4.0)
					if int(d[2]) == eu:
						aviso("Munição!")


func _limpa_abacaxis() -> void:
	for b in _abacaxis:
		b.queue_free()
	_abacaxis.clear()


func _nasceu(id: int, p: Vector3, giro: float, arma: String, vidas: int) -> void:
	if not R.gente.has(id) or not corpos.has(id):
		return
	var f: Dictionary = R.gente[id]
	f.vivo = true
	if R.mata():
		f.vida_max = float(Dados.VIDA_MATA)
	elif E.ativa and not manda():
		f.erase("vida_max")
	f.vida = float(f.get("vida_max", Dados.VIDA))
	f.protegido = Regras.PROTEGE
	f.vidas = vidas
	f.arma = arma
	_folga[id] = 3.0
	_rastro.erase(id)
	_estados.erase(id)
	corpos[id].arma.define_pares(f.pares if R.ondas() else [])
	corpos[id].nasce(p, giro, arma)
	if bichos.has(id):
		bichos[id].arma = arma
		bichos[id].renasce()
	if id == eu:
		_morto_por = 0
		_assisto = 0
		_abrindo = false
	if E.ativa:
		E.nasceu_aqui(id)


func _tiro_dos_outros(c: Outro, tipo: String, de: Vector3, dir: Vector3, cone := Vector2.ZERO) -> void:
	if not c.vivo:
		return
	if c.arma.tipo != tipo:
		c.arma.troca(tipo)
	c.arma.dispara()
	if DisplayServer.get_name() == "headless":
		return
	if tipo == "frigideira":
		Arma.tiro_fx(self, tipo, de, de, {}, false)
		return
	if tipo == "escopeta":
		var batidas := []
		var abre := cone.x if cone.x > 0.0 else deg_to_rad(float(Dados.ARMAS.escopeta.abre[0]))
		_acha_alvos(c, tipo, de, dir, abre, batidas, cone.y)
		for k in batidas.size():
			Arma.tiro_fx(self, tipo, c.arma.boca(), batidas[k][0], batidas[k][1], false, k == 0)
		return
	var esp := get_world_3d().direct_space_state
	var h := esp.intersect_ray(PhysicsRayQueryParameters3D.create(de, de + dir * 90.0, 1 | Outro.CAMADA | Esconde.CAMADA, [c.get_rid()]))
	var ate: Vector3 = h.position if not h.is_empty() else de + dir * 90.0
	Arma.tiro_fx(self, tipo, c.arma.boca(), ate, h if not h.is_empty() and corpos.find_key(h.collider) == null and not h.collider.has_meta("quem") else {}, false, true)


## Quem bateu está com a frigideira na mão?
func _panelada(autor: int) -> bool:
	return corpos.has(autor) and autor != eu and corpos[autor].get("arma") != null and corpos[autor].arma.tipo == "frigideira"


func _doeu(alvo: int, autor: int, dano: float, de: Vector2, onde: Vector3) -> void:
	if not corpos.has(alvo):
		return
	if alvo == eu:
		var l := Basis(Vector3.UP, -jogador.yaw) * Vector3(de.x - jogador.global_position.x, 0, de.y - jogador.global_position.z)
		var ang := atan2(l.x, -l.z) if autor != eu and l.length() > 0.05 else 0.0
		_t("levei", [ang, dano])
		jogador.treme(clampf(dano * 0.05, 0.4, 2.5))
		jogador.tranco(ang, dano)
		# o som vem do lado de quem bateu
		Arma.toca(self, "levei", jogador.camera.global_position + Vector3(l.x, 0, l.z).normalized().rotated(Vector3.UP, jogador.yaw) * 0.8, -2.0 + clampf(dano * 0.06, 0.0, 4.0), 1.0)
		if _panelada(autor):
			Arma.toca(self, "panela", jogador.camera.global_position + Vector3(l.x, 0, l.z).normalized().rotated(Vector3.UP, jogador.yaw) * 0.6, 0.0, 0.9)
		return
	corpos[alvo].toon.humor("susto", 0.5)
	if autor != eu and _panelada(autor):   # todo mundo por perto escuta
		Arma.toca(self, "panela", onde, 0.0, 1.0)
	if autor != eu and not Arma.longe(self, onde, 20.0):
		Arma.faiscas(self, onde, Vector3.UP, 3, Color(1, 0.95, 0.75))


func _morreu(alvo: int, autor: int, arma: String, cabeca: bool, golpe: Vector3, onde: Vector3, volta: float) -> void:
	if R.gente.has(alvo):
		R.gente[alvo].vivo = false
		R.gente[alvo].vida = 0.0
	if not corpos.has(alvo) or not corpos[alvo].vivo:
		return
	var c: Node3D = corpos[alvo]
	var perto := c.global_position + Vector3(0, 1.0, 0)
	c.morre(golpe, onde)
	Arma.estrelas(self, perto + Vector3(0, 0.3, 0))
	Arma.toca(self, "pancada", perto, 0.0)
	if randf() < 0.35:
		Arma.toca(self, "grito", perto, -6.0)
	Net.after(self, 0.4, func(): Arma.toca(self, "queda", perto, -4.0))
	if not O.ativa:
		_t("morte", [ficha_de(autor), arma, ficha_de(alvo), cabeca, eu in [autor, alvo]])
	if autor == eu and alvo != eu:
		_t("acertei", [cabeca, true])
	if alvo == eu:
		_morto_por = autor
		_morto_t = 0.0
		_assisto = 0
		_giro = jogador.yaw
		if not O.ativa:
			_t("morri", [ficha_de(autor) if autor != 0 else {}, arma, volta])


func ficha_de(id: int) -> Dictionary:
	if not R.gente.has(id):
		return {}
	var f: Dictionary = R.gente[id]
	return {"id": id, "nome": f.nome, "visual": f.visual, "time": f.time, "bicho": f.bicho, "eu": id == eu, "classe": f.classe, "arma": f.arma, "abates": f.abates, "quedas": f.quedas, "ajudas": f.ajudas, "ping": f.ping, "pontos": f.pontos}


# ---------------------------------------------------------------- relógio

func _physics_process(delta: float) -> void:
	for b in _abacaxis.duplicate():
		b.anda(delta)
		if b.acabou and manda():
			_estoura(b)
	if manda():
		_mando(delta)
	else:
		R.agora += delta
		if R.fase == "jogo":
			R.tempo = maxf(0.0, R.tempo - delta)
	_envia -= delta
	if _envia <= 0.0:
		_envia = 1.0 / HZ
		_troca_estados()


func _mando(delta: float) -> void:
	for id in R.gente.keys():
		if not corpos.has(id) or not R.gente[id].vivo:
			continue
		var l: Array = _rastro.get_or_add(id, [])
		var c: Node3D = corpos[id]
		l.append([R.agora, c.global_position])   # o que se vê na tela do host...
		if c is Outro and not c.local:
			l.append([R.agora, c.alvo_pos])      # ...e o último lugar que ele contou
		while l.size() > 90:
			l.pop_front()
		_folga[id] = minf(float(_folga.get(id, 3.0)) + delta * 9.5, 4.8)
		if _olho_de(id).y < -7.0:   # caiu para fora do mapa
			R.gente[id].protegido = 0.0
			_fere(id, 0, 999.0, "", false, Vector3.UP, c.global_position)
	var ev := R.passa(delta)
	for id in ev.nasce:
		var l := _lugar(id)
		R.nasce(id)
		_conta("ar_nasce", [id, l.p.x, l.p.y, l.p.z, float(l.giro), R.gente[id].arma, int(R.gente[id].vidas)])
		if O.ativa:
			O.nasceu(id)
		elif E.ativa:
			E.nasceu(id)
	if R.fase == "fim":
		if _fim_t <= 0.0:   # acabou agora, no tiro ou no relógio
			_terminou()
		else:
			_fim_t -= delta
			if _fim_t <= 0.0:
				_para_a_espera()
	O.mando(delta)
	E.mando(delta)
	for k in (_caixas.size() if not O.ativa and not E.ativa else 0):
		_caixa(k, delta)
	_suja_t -= delta
	if _suja and _suja_t <= 0.0:
		_manda_lista()
	_placar_t += delta
	if (_placar_sujo and _placar_t > 0.1) or _placar_t > 3.0:
		_pings()
		_manda_placar()


func _terminou() -> void:
	_fim_t = DEPOIS_DO_FIM
	for b in bichos.values():
		b.parado = true
	_manda_placar()
	_mostra_fase()


func _pings() -> void:
	if not Net.is_host() or not multiplayer.multiplayer_peer is ENetMultiplayerPeer:
		return
	for id in multiplayer.get_peers():
		if R.gente.has(id):
			var e := (multiplayer.multiplayer_peer as ENetMultiplayerPeer).get_peer(id)
			R.gente[id].ping = int(e.get_statistic(ENetPacketPeer.PEER_ROUND_TRIP_TIME)) if e != null else 0


func _caixa(k: int, delta: float) -> void:
	var c: Dictionary = _caixas[k]
	if c.volta > 0.0:
		c.volta -= delta
		if c.volta <= 0.0:
			_conta("ar_caixa", [k, true, 0])
		return
	if R.fase != "jogo":
		return
	for id in R.gente:
		if R.gente[id].vivo and corpos.has(id) and corpos[id].global_position.distance_to(c.p) < 1.0 and R.pega_caixa(id):
			c.volta = CAIXA_VOLTA
			_conta("ar_caixa", [k, false, id])
			for n in [R.gente[id].arma, "pistola"]:
				_corrige(id, n)
			return


func _troca_estados() -> void:
	if Net.mode == Net.Mode.SOLO:
		return
	if Net.is_client():
		if jogador.vivo and R.gente.has(eu):
			Net.lobby_send(jogador.estado(int(R.gente[eu].vidas)))
		return
	var p := {}
	for id in R.gente:
		var f: Dictionary = R.gente[id]
		if not f.vivo or not corpos.has(id):
			continue
		# quem ainda não mandou nada nesta vida fica onde nasceu
		var st: Array = _estados[id].duplicate() if _estados.has(id) else corpos[id].estado(int(f.vidas))
		st[12] = Vector3(float(f.vida) * 0.25, float(f.protegido), 0)
		p[id] = st
	Net.lobby_broadcast({"p": p, "z": O.estados()} if O.ativa else {"p": p})


# ---------------------------------------------------------------- tela, câmera e teclas

func _mostra_fase() -> void:
	if R.fase == "espera":
		_some_todos()
		_t("espera", [{"jogadores": R.gente.keys().map(ficha_de), "regras": R.regras, "anfitriao": manda()}])
	if tela == null:
		return
	if R.fase != "fim":
		if tela.has_meta("fim"):
			tela.remove_meta("fim")
	elif not tela.has_meta("fim"):
		tela.set_meta("fim", true)
		_t("fim", [{"placar": _linhas_placar(), "linhas": R.gente.keys().map(ficha_de), "anfitriao": manda(), "onda": O.onda if O.ativa else 0, "recorde": O.recorde() if O.ativa else {}}])


func _some_todos() -> void:
	for c in corpos.values():
		c.vivo = false
		c.visible = false
		c.collision_layer = 0


func _linhas_placar() -> Array:
	var meu_time: int = R.gente[eu].time if R.gente.has(eu) else -1
	return R.placar().map(func(l):
		var x := {"nome": l.nome, "pontos": l.pontos, "cor": l.cor, "eu": (l.time >= 0 and l.time == meu_time) or (l.time < 0 and l.id == eu)}
		if l.time >= 0:
			x["time"] = l.time
		else:
			x["id"] = l.id
		return x)


func _process(delta: float) -> void:
	var menu: bool = pausa.visible or options.visible
	jogador.travado = menu or preload("res://scripts/ui/chat.gd").aberto or R.fase != "jogo" or E.cego()
	for id in corpos:
		if id != eu and R.gente.has(id):
			corpos[id].protegido = float(R.gente[id].protegido) > 0.0 and not E.ativa
	if prende_mouse and not _saindo:
		var quer := Input.MOUSE_MODE_CAPTURED if R.fase == "jogo" and jogador.vivo and not menu else Input.MOUSE_MODE_VISIBLE
		if Input.mouse_mode != quer:
			Input.mouse_mode = quer
	_camera_solta(delta)
	if R.fase == "jogo" and R.gente.has(eu):
		_hud(delta)


func _hud(delta: float) -> void:
	if tela == null:
		return
	_hud_t -= delta
	if _hud_t <= 0.0:
		_hud_t = 0.2
		_hud_placar = _linhas_placar()
		_radar()
	var j := jogador
	j.e_ocupado = O.ativa and not O.perto.is_empty()
	var n := j.atual if j.atual != "" else j.principal
	var f: Dictionary = R.gente[eu]
	tela.jogo({"giro": j.yaw, "vida": f.vida if f.vivo else 0.0, "vida_max": float(f.get("vida_max", Dados.VIDA)), "ondas": O.ativa, "esconde": E.ativa, "objeto": j.disfarce != null, "arma": n, "pente": int(j.pente.get(n, 0)), "reserva": int(j.reserva.get(n, 0)), "abacaxis": j.abacaxis,
		"recarregando": j.recarregando(), "mirando": j.mirando > 0.6, "luneta": j.na_luneta(), "abre": j.abre_px() if j.vivo else 10.0, "time": f.time, "tempo": R.tempo, "placar": _hud_placar, "protegido": float(f.protegido) > 0.0 and f.vivo and not E.ativa})
	var tab := prende_mouse and Input.is_key_pressed(KEY_TAB)
	tela.placar(tab, R.gente.keys().map(ficha_de) if tab else [])


## No radar: eu, o meu time e as caixas. Inimigo não aparece, de propósito.
func _radar() -> void:
	if _planta == null:
		return
	if O.ativa:
		var zs := O.radar()
		zs.append({"p": jogador.global_position, "cor": Color.WHITE, "eu": true, "giro": jogador.yaw})
		tela.radar(_planta, _tam(), zs, jogador)
		return
	var pts: Array = []
	for c in _caixas:
		if c.no.visible:
			pts.append({"p": c.p, "cor": Color(0.55, 0.75, 0.4)})
	var meu: int = R.gente[eu].time
	for id in R.gente:
		if id != eu and meu >= 0 and R.gente[id].time == meu and R.gente[id].vivo and corpos.has(id):
			pts.append({"p": corpos[id].global_position, "cor": Regras.CORES[meu]})
	pts.append({"p": jogador.global_position, "cor": Color.WHITE, "eu": true, "giro": jogador.yaw})
	tela.radar(_planta, _tam(), pts, jogador)


## Sala de espera: passeia por cima do mapa. Caído: olha o próprio boneco e depois quem derrubou (A e D trocam).
func _camera_solta(delta: float) -> void:
	if jogador.vivo:
		return
	if not _camera.current:
		_camera.make_current()
	if R.fase != "jogo" or _abrindo:
		_giro += delta * 0.05
		var t := _tam()
		var m := Vector3(t.get_center().x, 0.5, t.get_center().y)
		_camera.global_position = m + Vector3(sin(_giro) * t.size.x * 0.35, 13.0, cos(_giro) * t.size.y * 0.36)
		_camera.look_at(m)
		if mapa_nome == "casa":   # a casa tem teto: passeia pela praça
			var pr := Vector3(-0.5, 1.5, -25.0)
			_camera.global_position = pr + Vector3(sin(_giro) * 11.0, 4.5, cos(_giro) * 11.0)
			_camera.look_at(pr)
		return
	_morto_t += delta
	var alvo := jogador.global_position + Vector3(0, 0.6, 0)
	if jogador.toon.mole != null:
		alvo = jogador.toon.onde_caiu() + Vector3(0, 0.5, 0)
	var ver := _assisto if _assisto != 0 else (_morto_por if _morto_t > 1.8 and _morto_por != eu else 0)
	if ver != 0 and corpos.has(ver) and corpos[ver].vivo:
		alvo = corpos[ver].global_position + Vector3(0, 1.1, 0)
		_giro = lerp_angle(_giro, corpos[ver].olhar.x, clampf(delta * 3.0, 0.0, 1.0))
	else:
		_giro += delta * 0.35
	var quer := alvo + Vector3(sin(_giro) * 2.7, 1.3, cos(_giro) * 2.7)
	var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(alvo, quer, 1))
	if not h.is_empty():
		quer = alvo.lerp(h.position, 0.88)
	_camera.global_position = quer if _morto_t < delta * 1.5 else _camera.global_position.lerp(quer, clampf(delta * 9.0, 0.0, 1.0))
	if _camera.global_position.distance_to(alvo) > 0.05:
		_camera.look_at(alvo)


func _unhandled_input(e: InputEvent) -> void:
	if R.fase != "jogo":
		return
	if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_ESCAPE:
		_pausa(not pausa.visible)
		get_viewport().set_input_as_handled()
		return
	if jogador.vivo:
		if E.ativa and e is InputEventKey and e.pressed and not e.echo and not jogador.travado and E.tecla(Teclas.de(e)):
			return
		if O.ativa and e is InputEventKey and e.pressed and not e.echo and not jogador.travado and O.tecla(Teclas.de(e)):
			return
		jogador.entrada(e)
	elif e is InputEventKey and e.pressed and not e.echo and Teclas.de(e) in [KEY_A, KEY_D]:
		var l := R.gente.keys().filter(func(i): return i != eu and R.gente[i].vivo and corpos.has(i))
		if not l.is_empty():
			_assisto = l[posmod(l.find(_assisto) + (1 if Teclas.de(e) == KEY_D else -1), l.size())]


# ---------------------------------------------------------------- voz

func _minha_voz(data: PackedByteArray) -> void:
	if Net.is_client():
		Net.send_voice(data)
	elif Net.is_host():
		Net.broadcast_voice(1, data, 0)


func _ouve(id: int, data: PackedByteArray) -> void:
	if corpos.has(id) and corpos[id] is Outro:
		corpos[id].voz.push(data, Settings.player_volume(corpos[id].nome) * 1.5)
