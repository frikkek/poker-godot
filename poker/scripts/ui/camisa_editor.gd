## Desenho da camisa: quadro de pontos com pincel, balde, borracha, espelho, carimbos e desfazer.
## Fica dentro da personalização; o boneco ao lado mostra o desenho na hora.
extends VBoxContainer

signal mudou(px: PackedByteArray, fim: bool)

const Roupas := preload("res://scripts/roupas.gd")
const N := Roupas.LADO
const VIEW := 336
const CARIMBOS := {
	"Coração": ["0110110", "1111111", "1111111", "0111110", "0011100", "0001000"],
	"Estrela": ["000010000", "000111000", "111111111", "011111110", "001111100", "011101110", "010000010"],
	"Espada": ["0001000", "0011100", "0111110", "1111111", "1111111", "0101010", "0011100"],
	"Ouro": ["0001000", "0011100", "0111110", "1111111", "0111110", "0011100", "0001000"],
	"Raio": ["0001110", "0011100", "0111000", "1111110", "0001100", "0011000", "0110000", "0100000"],
	"Sorriso": ["00111100", "01111110", "11011011", "11111111", "11011011", "11100111", "01111110", "00111100"],
	"Caveira": ["0111110", "1111111", "1001001", "1001001", "1110111", "0111110", "0101010"],
	"Pata": ["0110110", "0110110", "1000001", "1011101", "0111110", "0111110"]}

var px := PackedByteArray()
var fundo := Color(0.8, 0.8, 0.8)
var tinta := 4
var grosso := 2
var modo := "pincel"   # pincel, borracha, balde ou o nome de um carimbo
var espelho := false
var _tela: TextureRect
var _tex: ImageTexture
var _ultimo := Vector2i(-1, -1)
var _desfaz: Array[PackedByteArray] = []
var _refaz: Array[PackedByteArray] = []
var _botoes := {}
var _cores: Array[Button] = []


func _ready() -> void:
	if px.size() != N * N:
		px = PackedByteArray()
		px.resize(N * N)
	add_theme_constant_override("separation", 8)
	var linha := HBoxContainer.new()
	linha.add_theme_constant_override("separation", 14)
	add_child(linha)
	var quadro := Panel.new()
	quadro.custom_minimum_size = Vector2(VIEW, VIEW)
	var sb := StyleBoxFlat.new()
	sb.bg_color = fundo
	sb.set_corner_radius_all(12)
	quadro.add_theme_stylebox_override("panel", sb)
	linha.add_child(quadro)
	_tela = TextureRect.new()
	_tela.set_anchors_preset(Control.PRESET_FULL_RECT)
	_tela.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_tela.texture_filter = CanvasItem.TEXTURE_FILTER_NEAREST
	_tela.gui_input.connect(_mexeu)
	quadro.add_child(_tela)
	_mostra()

	var lado := VBoxContainer.new()
	lado.add_theme_constant_override("separation", 8)
	linha.add_child(lado)
	var g := GridContainer.new()
	g.columns = 5
	lado.add_child(g)
	for i in range(1, Roupas.TINTAS.size()):
		var b := Button.new()
		b.toggle_mode = true
		b.custom_minimum_size = Vector2(42, 34)
		for st in ["normal", "hover", "pressed"]:
			var s := StyleBoxFlat.new()
			s.bg_color = Roupas.TINTAS[i]
			s.set_corner_radius_all(7)
			s.set_border_width_all(4 if st == "pressed" else 1)
			s.border_color = Color(1, 0.85, 0.4) if st == "pressed" else Color(0, 0, 0, 0.6)
			b.add_theme_stylebox_override(st, s)
		var c := i
		b.pressed.connect(func():
			tinta = c
			if modo == "borracha":
				modo = "pincel"
			_acende())
		g.add_child(b)
		_cores.append(b)
	var f := HFlowContainer.new()
	f.custom_minimum_size = Vector2(240, 0)
	lado.add_child(f)
	for m in [["pincel", "Pincel"], ["balde", "Balde"], ["borracha", "Borracha"]]:
		_bt(f, m[1], m[0])
	var tam := HSlider.new()
	tam.min_value = 1
	tam.max_value = 6
	tam.value = grosso
	tam.custom_minimum_size = Vector2(230, 22)
	tam.tooltip_text = "Tamanho do pincel e dos carimbos"
	tam.value_changed.connect(func(v): grosso = int(v))
	lado.add_child(tam)
	var ca := HFlowContainer.new()
	ca.custom_minimum_size = Vector2(240, 0)
	lado.add_child(ca)
	for nome in CARIMBOS:
		_bt(ca, "", nome).icon = _icone(nome)
	var esp := CheckBox.new()
	esp.text = "Espelhar os dois lados"
	esp.toggled.connect(func(on): espelho = on)
	lado.add_child(esp)
	var ac := HBoxContainer.new()
	ac.add_theme_constant_override("separation", 6)
	add_child(ac)
	for a in [["Desfazer", desfazer], ["Refazer", refazer], ["Limpar", limpar]]:
		var b := Button.new()
		b.text = a[0]
		b.pressed.connect(a[1])
		ac.add_child(b)
	_acende()


