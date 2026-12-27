## Falar com um bicho sem microfone: tecla F olhando para ele abre os pedidos (os mesmos que ele entende por voz).
extends PanelContainer
const Teclas := preload("res://scripts/teclas.gd")

const UITema := preload("res://scripts/ui/ui_theme.gd")
const LISTA := [["Me segue", "segue", "sneaker"], ["Fica parado", "fica", "hand"], ["Vem cá", "vem", "user-circle"], ["Senta aí", "senta", "house"], ["Dança", "danca", "music-notes"],
	["Toca piano", "toca", "music-notes"], ["Pode ir", "solta", "sign-out"], ["Conta uma piada", "piada", "smiley"], ["Quem é você?", "quem", "chat-circle"]]
var salao: Node3D
var bicho: Node3D
var _nome: Label


func monta(l: Node3D) -> void:
	salao = l
	visible = false
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	add_child(v)
	_nome = Label.new()
	_nome.add_theme_font_size_override("font_size", 24)
	_nome.add_theme_color_override("font_color", UITema.GOLD)
	_nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_nome)
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 8)
	g.add_theme_constant_override("v_separation", 8)
	v.add_child(g)
	for i in LISTA.size():
		var b := UITema.botao("%d  %s" % [i + 1, LISTA[i][0]], LISTA[i][2], UITema.BLUE if i < 7 else Color(0.36, 0.34, 0.39), 16)
		b.custom_minimum_size = Vector2(196, 42)
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(escolhe.bind(i))
		g.add_child(b)
	var d := Label.new()
	d.text = "Com o microfone ligado é só falar: “%s, me segue!”, “todo mundo, fica parado!”"
	d.name = "Dica"
	d.add_theme_font_size_override("font_size", 14)
	d.add_theme_color_override("font_color", UITema.MUTED)
	d.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(d)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BEGIN
	set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	position.y -= 130


func abre(n: Node3D) -> void:
	bicho = n
	var nome: String = str(preload("res://scripts/characters.gd").by_id(n.look).get("name", "Bicho"))
	_nome.text = nome
	(find_child("Dica", true, false) as Label).text = "Com o microfone ligado é só falar: “%s, me segue!” ou “todo mundo, fica parado!”" % nome.split(" ")[-1]
	visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func fecha() -> void:
	visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func escolhe(i: int) -> void:
	fecha()
	if is_instance_valid(bicho):
		salao.pede(bicho, LISTA[i][1])


## Teclas com o painel aberto. Devolve true se era com ele.
func tecla(e: InputEvent) -> bool:
	if not visible:
		return false
	if e is InputEventKey and e.pressed and not e.echo:
		if Teclas.de(e) in [KEY_ESCAPE, KEY_F]:
			fecha()
		elif e.keycode >= KEY_1 and e.keycode < KEY_1 + LISTA.size():
			escolhe(e.keycode - KEY_1)
	return true
