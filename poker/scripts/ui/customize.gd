## Personalização: guarda-roupa por abas (boneco, cabeça, rosto, pescoço, costas, roupa, cores) com prévia 3D, e as cartas.
## Funciona no menu e dentro do jogo (Settings.look_changed avisa a mesa).
extends PanelContainer

signal closed

const Toon := preload("res://scripts/toon.gd")
const Miniaturas := preload("res://scripts/ui/miniaturas.gd")   # figuras prontas: nada de boneco 3D em cada quadradinho
const Chars := preload("res://scripts/characters.gd")
const FaceEditor := preload("res://scripts/ui/face_editor.gd")
const CardArt := preload("res://scripts/poker/card_art.gd")

var pivot: Node3D
var toon: Node3D
var char_buttons := {}
var card_preview: HBoxContainer
var _dragging := false
var _girando := false
var _cam: Camera3D
var _vp: SubViewport
var _zoom := 0.0


func _ready() -> void:
	set_anchors_preset(Control.PRESET_CENTER)
	var root := HBoxContainer.new()
	root.add_theme_constant_override("separation", 18)
	add_child(root)

	# --- prévia 3D: arraste para girar
	var left := VBoxContainer.new()
	root.add_child(left)
	var title := Label.new()
	title.text = "Personalização"
	title.add_theme_font_size_override("font_size", 28)
	title.add_theme_color_override("font_color", Color(1, 0.85, 0.4))
	left.add_child(title)
	var nick := LineEdit.new()
	nick.placeholder_text = "Seu nome"
	nick.text = Settings.player_name
	nick.max_length = 16
	nick.custom_minimum_size = Vector2(0, 40)
	nick.text_changed.connect(func(t): Settings.muda_nome(t))
	nick.text_submitted.connect(func(_t): nick.release_focus())
	left.add_child(nick)
	var svc := SubViewportContainer.new()
	svc.custom_minimum_size = Vector2(404, 470)
	svc.stretch = true
	svc.gui_input.connect(_on_preview_input)
	left.add_child(svc)
	var vp := SubViewport.new()
	vp.own_world_3d = true
	vp.transparent_bg = false
	vp.msaa_3d = Viewport.MSAA_4X
	svc.add_child(vp)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.12, 0.08, 0.1)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.55, 0.5, 0.5)
	vp.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, -30, 0)
	sun.light_energy = 1.2
	vp.add_child(sun)
	var spot := OmniLight3D.new()
	spot.position = Vector3(0, 1.6, -1.2)
	spot.light_color = Color(1, 0.8, 0.55)
	spot.omni_range = 4.0
	vp.add_child(spot)
	var floor_mesh := CylinderMesh.new()
	floor_mesh.top_radius = 0.6
	floor_mesh.bottom_radius = 0.6
	floor_mesh.height = 0.04
	var fl := MeshInstance3D.new()
	fl.mesh = floor_mesh
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.45, 0.12, 0.12)
	fl.material_override = fm
	fl.position = Vector3(0, -0.02, 0)
	vp.add_child(fl)
	pivot = Node3D.new()
	vp.add_child(pivot)
	var cam := Camera3D.new()
	cam.position = Vector3(0, 0.85, -2.9)
	cam.fov = 34
	vp.add_child(cam)
	cam.look_at(Vector3(0, 0.62, 0))
	cam.reparent(vp)
	_cam = cam
	_vp = vp
	var hint := Label.new()
	hint.text = "arraste para girar  ·  roda do mouse aproxima"
	hint.modulate = Color(1, 1, 1, 0.78)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	left.add_child(hint)
	var controles := HBoxContainer.new()
	left.add_child(controles)
	for nome in ["Frente", "Lado", "Costas", "Girar"]:
		var btn := Button.new()
		btn.text = nome
		btn.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		_aba(btn)
		btn.pressed.connect(_vista.bind(nome))
		controles.add_child(btn)

	# --- escolhas: uma aba por parte do corpo, com miniatura de cada peça no seu boneco
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 8)
	root.add_child(right)
	tab_bar = VBoxContainer.new()
	tab_bar.custom_minimum_size = Vector2(660, 0)
	right.add_child(tab_bar)
	scroll = ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(660, 470)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(scroll)
	page = VBoxContainer.new()
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.add_theme_constant_override("separation", 8)
	scroll.add_child(page)
	var grupo := HBoxContainer.new()
	tab_bar.add_child(grupo)
	for name in TABS:
		if name == "Calça e pés":
			grupo = HBoxContainer.new()
			tab_bar.add_child(grupo)
		var b := Button.new()
		b.text = name
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(0, 36)
		b.add_theme_font_size_override("font_size", 15)
		_aba(b)
		var tab: String = name
		b.pressed.connect(func(): _open_tab(tab))
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		grupo.add_child(b)
		tab_buttons[name] = b
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	right.add_child(row)
	for spec in [["Sortear", _random_look], ["Salvar visual", _salva_visual], ["Tirar tudo", func():
			Settings.hat = ""
			Settings.visual = {}
			_changed()
			_open_tab(_tab)], ["Pronto", fecha]]:
		var b := Button.new()
		b.text = spec[0]
		b.custom_minimum_size = Vector2(0, 44)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		if spec[0] != "Pronto":   # só o Pronto chama a atenção
			_aba(b)
		b.pressed.connect(spec[1])
		row.add_child(b)

	_rebuild()
	_open_tab("Boneco")
	_center.call_deferred()


