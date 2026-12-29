## Menu inicial: criar mundo (lobby que os amigos entram), mundos achados na rede, entrar por IP, opções e sair.
extends Control

const OptionsMenu := preload("res://scripts/ui/options_menu.gd")
const Customize := preload("res://scripts/ui/customize.gd")
const UITheme := preload("res://scripts/ui/ui_theme.gd")
const GAME_SCENE := "res://scenes/main.tscn"
const DOMINO_SCENE := "res://scenes/domino.tscn"
const MenuCena := preload("res://scripts/ui/menu_cena.gd")
var _letras: Array[Label] = []
const Updater := preload("res://scripts/updater.gd")
var updater: Node
const JOIN_TIMEOUT := 10.0

var options: PanelContainer
var main_box: VBoxContainer
var status: Label
var ip_edit: LineEdit
var join_btn: Button
var rooms_box: VBoxContainer
var rooms_empty: Label
var _joining := false


func _ready() -> void:
	set_anchors_preset(Control.PRESET_FULL_RECT)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var fundo := MenuCena.new()
	add_child(fundo)

	main_box = VBoxContainer.new()
	main_box.set_anchors_preset(Control.PRESET_LEFT_WIDE)
	main_box.offset_left = 56
	main_box.offset_right = 56 + 440
	main_box.offset_top = 24
	main_box.offset_bottom = -20
	main_box.alignment = BoxContainer.ALIGNMENT_CENTER
	main_box.add_theme_constant_override("separation", 10)
	add_child(main_box)

	# letreiro
	var letreiro := HBoxContainer.new()
	letreiro.add_theme_constant_override("separation", 0)
	main_box.add_child(letreiro)
	var cores := [UITheme.GOLD, UITheme.GOLD, UITheme.GOLD, Color(0.95, 0.3, 0.28), UITheme.GOLD, UITheme.GOLD, UITheme.GOLD, UITheme.GOLD, UITheme.GOLD]
	for k in 9:
		var ch := "POR-CARIA"[k]
		var l := Label.new()
		l.text = "♥" if ch == "-" else ch
		l.add_theme_font_override("font", UITheme.title_font())
		l.add_theme_font_size_override("font_size", 86 if ch != "-" else 44)
		l.add_theme_color_override("font_color", cores[k])
		l.add_theme_color_override("font_outline_color", Color(0.16, 0.05, 0.06))
		l.add_theme_constant_override("outline_size", 18)
		l.add_theme_color_override("font_shadow_color", Color(0, 0, 0, 0.6))
		l.add_theme_constant_override("shadow_offset_y", 7)
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		letreiro.add_child(l)
		_letras.append(l)

	# quem você é: nome e fichas
	var eu := HBoxContainer.new()
	eu.add_theme_constant_override("separation", 10)
	main_box.add_child(eu)
	eu.add_child(UITheme.figura("user-circle", 34, UITheme.MUTED))
	var name_edit := LineEdit.new()
	name_edit.placeholder_text = "Seu nome"
	name_edit.text = Settings.player_name
	name_edit.max_length = 16
	name_edit.custom_minimum_size = Vector2(0, 42)
	name_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	name_edit.text_changed.connect(func(t):
		Settings.muda_nome(t))
	Net.hook(self, Settings.nome_mudou, func():   # trocou na Personalização
		if not name_edit.has_focus():
			name_edit.text = Settings.player_name)
	eu.add_child(name_edit)
	eu.add_child(UITheme.figura("poker-chip", 30, UITheme.GOLD))
	var fic := Label.new()
	fic.text = Settings.fmt(Settings.fichas)
	fic.tooltip_text = "Suas fichas (valem em todos os jogos)"
	fic.mouse_filter = Control.MOUSE_FILTER_PASS
	fic.add_theme_font_override("font", UITheme.title_font())
	fic.add_theme_font_size_override("font_size", 24)
	fic.add_theme_color_override("font_color", UITheme.GOLD)
	eu.add_child(fic)

	var criar := UITheme.botao("Criar mundo", "globe-hemisphere-west", UITheme.GREEN, 28)
	criar.add_theme_font_override("font", UITheme.title_font())
	criar.custom_minimum_size = Vector2(0, 66)
	criar.tooltip_text = "Abre o clube no seu computador; os amigos entram nele"
	criar.pressed.connect(func():
		Net.stop_discovery()
		var err: String = await Net.start_group("lobby")
		if err != "":
			status.text = "Não deu para abrir o mundo: " + err + "\n(o jogo já está aberto em outra janela?)"
			Net.start_discovery())
	main_box.add_child(criar)

	# --- mundos dos amigos (mesma casa ou mesma rede do Radmin) e entrada por IP
	var rooms_panel := PanelContainer.new()
	main_box.add_child(rooms_panel)
	var rv := VBoxContainer.new()
	rv.add_theme_constant_override("separation", 8)
	rooms_panel.add_child(rv)
	var rooms_head := HBoxContainer.new()
	rooms_head.add_theme_constant_override("separation", 8)
	rv.add_child(rooms_head)
	rooms_head.add_child(UITheme.figura("users-three", 26, UITheme.GOLD))
	var rooms_title := Label.new()
	rooms_title.text = "Entrar no mundo de um amigo"
	rooms_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rooms_head.add_child(rooms_title)
	# rede detectada: verde = rede virtual ligada; laranja = só acha mesas na mesma casa
	var vn: Dictionary = Net.virtual_network()
	var sinal := UITheme.figura("wifi-slash" if vn.is_empty() else "wifi-high", 24, Color(1, 0.6, 0.4) if vn.is_empty() else Color(0.45, 0.95, 0.55))
	sinal.mouse_filter = Control.MOUSE_FILTER_STOP
	sinal.tooltip_text = "Radmin não detectado: só acha mundos na mesma casa" if vn.is_empty() else "%s conectado" % vn.name
	rooms_head.add_child(sinal)
	if not vn.is_empty():
		var ipb := UITheme.botao(OCULTO, "plug", Color(0.2, 0.19, 0.23), 14)
		ipb.tooltip_text = "Seu IP no %s. Clique para copiar e mandar para o amigo." % vn.name
		ipb.pressed.connect(func():
			DisplayServer.clipboard_set(str(vn.ip))
			status.text = "IP copiado.")
		ipb.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		rooms_head.add_child(ipb)
		rooms_head.add_child(_olhinho(func(ve: bool): ipb.text = str(vn.ip) if ve else OCULTO))
	rooms_box = VBoxContainer.new()
	rooms_box.add_theme_constant_override("separation", 6)
	rv.add_child(rooms_box)
	rooms_empty = Label.new()
	rooms_empty.text = "Procurando..."
	rooms_empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rooms_empty.add_theme_color_override("font_color", UITheme.MUTED)
	rooms_empty.add_theme_font_size_override("font_size", 15)
	rooms_box.add_child(rooms_empty)
	var join_row := HBoxContainer.new()
	join_row.add_theme_constant_override("separation", 8)
	rv.add_child(join_row)
	ip_edit = LineEdit.new()
	ip_edit.placeholder_text = "IP do amigo"
	ip_edit.text = Settings.last_ip
	ip_edit.custom_minimum_size = Vector2(0, 42)
	ip_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ip_edit.text_submitted.connect(func(t): _join(t.strip_edges()))
	ip_edit.secret = true
	join_row.add_child(ip_edit)
	join_row.add_child(_olhinho(func(ve: bool): ip_edit.secret = not ve, 42))
	join_btn = UITheme.botao("Entrar", "sign-in", UITheme.BLUE, 18)
	join_btn.pressed.connect(func(): _join(ip_edit.text.strip_edges()))
	join_row.add_child(join_btn)

	var row := GridContainer.new()
	row.columns = 2
	row.add_theme_constant_override("h_separation", 10)
	row.add_theme_constant_override("v_separation", 8)
	main_box.add_child(row)
	for pair in [["Personalizar", "t-shirt", _open_customize], ["Troféus", "trophy", _show_trophies], ["Opções", "gear", func():
			main_box.visible = false
			options.visible = true], ["Sair", "sign-out", func(): preload("res://scripts/ui/sair.gd").pede(self, func(): get_tree().quit(), "Quer fechar o jogo?", "")]]:
		var b := UITheme.botao(pair[0], pair[1], UITheme.BTN if pair[0] != "Sair" else Color(0.27, 0.25, 0.29), 18)
		b.custom_minimum_size = Vector2(0, 46)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.pressed.connect(pair[2])
		row.add_child(b)

	# atualização (baixa do GitHub Releases e confere o SHA-256)
	var up_row := HBoxContainer.new()
	main_box.add_child(up_row)
	var ver := Label.new()
	ver.text = "v" + Updater.current_version()
	ver.add_theme_color_override("font_color", UITheme.MUTED)
	ver.add_theme_font_size_override("font_size", 14)
	ver.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ver.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	up_row.add_child(ver)
	var lin_btn := UITheme.botao("English" if Settings.idioma == "pt" else "Português", "globe-hemisphere-west", Color(0.2, 0.19, 0.23), 14)
	lin_btn.tooltip_text = "Idioma / Language"
	lin_btn.pressed.connect(func():
		Settings.muda_idioma("en" if Settings.idioma == "pt" else "pt")
		lin_btn.text = "English" if Settings.idioma == "pt" else "Português"
		Settings.apply())
	up_row.add_child(lin_btn)
	var up_btn := UITheme.botao("Procurar atualização", "arrow-clockwise", Color(0.2, 0.19, 0.23), 14)
	up_row.add_child(up_btn)
	Updater.remove_old()
	updater = Updater.do_jogo(get_tree())   # vive fora do menu: o download continua dentro dos mundos
	updater.no_menu = true
	tree_exiting.connect(func(): updater.no_menu = false)
	updater.status_changed.connect(func(s): status.text = s)
	var mostra_nova := func(v: String) -> void:
		up_btn.text = "Atualizar para %s" % v
		up_btn.icon = UITheme.icone("download-simple")
		up_btn.add_theme_stylebox_override("normal", UITheme._box(UITheme.GREEN, UITheme.GREEN.darkened(0.5)))
	updater.update_available.connect(mostra_nova)
	if updater._novo != "":   # baixou enquanto a pessoa jogava
		mostra_nova.call(updater.latest)
		up_btn.text = "Instalar a %s" % updater.latest
	elif updater.latest != "":
		mostra_nova.call(updater.latest)
	up_btn.pressed.connect(func():
		if updater.latest != "" or updater._novo != "":
			updater.install()
		else:
			updater.check(false))
	updater.check.call_deferred(true)

	status = Label.new()
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.custom_minimum_size = Vector2(420, 0)
	status.add_theme_font_size_override("font_size", 15)
	status.add_theme_color_override("font_color", UITheme.GOLD)
	main_box.add_child(status)

	options = OptionsMenu.new()
	options.visible = false
	options.closed.connect(func(): main_box.visible = true)
	add_child(options)

	Net.leave()
	Net.world = false
	Net.joined.connect(_on_joined)
	Net.join_failed.connect(_on_join_failed)
	Net.rooms_changed.connect(_show_rooms)
	var derr := Net.start_discovery()
	if derr != "":
		rooms_empty.text = derr

	# uso interno (testes do Claude)
	var args := OS.get_cmdline_user_args()
	var hg := args.find("--host-game")   # teste: hospeda direto uma mesa (blackjack, roulette...)
	if hg != -1 and hg + 1 < args.size():
		Net.start_group.call_deferred(args[hg + 1])
		return
	if args.has("--host-domino"):
		_host.call_deferred("domino")
		return
	if args.has("--host-auto"):
		_host.call_deferred("poker")
		return
	if args.has("--world-auto"):
		Net.start_group.call_deferred("lobby")
		return
	var j := args.find("--join-auto")
	if j != -1 and j + 1 < args.size():
		_join.call_deferred(args[j + 1])
		return
	var idx := args.find("--shot")
	if idx != -1 and idx + 1 < args.size():
		if args.has("--face"):   # teste: editor com olhos de emoji
			var fe := preload("res://scripts/ui/face_editor.gd").new()
			add_child(fe)
			await get_tree().process_frame
			fe._stamp_eyes(args[args.find("--face") + 1])
		if args.has("--custom"):
			Settings.character = args[args.find("--char") + 1] if args.has("--char") else "coaxo"
			Settings.hat = "" if args.has("--char") else "cartola"
			_open_customize()
			if args.has("--tab"):
				get_child(get_child_count() - 1)._open_tab(args[args.find("--tab") + 1])
		if args.has("--options"):
			main_box.visible = false
			options.visible = true
		var wait := 40 if args.has("--wait-rooms") else 10
		for _f in wait:
			await get_tree().create_timer(0.1).timeout
		get_viewport().get_texture().get_image().save_png(args[idx + 1])
		get_tree().quit()


