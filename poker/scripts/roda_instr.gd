## Rodinha de instrumentos: fica num lugar só da mochila. Segure a tecla, aponte com o mouse e solte (ou clique).
extends Control

const Instr := preload("res://scripts/instrumentos.gd")
const LISTA := [["violao", "Violão"], ["keytar", "Keytar"], ["bateria", "Bateria eletrônica"], ["sax", "Saxofone"], ["flauta", "Flauta"], ["ocarina", "Ocarina"], ["escaleta", "Escaleta"]]
const RAIO := 150.0

signal escolheu(id: String)

var escolha := -1
var _vec := Vector2.ZERO
var _figs: Array[TextureRect] = []
var _nome: Label


static func tem(id: String) -> bool:
	return LISTA.any(func(e): return e[0] == id)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in LISTA.size():
		var a := -PI / 2 + TAU * i / LISTA.size()
		var t := TextureRect.new()
		t.texture = load("res://assets/icons/item_%s.png" % LISTA[i][0])
		t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		t.size = Vector2(88, 88)
		t.pivot_offset = t.size / 2
		t.position = Vector2(cos(a), sin(a)) * RAIO - t.size / 2
		add_child(t)
		_figs.append(t)
	_nome = Label.new()
	_nome.size = Vector2(170, 90)
	_nome.position = Vector2(-85, -45)
	_nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_nome.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_nome.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_nome.add_theme_font_size_override("font_size", 22)
	_nome.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_nome)
	_pinta()


## Fatias de anel: a escolhida acende.
func _draw() -> void:
	var n := LISTA.size()
	for i in n:
		var c := -PI / 2 + TAU * i / n
		var m := PI / n - 0.018
		var pts := PackedVector2Array()
		var fora := 208.0 if i == escolha else 202.0
		for q in 13:
			pts.append(Vector2.from_angle(c - m + 2.0 * m * q / 12) * fora)
		for q in 13:
			pts.append(Vector2.from_angle(c + m - 2.0 * m * q / 12) * 92.0)
		draw_colored_polygon(pts, Color(0.86, 0.22, 0.2, 0.92) if i == escolha else Color(0.06, 0.05, 0.07, 0.84))
	draw_circle(Vector2.ZERO, 86.0, Color(0.06, 0.05, 0.07, 0.9), true, -1.0, true)


func abre() -> void:
	_vec = Vector2.ZERO
	visible = true
	_pinta()


func fecha(pega := true) -> void:
	if not visible:
		return
	visible = false
	if pega and escolha != -1:
		escolheu.emit(str(LISTA[escolha][0]))


## Devolve se usou o evento. tecla = a que abriu a roda (soltou com um escolhido: pega).
func evento(e: InputEvent, tecla: int) -> bool:
	if not visible:
		return false
	if e is InputEventMouseMotion:
		_vec = (_vec + e.relative).limit_length(120.0)
		_pinta()
		return true
	if e is InputEventMouseButton and e.pressed:
		if e.button_index in [MOUSE_BUTTON_WHEEL_DOWN, MOUSE_BUTTON_WHEEL_UP]:
			var i := posmod((escolha if escolha != -1 else 0) + (1 if e.button_index == MOUSE_BUTTON_WHEEL_DOWN else -1), LISTA.size())
			_vec = Vector2.from_angle(-PI / 2 + TAU * i / LISTA.size()) * 90.0
			_pinta()
		else:
			fecha(e.button_index == MOUSE_BUTTON_LEFT)
		return true
	if e is InputEventKey:
		if e.keycode == tecla and not e.pressed:
			if escolha != -1:
				fecha()
		elif e.pressed and not e.echo and e.keycode in [tecla, KEY_ESCAPE]:
			fecha(false)
		elif not e.pressed:
			return false   # quem estava andando solta a tecla normalmente
		return true
	return false


func _pinta() -> void:
	escolha = -1
	var n := LISTA.size()
	if _vec.length() > 30.0:
		escolha = int(fposmod(_vec.angle() + PI / 2 + PI / n, TAU) / (TAU / n)) % n
	for i in n:
		_figs[i].scale = Vector2.ONE * (1.22 if i == escolha else 1.0)
	_nome.text = str(LISTA[escolha][1]) if escolha != -1 else "Instrumentos"
	_nome.modulate = Color.WHITE if escolha != -1 else Color(1, 1, 1, 0.5)
	queue_redraw()