const Roupas := preload("res://scripts/roupas.gd")
const CamisaEditor := preload("res://scripts/ui/camisa_editor.gd")
const TABS := {"Boneco": ["pele"], "Cabeça": ["cabelo", "cor_hat", "hat"], "Rosto": ["cor_rosto", "rosto", "boca"], "Pescoço": ["cor_pescoco", "pescoco"], "Costas": ["cor_costas", "costas"],
	"Roupa": ["manguito", "roupa", "casaco", "estampa"], "Calça e pés": ["sapato", "calcado", "calca", "barra"], "Cores": ["camisa", "calca", "sapato", "pele"], "Desenho": [], "Cartas": [], "Meus visuais": []}
const NOMES := {"casaco": "Casaco", "calcado": "Calçado", "barra": "Comprimento da calça", "boca": "Na boca", "roupa": "Tipo de roupa", "estampa": "Estampa", "camisa": "Camisa", "calca": "Calça", "sapato": "Sapato", "pele": "Pele ou pelo",
	"manguito": "Manguito do vestido", "cabelo": "Cabelo", "cor_hat": "Cor", "cor_rosto": "Cor", "cor_pescoco": "Cor", "cor_costas": "Cor"}
var scroll: ScrollContainer
var tab_bar: VBoxContainer
var page: VBoxContainer
var tab_buttons := {}
var part_buttons := {}   # campo → {valor: botão}
var _tab := "Boneco"


func _open_tab(name: String) -> void:
	_tab = name
	scroll.scroll_vertical = 0
	for k in tab_buttons:
		tab_buttons[k].button_pressed = k == name
	for c in page.get_children():
		c.queue_free()
	char_buttons.clear()
	part_buttons.clear()
	card_preview = null
	match name:
		"Boneco": _page_chars()
		"Cartas": _page_cards()
		"Desenho": _page_draw()
		"Meus visuais": _page_visuais()
		_:
			for campo in TABS[name]:
				_page_part(campo)
	_mark()


