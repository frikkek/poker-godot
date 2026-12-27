## Painel de opções: volumes, tela e skin das cartas.
## Usado no menu inicial e dentro do jogo (tecla ESC).
extends PanelContainer

signal closed

const FaceEditor := preload("res://scripts/ui/face_editor.gd")
const Customize := preload("res://scripts/ui/customize.gd")

var mic_meter: ProgressBar
var mic_hint: Label
var ouvi_label: Label


func _process(_delta: float) -> void:
	if visible and ouvi_label != null:
		var o: Node = Settings.ouvido
		ouvi_label.text = "Não deu para ligar neste computador." if o.estado == "falhou" else ("Entendi: “%s”" % o.ultimo if o.ultimo != "" else "Fale \"boa noite\" ou o nome de um bicho.")
	if visible and mic_meter != null:
		mic_meter.value = clampf(Settings.mic_peak * 4.0, 0.0, 1.0)
		mic_hint.text = "🎤 mandando voz" if Settings.talking else ("(fale algo: a barra tem que mexer)" if Settings.mic_peak < 0.01 else "(baixo: aumente o ganho)")


func _ready() -> void:
	set_anchors_preset(Control.PRESET_CENTER)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	custom_minimum_size = Vector2(520, 0)
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.07, 0.07, 0.09, 0.96)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(24)
	# visual do painel vem do tema (ui_theme.gd)

	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(500, 580)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(scroll)
	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	scroll.add_child(box)

	var title := Label.new()
	title.text = "Opções"
	title.add_theme_font_size_override("font_size", 28)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)

	_section(box, "Som")
	_slider(box, "Volume geral", Settings.master_volume, func(v): Settings.master_volume = v)
	_slider(box, "Música", Settings.music_volume, func(v): Settings.music_volume = v)
	_slider(box, "Efeitos", Settings.sfx_volume, func(v): Settings.sfx_volume = v)
	_slider(box, "Voz dos amigos", Settings.voice_volume, func(v): Settings.voice_volume = v)

	_choice(box, "Jukebox toca", Settings.JUKEBOX_FONTES, Settings.jukebox_fonte, func(i): Settings.jukebox_fonte = i)

	_section(box, "Fone e microfone")
	_device_choice(box, "Saída (fone/caixa)", AudioServer.get_output_device_list(), Settings.output_device, func(d): Settings.output_device = d)
	_device_choice(box, "Microfone", AudioServer.get_input_device_list(), Settings.input_device, func(d): Settings.input_device = d)
	_slider(box, "Ganho do microfone", Settings.mic_gain / 3.0, func(v): Settings.mic_gain = v * 3.0, 3.0)
	var vc_row := _row(box, "Chat de voz (falar na mesa)")
	var vc := CheckBox.new()
	vc.button_pressed = Settings.voice_chat
	vc.toggled.connect(func(on):
		Settings.voice_chat = on
		Settings._set_mic_on(on or Settings.mic_mouth)
		Settings.save_settings())
	vc_row.add_child(vc)
	if Settings.ouvido.tem():
		var ou_row := _row(box, "Bichos respondem à sua voz")
		var ou := CheckBox.new()
		ou.button_pressed = Settings.bichos_ouvem
		ou.tooltip_text = "Precisa do chat de voz ligado. O jogo entende a fala no seu próprio computador: nada vai para a internet."
		ou.toggled.connect(func(on):
			Settings.bichos_ouvem = on
			if not on:
				Settings.ouvido.desliga()
			Settings.save_settings())
		ou_row.add_child(ou)
		ouvi_label = Label.new()
		ouvi_label.add_theme_font_size_override("font_size", 13)
		ouvi_label.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		ouvi_label.add_theme_color_override("font_color", Color(0.62, 0.6, 0.57))
		box.add_child(ouvi_label)
	var meter_row := _row(box, "Teste do microfone")
	mic_meter = ProgressBar.new()
	mic_meter.max_value = 1.0
	mic_meter.show_percentage = false
	mic_meter.custom_minimum_size = Vector2(0, 18)
	mic_meter.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	mic_meter.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	var bg := StyleBoxFlat.new()
	bg.bg_color = Color(0, 0, 0, 0.5)
	bg.set_corner_radius_all(4)
	var fill := StyleBoxFlat.new()
	fill.bg_color = Color(0.3, 0.85, 0.4)
	fill.set_corner_radius_all(4)
	mic_meter.add_theme_stylebox_override("background", bg)
	mic_meter.add_theme_stylebox_override("fill", fill)
	meter_row.add_child(mic_meter)
	mic_hint = Label.new()
	mic_hint.add_theme_font_size_override("font_size", 13)
	mic_hint.add_theme_color_override("font_color", Color(0.62, 0.6, 0.57))
	mic_hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_RIGHT
	box.add_child(mic_hint)
	var lb_row := _row(box, "Ouvir minha voz (teste)")
	var lb := CheckBox.new()
	lb.button_pressed = Settings.voice_loopback
	lb.toggled.connect(func(on): Settings.voice_loopback = on)
	lb_row.add_child(lb)
	visibility_changed.connect(func():
		if not visible:
			Settings.voice_loopback = false
			lb.button_pressed = false)

	_section(box, "Tela")
	_choice(box, "Modo", Settings.WINDOW_MODES, Settings.window_mode, func(i): Settings.window_mode = i)
	_choice(box, "Qualidade", Settings.QUALITIES, Settings.quality, func(i): Settings.quality = i)
	var res_names: Array = []
	for r in Settings.RESOLUTIONS:
		res_names.append("%d × %d" % [r.x, r.y])
	_choice(box, "Tamanho da janela", res_names, Settings.resolution, func(i): Settings.resolution = i)


	_section(box, "Controles (olhar com a cabeça: botão direito + mouse)")
	_slider(box, "Sensibilidade", Settings.mouse_sensitivity, func(v): Settings.mouse_sensitivity = v)
	var inv_row := _row(box, "Inverter eixo Y")
	var inv := CheckBox.new()
	inv.button_pressed = Settings.invert_y
	inv.toggled.connect(func(on):
		Settings.invert_y = on
		Settings.apply())
	inv_row.add_child(inv)

	var mic_row := _row(box, "Boca mexe com o microfone")
	var mic := CheckBox.new()
	mic.button_pressed = Settings.mic_mouth
	mic.toggled.connect(func(on):
		Settings.mic_mouth = on
		Settings._set_mic_on(on or Settings.voice_chat)
		Settings.save_settings())
	mic_row.add_child(mic)

	_section(box, "Sinuca")
	_choice(box, "Guias da mira", Settings.GUIAS_SINUCA, Settings.sinuca_guias, func(i): Settings.sinuca_guias = i)
	var gn := Label.new()
	gn.text = "Vale para a mesa toda: online, quem manda é o dono da mesa."
	gn.add_theme_font_size_override("font_size", 13)
	gn.add_theme_color_override("font_color", Color(0.62, 0.6, 0.57))
	box.add_child(gn)

	_section(box, "Personalização")
	var face_row := _row(box, "Boneco, roupas e cartas")
	var face_btn := Button.new()
	face_btn.text = "Abrir personalização"
	face_btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	face_btn.pressed.connect(func():
		var ed := Customize.new()
		visible = false
		ed.closed.connect(func(): visible = true)
		get_parent().add_child(ed))
	face_row.add_child(face_btn)
	_choice(box, "Modelo dos personagens", ["Novos (cartoon)", "Clássicos"], 1 if Settings.bonecos_classicos else 0, func(i):
		Settings.bonecos_classicos = i == 1
		Settings.look_changed.emit())

	_section(box, "Cartas")
	_choice(box, "Skin", Settings.CARD_SKINS, Settings.card_skin, func(i): Settings.card_skin = i)
	_choice(box, "Cor do verso", Settings.BACK_COLORS, Settings.back_color, func(i): Settings.back_color = i)
	var felts: Array = []
	for i in Settings.FELT_NAMES.size():
		felts.append(Settings.FELT_NAMES[i] if Settings.felt_unlocked(i) else "🔒 vença %d torneio%s" % [i, "s" if i > 1 else ""])
	_choice(box, "Cor da mesa", felts, Settings.felt_color, func(i):
		if Settings.felt_unlocked(i):
			Settings.felt_color = i)
	_choice(box, "Conversa dos bichos", Settings.TALK_LEVELS, Settings.talk_level, func(i): Settings.talk_level = i)
	_choice(box, "Voz dos bichos", Settings.VOICE_MODES, Settings.bot_voice, func(i): Settings.bot_voice = i)
	_choice(box, "Bichos boca-suja", ["Não", "Sim (palavrão)"], 1 if Settings.palavroes else 0, func(i): Settings.palavroes = i == 1)

	visibility_changed.connect(_center)
	_center.call_deferred()

	var close := Button.new()
	close.text = "Fechar"
	close.custom_minimum_size = Vector2(0, 44)
	close.pressed.connect(func():
		visible = false
		closed.emit())
	box.add_child(close)


