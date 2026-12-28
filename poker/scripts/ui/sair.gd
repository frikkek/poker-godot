## "Quer sair mesmo?": um clique sem querer no botão de sair não tira ninguém da partida.
## Também tem livra(): os botões do canto descem quando os nomes de cima chegam até eles.
extends CanvasLayer

const T := preload("res://scripts/ui/ui_theme.gd")
const Hud := preload("res://scripts/ui/hud.gd")
var acao: Callable
var _mouse := Input.MOUSE_MODE_VISIBLE


static func pede(cena: Node, faz: Callable, pergunta := "Quer sair da mesa?", aviso := "Você perde o que está fazendo nesta partida.") -> void:
	if cena.get_node_or_null("PedeSair") != null:
		return
	var s: CanvasLayer = load("res://scripts/ui/sair.gd").new()
	s.name = "PedeSair"
	s.acao = faz
	s.set_meta("t", [pergunta, aviso])
	cena.add_child(s)


func _ready() -> void:
	layer = 90
	_mouse = Input.mouse_mode
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	var fundo := ColorRect.new()
	fundo.color = Color(0, 0, 0, 0.35)
	fundo.set_anchors_preset(Control.PRESET_FULL_RECT)
	fundo.theme = T.build()
	add_child(fundo)
	var meio := CenterContainer.new()
	meio.set_anchors_preset(Control.PRESET_FULL_RECT)
	fundo.add_child(meio)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", Hud.caixa(Color(0.09, 0.08, 0.1, 0.94), 12, 18, 12))
	meio.add_child(p)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	p.add_child(col)
	var t: Array = get_meta("t")
	for k in 2:
		if t[k] == "":
			continue
		var l := Hud.texto(t[k], 16 if k == 0 else 12, T.INK)
		l.modulate.a = 1.0 if k == 0 else 0.65
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		col.add_child(l)
	var h := HBoxContainer.new()
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_theme_constant_override("separation", 12)
	col.add_child(h)
	var fica := T.botao_icone("x", "Continuar aqui", _fecha)
	h.add_child(fica)
	var vai := T.botao_icone("sign-out", "Sair", func():
		queue_free()
		acao.call())
	vai.modulate = Color(1, 0.55, 0.5)
	h.add_child(vai)


func _fecha() -> void:
	Input.mouse_mode = _mouse
	queue_free()


func _input(e: InputEvent) -> void:
	if e is InputEventKey:
		if e.pressed and e.keycode == KEY_ESCAPE:
			_fecha()
		get_viewport().set_input_as_handled()


## "faixa": os nomes no alto; "botoes": a fila do canto. Se um encosta no outro, os botões vão para baixo dos nomes.
static func livra(faixa: Control, botoes: Control) -> void:
	var alto := botoes.position.y
	var ajeita := func() -> void:
		if not faixa.is_inside_tree() or not botoes.is_inside_tree():
			return
		var fim := 0.0
		var meu := botoes.get_global_rect()
		for c in faixa.get_children():
			var r: Rect2 = c.get_global_rect()
			if c.visible and r.end.x > meu.position.x - 8.0 and r.position.x < meu.end.x:
				fim = maxf(fim, r.end.y)
		botoes.position.y = maxf(12.0, fim + 8.0) if fim > 0.0 else minf(alto, 12.0)
	var mais_tarde := func() -> void: ajeita.call_deferred()
	faixa.sort_children.connect(mais_tarde)
	botoes.sort_children.connect(mais_tarde)
	faixa.resized.connect(mais_tarde)