func _page_chars() -> void:
	var grid := GridContainer.new()
	grid.columns = 5
	page.add_child(grid)
	for c in [Chars.HUMAN] + Chars.LIST:
		var pronta := "res://assets/icons/bicho_%s.png" % c.id
		var b := _tile("Você" if c.id == "human" else str(c.name), load(pronta) if ResourceLoader.exists(pronta) else null, 124)
		b.expand_icon = true
		if b.icon == null:
			Miniaturas.poe(b, str(c.id), "rosto", "")
		var id: String = c.id
		b.pressed.connect(func():
			Settings.character = id
			_changed())
		grid.add_child(b)
		char_buttons[id] = b
	_page_part("pele")
	var face_btn := Button.new()
	face_btn.text = "Desenhar o seu rosto"
	face_btn.custom_minimum_size = Vector2(0, 38)
	face_btn.pressed.connect(func():
		var ed := FaceEditor.new()
		visible = false
		ed.closed.connect(func():
			visible = true
			_changed()
			_open_tab("Boneco"))
		get_parent().add_child(ed))
	page.add_child(face_btn)


## Botão escuro e discreto; o escolhido fica dourado.
func _aba(b: Button) -> void:
	for st in ["normal", "hover", "pressed", "hover_pressed"]:
		var s := StyleBoxFlat.new()
		var on: bool = st.ends_with("pressed") and b.toggle_mode
		s.bg_color = Color(0.93, 0.7, 0.25) if on else Color(0.31, 0.29, 0.34) if st == "hover" else Color(0.21, 0.2, 0.24)
		s.set_corner_radius_all(9)
		s.content_margin_left = 11
		s.content_margin_right = 11
		s.content_margin_top = 6
		s.content_margin_bottom = 6
		b.add_theme_stylebox_override(st, s)
	b.add_theme_constant_override("outline_size", 0)
	for k in ["font_pressed_color", "font_hover_pressed_color"]:
		b.add_theme_color_override(k, Color(0.13, 0.08, 0.02) if b.toggle_mode else Color.WHITE)


const MAX_VISUAIS := 20

## Guarda o boneco inteiro (bicho, roupa, cores e desenho) com uma foto dele.
func _salva_visual() -> void:
	if Settings.visuais.size() >= MAX_VISUAIS:
		_open_tab("Meus visuais")
		return
	var giro := pivot.rotation.y
	pivot.rotation.y = 0.35
	_dragging = true
	_zoom = 0.0
	_mira()
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	var im := _vp.get_texture().get_image()
	pivot.rotation.y = giro
	_dragging = false
	var foto := ""
	if im != null and not im.is_empty():
		var l := mini(im.get_width(), im.get_height())
		im = im.get_region(Rect2i((im.get_width() - l) / 2, (im.get_height() - l) / 2, l, l))
		im.convert(Image.FORMAT_RGB8)
		im.resize(168, 168, Image.INTERPOLATE_LANCZOS)
		foto = Marshalls.raw_to_base64(im.save_jpg_to_buffer(0.85))
	var n := 1
	while Settings.visuais.any(func(v): return v.nome == tr("Visual %d") % n):
		n += 1
	Settings.visuais.append({"nome": tr("Visual %d") % n, "id": Settings.character, "hat": Settings.hat, "visual": Settings.visual.duplicate(true), "foto": foto})
	Settings.save_settings()
	_open_tab("Meus visuais")


