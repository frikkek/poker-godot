## Tema visual do jogo (menus, botões, textos).
## Direção: bar escuro (clima de mesa sob uma lâmpada) + interface "suculenta" inspirada em jogos de
## cartas modernos: painéis com borda grossa e sombra dura, cores fortes, botões que pulam ao passar o mouse.
## Nada é copiado de outro jogo: só a direção.
extends RefCounted

const GOLD := Color(0.98, 0.76, 0.3)
const INK := Color(0.96, 0.94, 0.9)
const MUTED := Color(0.62, 0.6, 0.57)
const PANEL := Color(0.11, 0.1, 0.12, 0.97)
const RED := Color(0.85, 0.22, 0.2)
const BLUE := Color(0.18, 0.45, 0.85)
const GREEN := Color(0.2, 0.62, 0.36)
const BTN := Color(0.85, 0.22, 0.2)        # botões principais: vermelho forte
const SHADOW := Color(0, 0, 0, 0.55)


## Fonte do corpo (interface): condensada e geométrica.
static func body_font() -> Font:
	var f := SystemFont.new()
	f.font_names = PackedStringArray(["Bahnschrift", "Segoe UI", "Arial"])
	f.font_weight = 700
	f.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	var fb := SystemFont.new()   # reserva para ♠ ♥ ♦ ♣
	fb.font_names = PackedStringArray(["Segoe UI Symbol"])
	f.fallbacks = [fb]
	return f


## Fonte de títulos: gordinha de desenho animado (Lilita One, licença livre OFL, vai dentro do jogo).
static func title_font() -> Font:
	var f := FontVariation.new()
	f.base_font = load("res://assets/fontes/LilitaOne-Regular.ttf")
	var fb := SystemFont.new()
	fb.font_names = PackedStringArray(["Segoe UI Symbol"])
	f.fallbacks = [fb]
	return f


## Ícone (Phosphor, licença MIT: assets/icones).
static func icone(nome: String) -> Texture2D:
	return load("res://assets/icones/%s-fill.svg" % nome) if ResourceLoader.exists("res://assets/icones/%s-fill.svg" % nome) else load("res://assets/icones/%s.svg" % nome)


## Botão com ícone. cor = fundo (padrão: vermelho do tema).
static func botao(texto: String, nome: String, cor := BTN, tam := 20) -> Button:
	var b := Button.new()
	b.text = texto
	b.icon = icone(nome) if nome != "" else null
	b.add_theme_constant_override("icon_max_width", int(tam * 1.35))
	b.add_theme_constant_override("h_separation", int(tam * 0.55))
	b.add_theme_font_size_override("font_size", tam)
	if cor != BTN:
		b.add_theme_stylebox_override("normal", _box(cor, cor.darkened(0.45)))
		b.add_theme_stylebox_override("hover", _box(cor.lightened(0.12), cor.darkened(0.3)))
		b.add_theme_stylebox_override("pressed", _box(cor.darkened(0.15), cor.darkened(0.5), 10, 10, 1))
	add_juice(b)
	return b


## Botão só com o ícone (canto da tela); a explicação aparece ao parar o mouse.
static func botao_icone(nome: String, dica: String, acao: Callable, tam := 36) -> Button:
	var b := Button.new()
	b.icon = icone(nome)
	b.expand_icon = true
	b.icon_alignment = HORIZONTAL_ALIGNMENT_CENTER
	b.custom_minimum_size = Vector2(tam, tam)
	b.tooltip_text = dica
	b.focus_mode = Control.FOCUS_NONE
	for st in ["normal", "hover", "pressed"]:
		var sb := StyleBoxFlat.new()
		sb.bg_color = {"normal": Color(0.08, 0.07, 0.09, 0.72), "hover": Color(0.3, 0.27, 0.33, 0.95), "pressed": Color(0.18, 0.16, 0.2, 0.95)}[st]
		sb.set_corner_radius_all(9)
		sb.set_content_margin_all(tam * 0.2)
		b.add_theme_stylebox_override(st, sb)
	b.pressed.connect(acao)
	add_juice(b)
	return b


static func figura(nome: String, tam: int, cor := INK) -> TextureRect:
	var t := TextureRect.new()
	t.texture = icone(nome)
	t.custom_minimum_size = Vector2(tam, tam)
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.modulate = cor
	return t