func _icone(nome: String) -> Texture2D:
	var m: Array = CARIMBOS[nome]
	var img := Image.create_empty((m[0] as String).length(), m.size(), false, Image.FORMAT_RGBA8)
	for y in m.size():
		for x in (m[y] as String).length():
			if m[y][x] == "1":
				img.set_pixel(x, y, Color.WHITE)
	img.resize(img.get_width() * 3, img.get_height() * 3, Image.INTERPOLATE_NEAREST)
	return ImageTexture.create_from_image(img)


func _bt(p: Control, texto: String, m: String) -> Button:
	var b := Button.new()
	b.text = texto
	b.tooltip_text = m.capitalize()
	b.toggle_mode = true
	b.add_theme_font_size_override("font_size", 15)
	b.pressed.connect(func():
		modo = m
		_acende())
	p.add_child(b)
	_botoes[m] = b
	return b


func _acende() -> void:
	for m in _botoes:
		_botoes[m].button_pressed = m == modo
		_botoes[m].modulate = Color.WHITE if m == modo else Color(0.62, 0.62, 0.66)
	for i in _cores.size():
		_cores[i].button_pressed = i + 1 == tinta


func _mostra() -> void:
	var img := Roupas.imagem_desenho(px).get_region(Rect2i(1, 1, N, N))
	_tex = ImageTexture.create_from_image(img)
	_tela.texture = _tex


func _guarda() -> void:
	_desfaz.append(px.duplicate())
	if _desfaz.size() > 50:
		_desfaz.pop_front()
	_refaz.clear()


func desfazer() -> void:
	if not _desfaz.is_empty():
		_refaz.append(px)
		px = _desfaz.pop_back()
		_pronto()


func refazer() -> void:
	if not _refaz.is_empty():
		_desfaz.append(px)
		px = _refaz.pop_back()
		_pronto()


func limpar() -> void:
	_guarda()
	px.fill(0)
	_pronto()


func _pronto() -> void:
	_mostra()
	mudou.emit(px, true)


func _unhandled_key_input(event: InputEvent) -> void:
	var k := event as InputEventKey
	if k == null or not k.pressed or not k.ctrl_pressed or not is_visible_in_tree():
		return
	if k.keycode == KEY_Z:
		desfazer()
	elif k.keycode == KEY_Y:
		refazer()
	else:
		return
	get_viewport().set_input_as_handled()


func _mexeu(event: InputEvent) -> void:
	var mb := event as InputEventMouseButton
	if mb != null and mb.button_index == MOUSE_BUTTON_LEFT:
		if mb.pressed:
			_guarda()
			_ultimo = _ponto(mb.position)
			if modo == "balde":
				_balde(_ultimo)
				_ultimo = Vector2i(-1, -1)
				_pronto()
			elif CARIMBOS.has(modo):
				_carimba(_ultimo)
				_ultimo = Vector2i(-1, -1)
				_pronto()
			else:
				risca(_ultimo, _ultimo)
		elif _ultimo.x >= 0:
			_ultimo = Vector2i(-1, -1)
			_pronto()
	elif event is InputEventMouseMotion and _ultimo.x >= 0:
		var q := _ponto((event as InputEventMouseMotion).position)
		risca(_ultimo, q)
		_ultimo = q


func _ponto(p: Vector2) -> Vector2i:
	return Vector2i((p * N / _tela.size).floor()).clamp(Vector2i.ZERO, Vector2i(N - 1, N - 1))


func risca(a: Vector2i, b: Vector2i) -> void:
	var passos := maxi(1, int(Vector2(a).distance_to(b)))
	var c := 0 if modo == "borracha" else tinta
	for k in passos + 1:
		var q := Vector2(a).lerp(Vector2(b), float(k) / passos)
		var r := grosso / 2.0
		for y in range(floori(q.y - r + 0.5), ceili(q.y + r + 0.5)):
			for x in range(floori(q.x - r + 0.5), ceili(q.x + r + 0.5)):
				if grosso < 3 or Vector2(x, y).distance_to(q) <= r:
					_pinta(x, y, c)
	_mostra()
	mudou.emit(px, false)


func _pinta(x: int, y: int, c: int) -> void:
	if x >= 0 and y >= 0 and x < N and y < N:
		px[y * N + x] = c
		if espelho:
			px[y * N + N - 1 - x] = c


func _carimba(p: Vector2i) -> void:
	var m: Array = CARIMBOS[modo]
	var w := (m[0] as String).length()
	for y in m.size() * grosso:
		for x in w * grosso:
			if m[y / grosso][x / grosso] == "1":
				_pinta(p.x + x - w * grosso / 2, p.y + y - m.size() * grosso / 2, tinta)


func _balde(p: Vector2i) -> void:
	var de := px[p.y * N + p.x]
	if de == tinta:
		return
	var fila: Array[Vector2i] = [p]
	while not fila.is_empty():
		var q: Vector2i = fila.pop_back()
		if q.x < 0 or q.y < 0 or q.x >= N or q.y >= N or px[q.y * N + q.x] != de:
			continue
		px[q.y * N + q.x] = tinta
		for d in [Vector2i.LEFT, Vector2i.RIGHT, Vector2i.UP, Vector2i.DOWN]:
			fila.append(q + d)