func _page_visuais() -> void:
	var l := Label.new()
	l.text = "Clique na foto para vestir. O botão Salvar visual guarda o boneco de agora." if not Settings.visuais.is_empty() else "Nada guardado ainda. Monte o boneco e clique em Salvar visual."
	l.modulate = Color(1, 1, 1, 0.65)
	page.add_child(l)
	var grid := GridContainer.new()
	grid.columns = 4
	grid.add_theme_constant_override("h_separation", 10)
	grid.add_theme_constant_override("v_separation", 12)
	page.add_child(grid)
	for v: Dictionary in Settings.visuais:
		var cx := VBoxContainer.new()
		grid.add_child(cx)
		var im := Image.new()
		if v.get("foto", "") != "" and im.load_jpg_from_buffer(Marshalls.base64_to_raw(v.foto)) != OK:
			im = Image.new()
		var b := _tile("", ImageTexture.create_from_image(im) if not im.is_empty() else null, 150)
		b.custom_minimum_size = Vector2(150, 150)
		b.expand_icon = true
		b.toggle_mode = false
		b.tooltip_text = "Vestir"
		b.pressed.connect(func(): _veste_visual(v))
		cx.add_child(b)
		var linha := HBoxContainer.new()
		cx.add_child(linha)
		var nome := LineEdit.new()
		nome.text = v.nome
		nome.max_length = 18
		nome.custom_minimum_size = Vector2(112, 30)
		nome.add_theme_font_size_override("font_size", 14)
		nome.text_changed.connect(func(t): v.nome = t)
		nome.focus_exited.connect(func(): Settings.save_settings())
		nome.text_submitted.connect(func(_t): nome.release_focus())
		linha.add_child(nome)
		var x := Button.new()
		x.text = "✕"
		x.tooltip_text = "Apagar"
		x.custom_minimum_size = Vector2(34, 30)
		x.add_theme_font_size_override("font_size", 14)
		_aba(x)
		x.pressed.connect(func():   # pede de novo antes de apagar
			if x.text == "✕":
				x.text = "?"
				x.tooltip_text = "Clique de novo para apagar"
				return
			for k in Settings.visuais.size():
				if is_same(Settings.visuais[k], v):
					Settings.visuais.remove_at(k)
					break
			Settings.save_settings()
			_open_tab("Meus visuais"))
		linha.add_child(x)


func _veste_visual(v: Dictionary) -> void:
	Settings.character = str(v.id)
	Settings.hat = str(v.hat)
	Settings.visual = (v.visual as Dictionary).duplicate(true)
	_changed()


## Roda do mouse na prévia: do corpo inteiro até o rosto.
func _mira() -> void:
	_cam.position = Vector3(0, 0.85, -2.9).lerp(Vector3(0, 1.02, -1.63), _zoom)
	_cam.look_at(Vector3(0, 0.62, 0).lerp(Vector3(0, 0.98, 0), _zoom))


func _page_draw() -> void:
	var ed := CamisaEditor.new()
	ed.fundo = Roupas.cor(str(Settings.visual.camisa)) if Settings.visual.has("camisa") else Chars.by_id(Settings.character).get("shirt", Color(0.8, 0.8, 0.8))
	ed.px = Roupas.ler_desenho(str(Settings.visual.get("desenho", "")))
	ed.mudou.connect(func(px: PackedByteArray, fim: bool):
		var v := Roupas.gravar_desenho(px)
		if v == "" or v.length() > Roupas.MAX_DESENHO:
			Settings.visual.erase("desenho")
		else:
			Settings.visual["desenho"] = v
		if fim:   # terminou o traço: salva e avisa a mesa
			_changed()
		elif toon != null and toon._tinta != null:
			toon.desenhar(px))
	page.add_child(ed)
	if OS.get_cmdline_user_args().has("--demo"):   # foto de teste: desenha um exemplo
		ed.modo = "Coração"
		ed.grosso = 3
		ed._carimba(Vector2i(24, 20))
		ed.modo = "pincel"
		ed.tinta = 6
		ed.risca(Vector2i(6, 40), Vector2i(41, 34))
		ed._pronto()


func _set_part(campo: String, val: String) -> void:
	if campo == "hat":
		Settings.hat = val
	elif val == "":
		Settings.visual.erase(campo)
	else:
		Settings.visual[campo] = val
	_changed()


