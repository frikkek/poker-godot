## Mochila (Tab): guarda e tira o que fica na barra de baixo e arruma em que número cada coisa mora.
## Arrastar troca de lugar; clique segura na mão; botão direito guarda ou tira; número em cima de uma coisa põe naquele número.
## Cada coisa existe uma vez só: ou está num número da barra, ou dentro da mochila. O arranjo fica salvo (Settings.barra e Settings.bolsa).
extends Control

const Tema := preload("res://scripts/ui/ui_theme.gd")
const Sfx := preload("res://scripts/sfx.gd")
const N_BARRA := 8
const N_BOLSA := 15
const TAM := Vector2(520, 486)
const COURO := Color(0.74, 0.36, 0.17)
const ESCURO := Color(0.2, 0.09, 0.06)
const LINHA := Color(1.0, 0.82, 0.5, 0.75)

const SOLTOS := ["fita", "livro", "controle"]   # só entram quando você pega um

signal pegou(id: String)
signal arrumou

var itens := {}                 # id → [nome, explicação, figura]
var barra: Array = []           # o que mora em cada número ("-" = vazio, "" = mãos livres)
var bolsa: Array = []
var vagas: Array = []           # as vagas de dentro
var numeros: Array = []         # as vagas da barra
var sobre: Vaga
var na_mao := ""
var _nome: Label
var _desc: Label
var _som: AudioStreamPlayer
var _tw: Tween


## Um lugar para uma coisa. Serve na mochila e na barra.
class Vaga extends Control:
	var dona: Control
	var lista: Array
	var i := 0
	var numero := 0             # 1 a 8 na barra

	func id() -> String:
		return str(lista[i])

	func _ready() -> void:
		mouse_entered.connect(func(): dona.aponta(self))
		mouse_exited.connect(func(): dona.aponta(null, self))

	func _draw() -> void:
		var on: bool = numero > 0 and dona.segurando(id())
		var perto: bool = dona.visible and dona.sobre == self
		var s := StyleBoxFlat.new()
		s.set_corner_radius_all(12)
		s.set_border_width_all(2)
		if numero > 0:
			s.bg_color = Color(0.42, 0.24, 0.08, 0.9) if on else Color(0.05, 0.04, 0.05, 0.6)
			s.border_color = Tema.GOLD if on or perto else Color(1, 1, 1, 0.22)
		else:
			s.bg_color = Color(0.34, 0.17, 0.11) if perto else Color(0.27, 0.13, 0.085)
			s.border_color = Tema.GOLD if perto else Color(0.13, 0.055, 0.035)
			s.border_width_top = 4
		draw_style_box(s, Rect2(Vector2.ZERO, size))
		var d: Array = dona.itens.get(id(), [])
		if not d.is_empty() and d[2] != null:
			var folga := 5.0 if perto else 8.0
			var t: Texture2D = d[2]
			var e := minf((size.x - folga * 2) / t.get_width(), (size.y - folga * 2) / t.get_height())
			var q := t.get_size() * e
			draw_texture_rect(t, Rect2((size - q) / 2, q), false)
		if numero > 0:
			var f: Font = dona._fonte
			draw_string_outline(f, Vector2(size.x - 18, size.y - 6), str(numero), HORIZONTAL_ALIGNMENT_RIGHT, 12, 13, 5, Color(0, 0, 0, 0.8))
			draw_string(f, Vector2(size.x - 18, size.y - 6), str(numero), HORIZONTAL_ALIGNMENT_RIGHT, 12, 13, Tema.GOLD if on else Color(1, 1, 1, 0.7))

	func _get_drag_data(_p: Vector2) -> Variant:
		if id() == "-" or not dona.visible:
			return null
		var t := TextureRect.new()
		t.texture = dona.itens[id()][2]
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.size = Vector2(72, 72)
		t.position = -t.size / 2
		var c := Control.new()
		c.add_child(t)
		set_drag_preview(c)
		dona.toca("carta", -8.0)
		return self

	func _can_drop_data(_p: Vector2, d: Variant) -> bool:
		return d is Vaga

	func _drop_data(_p: Vector2, d: Variant) -> void:
		dona.troca(d, self)

	func _gui_input(e: InputEvent) -> void:
		if not (e is InputEventMouseButton) or id() == "-":
			return
		if e.button_index == MOUSE_BUTTON_LEFT and not e.pressed and Rect2(Vector2.ZERO, size).has_point(e.position) and not get_viewport().gui_is_dragging():
			dona.usa(id())
		elif e.button_index == MOUSE_BUTTON_RIGHT and e.pressed:
			dona.passa_lado(self)


var _fonte: Font


