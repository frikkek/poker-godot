## Editor de rosto: desenhe com o mouse no rosto do seu boneco.
## Botão esquerdo desenha; o desenho vai para a frente da cabeça.
extends PanelContainer

signal closed

const SIZE := 256
const VIEW := 384   # tamanho na tela
const COLORS := [Color(0.1, 0.1, 0.1), Color(0.8, 0.1, 0.1), Color(0.15, 0.4, 0.9), Color(0.1, 0.6, 0.2), Color(1, 1, 1)]

var img: Image
var tex: ImageTexture
var canvas: TextureRect
var color := COLORS[0]
var brush := 6
var erasing := false
var last := Vector2(-1, -1)


func _ready() -> void:
	set_anchors_preset(Control.PRESET_CENTER)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	var style := StyleBoxFlat.new()
	style.bg_color = Color(0.07, 0.07, 0.09, 0.97)
	style.set_corner_radius_all(10)
	style.set_content_margin_all(20)
	# visual do painel vem do tema (ui_theme.gd)

	img = Settings.load_face()
	img.convert(Image.FORMAT_RGBA8)
	if img.get_width() != SIZE:
		img.resize(SIZE, SIZE)
	tex = ImageTexture.create_from_image(img)

	var box := VBoxContainer.new()
	box.add_theme_constant_override("separation", 10)
	add_child(box)
	var title := Label.new()
	title.text = "Desenhe o rosto do seu boneco"
	title.add_theme_font_size_override("font_size", 22)
	title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(title)

	# fundo redondo cor de cabeça, com o desenho por cima
	var holder := Panel.new()
	holder.custom_minimum_size = Vector2(VIEW, VIEW)
	var head := StyleBoxFlat.new()
	head.bg_color = Color(0.95, 0.93, 0.85)
	head.set_corner_radius_all(VIEW / 2)
	holder.add_theme_stylebox_override("panel", head)
	holder.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	box.add_child(holder)
	canvas = TextureRect.new()
	canvas.texture = tex
	canvas.set_anchors_preset(Control.PRESET_FULL_RECT)
	canvas.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	canvas.mouse_filter = Control.MOUSE_FILTER_STOP
	canvas.gui_input.connect(_on_canvas_input)
	holder.add_child(canvas)

	var colors := HBoxContainer.new()
	colors.alignment = BoxContainer.ALIGNMENT_CENTER
	box.add_child(colors)
	for c in COLORS:
		var b := Button.new()
		b.custom_minimum_size = Vector2(40, 32)
		var sb := StyleBoxFlat.new()
		sb.bg_color = c
		sb.set_corner_radius_all(6)
		b.add_theme_stylebox_override("normal", sb)
		b.add_theme_stylebox_override("hover", sb)
		b.pressed.connect(func():
			color = c
			erasing = false)
		colors.add_child(b)
	var eraser := Button.new()
	eraser.text = "Borracha"
	eraser.pressed.connect(func(): erasing = true)
	colors.add_child(eraser)

	var size_row := HBoxContainer.new()
	var sl := Label.new()
	sl.text = "Pincel"
	size_row.add_child(sl)
	var s := HSlider.new()
	s.min_value = 2
	s.max_value = 20
	s.value = brush
	s.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	s.value_changed.connect(func(v): brush = int(v))
	size_row.add_child(s)
	box.add_child(size_row)

	var actions := HBoxContainer.new()
	actions.alignment = BoxContainer.ALIGNMENT_CENTER
	actions.add_theme_constant_override("separation", 10)
	box.add_child(actions)
	_btn(actions, "Limpar", func():
		img.fill(Color(0, 0, 0, 0))
		tex.update(img))
	_btn(actions, "Rosto padrão", func():
		img = Settings.default_face()
		tex.set_image(img))
	_btn(actions, "Salvar", func():
		Settings.save_face(img)
		_close())
	_btn(actions, "Cancelar", _close)
	_center.call_deferred()


func _center() -> void:
	reset_size()
	position = (get_viewport_rect().size - size) / 2


func _btn(parent: Control, text: String, f: Callable) -> void:
	var b := Button.new()
	b.text = text
	b.custom_minimum_size = Vector2(100, 40)
	b.pressed.connect(f)
	parent.add_child(b)


func _close() -> void:
	closed.emit()
	queue_free()


func _on_canvas_input(event: InputEvent) -> void:
	var pressed := Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)
	if event is InputEventMouseButton and event.button_index == MOUSE_BUTTON_LEFT:
		last = Vector2(-1, -1)
		if event.pressed:
			_paint(_to_img(event.position))
	elif event is InputEventMouseMotion and pressed:
		_paint(_to_img(event.position))


func _to_img(p: Vector2) -> Vector2:
	return p * SIZE / canvas.size


## Pinta uma linha do último ponto até p (para o traço não ficar com buracos).
func _paint(p: Vector2) -> void:
	var from := p if last.x < 0 else last
	var steps := int(max(1, from.distance_to(p) / 2))
	var c := Color(0, 0, 0, 0) if erasing else color
	for k in steps + 1:
		var q := from.lerp(p, float(k) / steps)
		for dx in range(-brush, brush + 1):
			for dy in range(-brush, brush + 1):
				if dx * dx + dy * dy <= brush * brush:
					var x := int(q.x) + dx
					var y := int(q.y) + dy
					if x >= 0 and y >= 0 and x < SIZE and y < SIZE:
						img.set_pixel(x, y, c)
	last = p
	tex.update(img)