## Linha de cores: a do boneco, as prontas e "outra" (qualquer cor).
func _color_row(campo: String) -> void:
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 4)
	page.add_child(row)
	var l := Label.new()
	l.text = NOMES[campo]
	l.custom_minimum_size = Vector2(96, 0)
	row.add_child(l)
	part_buttons[campo] = {}
	for v in [""] + Roupas.CORES.keys():
		var b := Button.new()
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(26, 30)
		b.tooltip_text = "A do boneco" if v == "" else str(v)
		b.text = "✕" if v == "" else ""
		b.add_theme_font_size_override("font_size", 14)
		_swatch(b, Color(0.2, 0.19, 0.22) if v == "" else Roupas.CORES[v])
		var val: String = v
		b.pressed.connect(func(): _set_part(campo, val))
		row.add_child(b)
		part_buttons[campo][v] = b
	var pick := ColorPickerButton.new()
	pick.custom_minimum_size = Vector2(54, 30)
	pick.tooltip_text = "Qualquer cor"
	pick.edit_alpha = false
	var cur := str(Settings.visual.get(campo, ""))
	pick.color = Roupas.cor(cur) if cur != "" else Color(0.9, 0.5, 0.2)
	var cp := pick.get_picker()
	cp.presets_visible = false
	cp.sampler_visible = false
	cp.color_modes_visible = false
	cp.sliders_visible = false
	pick.popup_closed.connect(func(): _set_part(campo, pick.color.to_html(false)))
	row.add_child(pick)


func _swatch(b: Button, c: Color) -> void:
	for st in ["normal", "hover", "pressed"]:
		var s := StyleBoxFlat.new()
		s.bg_color = c.lightened(0.12) if st == "hover" else c
		s.set_corner_radius_all(7)
		s.set_border_width_all(3 if st == "pressed" else 1)
		s.border_color = Color(1, 0.85, 0.4) if st == "pressed" else Color(0, 0, 0, 0.6)
		b.add_theme_stylebox_override(st, s)


func _page_part(campo: String) -> void:
	if campo in ["cabelo", "manguito"] and Settings.character != "loba":
		return
	if campo in Roupas.DE_COR:
		_color_row(campo)
		return
	if NOMES.has(campo):
		_section(page, NOMES[campo])
	var opts := Roupas.opcoes(campo)
	var grid := GridContainer.new()
	grid.columns = 5
	page.add_child(grid)
	part_buttons[campo] = {}
	for v in opts:
		var b := _tile(str(opts[v]), null, 124)
		Miniaturas.poe(b, Settings.character, campo, str(v))
		var val: String = v
		b.pressed.connect(func(): _set_part(campo, val))
		grid.add_child(b)
		part_buttons[campo][v] = b


func _page_cards() -> void:
	_section(page, "Desenho das cartas")
	var skins := HBoxContainer.new()
	page.add_child(skins)
	for i in Settings.CARD_SKINS.size():
		var b := Button.new()
		b.text = Settings.CARD_SKINS[i]
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var idx := i
		b.pressed.connect(func():
			Settings.card_skin = idx
			Settings.save_settings()
			_refresh_cards())
		skins.add_child(b)
	var backs := HBoxContainer.new()
	page.add_child(backs)
	for i in Settings.BACK_COLORS.size():
		var b := Button.new()
		b.text = "Verso " + str(Settings.BACK_COLORS[i])
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		var idx := i
		b.pressed.connect(func():
			Settings.back_color = idx
			Settings.save_settings()
			_refresh_cards())
		backs.add_child(b)
	card_preview = HBoxContainer.new()
	card_preview.add_theme_constant_override("separation", 6)
	page.add_child(card_preview)
	_refresh_cards()


func _tile(text: String, icon: Texture2D, w: int) -> Button:
	var b := Button.new()
	b.toggle_mode = true
	b.custom_minimum_size = Vector2(w, w + 8)
	b.expand_icon = true
	b.icon = icon
	b.text = text
	b.clip_text = true
	b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.add_theme_font_size_override("font_size", 13)
	b.tooltip_text = text
	for st in ["normal", "hover", "pressed"]:
		var s := StyleBoxFlat.new()
		s.bg_color = {"normal": Color(0.17, 0.16, 0.19), "hover": Color(0.26, 0.24, 0.29), "pressed": Color(0.32, 0.25, 0.12)}[st]
		s.set_corner_radius_all(10)
		s.set_content_margin_all(5)
		s.set_border_width_all(2)
		s.border_color = Color(1, 0.8, 0.35) if st == "pressed" else Color(0.32, 0.3, 0.35)
		b.add_theme_stylebox_override(st, s)
	return b