func _open_customize() -> void:
	main_box.visible = false
	var c := Customize.new()
	c.closed.connect(func(): main_box.visible = true)
	add_child(c)


func _exit_tree() -> void:
	for pair in [[Net.joined, _on_joined], [Net.join_failed, _on_join_failed], [Net.rooms_changed, _show_rooms]]:
		if pair[0].is_connected(pair[1]):
			pair[0].disconnect(pair[1])


const OCULTO := "IP  ••••••••"


## O IP fica escondido (transmissão, print, amigo olhando); o olhinho mostra e esconde.
func _olhinho(muda: Callable, lado := 34) -> Button:
	var b := UITheme.botao_icone("eye-slash", "Mostrar ou esconder o IP", func(): pass, lado)
	b.set_meta("ve", false)
	b.pressed.connect(func():
		var ve: bool = not b.get_meta("ve")
		b.set_meta("ve", ve)
		b.icon = UITheme.icone("eye" if ve else "eye-slash")
		muda.call(ve))
	return b


func _show_rooms(rooms: Array) -> void:
	for c in rooms_box.get_children():
		if c != rooms_empty:
			c.queue_free()
	rooms_empty.visible = rooms.is_empty()
	for r in rooms:
		var kind: String = {"lobby": "Mundo", "domino": "Dominó", "poker": "Poker", "blackjack": "Blackjack", "roulette": "Roleta", "cartada": "Cartada", "sinuca": "Sinuca", "pavio": "Pavio Curto", "donos": "Donos da Praça", "arena": "Mata-mata"}.get(str(r.get("game", "poker")), "Mundo")
		var b := UITheme.botao("%s de %s   %d/%d" % [kind, r.name, r.players, r.get("max", 12)], "globe-hemisphere-west", UITheme.BLUE, 16)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		var ip: String = r.ip
		b.pressed.connect(func(): _join(ip))
		rooms_box.add_child(b)


