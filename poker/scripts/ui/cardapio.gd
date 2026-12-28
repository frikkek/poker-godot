## Cardápio do restaurante: doze cartõezinhos com a foto de cada coisa. Clicar (ou 1 a 9) faz o pedido.
extends PanelContainer

const UITema := preload("res://scripts/ui/ui_theme.gd")
const Teclas := preload("res://scripts/teclas.gd")
const Coisas := preload("res://scripts/coisas.gd")
var garcons: Node3D


func monta(g: Node3D) -> void:
	garcons = g
	visible = false
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 12)
	add_child(v)
	var topo := HBoxContainer.new()
	v.add_child(topo)
	var t := Label.new()
	t.text = "Cardápio"
	t.add_theme_font_override("font", UITema.title_font())
	t.add_theme_font_size_override("font_size", 28)
	t.add_theme_color_override("font_color", UITema.GOLD)
	t.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	topo.add_child(t)
	topo.add_child(UITema.botao_icone("x", "Fechar", fecha))
	var grade := GridContainer.new()
	grade.columns = 6
	grade.add_theme_constant_override("h_separation", 10)
	grade.add_theme_constant_override("v_separation", 10)
	v.add_child(grade)
	for k in garcons.MENU.size():
		grade.add_child(_cartao(k))
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	grow_horizontal = Control.GROW_DIRECTION_BOTH
	grow_vertical = Control.GROW_DIRECTION_BOTH


func _cartao(k: int) -> Button:
	var b := UITema.botao("", "", UITema.BTN, 15)
	b.icon = null
	b.focus_mode = Control.FOCUS_NONE
	b.custom_minimum_size = Vector2(132, 150)
	b.pressed.connect(pede.bind(k))
	var v := VBoxContainer.new()
	v.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, 8)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	b.add_child(v)
	var f := TextureRect.new()
	f.texture = _foto(garcons.MENU[k])
	f.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	f.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	f.size_flags_vertical = Control.SIZE_EXPAND_FILL
	f.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(f)
	var l := Label.new()
	l.text = Coisas.TIPOS[garcons.MENU[k]][0]
	l.add_theme_font_size_override("font_size", 15)
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(l)
	return b


## Foto do próprio modelo, tirada uma vez.
func _foto(tipo: String) -> Texture2D:
	var vp := SubViewport.new()
	vp.size = Vector2i(220, 200)
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(vp)
	var e := WorldEnvironment.new()
	e.environment = Environment.new()
	e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.environment.ambient_light_color = Color(0.85, 0.8, 0.78)
	e.environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	vp.add_child(e)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-42, 38, 0)
	sol.light_energy = 1.3
	vp.add_child(sol)
	var n: Node3D = Coisas.modelo(tipo)
	vp.add_child(n)
	var cx := AABB()
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		var a := mi.transform * mi.get_aabb()
		cx = a if cx.size == Vector3.ZERO else cx.merge(a)
	n.rotation = Vector3(0, -0.5, 0)
	var c := Camera3D.new()
	c.projection = Camera3D.PROJECTION_ORTHOGONAL
	c.size = cx.size.length() * 0.98
	vp.add_child(c)
	c.position = n.basis * cx.get_center() + Vector3(0, 0.22, 0.42)
	c.look_at(n.basis * cx.get_center())
	return vp.get_texture()


func abre() -> void:
	visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE


func fecha() -> void:
	visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func pede(k: int) -> void:
	fecha()
	garcons.pede(k)


## Teclas com o cardápio aberto. Devolve true se era com ele.
func tecla(e: InputEvent) -> bool:
	if not visible:
		return false
	if e is InputEventKey and e.pressed and not e.echo:
		if Teclas.de(e) in [KEY_ESCAPE, KEY_F]:
			fecha()
		elif e.keycode >= KEY_1 and e.keycode <= KEY_9:
			pede(e.keycode - KEY_1)
	return true
