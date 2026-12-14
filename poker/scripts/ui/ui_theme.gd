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


## Fonte de títulos: serifada, clássica de cassino.
static func title_font() -> Font:
	var f := SystemFont.new()
	f.font_names = PackedStringArray(["Georgia", "Palatino Linotype", "Times New Roman"])
	f.font_weight = 700
	f.font_italic = true
	var fb := SystemFont.new()
	fb.font_names = PackedStringArray(["Segoe UI Symbol"])
	f.fallbacks = [fb]
	return f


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
static func _box(bg: Color, border: Color, radius := 10, margin := 10, depth := 5) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = bg
	s.border_color = border
	s.set_border_width_all(2)
	s.border_width_bottom = 2 + depth
	s.set_corner_radius_all(radius)
	s.content_margin_left = margin + 6
	s.content_margin_right = margin + 6
	s.content_margin_top = margin * 0.6
	s.content_margin_bottom = margin * 0.6 + depth
	s.shadow_color = SHADOW
	s.shadow_size = 0
	s.shadow_offset = Vector2(0, 4)
	s.anti_aliasing = false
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