func _host(g: String) -> void:
	Net.stop_discovery()
	Net.game = g
	Net.room_max = 4 if g == "domino" else 8
	var err := Net.host()
	if err != "":
		status.text = "Não deu para hospedar: " + err + "\n(o jogo já está aberto hospedando em outra janela?)"
		Net.start_discovery()
		return
	Net.vai(DOMINO_SCENE if g == "domino" else GAME_SCENE)


var _join_n := 0


func _join(address: String) -> void:
	if _joining:
		return
	if address == "":
		status.text = "Escolha uma mesa da lista ou digite o IP de quem está hospedando."
		return
	if not address.is_valid_ip_address():
		status.text = "\"%s\" não parece um IP. Ele tem 4 números separados por ponto, ex.: 26.12.34.56" % address
		return
	Settings.last_ip = address
	Settings.save_settings()
	var err := Net.join(address)
	if err != "":
		status.text = err
		return
	_joining = true
	_join_n += 1
	var n := _join_n
	status.text = "Conectando em %s..." % address
	join_btn.disabled = true
	await get_tree().create_timer(JOIN_TIMEOUT).timeout
	if _joining and n == _join_n and is_inside_tree():
		Net.leave()
		_on_join_failed("o host não respondeu em %d segundos. Ele está com a mesa aberta? O firewall dele deu Permitir? Vocês estão na mesma rede do Radmin?" % int(JOIN_TIMEOUT))