func monta(cat: Dictionary, onde_barra: HBoxContainer) -> void:
	itens = cat
	_fonte = Tema.body_font()
	barra = Settings.barra
	bolsa = Settings.bolsa
	confere()
	set_anchors_preset(Control.PRESET_CENTER)
	size = TAM
	custom_minimum_size = TAM
	offset_left = -TAM.x / 2
	offset_right = TAM.x / 2
	offset_top = -TAM.y / 2 - 34
	offset_bottom = TAM.y / 2 - 34
	pivot_offset = TAM * Vector2(0.5, 0.8)
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	_som = AudioStreamPlayer.new()
	_som.bus = "SFX"
	add_child(_som)
	var t := Label.new()
	t.text = "Mochila"
	t.add_theme_font_override("font", Tema.title_font())
	t.add_theme_font_size_override("font_size", 30)
	t.add_theme_color_override("font_color", Color(1, 0.93, 0.78))
	t.add_theme_color_override("font_outline_color", Color(0.3, 0.12, 0.05))
	t.add_theme_constant_override("outline_size", 9)
	t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	t.position = Vector2(150, 40)
	t.size = Vector2(220, 40)
	add_child(t)
	var g := GridContainer.new()
	g.columns = 5
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 8)
	g.position = Vector2(56, 112)
	add_child(g)
	for i in N_BOLSA:
		var v := Vaga.new()
		v.dona = self
		v.lista = bolsa
		v.i = i
		v.custom_minimum_size = Vector2(75, 68)
		g.add_child(v)
		vagas.append(v)
	for i in N_BARRA:
		var v := Vaga.new()
		v.dona = self
		v.lista = barra
		v.i = i
		v.numero = i + 1
		v.custom_minimum_size = Vector2(62, 54)
		v.mouse_filter = Control.MOUSE_FILTER_IGNORE
		onde_barra.add_child(v)
		numeros.append(v)
	_nome = Label.new()
	_nome.add_theme_font_override("font", Tema.title_font())
	_nome.add_theme_font_size_override("font_size", 19)
	_nome.add_theme_color_override("font_color", Color(1, 0.88, 0.55))
	_desc = Label.new()
	_desc.add_theme_font_override("font", _fonte)
	_desc.add_theme_font_size_override("font_size", 14)
	_desc.add_theme_color_override("font_color", Color(1, 0.95, 0.88))
	_desc.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	for l in [_nome, _desc]:
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.position = Vector2(70, 378 if l == _nome else 403)
		l.size = Vector2(380, 24 if l == _nome else 48)
		add_child(l)
	aponta(null)
	_pinta()


## Tudo existe uma vez só. Coisa nova do jogo entra na primeira vaga; o que não existe mais sai.
func confere() -> void:
	barra.resize(N_BARRA)
	bolsa.resize(N_BOLSA)
	var vi := {}
	for l: Array in [barra, bolsa]:
		for i in l.size():
			var id: String = str(l[i]) if l[i] != null else "-"
			if id != "-" and (not itens.has(id) or vi.has(id) or id in SOLTOS):
				id = "-"
			vi[id] = true
			l[i] = id
	for id: String in itens:
		if not vi.has(id) and not id in SOLTOS:
			poe(id)


func poe(id: String) -> void:
	if id in barra or id in bolsa:
		return
	for l: Array in [bolsa, barra]:
		var k := l.find("-")
		if k != -1:
			l[k] = id
			break
	_pinta()


func tira(id: String) -> void:
	for l: Array in [barra, bolsa]:
		var k := l.find(id)
		if k != -1:
			l[k] = "-"
	_pinta()


func troca(a: Vaga, b: Vaga) -> void:
	var x := a.id()
	a.lista[a.i] = b.id()
	b.lista[b.i] = x
	toca("guardar", -8.0)
	_mudou()


## Botão direito: da barra para a mochila e da mochila para a barra.
func passa_lado(v: Vaga) -> void:
	var l: Array = vagas if v.numero > 0 else numeros
	for q: Vaga in l:
		if q.id() == "-":
			troca(v, q)
			return
	Net.toast("Não cabe mais nada na barra. Arraste para trocar." if v.numero == 0 else "A mochila está cheia.", 2.0)


func _mudou() -> void:
	Settings.save_settings()
	_pinta()
	aponta(sobre)
	arrumou.emit()


func usa(id: String) -> void:
	alterna(false)
	pegou.emit(id)


## Tecla com a mochila aberta: número em cima de uma coisa = mora ali. Devolve se usou.
func tecla(k: int) -> bool:
	if k in [KEY_TAB, KEY_I, KEY_ESCAPE]:
		alterna(false)
		return true
	if k >= KEY_1 and k < KEY_1 + N_BARRA and sobre != null and sobre.id() != "-" and sobre != numeros[k - KEY_1]:
		troca(sobre, numeros[k - KEY_1])
		return true
	return false


