## Peças de tela iguais em todos os jogos: faixa dos jogadores no alto, sala de espera com um cartão por lugar,
## bandeja transparente embaixo e etiqueta da vez. Cada jogo só preenche.
extends RefCounted

const UITheme := preload("res://scripts/ui/ui_theme.gd")
const CREME := Color(1, 0.97, 0.9)


static func texto(t: String, tam: int, cor := UITheme.INK, titulo := false) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_override("font", UITheme.title_font() if titulo else UITheme.body_font())
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", cor)
	l.add_theme_color_override("font_outline_color", Color.BLACK)
	l.add_theme_constant_override("outline_size", 6)
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


static func caixa(cor: Color, raio := 12, mx := 14, my := 8) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = cor
	s.set_corner_radius_all(raio)
	s.content_margin_left = mx
	s.content_margin_right = mx
	s.content_margin_top = my
	s.content_margin_bottom = my
	return s


static func _sombra(de: Color, ate: Color) -> GradientTexture2D:
	var gt := GradientTexture2D.new()
	gt.gradient = Gradient.new()
	gt.gradient.set_color(0, de)
	gt.gradient.set_color(1, ate)
	gt.fill_from = Vector2.ZERO
	gt.fill_to = Vector2(0, 1)
	return gt


# ---------------------------------------------------------------- faixa dos jogadores

## Faixa do alto (sombra + um bloco por jogador), como no poker.
static func faixa(layer: CanvasLayer) -> HBoxContainer:
	var shade := TextureRect.new()
	shade.texture = _sombra(Color(0, 0, 0, 0.75), Color(0, 0, 0, 0))
	shade.set_anchors_preset(Control.PRESET_TOP_WIDE)
	shade.offset_bottom = 130
	shade.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	shade.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(shade)
	var bar := HBoxContainer.new()
	bar.set_anchors_preset(Control.PRESET_TOP_WIDE)
	bar.offset_top = 6
	bar.offset_left = 20
	bar.offset_right = -140   # os botões ficam no canto
	bar.alignment = BoxContainer.ALIGNMENT_CENTER
	bar.add_theme_constant_override("separation", 4)
	bar.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.set_meta("sombra", shade)
	layer.add_child(bar)
	return bar


static func limpa(bar: Container) -> void:
	for c in bar.get_children():
		bar.remove_child(c)
		c.queue_free()


## Um jogador na faixa: nome, etiqueta colorida e número grande. "vez" acende o nome e põe um traço embaixo.
static func jogador(bar: HBoxContainer, lugar: int, nome: String, etiqueta: String, cor: Color, numero: String, vez := false, apagado := false, cor_nome := UITheme.INK) -> void:
	var box := VBoxContainer.new()
	box.custom_minimum_size = Vector2(118, 0)
	box.add_theme_constant_override("separation", 1)
	box.mouse_filter = Control.MOUSE_FILTER_IGNORE
	bar.add_child(box)
	nome = TranslationServer.translate(nome)
	var nm := texto(nome if nome.length() <= 15 else nome.left(14) + "…", 16, UITheme.GOLD if vez else cor_nome)
	nm.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.set_meta("lugar", lugar)
	box.set_meta("nome", nm)
	box.add_child(nm)
	var n := texto(numero, 23, CREME, true)
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	box.add_child(n)
	if etiqueta != "":
		var p := PanelContainer.new()
		p.add_theme_stylebox_override("panel", caixa(cor, 11, 12, 1))
		p.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		p.mouse_filter = Control.MOUSE_FILTER_IGNORE
		p.add_child(texto(etiqueta, 14))
		box.add_child(p)
	if vez:
		var t := ColorRect.new()
		t.color = UITheme.GOLD
		t.custom_minimum_size = Vector2(54, 3)
		t.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
		t.mouse_filter = Control.MOUSE_FILTER_IGNORE
		box.add_child(t)
	if apagado:
		box.modulate = Color(1, 1, 1, 0.55)


## Quem está falando no microfone fica com o nome verde.
static func falando(bar: Container, lugar: int, sim: bool) -> void:
	for c in bar.get_children():
		if int(c.get_meta("lugar", -1)) == lugar:
			(c.get_meta("nome") as Label).modulate = Color(0.45, 1, 0.5) if sim else Color.WHITE


