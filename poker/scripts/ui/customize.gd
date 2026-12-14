## Personalização: escolhe o boneco (com prévia 3D girando), chapéu, rosto e as cartas.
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
var hat_buttons := {}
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
	var svc := SubViewportContainer.new()
	svc.custom_minimum_size = Vector2(360, 440)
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

	# --- escolhas
	var scroll := ScrollContainer.new()
	scroll.custom_minimum_size = Vector2(430, 520)
	scroll.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	root.add_child(scroll)
	var box := VBoxContainer.new()
	box.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	box.add_theme_constant_override("separation", 8)
	scroll.add_child(box)

	_section(box, "Boneco")
	var grid := GridContainer.new()
	grid.columns = 2
	box.add_child(grid)
	var all: Array = [Chars.HUMAN] + Chars.LIST
	for c in all:
		var b := Button.new()
		b.text = "Você" if c.id == "human" else str(c.name)
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(205, 78)
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.icon = _portrait(c.id)   # foto 3x4 do rosto
		b.expand_icon = false
		var id: String = c.id
		b.pressed.connect(func():
			Settings.character = id
			_changed())
		grid.add_child(b)
		char_buttons[id] = b

	_section(box, "Chapéu")
	var hats := GridContainer.new()
	hats.columns = 3
	box.add_child(hats)
	for k in Chars.HATS:
		var b := Button.new()
		b.text = Chars.HATS[k]
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(135, 32)
		var key: String = k
		b.pressed.connect(func():
			Settings.hat = key
			_changed())
		hats.add_child(b)
		hat_buttons[k] = b

	_section(box, "Rosto")
	var face_btn := Button.new()
	face_btn.text = "Desenhar rosto"
	face_btn.custom_minimum_size = Vector2(0, 36)
	face_btn.pressed.connect(func():
		var ed := FaceEditor.new()
		visible = false
		ed.closed.connect(func():
			visible = true
			_changed())
		get_parent().add_child(ed))
	box.add_child(face_btn)

	_section(box, "Cartas")
	var skins := HBoxContainer.new()
	box.add_child(skins)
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
	box.add_child(backs)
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
	box.add_child(card_preview)

	var close := Button.new()
	close.text = "Pronto"
	close.custom_minimum_size = Vector2(0, 44)
	close.pressed.connect(func():
		visible = false
		closed.emit()
		queue_free())
	box.add_child(close)

	_rebuild()
	_refresh_cards()
	_center.call_deferred()


## Foto 3x4: renderiza só a cabeça do boneco num SubViewport pequeno (uma vez).
func _portrait(id: String) -> Texture2D:
	var vp := SubViewport.new()
	vp.size = Vector2i(54, 68)
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var env := WorldEnvironment.new()
	env.environment = Environment.new()
	env.environment.background_mode = Environment.BG_COLOR
	env.environment.background_color = Color(0.78, 0.72, 0.62)
	env.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.environment.ambient_light_color = Color(0.6, 0.6, 0.6)
	vp.add_child(env)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-30, 160, 0)
	vp.add_child(sun)
	var t := Toon.new()
	t.standing = true
	t.setup(Chars.by_id(id), 1)
	vp.add_child(t)
	if t.face_quad != null:
		var m := StandardMaterial3D.new()
		m.albedo_texture = ImageTexture.create_from_image(Settings.load_face())
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		t.face_quad.material_override = m
	var cam := Camera3D.new()
	vp.add_child(cam)
	var head_y := t.head.global_position.y + 0.2 if t.head != null else 1.05
	cam.position = Vector3(0, head_y + 0.02, -0.95)
	cam.fov = 30
	cam.look_at(Vector3(0, head_y, 0))
	# congela depois de desenhar (não fica renderizando à toa)
	get_tree().create_timer(0.3).timeout.connect(func():
		if is_instance_valid(vp):
			vp.render_target_update_mode = SubViewport.UPDATE_DISABLED)
	return vp.get_texture()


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


func _rebuild() -> void:
	for id in char_buttons:
		var b: Button = char_buttons[id]
		b.button_pressed = id == Settings.character
		b.modulate = Color(1.25, 1.2, 0.7) if b.button_pressed else Color(0.85, 0.85, 0.85)
	for k in hat_buttons:
		var b: Button = hat_buttons[k]
		b.button_pressed = k == Settings.hat
		b.modulate = Color(1.25, 1.2, 0.7) if b.button_pressed else Color(0.85, 0.85, 0.85)
	if toon != null:
		toon.queue_free()
	toon = Toon.new()
	toon.standing = true
	toon.setup(Chars.by_id(Settings.look_key()), 1)
	pivot.add_child(toon)
	if toon.face_quad != null:
		var m := StandardMaterial3D.new()
		m.albedo_texture = ImageTexture.create_from_image(Settings.load_face())
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		toon.face_quad.material_override = m


func _refresh_cards() -> void:
	for c in card_preview.get_children():
		c.queue_free()
	for code in ["As", "Kh", "Qd", "Jc", ""]:
		var tr := TextureRect.new()
		tr.custom_minimum_size = Vector2(66, 92)
		tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr.texture = CardArt.back_texture(Settings.card_skin, Settings.back_color) if code == "" else CardArt.face_texture(Settings.card_skin, code)
		card_preview.add_child(tr)


func _process(delta: float) -> void:
	if pivot != null and not _dragging:
		pivot.rotation.y += delta * 0.6


func _on_preview_input(event: InputEvent) -> void:
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		_dragging = event.pressed
	elif event is InputEventMouseMotion and _dragging:
		pivot.rotation.y += event.relative.x * 0.01
