## Menu inicial: jogar contra bots, hospedar mesa, salas achadas na rede, entrar por IP, opções e sair.
extends Control

const OptionsMenu := preload("res://scripts/ui/options_menu.gd")
const Customize := preload("res://scripts/ui/customize.gd")
const UITheme := preload("res://scripts/ui/ui_theme.gd")
const GAME_SCENE := "res://scenes/main.tscn"
const DOMINO_SCENE := "res://scenes/domino.tscn"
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
	var bg := ColorRect.new()
	bg.color = Color(0.05, 0.03, 0.04)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(bg)

	main_box = VBoxContainer.new()
	main_box.set_anchors_preset(Control.PRESET_CENTER)
	main_box.grow_horizontal = Control.GROW_DIRECTION_BOTH
	main_box.grow_vertical = Control.GROW_DIRECTION_BOTH
	main_box.custom_minimum_size = Vector2(420, 0)
	main_box.add_theme_constant_override("separation", 10)
	add_child(main_box)

	var title := Label.new()
	title.text = "♠ POR-CARIA ♥"
	title.add_theme_font_override("font", UITheme.title_font())
	title.add_theme_font_size_override("font_size", 60)
	title.add_theme_color_override("font_color", UITheme.GOLD)
	title.add_theme_constant_override("outline_size", 10)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	main_box.add_child(title)

	var name_edit := LineEdit.new()
	name_edit.placeholder_text = "Seu nome"
	name_edit.text = Settings.player_name
	name_edit.max_length = 16
	name_edit.custom_minimum_size = Vector2(0, 44)
	name_edit.text_changed.connect(func(t):
		Settings.player_name = t if t.strip_edges() != "" else "Jogador"
		Settings.save_settings())
	main_box.add_child(name_edit)

	_button("Entrar no lobby (andar pelo salão)", func():
		Net.stop_discovery()
		get_tree().change_scene_to_file("res://scenes/lobby.tscn"))
	_button("Poker contra os bichos", func():
		Net.stop_discovery()
		Net.leave()
		Net.game = "poker"
		get_tree().change_scene_to_file(GAME_SCENE))
	var host_row := HBoxContainer.new()
	host_row.add_theme_constant_override("separation", 8)
	main_box.add_child(host_row)
	var dom_row := HBoxContainer.new()
	dom_row.add_theme_constant_override("separation", 8)
	for spec in [[host_row, "Hospedar poker", func(): _host("poker")],
			[dom_row, "Dominó contra bichos", func():
				Net.stop_discovery()
				Net.leave()
				Net.game = "domino"
				get_tree().change_scene_to_file(DOMINO_SCENE)],
			[dom_row, "Hospedar dominó", func(): _host("domino")]]:
		var b := Button.new()
		b.text = spec[1]
		b.custom_minimum_size = Vector2(0, 50)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.add_theme_font_size_override("font_size", 19)
		b.pressed.connect(spec[2])
		UITheme.add_juice(b)
		spec[0].add_child(b)
	main_box.add_child(dom_row)

	# --- salas abertas na rede (mesma rede de casa ou mesma rede do Radmin)
	var rooms_title := Label.new()
	rooms_title.text = "Mesas abertas na rede"
	rooms_title.add_theme_color_override("font_color", UITheme.GOLD)
	var rooms_head := HBoxContainer.new()
	main_box.add_child(rooms_head)
	rooms_title.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	rooms_head.add_child(rooms_title)
	# rede detectada (igual ao Minecraft com o Radmin: mostra em qual rede você está)
	var vn: Dictionary = Net.virtual_network()
	var net_lbl := Label.new()
	net_lbl.add_theme_font_size_override("font_size", 14)
	if vn.is_empty():
		net_lbl.text = "⚠ Radmin não detectado (só acha mesas na mesma casa)"
		net_lbl.add_theme_color_override("font_color", Color(1, 0.6, 0.4))
	else:
		net_lbl.text = "● %s conectado • seu IP %s" % [vn.name, vn.ip]
		net_lbl.add_theme_color_override("font_color", Color(0.45, 0.95, 0.55))
	rooms_head.add_child(net_lbl)
	var rooms_panel := PanelContainer.new()
	rooms_panel.custom_minimum_size = Vector2(0, 90)
	main_box.add_child(rooms_panel)
	rooms_box = VBoxContainer.new()
	rooms_box.add_theme_constant_override("separation", 6)
	rooms_panel.add_child(rooms_box)
	rooms_empty = Label.new()
	rooms_empty.text = "Procurando mesas...\n(o amigo precisa clicar em Hospedar poker ou Hospedar dominó)"
	rooms_empty.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	rooms_empty.add_theme_color_override("font_color", UITheme.MUTED)
	rooms_empty.add_theme_font_size_override("font_size", 15)
	rooms_box.add_child(rooms_empty)

	# --- entrar digitando o IP (quando a mesa não aparece na lista)
	var join_row := HBoxContainer.new()
	join_row.add_theme_constant_override("separation", 8)
	main_box.add_child(join_row)
	ip_edit = LineEdit.new()
	ip_edit.placeholder_text = "ou digite o IP (ex.: 26.12.34.56)"
	ip_edit.text = Settings.last_ip
	ip_edit.custom_minimum_size = Vector2(0, 48)
	ip_edit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ip_edit.text_submitted.connect(func(t): _join(t.strip_edges()))
	join_row.add_child(ip_edit)
	join_btn = Button.new()
	join_btn.text = "Entrar"
	join_btn.custom_minimum_size = Vector2(110, 48)
	join_btn.pressed.connect(func(): _join(ip_edit.text.strip_edges()))
	UITheme.add_juice(join_btn)
	join_row.add_child(join_btn)

	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	main_box.add_child(row)
	for pair in [["Personalizar", _open_customize], ["Troféus", _show_trophies], ["Opções", func():
			main_box.visible = false
			options.visible = true], ["Sair", func(): get_tree().quit()]]:
		var b := Button.new()
		b.text = pair[0]
		b.custom_minimum_size = Vector2(0, 46)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(pair[1])
		UITheme.add_juice(b)
		row.add_child(b)

	# atualização (igual aos outros apps: baixa do GitHub Releases e confere o SHA-256)
	var up_row := HBoxContainer.new()
	up_row.add_theme_constant_override("separation", 8)
	main_box.add_child(up_row)
	var ver := Label.new()
	ver.text = "Versão %s" % Updater.current_version()
	ver.add_theme_color_override("font_color", UITheme.MUTED)
	ver.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ver.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	up_row.add_child(ver)
	var up_btn := Button.new()
	up_btn.text = "Procurar atualização"
	up_btn.custom_minimum_size = Vector2(0, 38)
	up_btn.add_theme_font_size_override("font_size", 15)
	UITheme.add_juice(up_btn)
	up_row.add_child(up_btn)
	updater = Updater.new()
	add_child(updater)
	updater.status_changed.connect(func(s): status.text = s)
	updater.update_available.connect(func(v):
		up_btn.text = "⬇ Atualizar para %s" % v
		up_btn.add_theme_stylebox_override("normal", UITheme._box(UITheme.GREEN, UITheme.GREEN.darkened(0.5))))
	up_btn.pressed.connect(func():
		if updater.latest != "":
			updater.install()
		else:
			updater.check(false))
	Updater.remove_old()
	updater.check.call_deferred(true)

	status = Label.new()
	status.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	status.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	status.custom_minimum_size = Vector2(420, 0)
	status.add_theme_color_override("font_color", UITheme.GOLD)
	main_box.add_child(status)

	options = OptionsMenu.new()
	options.visible = false
	options.closed.connect(func(): main_box.visible = true)
	add_child(options)

	Net.leave()
	Net.joined.connect(_on_joined)
	Net.join_failed.connect(_on_join_failed)
	Net.rooms_changed.connect(_show_rooms)
	var derr := Net.start_discovery()
	if derr != "":
		rooms_empty.text = derr

	# uso interno (testes do Claude)
	var args := OS.get_cmdline_user_args()
	if args.has("--host-domino"):
		_host.call_deferred("domino")
		return
	if args.has("--host-auto"):
		_host.call_deferred("poker")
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


