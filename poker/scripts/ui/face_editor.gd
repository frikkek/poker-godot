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
var undo_stack: Array[Image] = []   # Ctrl+Z
var redo_stack: Array[Image] = []   # Ctrl+Y
const EYES := [["^ ^", "feliz"], ["♥ ♥", "coracao"], ["★ ★", "estrela"], ["◕ ◕", "brilho"], ["✕ ✕", "x"], ["▬ ▬", "oculos"], ["◔ ◔", "revira"], ["╥ ╥", "choro"]]
const EYE_POS := [Vector2(88, 100), Vector2(168, 100)]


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

	# olhos estilo emoji (desenho nosso), carimbados no lugar dos olhos
	var eye_title := Label.new()
	eye_title.text = "Olhos de emoji"
	eye_title.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(eye_title)
	var eye_row := HBoxContainer.new()
	eye_row.alignment = BoxContainer.ALIGNMENT_CENTER
	eye_row.add_theme_constant_override("separation", 4)
	box.add_child(eye_row)
	for e in EYES:
		var eb := Button.new()
		eb.text = e[0]
		eb.custom_minimum_size = Vector2(46, 36)
		var kind: String = e[1]
		eb.pressed.connect(func(): _stamp_eyes(kind))
		eye_row.add_child(eb)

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
	_btn(actions, "Desfazer", _undo)
	_btn(actions, "Refazer", _redo)
	_btn(actions, "Limpar", func():
		_snapshot()
		img.fill(Color(0, 0, 0, 0))
		tex.update(img))
	_btn(actions, "Rosto padrão", func():
		_snapshot()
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
			_snapshot()   # cada traço pode ser desfeito
			_paint(_to_img(event.position))
	elif event is InputEventMouseMotion and pressed:
		_paint(_to_img(event.position))


# ---------------------------------------------------------------- desfazer / refazer

func _snapshot() -> void:
	undo_stack.append(img.duplicate())
	if undo_stack.size() > 40:
		undo_stack.pop_front()
	redo_stack.clear()


func _undo() -> void:
	if undo_stack.is_empty():
		return
	redo_stack.append(img.duplicate())
	img = undo_stack.pop_back()
	tex.set_image(img)


func _redo() -> void:
	if redo_stack.is_empty():
		return
	undo_stack.append(img.duplicate())
	img = redo_stack.pop_back()
	tex.set_image(img)


func _unhandled_key_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k == null or not k.pressed or not k.ctrl_pressed:
		return
	if k.keycode == KEY_Z and not k.shift_pressed:
		_undo()
	elif k.keycode == KEY_Y or (k.keycode == KEY_Z and k.shift_pressed):
		_redo()
	else:
		return
	get_viewport().set_input_as_handled()


# ---------------------------------------------------------------- olhos de emoji

func _dot(c: Vector2, r: float, col: Color) -> void:
	for dx in range(-int(r), int(r) + 1):
		for dy in range(-int(r), int(r) + 1):
			if dx * dx + dy * dy <= r * r:
				var x := int(c.x) + dx
				var y := int(c.y) + dy
				if x >= 0 and y >= 0 and x < SIZE and y < SIZE:
					img.set_pixel(x, y, col)


func _line(a: Vector2, b: Vector2, w: float, col: Color) -> void:
	var steps := int(maxf(1.0, a.distance_to(b)))
	for k in steps + 1:
		_dot(a.lerp(b, float(k) / steps), w, col)


func _stamp_eyes(kind: String) -> void:
	_snapshot()
	var ink := Color(0.1, 0.1, 0.1)
	for i in 2:
		var c: Vector2 = EYE_POS[i]
		_dot(c, 30, Color(0, 0, 0, 0))   # apaga o olho antigo
		match kind:
			"feliz":   # arquinho ^
				for k in 25:
					var a := PI + PI * k / 24.0
					_dot(c + Vector2(cos(a) * 16, sin(a) * 14 + 6), 3.5, ink)
			"coracao":
				for y in range(-18, 19):
					for x in range(-22, 23):
						var u := x / 18.0
						var v := -y / 18.0 + 0.25
						if pow(u * u + v * v - 1.0, 3.0) - u * u * v * v * v <= 0.0:
							img.set_pixel(int(c.x) + x, int(c.y) + y, Color(0.9, 0.1, 0.2))
			"estrela":
				var pts: Array[Vector2] = []
				for k in 10:
					var a := -PI / 2 + PI * k / 5.0
					var r := 20.0 if k % 2 == 0 else 8.5
					pts.append(c + Vector2(cos(a), sin(a)) * r)
				for y in range(-21, 22):
					for x in range(-21, 22):
						if Geometry2D.is_point_in_polygon(c + Vector2(x, y), PackedVector2Array(pts)):
							img.set_pixel(int(c.x) + x, int(c.y) + y, Color(1.0, 0.78, 0.1))
			"brilho":   # olhão brilhando (pedinte)
				_dot(c, 19, ink)
				_dot(c + Vector2(-6, -7), 6, Color(1, 1, 1))
				_dot(c + Vector2(7, 6), 3, Color(1, 1, 1))
			"x":
				_line(c + Vector2(-13, -13), c + Vector2(13, 13), 3.5, ink)
				_line(c + Vector2(13, -13), c + Vector2(-13, 13), 3.5, ink)
			"oculos":   # óculos escuros
				for y in range(-12, 13):
					for x in range(-24, 25):
						if absf(x) / 24.0 + pow(absf(y) / 12.0, 2.0) <= 1.15:
							img.set_pixel(int(c.x) + x, int(c.y) + y, Color(0.05, 0.05, 0.08))
				_dot(c + Vector2(-10, -5), 2.5, Color(0.6, 0.65, 0.75))
			"revira":   # olho branco com a pupila lá em cima
				_dot(c, 18, ink)
				_dot(c, 15, Color(1, 1, 1))
				_dot(c + Vector2(0, -8), 7, ink)
			"choro":
				_line(c + Vector2(-14, 0), c + Vector2(14, 0), 3.0, ink)
				_line(c + Vector2(8, 3), c + Vector2(8, 34), 4.0, Color(0.35, 0.65, 1.0))
	if kind == "oculos":   # ponte dos óculos
		_line(EYE_POS[0] + Vector2(24, -4), EYE_POS[1] + Vector2(-24, -4), 2.5, Color(0.05, 0.05, 0.08))
	tex.set_image(img)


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
