## "Ir para..." (tecla M): escolhe uma sala e já aparece nela. Serve para achar o jogo sem andar a casa toda.
extends PanelContainer

const UITema := preload("res://scripts/ui/ui_theme.gd")
const Salas := preload("res://scripts/casa_jogos.gd")
const JOGOS := [["Poker", "poker", "spade"], ["Dominó", "domino", "dice-five"], ["Blackjack", "blackjack", "club"], ["Roleta", "roulette", "record"], ["Cartada Maluca", "cartada", "cards"], ["Sinuca", "sinuca", "number-circle-eight"], ["Pavio Curto", "pavio", "target"]]
## nome, ícone, onde (x, z), giro em graus (0 = olhando para o fundo)
const LUGARES := [["Salão", "house", Vector2(0, 2.8), 0.0], ["Quintal", "globe-hemisphere-west", Vector2(-19.6, -10), 90.0], ["Sala de música", "music-notes", Vector2(13.4, 3.6), -90.0],
	["Cozinha", "beer-stein", Vector2(22.2, 1.6), -120.0], ["Faroeste", "target", Vector2(-6, 10.4), 180.0], ["Porão da roleta-russa", "eye", Vector2(7.5, 9.9), 180.0]]
var salao: Node3D


func monta(l: Node3D) -> void:
	salao = l
	visible = false
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 10)
	add_child(v)
	_titulo(v, "Ir para...", 28, UITema.GOLD)
	_titulo(v, "Salas de jogos", 16, UITema.MUTED)
	v.add_child(_grade(JOGOS.map(func(j): return [j[0], j[2], UITema.RED, func(): vai_jogo(j[1])])))
	_titulo(v, "A casa", 16, UITema.MUTED)
	v.add_child(_grade(LUGARES.map(func(q): return [q[0], q[1], UITema.BLUE, func(): vai(Vector3(q[2].x, 0.05, q[2].y), deg_to_rad(q[3]))])))
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)


func _titulo(pai: Control, t: String, tam: int, c: Color) -> void:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", c)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	pai.add_child(l)


func _grade(itens: Array) -> GridContainer:
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 10)
	g.add_theme_constant_override("v_separation", 10)
	for i in itens:
		var b := UITema.botao(i[0], i[1], i[2], 17)
		b.custom_minimum_size = Vector2(218, 46)
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(i[3])
		g.add_child(b)
	return g


func abre() -> void:
	visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func fecha() -> void:
	visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func vai_jogo(j: String) -> void:
	vai(Salas.chegada(j), 0.0)


func vai(em: Vector3, giro: float) -> void:
	fecha()
	if salao.stunned or salao.my_seat.has("russa"):
		Net.toast("Agora não dá: termine o que está fazendo.", 2.0)
		return
	if not salao.my_seat.is_empty():
		salao._stand_up()
	salao.toon.stop_emote()
	salao.player.position = em + Vector3(randf_range(-0.4, 0.4), 0, randf_range(-0.2, 0.2))
	salao.player.velocity = Vector3.ZERO
	salao.yaw = giro
	salao.pitch = -0.1