func _show_rooms(rooms: Array) -> void:
	for c in rooms_box.get_children():
		if c != rooms_empty:
			c.queue_free()
	rooms_empty.visible = rooms.is_empty()
	for r in rooms:
		var b := Button.new()
		b.text = "%s de %s   •   %d/%d jogadores   •   %s" % ["Dominó" if r.get("game", "poker") == "domino" else "Poker", r.name, r.players, r.get("max", 8), r.ip]
		b.custom_minimum_size = Vector2(0, 42)
		b.add_theme_font_size_override("font_size", 16)
		var ip: String = r.ip
		b.pressed.connect(func(): _join(ip))
		UITheme.add_juice(b)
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
	get_tree().change_scene_to_file(DOMINO_SCENE if g == "domino" else GAME_SCENE)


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
	status.text = "Conectando em %s..." % address
	join_btn.disabled = true
	await get_tree().create_timer(JOIN_TIMEOUT).timeout
	if _joining and is_inside_tree():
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
	get_tree().change_scene_to_file(DOMINO_SCENE if Net.game == "domino" else GAME_SCENE)


func _button(text: String, on_press: Callable) -> Button:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(0, 50)
	b.add_theme_font_size_override("font_size", 22)
	b.pressed.connect(on_press)
	UITheme.add_juice(b)
	main_box.add_child(b)
	return b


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