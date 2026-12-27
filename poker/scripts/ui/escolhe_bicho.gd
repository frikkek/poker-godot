## Quadro para escolher qual bicho vai sentar na mesa (ou sortear um). Os retratos saem de tests/retratos_bichos.tscn.
extends RefCounted

const Chars := preload("res://scripts/characters.gd")
const Hud := preload("res://scripts/ui/hud.gd")
const UITheme := preload("res://scripts/ui/ui_theme.gd")


## sentados() devolve os visuais de quem já está na mesa; fora = quem não pode (o dealer); chamar() senta o escolhido.
static func abre(layer: CanvasLayer, sentados: Callable, fora: Array, chamar: Callable) -> void:
	var velho := layer.get_node_or_null("EscolheBicho")
	if velho != null:
		velho.free()
		return
	var fundo := ColorRect.new()   # clicar fora fecha
	fundo.name = "EscolheBicho"
	fundo.color = Color(0, 0, 0, 0.45)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	layer.add_child(fundo)
	fundo.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed:
			fundo.queue_free())
	var meio := CenterContainer.new()
	meio.set_anchors_preset(Control.PRESET_FULL_RECT)
	meio.mouse_filter = Control.MOUSE_FILTER_IGNORE
	fundo.add_child(meio)
	var painel := PanelContainer.new()
	var sb := Hud.caixa(Color(0.07, 0.055, 0.07, 0.98), 18, 22, 16)
	sb.border_color = UITheme.GOLD.darkened(0.3)
	sb.set_border_width_all(2)
	painel.add_theme_stylebox_override("panel", sb)
	meio.add_child(painel)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 12)
	painel.add_child(col)
	var topo := HBoxContainer.new()
	topo.add_theme_constant_override("separation", 10)
	col.add_child(topo)
	var tit := Hud.texto("Quem você quer chamar?", 24, UITheme.GOLD, true)
	tit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	topo.add_child(tit)
	var vai := func(id: String):
		fundo.queue_free()
		Chars.pedido = id
		chamar.call()
		Chars.pedido = ""
	var sorte := UITheme.botao("Sorteado", "shuffle", UITheme.BLUE, 17)
	sorte.pressed.connect(vai.bind(""))
	topo.add_child(sorte)
	topo.add_child(UITheme.botao_icone("x", "Fechar", fundo.queue_free))
	var grade := GridContainer.new()
	grade.columns = 7
	grade.add_theme_constant_override("h_separation", 8)
	grade.add_theme_constant_override("v_separation", 8)
	col.add_child(grade)
	var ja := Chars.ids_de(sentados.call())
	for c in Chars.LIST:
		if c.id in fora:
			continue
		var b := Button.new()
		b.custom_minimum_size = Vector2(118, 112)
		b.focus_mode = Control.FOCUS_NONE
		b.text = c.name
		b.clip_text = true
		b.add_theme_font_size_override("font_size", 14)
		b.icon = load("res://assets/icons/bicho_%s.png" % c.id)
		b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
		b.vertical_icon_alignment = VERTICAL_ALIGNMENT_TOP
		b.add_theme_constant_override("icon_max_width", 74)
		for st in ["normal", "hover", "pressed", "disabled"]:
			var cx := Hud.caixa({"normal": Color(1, 1, 1, 0.08), "hover": Color(1, 0.85, 0.4, 0.28), "pressed": Color(1, 0.85, 0.4, 0.16), "disabled": Color(1, 1, 1, 0.03)}[st], 12, 4, 5)
			b.add_theme_stylebox_override(st, cx)
		if c.id in ja:
			b.disabled = true
			b.modulate = Color(1, 1, 1, 0.4)
			b.tooltip_text = "Já está na mesa"
		b.pressed.connect(vai.bind(c.id))
		grade.add_child(b)
