## Pecinhas que se repetem nas telas da arena: letra, cabecinha, silhueta da arma, escolha da arma, tabela do placar.
extends RefCounted

const UITheme := preload("res://scripts/ui/ui_theme.gd")
const Armas := preload("res://scripts/arena/arena_armas.gd")
const TIMES := [["Vermelho", Color(0.93, 0.29, 0.25)], ["Azul", Color(0.27, 0.56, 0.97)], ["Verde", Color(0.3, 0.76, 0.42)], ["Amarelo", Color(0.98, 0.79, 0.25)]]
const SEM := Color(0.74, 0.71, 0.68)
const FRACO := Color(0.76, 0.73, 0.69)

static var _corpo: Font
static var _titulo: Font
static var _lisas := {}     # caminho → textura com mipmaps (desenho pequeno sem serrilhado)


static func cor(time: int) -> Color:
	return TIMES[time][1] if time >= 0 and time < TIMES.size() else SEM


static func texto(t: String, tam: int, c := UITheme.INK, titulo := false) -> Label:
	if _corpo == null:
		_corpo = UITheme.body_font()
		_titulo = UITheme.title_font()
	var l := Label.new()
	l.text = t
	l.add_theme_font_override("font", _titulo if titulo else _corpo)
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", c)
	l.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.75))
	l.add_theme_constant_override("outline_size", 4)
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return l


## Nome de gente: corta com reticências e não passa pelo tradutor.
static func nome(j: Dictionary, tam: int, c := UITheme.INK) -> Label:
	var l := texto(str(j.get("nome", "")), tam, c)
	if not j.get("bicho", false):
		l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	return l


static func caixa(c: Color, raio := 8, mx := 8, my := 4, borda := Color.TRANSPARENT) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(raio)
	s.content_margin_left = mx
	s.content_margin_right = mx
	s.content_margin_top = my
	s.content_margin_bottom = my
	if borda.a > 0.0:
		s.border_color = borda
		s.set_border_width_all(2)
	return s


static func lisa(caminho: String) -> Texture2D:
	if _lisas.has(caminho):
		return _lisas[caminho]
	if not ResourceLoader.exists(caminho):
		return null
	var t: Texture2D = load(caminho)
	var img := t.get_image()
	if img != null and not img.is_empty():
		if img.is_compressed():
			img.decompress()
		img.generate_mipmaps()
		t = ImageTexture.create_from_image(img)
	_lisas[caminho] = t
	return t


static func figura(tex: Texture2D, tam: Vector2, c := Color.WHITE) -> TextureRect:
	var t := TextureRect.new()
	t.texture = tex
	t.custom_minimum_size = tam
	t.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	t.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
	t.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	t.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	t.modulate = c
	t.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return t


static func tex_arma(arma: String) -> Texture2D:
	return lisa("res://assets/icones/arma_%s.svg" % arma)


static func arma(qual: String, tam: Vector2, c := UITheme.INK) -> TextureRect:
	return figura(tex_arma(qual), tam, c)


static func icone(qual: String, tam: int, c := UITheme.INK) -> TextureRect:
	return figura(lisa("res://assets/icones/%s.svg" % qual), Vector2(tam, tam), c)


static func tex_cabeca(visual: String) -> Texture2D:
	var t := lisa("res://assets/icons/cabeca_%s.png" % visual.get_slice("#", 0))
	return t if t != null else lisa("res://assets/icones/user-circle.svg")


static func cabeca(visual: String, tam: int, aro := Color.TRANSPARENT) -> Control:
	var p := Panel.new()
	p.custom_minimum_size = Vector2(tam, tam)
	p.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	p.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var sb := caixa(Color(aro, 0.35) if aro.a > 0.0 else Color.TRANSPARENT, tam / 2, 0, 0)
	p.add_theme_stylebox_override("panel", sb)
	var t := figura(tex_cabeca(visual), Vector2.ZERO)
	p.add_child(t)
	t.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT, Control.PRESET_MODE_MINSIZE, maxi(1, tam / 16))
	return p


static func linha(sep := 6) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return h


static func coluna(sep := 6) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return v


## Prende num ponto da tela (0 a 1) e cresce para dentro.
static func prende(c: Control, ax: float, ay: float, dx: float, dy: float) -> void:
	c.anchor_left = ax
	c.anchor_right = ax
	c.anchor_top = ay
	c.anchor_bottom = ay
	c.offset_left = dx
	c.offset_right = dx
	c.offset_top = dy
	c.offset_bottom = dy
	var g := [Control.GROW_DIRECTION_END, Control.GROW_DIRECTION_BOTH, Control.GROW_DIRECTION_BEGIN]
	c.grow_horizontal = g[roundi(ax * 2.0)]
	c.grow_vertical = g[roundi(ay * 2.0)]


static func limpa(c: Node) -> void:
	for f in c.get_children():
		c.remove_child(f)
		f.queue_free()