static func build() -> Theme:
	var t := Theme.new()
	t.default_font = body_font()
	t.default_font_size = 18

	for type in ["Label", "Button", "CheckBox", "OptionButton", "LineEdit"]:
		t.set_color("font_color", type, INK)
		t.set_color("font_outline_color", type, Color(0, 0, 0, 0.8))
		t.set_constant("outline_size", type, 4)
	t.set_color("font_hover_color", "Button", Color.WHITE)
	t.set_color("font_pressed_color", "Button", Color.WHITE)
	t.set_color("font_disabled_color", "Button", Color(0.55, 0.52, 0.5))

	t.set_stylebox("normal", "Button", _box(BTN, BTN.darkened(0.45)))
	t.set_stylebox("hover", "Button", _box(BTN.lightened(0.12), BTN.darkened(0.3)))
	t.set_stylebox("pressed", "Button", _box(BTN.darkened(0.15), BTN.darkened(0.5), 10, 10, 1))
	t.set_stylebox("disabled", "Button", _box(Color(0.22, 0.2, 0.22), Color(0.12, 0.11, 0.12)))
	t.set_stylebox("focus", "Button", StyleBoxEmpty.new())

	for st in ["normal", "hover", "pressed", "hover_pressed", "focus", "disabled"]:
		t.set_stylebox(st, "CheckBox", StyleBoxEmpty.new())
	t.set_stylebox("normal", "OptionButton", _box(BLUE, BLUE.darkened(0.45)))
	t.set_stylebox("hover", "OptionButton", _box(BLUE.lightened(0.12), BLUE.darkened(0.3)))
	t.set_stylebox("pressed", "OptionButton", _box(BLUE.darkened(0.15), BLUE.darkened(0.5), 10, 10, 1))
	t.set_stylebox("focus", "OptionButton", StyleBoxEmpty.new())

	t.set_stylebox("normal", "LineEdit", _box(Color(0.07, 0.07, 0.08), Color(0.3, 0.28, 0.3), 10, 10, 2))
	t.set_stylebox("focus", "LineEdit", _box(Color(0.07, 0.07, 0.08), GOLD, 10, 10, 2))
	t.set_stylebox("panel", "PanelContainer", _box(PANEL, Color(0.35, 0.32, 0.36), 14, 22, 6))
	t.set_stylebox("panel", "PopupMenu", _box(PANEL, Color(0.35, 0.32, 0.36), 10, 8, 3))

	var track := StyleBoxFlat.new()
	track.bg_color = Color(0, 0, 0, 0.5)
	track.content_margin_top = 4
	track.content_margin_bottom = 4
	track.set_corner_radius_all(4)
	var fill := track.duplicate()
	fill.bg_color = GOLD
	t.set_stylebox("slider", "HSlider", track)
	t.set_stylebox("grabber_area", "HSlider", fill)
	t.set_stylebox("grabber_area_highlight", "HSlider", fill)
	return t


## Caixa com borda grossa e "sombra dura" embaixo (o botão parece uma peça física).
static func _box(bg: Color, border: Color, radius := 18, margin := 10, depth := 2) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = bg.lerp(border, 0.55)   # cantos bem redondos e só uma sombrinha embaixo: nada de tijolo
	s.set_border_width_all(0)
	s.border_width_bottom = depth
	s.set_corner_radius_all(radius)
	s.content_margin_left = margin + 6
	s.content_margin_right = margin + 6
	s.content_margin_top = margin * 0.6
	s.content_margin_bottom = margin * 0.6 + depth
	s.shadow_color = SHADOW
	s.shadow_size = 0
	s.shadow_offset = Vector2(0, 4)
	s.anti_aliasing = true
	return s


## Botão "suculento": cresce e balança um pouco ao passar o mouse, afunda ao clicar.
static func add_juice(b: Control) -> void:
	b.pivot_offset = b.custom_minimum_size / 2
	b.resized.connect(func(): b.pivot_offset = b.size / 2)
	b.mouse_entered.connect(func():
		if b is BaseButton and b.disabled:
			return
		var tw := b.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(b, "scale", Vector2(1.07, 1.07), 0.12)
		tw.parallel().tween_property(b, "rotation", deg_to_rad(randf_range(-1.5, 1.5)), 0.12))
	b.mouse_exited.connect(func():
		var tw := b.create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		tw.tween_property(b, "scale", Vector2.ONE, 0.12)
		tw.parallel().tween_property(b, "rotation", 0.0, 0.12))
	if b is BaseButton:
		b.button_down.connect(func():
			b.create_tween().tween_property(b, "scale", Vector2(0.95, 0.95), 0.05))
		b.button_up.connect(func():
			b.create_tween().set_trans(Tween.TRANS_BACK).tween_property(b, "scale", Vector2(1.07, 1.07), 0.1))