func _random_look() -> void:
	Settings.character = (Chars.LIST.pick_random() as Dictionary).id
	Settings.hat = Roupas.CHAPEUS.keys().pick_random()
	Settings.visual = {}
	for campo in Roupas.CAMPOS:
		if campo in ["pele", "desenho", "cabelo", "manguito"] or campo.begins_with("cor_"):
			continue
		if campo != "hat" and randf() < 0.55:
			var v: String = Roupas.opcoes(campo).keys().pick_random()
			if v != "":
				Settings.visual[campo] = v
	_changed()
	_open_tab(_tab)


func _draw_face(t: Node3D) -> void:
	if t.face_quad == null:
		return
	var m := StandardMaterial3D.new()
	m.albedo_texture = ImageTexture.create_from_image(Settings.load_face())
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	t.face_quad.material_override = m


func _center() -> void:
	reset_size()
	position = (get_viewport_rect().size - size) / 2


func _section(box: VBoxContainer, text: String) -> void:
	var l := Label.new()
	l.text = text
	l.add_theme_font_size_override("font_size", 20)
	l.add_theme_color_override("font_color", Color(1, 0.85, 0.4))
	box.add_child(l)


func _changed() -> void:
	Settings.save_settings()
	Settings.look_changed.emit()
	_rebuild()
	_mark()


func _mark() -> void:
	for id in char_buttons:
		_lit(char_buttons[id], id == Settings.character)
	for campo in part_buttons:
		var cur := Settings.hat if campo == "hat" else str(Settings.visual.get(campo, ""))
		for v in part_buttons[campo]:
			_lit(part_buttons[campo][v], v == cur)


func _lit(b: Button, on: bool) -> void:
	b.button_pressed = on


func _rebuild() -> void:
	if toon != null:
		toon.queue_free()
	toon = Toon.new()
	toon.standing = true
	toon.setup(Chars.by_id(Settings.look_key()), 1)
	pivot.add_child(toon)
	_draw_face(toon)


func _refresh_cards() -> void:
	if card_preview == null:
		return
	for c in card_preview.get_children():
		c.queue_free()
	for code in ["As", "Kh", "Qd", "Jc", ""]:
		var tr := TextureRect.new()
		tr.custom_minimum_size = Vector2(66, 92)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.texture = CardArt.back_texture(Settings.card_skin, Settings.back_color) if code == "" else CardArt.face_texture(Settings.card_skin, code)
		card_preview.add_child(tr)


func fecha() -> void:
	if not visible:
		return
	visible = false
	closed.emit()
	queue_free()


func _input(e: InputEvent) -> void:   # Esc = Pronto (o editor do rosto, se estiver aberto, cuida do dele)
	if visible and e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_ESCAPE:
		for c in get_children() + get_parent().get_children():
			if c.get_script() == FaceEditor and c.visible:
				return
		get_viewport().set_input_as_handled()
		fecha()


func _vista(nome: String) -> void:
	if nome == "Girar":
		_girando = not _girando
		return
	_girando = false
	pivot.rotation.y = {"Frente": 0.0, "Lado": PI/2, "Costas": PI}[nome]
	_zoom = 0.0
	_mira()


func _process(delta: float) -> void:
	if pivot != null and _girando and not _dragging:
		pivot.rotation.y += delta * 0.6


func _on_preview_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_girando = false
		_dragging = event.pressed
	elif event is InputEventMouseButton and event.pressed and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
		_zoom = clampf(_zoom + (0.2 if event.button_index == MOUSE_BUTTON_WHEEL_UP else -0.2), 0.0, 1.0)
		_mira()
	elif event is InputEventMouseMotion and _dragging:
		pivot.rotation.y += event.relative.x * 0.01