## Fileira das armas principais. teclas = mostra o número (com o mouse preso, escolhe pelo teclado).
static func armas(atual: String, acao: Callable, teclas := false) -> HBoxContainer:
	var h := linha(8)
	for i in Armas.PRINCIPAIS.size():
		var a: String = Armas.PRINCIPAIS[i]
		var on := a == atual
		var b := Button.new()
		b.custom_minimum_size = Vector2(112, 58)
		b.focus_mode = Control.FOCUS_NONE
		for st in ["normal", "hover", "pressed"]:
			var fundo := Color(0.3, 0.26, 0.3, 0.95) if st == "hover" else Color(0.12, 0.1, 0.13, 0.88)
			b.add_theme_stylebox_override(st, caixa(fundo, 9, 6, 4, UITheme.GOLD if on else Color(1, 1, 1, 0.1)))
		var c := UITheme.GOLD if on else UITheme.INK
		var f := arma(a, Vector2(84, 32), c)
		b.add_child(f)
		prende(f, 0.5, 0.0, 0, 5)
		var n := texto(Armas.ARMAS[a].nome, 13, c)
		b.add_child(n)
		prende(n, 0.5, 1.0, 0, -4)
		if teclas:
			var k := texto(str(i + 1), 13, FRACO)
			b.add_child(k)
			prende(k, 0.0, 0.0, 7, 3)
		b.pressed.connect(acao.bind(a))
		UITheme.add_juice(b)
		h.add_child(b)
	return h


static func _pontos(l: Dictionary) -> int:
	return int(l.get("pontos", l.get("abates", 0)))


## Do maior para o menor; no empate, quem caiu menos.
static func em_ordem(placar: Array) -> Array:
	var r := placar.duplicate()
	r.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		return a.pontos > b.pontos or (a.pontos == b.pontos and a.get("quedas", 0) < b.get("quedas", 0)))
	return r


## Tabela (Tab e fim): quem está na frente em cima, times juntos e o time que mais derrubou primeiro.
static func tabela(linhas: Array, com_ping := true) -> VBoxContainer:
	var soma := {}
	for l: Dictionary in linhas:
		var t: int = l.get("time", -1)
		soma[t] = int(soma.get(t, 0)) + _pontos(l)
	var ord := linhas.duplicate()
	ord.sort_custom(func(a: Dictionary, b: Dictionary) -> bool:
		var ta: int = a.get("time", -1)
		var tb: int = b.get("time", -1)
		if ta != tb:
			return soma[ta] > soma[tb] if soma[ta] != soma[tb] else ta > tb
		if _pontos(a) != _pontos(b):
			return _pontos(a) > _pontos(b)
		return a.get("quedas", 0) < b.get("quedas", 0))
	var campos := [["abates", "Abates"], ["quedas", "Quedas"], ["ajudas", "Ajudas"]]
	if com_ping:
		campos.append(["ping", "Ping"])
	var v := coluna(3)
	var topo := linha(0)
	v.add_child(topo)
	var vao := Control.new()
	vao.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	topo.add_child(vao)
	for c in campos:
		var l := texto(c[1], 13, FRACO)
		l.custom_minimum_size.x = 62
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		topo.add_child(l)
	var fim := Control.new()
	fim.custom_minimum_size.x = 8
	topo.add_child(fim)
	var antes := -9
	for j: Dictionary in ord:
		var t: int = j.get("time", -1)
		if antes != -9 and antes != t:
			var e := Control.new()
			e.custom_minimum_size.y = 3
			v.add_child(e)
		antes = t
		var p := PanelContainer.new()
		var eu: bool = j.get("eu", false)
		var sb := caixa(Color(cor(t), 0.2) if t >= 0 else Color(1, 1, 1, 0.06), 6, 8, 2)
		if eu:
			sb.border_color = UITheme.GOLD
			sb.set_border_width_all(1)
		p.add_theme_stylebox_override("panel", sb)
		v.add_child(p)
		var h := linha(0)
		p.add_child(h)
		h.add_child(cabeca(str(j.get("visual", "")), 24, cor(t)))
		var n := nome(j, 15, UITheme.GOLD if eu else UITheme.INK)
		n.text = "  " + n.text
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		n.custom_minimum_size.x = 130
		h.add_child(n)
		for c in campos:
			var val := "" if c[0] == "ping" and j.get("bicho", false) else str(int(j.get(c[0], 0)))
			var l := texto(val, 15, FRACO if c[0] == "ping" else UITheme.INK)
			l.custom_minimum_size.x = 62
			l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			h.add_child(l)
	return v


## Linha do recorde da turma: troféu, a onda e quem estava.
static func recorde(rec: Dictionary, texto_: String) -> Control:
	var h := linha(10)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	h.add_child(icone("trophy", 24, UITheme.GOLD))
	h.add_child(texto(texto_, 18, UITheme.GOLD, true))
	h.add_child(texto(", ".join(PackedStringArray(rec.get("turma", []))), 15, FRACO))
	return h