func _on_join_failed(reason: String) -> void:
	_joining = false
	status.text = "Não entrou: " + reason
	join_btn.disabled = false


func _on_joined(seat: int) -> void:
	_joining = false
	Net.my_seat = seat
	Net.stop_discovery()
	Net.vai(Net.SCENES.get(Net.game, GAME_SCENE))


## O letreiro balança de leve, letra por letra.
func _process(_d: float) -> void:
	var t := Time.get_ticks_msec() / 1000.0
	for k in _letras.size():
		var l := _letras[k]
		l.pivot_offset = l.size / 2.0
		l.rotation = sin(t * 1.5 + k * 0.7) * 0.045
		l.scale = Vector2.ONE * (1.0 + maxf(0.0, sin(t * 1.1 - k * 0.45) - 0.93) * 1.6)


## Estante de troféus: itens que você ganhou quebrando os bichos do clube.
func _show_trophies() -> void:
	var d := AcceptDialog.new()
	d.title = "Troféus do clube"
	d.ok_button_text = "Fechar"
	var lines: Array[String] = ["Torneios vencidos: %d" % Settings.wins, ""]
	if Settings.trophies.is_empty():
		lines.append("Nenhum troféu ainda.")
		lines.append("Quebre um bicho no torneio para ganhar o item que ele apostou!")
	else:
		for tr in Settings.trophies:
			lines.append("🏆  " + str(tr))
	lines.append("")
	var unlocked: Array[String] = []
	for i in Settings.FELT_NAMES.size():
		if Settings.felt_unlocked(i):
			unlocked.append(Settings.FELT_NAMES[i])
	lines.append("Mesas liberadas: " + ", ".join(unlocked))
	d.dialog_text = "\n".join(lines)
	add_child(d)
	d.popup_centered(Vector2i(520, 0))
	d.confirmed.connect(d.queue_free)
	d.canceled.connect(d.queue_free)