# ---------------------------------------------------------------- embaixo

## Fundo da parte de baixo: escurece aos poucos, sem uma faixa preta cobrindo a mesa.
static func fundo_bandeja() -> StyleBoxTexture:
	var s := StyleBoxTexture.new()
	s.texture = _sombra(Color(0.02, 0.015, 0.02, 0.0), Color(0.02, 0.015, 0.02, 0.9))
	s.content_margin_left = 18
	s.content_margin_right = 18
	s.content_margin_top = 14
	s.content_margin_bottom = 12
	return s


## Etiqueta de quem é a vez: dourada quando é a sua, escura quando é dos outros, some sem texto.
static func aviso(l: Label, sua_vez: bool) -> void:
	l.visible = l.text != ""
	var s := caixa(UITheme.GOLD if sua_vez else Color(0.05, 0.04, 0.05, 0.75), 16, 20, 4)
	l.add_theme_stylebox_override("normal", s)
	l.add_theme_color_override("font_color", Color(0.16, 0.1, 0.03) if sua_vez else UITheme.INK)
	l.add_theme_constant_override("outline_size", 0 if sua_vez else 5)


# ---------------------------------------------------------------- sala de espera

## Painel de espera pronto. acoes = [chamar bicho, tirar bicho, começar]. Devolve {painel, vagas, botoes, corpo}.
static func saguao(layer: CanvasLayer, titulo: String, icone: String, regras: String, acoes: Array, sentados := Callable(), fora: Array = []) -> Dictionary:
	var painel := PanelContainer.new()
	var sb := caixa(Color(0.07, 0.055, 0.07, 0.96), 18, 28, 20)
	sb.border_color = UITheme.GOLD.darkened(0.3)
	sb.set_border_width_all(2)
	painel.add_theme_stylebox_override("panel", sb)
	painel.set_anchors_preset(Control.PRESET_CENTER)
	painel.grow_horizontal = Control.GROW_DIRECTION_BOTH
	painel.grow_vertical = Control.GROW_DIRECTION_BOTH
	painel.position.y -= 20
	layer.add_child(painel)
	var corpo := VBoxContainer.new()
	corpo.add_theme_constant_override("separation", 14)
	painel.add_child(corpo)
	var topo := HBoxContainer.new()
	topo.alignment = BoxContainer.ALIGNMENT_CENTER
	topo.add_theme_constant_override("separation", 12)
	topo.add_child(UITheme.figura(icone, 38, UITheme.GOLD))
	topo.add_child(texto(titulo, 32, UITheme.GOLD, true))
	corpo.add_child(topo)
	var r := texto(regras, 15, Color(0.85, 0.82, 0.78))
	r.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	r.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	r.custom_minimum_size = Vector2(500, 0)
	r.add_theme_constant_override("outline_size", 0)
	corpo.add_child(r)
	var vagas := GridContainer.new()
	vagas.columns = 2
	vagas.size_flags_horizontal = Control.SIZE_SHRINK_CENTER
	vagas.add_theme_constant_override("h_separation", 10)
	vagas.add_theme_constant_override("v_separation", 8)
	corpo.add_child(vagas)
	var espera := texto("Esperando o dono da mesa começar...", 17, UITheme.MUTED)
	espera.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	corpo.add_child(espera)
	var botoes := HBoxContainer.new()
	botoes.alignment = BoxContainer.ALIGNMENT_CENTER
	botoes.add_theme_constant_override("separation", 10)
	botoes.visibility_changed.connect(func(): espera.visible = not botoes.visible)
	espera.visible = false
	corpo.add_child(botoes)
	var specs := [["Chamar bicho", "smiley", UITheme.BLUE], ["Tirar", "x", Color(0.36, 0.34, 0.39)], ["Começar", "check", UITheme.GREEN]]
	for k in 3:
		var b := UITheme.botao(specs[k][0], specs[k][1], specs[k][2], 19)
		b.custom_minimum_size = Vector2(0, 48)
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(acoes[k])
		botoes.add_child(b)
		if k == 0 and sentados.is_valid():
			b.tooltip_text = "Senta um bicho sorteado"
			var e := UITheme.botao("Escolher", "users-three", UITheme.BLUE.darkened(0.25), 19)
			e.custom_minimum_size = Vector2(0, 48)
			e.focus_mode = Control.FOCUS_NONE
			e.pressed.connect(func(): load("res://scripts/ui/escolhe_bicho.gd").abre(layer, sentados, fora, acoes[0]))
			botoes.add_child(e)
	return {"painel": painel, "vagas": vagas, "botoes": botoes, "corpo": corpo}


