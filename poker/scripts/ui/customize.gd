## Personalização: guarda-roupa por abas (boneco, cabeça, rosto, pescoço, costas, roupa, cores) com prévia 3D, e as cartas.
## Funciona no menu e dentro do jogo (Settings.look_changed avisa a mesa).
extends PanelContainer

signal closed

const Toon := preload("res://scripts/toon.gd")
const Chars := preload("res://scripts/characters.gd")
const FaceEditor := preload("res://scripts/ui/face_editor.gd")
const CardArt := preload("res://scripts/poker/card_art.gd")

var pivot: Node3D
var toon: Node3D
var char_buttons := {}
var card_preview: HBoxContainer
var _dragging := false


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
	svc.custom_minimum_size = Vector2(360, 396)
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
	cam.fov = 40
	vp.add_child(cam)
	cam.look_at(Vector3(0, 0.62, 0))
	cam.reparent(vp)
	var hint := Label.new()
	hint.text = "arraste para girar"
	hint.modulate = Color(1, 1, 1, 0.5)
	hint.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	left.add_child(hint)

	# --- escolhas: uma aba por parte do corpo, com miniatura de cada peça no seu boneco
	var right := VBoxContainer.new()
	right.add_theme_constant_override("separation", 8)
	root.add_child(right)
	tab_bar = HFlowContainer.new()
	tab_bar.custom_minimum_size = Vector2(620, 0)
	right.add_child(tab_bar)
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(620, 430)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	right.add_child(scroll)
	page = VBoxContainer.new()
	page.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	page.add_theme_constant_override("separation", 8)
	scroll.add_child(page)
	for name in TABS:
		var b := Button.new()
		b.text = name
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(0, 36)
		b.add_theme_font_size_override("font_size", 16)
		var tab: String = name
		b.pressed.connect(func(): _open_tab(tab))
		tab_bar.add_child(b)
		tab_buttons[name] = b
	var row := HBoxContainer.new()
	row.add_theme_constant_override("separation", 8)
	right.add_child(row)
	for spec in [["Sortear", _random_look], ["Tirar tudo", func():
			Settings.hat = ""
			Settings.visual = {}
			_changed()
			_open_tab(_tab)], ["Pronto", fecha]]:
		var b := Button.new()
		b.text = spec[0]
		b.custom_minimum_size = Vector2(0, 44)
		b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		b.pressed.connect(spec[1])
		row.add_child(b)

	_rebuild()
	_open_tab("Boneco")
	_center.call_deferred()


const Roupas := preload("res://scripts/roupas.gd")
const CamisaEditor := preload("res://scripts/ui/camisa_editor.gd")
const TABS := {"Boneco": ["pele"], "Cabeça": ["cor_hat", "hat"], "Rosto": ["cor_rosto", "rosto", "boca"], "Pescoço": ["cor_pescoco", "pescoco"], "Costas": ["cor_costas", "costas"],
	"Roupa": ["roupa", "casaco", "estampa"], "Cores": ["camisa", "calca", "sapato", "pele"], "Desenho": [], "Cartas": []}
const NOMES := {"casaco": "Casaco", "boca": "Na boca", "roupa": "Tipo de roupa", "estampa": "Estampa", "camisa": "Camisa", "calca": "Calça", "sapato": "Sapato", "pele": "Pele ou pelo",
	"cor_hat": "Cor", "cor_rosto": "Cor", "cor_pescoco": "Cor", "cor_costas": "Cor"}
var tab_bar: HFlowContainer
var page: VBoxContainer
var tab_buttons := {}
var part_buttons := {}   # campo → {valor: botão}
var _tab := "Boneco"


func _open_tab(name: String) -> void:
	_tab = name
	for k in tab_buttons:
		tab_buttons[k].button_pressed = k == name
	for c in page.get_children():
		c.queue_free()
	for vp in _thumbs:
		if is_instance_valid(vp):
			vp.queue_free()
	_thumbs.clear()
	char_buttons.clear()
	part_buttons.clear()
	card_preview = null
	match name:
		"Boneco": _page_chars()
		"Cartas": _page_cards()
		"Desenho": _page_draw()
		_:
			for campo in TABS[name]:
				_page_part(campo)
	_mark()


func _page_chars() -> void:
	var grid := GridContainer.new()
	grid.columns = 5
	page.add_child(grid)
	for c in [Chars.HUMAN] + Chars.LIST:
		var b := _tile("Você" if c.id == "human" else str(c.name), _thumb(str(c.id), "cabeca"), 118)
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
		var d := Settings.visual.duplicate()
		d["id"] = Settings.character
		d["hat"] = Settings.hat if campo not in ["rosto", "boca"] else "nada"
		d[campo] = v
		var b := _tile(str(opts[v]), _thumb(Chars.key_of(d), "cabeca" if campo in ["hat", "rosto", "boca"] else ("costas" if campo == "costas" else "corpo")), 118)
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
	b.custom_minimum_size = Vector2(w, w + 14)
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
		if campo in ["pele", "desenho"] or campo.begins_with("cor_"):
			continue
		if campo != "hat" and randf() < 0.55:
			var v: String = Roupas.opcoes(campo).keys().pick_random()
			if v != "":
				Settings.visual[campo] = v
	_changed()
	_open_tab(_tab)


var _thumbs: Array = []


## Miniatura: desenha o boneco uma vez num SubViewport pequeno e congela.
func _thumb(key: String, view: String) -> Texture2D:
	var vp := SubViewport.new()
	vp.size = Vector2i(92, 92)
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	_thumbs.append(vp)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.8, 0.74, 0.63)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.6, 0.6, 0.6)
	vp.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-30, 160, 0)
	vp.add_child(sun)
	var t := Toon.new()
	t.standing = true
	t.setup(Chars.by_id(key), 1)
	vp.add_child(t)
	t.rotation.y = PI + 0.4 if view == "costas" else -0.3
	_draw_face(t)
	var cam := Camera3D.new()
	vp.add_child(cam)
	var y: float = {"cabeca": 0.95, "corpo": 0.52, "costas": 0.62}[view]
	cam.fov = 30
	cam.position = Vector3(0, y + 0.03, {"cabeca": -1.45, "corpo": -1.35, "costas": -1.7}[view])
	cam.look_at(Vector3(0, y, 0))
	Net.after(vp, 0.3, func(): vp.render_target_update_mode = SubViewport.UPDATE_DISABLED)
	return vp.get_texture()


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


func _process(delta: float) -> void:
	if pivot != null and not _dragging:
		pivot.rotation.y += delta * 0.6


func _on_preview_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_dragging = event.pressed
	elif event is InputEventMouseMotion and _dragging:
		pivot.rotation.y += event.relative.x * 0.01