func alterna(on: bool) -> void:
	if on == visible:
		return
	visible = on
	sobre = null
	aponta(null)
	for v: Vaga in numeros:
		v.mouse_filter = Control.MOUSE_FILTER_STOP if on else Control.MOUSE_FILTER_IGNORE
	_pinta()
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE if on else Input.MOUSE_MODE_CAPTURED
	toca("sacar" if on else "guardar", -9.0)
	if on:
		scale = Vector2(0.7, 0.55)
		rotation = -0.05
		if _tw != null:
			_tw.kill()
		_tw = create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		_tw.tween_property(self, "scale", Vector2.ONE, 0.22)
		_tw.parallel().tween_property(self, "rotation", 0.0, 0.25)


func toca(nome: String, db := -6.0) -> void:
	if _som.is_inside_tree():
		_som.stream = Sfx.get_sound(nome)
		_som.volume_db = db
		_som.play()


func aponta(v: Vaga, saiu: Vaga = null) -> void:
	if saiu != null and saiu != sobre:
		return
	sobre = v
	var d: Array = itens.get(v.id(), []) if v != null else []
	_nome.text = d[0] if not d.is_empty() else "Arraste para arrumar"
	_desc.text = d[1] if not d.is_empty() else "Clique: segurar na mão   ·   Botão direito: guardar ou tirar\nAponte e aperte de 1 a 8: escolher o número"
	_pinta()


func segurando(id: String) -> bool:
	return id == na_mao or id == "instrumentos" and not na_mao in barra and preload("res://scripts/roda_instr.gd").tem(na_mao)


func _pinta() -> void:
	var ultimo := 0
	for i in barra.size():
		if barra[i] != "-":
			ultimo = i
	for v: Vaga in numeros:
		v.visible = visible or v.i <= ultimo
		v.queue_redraw()
	for v: Vaga in vagas:
		v.queue_redraw()


# ---------------------------------------------------------------- o desenho da mochila

func _peca(r: Rect2, raio: int, cor: Color, borda := Color(0.24, 0.1, 0.05), grossa := 4) -> void:
	var s := StyleBoxFlat.new()
	s.bg_color = cor
	s.border_color = borda
	s.set_border_width_all(grossa)
	s.set_corner_radius_all(raio)
	s.corner_detail = 12
	draw_style_box(s, r)


## Costura tracejada acompanhando a borda.
func _costura(r: Rect2, raio: float) -> void:
	var p := PackedVector2Array()
	for q in [[r.end.x - raio, r.position.y + raio, -90], [r.end.x - raio, r.end.y - raio, 0], [r.position.x + raio, r.end.y - raio, 90], [r.position.x + raio, r.position.y + raio, 180]]:
		for k in 9:
			p.append(Vector2(q[0], q[1]) + Vector2.from_angle(deg_to_rad(q[2] + k * 11.25)) * raio)
	p.append(p[0])
	var anda := 0.0
	for k in p.size() - 1:
		var a := p[k]
		var d := p[k + 1] - a
		var n := d.length()
		var t := 0.0
		while t < n:
			var fase := fmod(anda, 13.0)
			var passo := minf((8.0 if fase < 8.0 else 13.0) - fase + 0.001, n - t)
			if fase < 8.0:
				draw_line(a + d / n * t, a + d / n * (t + passo), LINHA, 2.0, true)
			t += passo
			anda += passo


func _draw() -> void:
	var claro := COURO.lightened(0.1)
	var fundo := COURO.darkened(0.25)
	draw_arc(Vector2(260, 30), 44, PI, TAU, 32, Color(0.24, 0.1, 0.05), 20.0, true)   # alça
	draw_arc(Vector2(260, 30), 44, PI, TAU, 32, fundo, 12.0, true)
	for x in [0.0, 462.0]:                                                               # bolsos dos lados
		_peca(Rect2(x, 236, 58, 176), 20, fundo)
		_peca(Rect2(x, 228, 58, 44), 14, COURO)
	_peca(Rect2(24, 18, 472, 462), 58, COURO)
	_peca(Rect2(42, 88, 436, 268), 22, ESCURO, Color(0.13, 0.05, 0.03), 5)               # por dentro
	_peca(Rect2(24, 18, 472, 78), 40, claro)                                             # aba aberta em cima
	_costura(Rect2(35, 28, 450, 57), 29)
	_peca(Rect2(48, 366, 424, 98), 26, claro)                                            # bolso da frente
	_costura(Rect2(57, 375, 406, 80), 18)
	for x in [84.0, 404.0]:                                                              # tiras com fivela
		_peca(Rect2(x, 34, 32, 72), 8, fundo, Color(0.24, 0.1, 0.05), 3)
		var s := StyleBoxFlat.new()
		s.draw_center = false
		s.border_color = Color(0.95, 0.77, 0.36)
		s.set_border_width_all(4)
		s.set_corner_radius_all(6)
		draw_style_box(s, Rect2(x - 5, 66, 42, 28))
		draw_line(Vector2(x + 16, 68), Vector2(x + 16, 90), Color(1, 0.88, 0.55), 4.0)
