## Mapa da casa (tecla M): a casa vista de cima, com um botão em cada jogo e em cada sala, e a cabecinha de quem está na casa.
## Clicar num botão leva até lá. A foto é assets/mapa_casa.jpg: refazer com tests/mapa_foto.tscn sempre que a casa mudar.
extends PanelContainer

const UITema := preload("res://scripts/ui/ui_theme.gd")
const Salas := preload("res://scripts/casa_jogos.gd")
const JOGOS := [["Poker", "poker", "spade"], ["Dominó", "domino", "dice-five"], ["Blackjack", "blackjack", "club"], ["Roleta", "roulette", "record"], ["Cartada Maluca", "cartada", "cards"], ["Sinuca", "sinuca", "number-circle-eight"], ["Donos da Praça", "donos", "house"], ["Pavio Curto", "pavio", "target"], ["Mata-mata", "arena", "skull"]]
## nome, ícone, onde (x, z), giro em graus (0 = olhando para o fundo)
const LUGARES := [["Salão", "house", Vector2(0, 2.8), 0.0], ["Praça da Sorte", "poker-chip", Vector2(0, -14.2), 0.0], ["Quintal", "globe-hemisphere-west", Vector2(-27.5, -4.6), 0.0], ["Sala de música", "music-notes", Vector2(13.4, 3.6), -90.0],
	["Cozinha", "beer-stein", Vector2(22.2, 1.6), -120.0], ["Faroeste", "target", Vector2(-6, 10.4), 180.0], ["Porão da roleta-russa", "eye", Vector2(7.5, 9.9), 180.0],
	["Toca do Grave", "music-notes", Vector2(17.2, 13.6), -90.0]]
const AREA := Rect2(-39, -42, 69, 64)   # pedaço do mundo que aparece no mapa (x, z)
var salao: Node3D
var _foto: TextureRect
var _gente: Control
var _caras := {}                 # quem → retrato
var _t := 0.0


func monta(l: Node3D) -> void:
	salao = l
	visible = false
	_foto = TextureRect.new()
	_foto.texture = load("res://assets/mapa_casa.jpg")
	_foto.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_foto.custom_minimum_size = AREA.size * 10.4
	_foto.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	add_child(_foto)
	_gente = Control.new()
	_gente.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_gente.set_anchors_preset(Control.PRESET_FULL_RECT)
	_gente.draw.connect(_desenha)
	for j in JOGOS:
		var m: Vector3 = Salas.mesa(j[1])
		_alfinete(j[0], j[2], UITema.RED, Vector2(m.x, m.z), vai_jogo.bind(j[1]))
	for q in LUGARES:
		_alfinete(q[0], q[1], UITema.BLUE, q[2], vai.bind(Vector3(q[2].x, 0.05, q[2].y), deg_to_rad(q[3])))
	_foto.add_child(_gente)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)


func _no_mapa(p: Vector2) -> Vector2:
	return (p - AREA.position) / AREA.size * _foto.custom_minimum_size


## Botão redondo no lugar; o nome só aparece ao parar o mouse.
func _alfinete(nome: String, icone: String, cor: Color, onde: Vector2, faz: Callable) -> void:
	var b := UITema.botao("", icone, cor, 20)
	b.expand_icon = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	for e in [["normal", 0.0], ["hover", 0.25], ["pressed", -0.2]]:
		var f := StyleBoxFlat.new()
		f.bg_color = cor.lightened(e[1]) if e[1] >= 0.0 else cor.darkened(-e[1])
		f.border_color = Color(1, 0.95, 0.85)
		f.set_border_width_all(2)
		f.set_corner_radius_all(21)
		f.set_content_margin_all(8)
		f.shadow_color = Color(0, 0, 0, 0.5)
		f.shadow_size = 4
		b.add_theme_stylebox_override(e[0], f)
	b.focus_mode = Control.FOCUS_NONE
	b.size = Vector2(38, 38)
	b.custom_minimum_size = b.size
	b.pivot_offset = b.size / 2
	b.position = _no_mapa(onde) - b.size / 2
	b.pressed.connect(faz)
	_foto.add_child(b)
	b.tooltip_text = nome


func abre() -> void:
	visible = true
	_t = 0.0
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func fecha() -> void:
	visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## Amigos e bichos: o retrato de cada um andando pelo mapa.
func _process(delta: float) -> void:
	if not visible:
		return
	_t -= delta
	if _t > 0.0:
		return
	_t = 0.1
	var vivos := {}
	for id in salao.remotes:
		var q: Dictionary = salao.remotes[id]
		vivos["p%s" % id] = [q.node.global_position, q.toon, 40]
	for n in salao.npcs:
		vivos["b%d" % n.get_instance_id()] = [n.global_position, n.toon, 32]
	for k in _caras.keys():
		if not vivos.has(k):
			_caras[k].queue_free()
			_caras.erase(k)
	for k in vivos:
		var v: Array = vivos[k]
		if not _caras.has(k):
			var c := TextureRect.new()
			var foto := "res://assets/icons/cabeca_%s.png" % _visual(v[1])
			c.texture = load(foto if ResourceLoader.exists(foto) else "res://assets/icons/cabeca_human.png")
			c.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			c.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
			c.mouse_filter = Control.MOUSE_FILTER_IGNORE
			c.size = Vector2.ONE * float(v[2])
			_gente.add_child(c)
			_caras[k] = c
		_caras[k].position = _no_mapa(Vector2(v[0].x, v[0].z)) - Vector2.ONE * float(v[2]) / 2.0
	_gente.queue_redraw()


func _visual(t: Node3D) -> String:
	return str(t.look.get("id", "human"))


## A seta dourada é você.
func _desenha() -> void:
	var p := _no_mapa(Vector2(salao.player.global_position.x, salao.player.global_position.z))
	var u := Vector2(-sin(salao.yaw), -cos(salao.yaw))
	var l := Vector2(-u.y, u.x)
	var seta := PackedVector2Array([p + u * 17, p - u * 11 + l * 11, p - u * 5, p - u * 11 - l * 11])
	_gente.draw_circle(p, 20, Color(UITema.GOLD, 0.25))
	_gente.draw_colored_polygon(seta, UITema.GOLD)
	_gente.draw_polyline(seta + PackedVector2Array([seta[0]]), Color.BLACK, 2.0, true)


func vai_jogo(j: String) -> void:
	vai(Salas.chegada(j), Salas.giro(j))


func vai(em: Vector3, giro: float) -> void:
	fecha()
	if salao.stunned or salao.my_seat.has("russa"):
		Net.toast("Agora não dá: termine o que está fazendo.", 2.0)
		return
	if not salao.my_seat.is_empty():
		salao._stand_up()
	salao.toon.stop_emote()
	em.y = preload("res://scripts/casa.gd").chao(em) + 0.05
	salao.player.position = em + Vector3(randf_range(-0.4, 0.4), 0, randf_range(-0.2, 0.2))
	salao.player.velocity = Vector3.ZERO
	salao.yaw = giro
	salao.pitch = -0.1