## Centraliza o painel na tela (o tamanho só é conhecido depois de montar).
func _center() -> void:
	if not is_inside_tree():
		return
	reset_size()
	position = (get_viewport_rect().size - size) / 2


func _section(box: VBoxContainer, text: String) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 20)
	l.add_theme_color_override("font_color", Color(1, 0.85, 0.4))
	box.add_child(l)


func _row(box: VBoxContainer, text: String) -> HBoxContainer:
	var row := HBoxContainer.new()
	var l := Label.new()
	l.text = text
	l.custom_minimum_size = Vector2(190, 0)
	row.add_child(l)
	box.add_child(row)
	return row


func _slider(box: VBoxContainer, text: String, value: float, setter: Callable, shown := 1.0) -> void:
	var row := _row(box, text)
	var s := HSlider.new()
	s.min_value = 0
	s.max_value = 100
	s.value = value * 100
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	var pct := Label.new()
	pct.custom_minimum_size = Vector2(50, 0)
	pct.text = "%d%%" % roundi(s.value * shown)
	s.value_changed.connect(func(v):
		pct.text = "%d%%" % roundi(v * shown)
		setter.call(v / 100.0)
		Settings.apply())
	row.add_child(s)
	row.add_child(pct)


func _choice(box: VBoxContainer, text: String, options: Array, selected: int, setter: Callable) -> void:
	var row := _row(box, text)
	var ob := OptionButton.new()
	for o in options:
		ob.add_item(o)
	ob.selected = selected
	ob.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ob.item_selected.connect(func(i):
		setter.call(i)
		Settings.apply())
	row.add_child(ob)


func _device_choice(box: VBoxContainer, text: String, devices: PackedStringArray, current: String, setter: Callable) -> void:
	var row := _row(box, text)
	var ob := OptionButton.new()
	ob.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	ob.clip_text = true
	ob.custom_minimum_size = Vector2(200, 0)
	for i in devices.size():
		ob.add_item("Padrão do Windows" if devices[i] == "Default" else devices[i])
		if devices[i] == current:
			ob.selected = i
	ob.item_selected.connect(func(i):
		setter.call(devices[i])
		Settings.apply()
		Settings.save_settings())
	row.add_child(ob)