## Um cartão por lugar da mesa. notas = texto pequeno de cada lugar (ex.: "Time A"); cores = barrinha do lado.
static func enche_vagas(vagas: GridContainer, kinds: Array, names: Array, meu: int, looks: Array, faces: Dictionary, notas: Array = [], cores: Array = []) -> void:
	var chave := str([kinds, names, meu, looks, hash(faces)])
	if vagas.get_meta("chave", "") == chave:
		return
	vagas.set_meta("chave", chave)
	limpa(vagas)
	for s in kinds.size():
		var tipo: String = kinds[s]
		var vazio: bool = not tipo in ["you", "peer", "bot"]
		var p := PanelContainer.new()
		var sb := caixa(Color(1, 1, 1, 0.03) if vazio else Color(1, 1, 1, 0.09), 10, 12, 5)
		sb.border_color = UITheme.GOLD if s == meu else (cores[s] if s < cores.size() else Color(1, 1, 1, 0.12))
		sb.border_width_left = 4
		p.add_theme_stylebox_override("panel", sb)
		p.custom_minimum_size = Vector2(265, 60)
		vagas.add_child(p)
		var row := HBoxContainer.new()
		row.add_theme_constant_override("separation", 9)
		p.add_child(row)
		if vazio:
			row.add_child(UITheme.figura("user-circle", 40, Color(1, 1, 1, 0.25)))
		else:
			row.add_child(load("res://scripts/ui/retrato.gd").novo(str(looks[s]), 48, null if s == meu else faces.get(s, PackedByteArray())))
		var nm := texto("Lugar vago" if vazio else str(names[s]), 17, Color(1, 1, 1, 0.35) if vazio else UITheme.INK)
		nm.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		row.add_child(nm)
		var nota: String = str(notas[s]) if s < notas.size() else ""
		if s == meu and not vazio:
			nota = "você" if nota == "" else nota + "  •  você"
		elif nota == "" and not vazio:
			nota = "bicho" if tipo == "bot" else "amigo"
		if nota != "":
			row.add_child(texto(nota, 13, UITheme.GOLD if s == meu else UITheme.MUTED))


## Quadro que só aparece com o mouse em cima do botão (ou preso com um clique): assim nada fica na frente de ninguém.
static func ao_passar(layer: CanvasLayer, botao: Button, itens: Array, y: float) -> PanelContainer:
	var q := PanelContainer.new()
	q.add_theme_stylebox_override("panel", caixa(Color(0.06, 0.045, 0.06, 0.92), 12, 16, 10))
	q.set_anchors_preset(Control.PRESET_TOP_RIGHT)
	q.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	q.offset_left = -12.0
	q.offset_right = -12.0
	q.offset_top = y
	q.offset_bottom = y
	q.mouse_filter = Control.MOUSE_FILTER_IGNORE
	q.visible = false
	layer.add_child(q)
	var col := VBoxContainer.new()
	col.add_theme_constant_override("separation", 6)
	col.mouse_filter = Control.MOUSE_FILTER_IGNORE
	q.add_child(col)
	for n: Control in itens:
		if n is PanelContainer:
			n.add_theme_stylebox_override("panel", StyleBoxEmpty.new())
		n.size_flags_horizontal = Control.SIZE_FILL
		col.add_child(n)
	botao.tooltip_text = ""
	botao.mouse_entered.connect(func(): q.visible = true)
	botao.mouse_exited.connect(func(): q.visible = q.get_meta("preso", false))
	botao.pressed.connect(func():
		q.set_meta("preso", not q.get_meta("preso", false))
		q.visible = true)
	return q
