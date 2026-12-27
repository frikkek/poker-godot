## O leitor (livro aberto de duas páginas, folha que vira, quadrinhos com zoom).
## O acervo mora em assets/livros (tools/montar_livros.py): só obras em domínio público, créditos em CREDITOS_LIVROS.md.
extends Control

signal virou(d: int)      # virou uma folha: o boneco faz o gesto

const UITema := preload("res://scripts/ui/ui_theme.gd")
const Sfx := preload("res://scripts/sfx.gd")
const PASTA := "res://assets/livros/"
const PAPEL := Color(0.965, 0.935, 0.86)
const TINTA := Color(0.17, 0.13, 0.11)

static var _indice: Array = []

var livro := {}
var lendo := false
var par := 0                 # qual par de páginas está aberto
var _paginas: Array = []     # texto: [[parágrafo, linha, Vector2, cor]...]; quadrinho: Texture2D (ou null, ainda não lida)
var _de_par: Array = []      # texto: parágrafo que abre cada página (o marcador)
var _tam := Vector2.ZERO
var _folha := 1.0            # virando: 0 a 1
var _antes := 0
var _zoom := 1.0
var _centro := Vector2.ZERO
var _som: AudioStreamPlayer
var _mouse := Input.MOUSE_MODE_CAPTURED   # como o mouse estava antes de abrir
var _mao: Texture2D           # foto da minha mão, que leva a folha
var _mao_de := ""
var _caps: Array = []         # manual: [título, página, chave do jogo]
var _sumario: Array = []      # [Rect2, página] dos títulos clicáveis (só na página do sumário)
var _serifa: SystemFont
var _titulo: Font
var _pequena: Font


static func indice() -> Array:
	if _indice.is_empty() and FileAccess.file_exists(PASTA + "indice.json"):
		var j: Variant = JSON.parse_string(FileAccess.get_file_as_string(PASTA + "indice.json"))
		if j is Array:
			_indice = j
	return _indice


static func ficha(id: String) -> Dictionary:
	for f: Dictionary in indice():
		if f.id == id:
			return f
	return {}


## Botão das mesas: abre o Manual da Casa direto no capítulo do jogo.
static func botao_manual(mesa: Node, capitulo: String) -> Button:
	return UITema.botao_icone("book-open", "Regras do jogo (manual)", func():
		var camada: CanvasLayer = mesa.get_node_or_null("Manual")
		if camada == null:
			camada = CanvasLayer.new()
			camada.name = "Manual"
			camada.layer = 60
			mesa.add_child(camada)
			camada.add_child(load("res://scripts/ui/leitor.gd").new())
		(camada.get_child(0)).le("manual_en" if TranslationServer.get_locale().begins_with("en") else "manual_pt", capitulo))


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	visible = false
	_titulo = UITema.title_font()
	_pequena = UITema.body_font()
	_serifa = SystemFont.new()
	_serifa.font_names = PackedStringArray(["Georgia", "Cambria", "Times New Roman"])
	_serifa.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
	_som = AudioStreamPlayer.new()
	_som.bus = "SFX"
	add_child(_som)
	resized.connect(func():
		if lendo:
			_monta_paginas(_marca()))


func aberto() -> bool:
	return visible


func fecha() -> void:
	if not visible:
		return
	if lendo:
		_guarda_marca()
	lendo = false
	visible = false
	_paginas.clear()
	Input.mouse_mode = _mouse


# ---------------------------------------------------------------- o livro aberto

func _abre_mouse() -> void:
	if not visible:
		_mouse = Input.mouse_mode


## capitulo = nome do jogo no manual (abre direto nele).
func le(id: String, capitulo := "") -> bool:
	var f := ficha(id)
	if f.is_empty():
		return false
	livro = f.duplicate()
	if not f.has("paginas"):
		var j: Variant = JSON.parse_string(FileAccess.get_file_as_string(PASTA + id + ".json"))
		if not j is Dictionary:
			return false
		livro["texto"] = str(j.get("texto", ""))
	_abre_mouse()
	visible = true
	lendo = true
	_zoom = 1.0
	_folha = 1.0
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_monta_paginas(int(Settings.marcadores.get(id, 0)))
	if capitulo != "":
		for c: Array in _caps:
			if c[2] == capitulo:
				par = int(c[1]) / 2
	_foto_da_mao()
	toca("carta_fora")
	return true


## A minha mão (com a pele e a manga que estou usando), para levar a folha na tela de leitura.
func _foto_da_mao() -> void:
	var q: String = Settings.look_key()
	if _mao_de == q or DisplayServer.get_name() == "headless":
		return
	_mao_de = q
	var im: Image = await preload("res://scripts/ui/retrato.gd").mao(preload("res://scripts/characters.gd").by_id(q))
	if im != null:
		_mao = ImageTexture.create_from_image(im)


func _marca() -> int:
	return par * 2 if livro.has("paginas") else (int(_de_par[mini(par * 2, _de_par.size() - 1)]) if not _de_par.is_empty() else 0)


func _guarda_marca() -> void:
	if int(Settings.marcadores.get(livro.id, -1)) != _marca():
		Settings.marcadores[livro.id] = _marca()
		Settings.save_settings()


## Tamanho de uma página, na tela de agora.
func _pagina_tam() -> Vector2:
	var h := size.y * 0.86
	var w := h * (0.72 if not livro.has("paginas") else clampf(float(livro.get("proporcao", 0.72)), 0.6, 1.0))
	if w * 2 > size.x * 0.94:
		h *= size.x * 0.94 / (w * 2)
		w = size.x * 0.47
	return Vector2(w, h)


func _monta_paginas(marca: int) -> void:
	_tam = _pagina_tam()
	_paginas.clear()
	_de_par.clear()
	_caps.clear()
	_sumario.clear()
	if livro.has("paginas"):
		_paginas.resize(int(livro.paginas))
		par = clampi(marca / 2, 0, _pares() - 1)
		_carrega_perto()
		queue_redraw()
		return
	var esc := _tam.y / 620.0
	var corpo := maxi(10, int(round(15.5 * esc)))
	var margem := Vector2(46, 44) * esc
	var larg := _tam.x - margem.x * 2
	var fim := _tam.y - 50 * esc
	var pag: Array = []
	# folha de rosto
	var y := _tam.y * 0.26
	for q in [[str(livro.titulo), _titulo, int(28 * esc), livro_cor().darkened(0.15)], [str(livro.autor), _serifa, int(17 * esc), TINTA], [str(livro.ano), _serifa, int(14 * esc), Color(TINTA, 0.7)], [str(livro.get("nota", "")), _serifa, int(13 * esc), Color(TINTA, 0.7)]]:
		var tp := _paragrafo(q[0], q[1], q[2], larg, HORIZONTAL_ALIGNMENT_CENTER)
		for l in tp.get_line_count():
			pag.append([tp, l, Vector2(margem.x + (larg - tp.get_line_width(l)) / 2, y), q[3]])
			y += tp.get_line_size(l).y * 1.1
		y += 22 * esc
	_paginas.append(pag)
	_de_par.append(0)
	pag = []
	y = margem.y
	var ps := str(livro.texto).split("\n\n", false)
	var primeiro := true
	for i in ps.size():
		var t := ps[i].strip_edges()
		if t == "":
			continue
		if t == "[sumario]":   # preenchido no fim, quando já se sabe a página de cada capítulo
			_paginas.append(pag)
			_paginas.append([])
			_de_par.append(i)
			pag = []
			y = margem.y
			continue
		if t.begins_with("[fig "):
			var tex := _arquivo(PASTA + t.substr(5).trim_suffix("]") + ".webp")
			if tex != null:
				var q := tex.get_size() * (larg * 0.9 / tex.get_size().x)
				if y + q.y > fim:
					_paginas.append(pag)
					pag = []
					y = margem.y
				if pag.is_empty():
					_de_par.append(i)
				pag.append([tex, -1, Vector2(margem.x + larg * 0.05, y), q])
				y += q.y + corpo * 0.9
			continue
		var cap := t.begins_with("# ")
		var chave := ""
		if cap and livro.get("manual", false):   # "# titulo | chave": capítulo sempre em página nova
			chave = t.get_slice("|", 1).strip_edges()
			t = t.get_slice("|", 0).strip_edges()
			if not pag.is_empty():
				_paginas.append(pag)
				pag = []
				y = margem.y
			_caps.append([t.substr(2), _paginas.size(), chave])
		var tp: TextParagraph
		if cap:
			tp = _paragrafo(t.substr(2), _titulo, int(corpo * 1.35), larg, HORIZONTAL_ALIGNMENT_CENTER)
			if y > margem.y and y + tp.get_size().y + corpo * 5 > fim:
				_paginas.append(pag)
				pag = []
				y = margem.y
			elif y > margem.y:
				y += corpo * 1.2
		else:
			tp = _paragrafo(("" if primeiro else "\u2003") + t, _serifa, corpo, larg, HORIZONTAL_ALIGNMENT_FILL)
		primeiro = cap
		for l in tp.get_line_count():
			var alt := tp.get_line_size(l).y * 1.16
			if y + alt > fim:
				_paginas.append(pag)
				pag = []
				y = margem.y
			if pag.is_empty():
				_de_par.append(i)
			pag.append([tp, l, Vector2(margem.x + ((larg - tp.get_line_width(l)) / 2 if cap else 0.0), y), livro_cor().darkened(0.2) if cap else TINTA])
			y += alt
		y += corpo * (0.9 if cap else 0.28)
	if not pag.is_empty():
		_paginas.append(pag)
	if not _caps.is_empty():
		var ys := margem.y
		var tit := _paragrafo("Sumário" if livro.idioma == "pt" else "Contents", _titulo, int(corpo * 1.35), larg, HORIZONTAL_ALIGNMENT_CENTER)
		_paginas[1].append([tit, 0, Vector2(margem.x + (larg - tit.get_line_width(0)) / 2, ys), livro_cor().darkened(0.2)])
		ys += corpo * 3.0
		for c: Array in _caps:
			var a := _paragrafo(c[0], _serifa, int(corpo * 1.1), larg, HORIZONTAL_ALIGNMENT_LEFT)
			var n := _paragrafo(str(c[1]), _serifa, int(corpo * 1.1), larg, HORIZONTAL_ALIGNMENT_LEFT)
			_paginas[1].append([a, 0, Vector2(margem.x, ys), TINTA])
			_paginas[1].append([n, 0, Vector2(margem.x + larg - n.get_line_width(0), ys), TINTA])
			_sumario.append([Rect2(0, ys - 4, _tam.x, corpo * 1.9), int(c[1])])
			ys += corpo * 2.1
	par = 0
	if marca > 0:
		for k in _de_par.size():
			if int(_de_par[k]) <= marca:
				par = k / 2
	queue_redraw()


func livro_cor() -> Color:
	return Color(str(livro.get("cor", "#7a2a22")))


func _paragrafo(t: String, f: Font, tam: int, larg: float, alinha: HorizontalAlignment) -> TextParagraph:
	var tp := TextParagraph.new()
	tp.width = larg
	tp.alignment = alinha
	tp.justification_flags = TextServer.JUSTIFICATION_WORD_BOUND | TextServer.JUSTIFICATION_SKIP_LAST_LINE   # linha sozinha não estica
	tp.break_flags = TextServer.BREAK_MANDATORY | TextServer.BREAK_WORD_BOUND
	tp.add_string(t, f, tam, str(livro.get("idioma", "pt")))
	return tp


func _pares() -> int:
	return maxi(1, ceili(_paginas.size() / 2.0))


static func _imagem(id: String, i: int) -> Texture2D:
	return _arquivo("%s%s_%02d.webp" % [PASTA, id, i + 1])


static func _arquivo(caminho: String) -> Texture2D:
	var b := FileAccess.get_file_as_bytes(caminho)
	var im := Image.new()
	if b.is_empty() or im.load_webp_from_buffer(b) != OK:
		return null
	im.generate_mipmaps()
	return ImageTexture.create_from_image(im)


## Quadrinhos: só as folhas de agora e as vizinhas ficam na memória.
func _carrega_perto() -> void:
	for i in _paginas.size():
		if absi(i / 2 - par) > 1:
			_paginas[i] = null
		elif _paginas[i] == null and i / 2 == par:
			_paginas[i] = _imagem(livro.id, i)


func vira(d: int) -> void:
	var novo := par + d
	if _folha < 0.6 or novo < 0 or novo >= _pares():
		return
	_antes = par
	par = novo
	_zoom = 1.0
	if livro.has("paginas"):
		_carrega_perto()
	_folha = 0.0
	toca("carta_fora")
	virou.emit(1 if d > 0 else -1)
	queue_redraw()


func _process(delta: float) -> void:
	if not visible or not lendo:
		return
	if _folha < 1.0:
		_folha = minf(1.0, _folha + delta * 2.6)
		queue_redraw()
	elif livro.has("paginas"):   # vai adiantando a próxima, uma por quadro
		for i in [par * 2 + 2, par * 2 + 3]:
			if i < _paginas.size() and _paginas[i] == null:
				_paginas[i] = _imagem(livro.id, i)
				break


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.02, 0.02, 0.72))
	if not lendo:
		return
	var meio := Vector2(size.x / 2, (size.y - _tam.y) / 2 - 6)
	var base := Transform2D(0.0, Vector2.ONE * _zoom, 0.0, (size / 2 - _centro * _zoom) if _zoom > 1.0 else Vector2.ZERO)
	draw_set_transform_matrix(base)
	var capa := Rect2(meio + Vector2(-_tam.x - 9, -9), Vector2(_tam.x * 2 + 18, _tam.y + 18))
	draw_rect(Rect2(capa.position + Vector2(6, 10), capa.size), Color(0, 0, 0, 0.4))
	draw_rect(capa, livro_cor().darkened(0.12))
	draw_rect(Rect2(meio + Vector2(-9, -9), Vector2(18, _tam.y + 18)), livro_cor().darkened(0.4))
	for k in 3:   # o miolo, folha por folha
		draw_rect(Rect2(meio + Vector2(-_tam.x - 5 + k * 1.6, -1 - k), Vector2(_tam.x * 2 + 10 - k * 3.2, _tam.y + 2)), PAPEL.darkened(0.22 - k * 0.06))
	var t := ease(_folha, -1.7)
	var frente := par > _antes
	var e := _antes if _folha < 1.0 else par
	if _folha >= 1.0:
		_pagina(par * 2, meio, -1, 1.0, base)
		_pagina(par * 2 + 1, meio, 1, 1.0, base)
	elif frente:
		_pagina(e * 2, meio, -1, 1.0, base)
		_pagina(par * 2 + 1, meio, 1, 1.0, base)
		if t < 0.5:
			_pagina(e * 2 + 1, meio, 1, cos(t * PI), base)
		else:
			_pagina(par * 2, meio, -1, -cos(t * PI), base)
	else:
		_pagina(par * 2, meio, -1, 1.0, base)
		_pagina(e * 2 + 1, meio, 1, 1.0, base)
		if t < 0.5:
			_pagina(e * 2, meio, -1, cos(t * PI), base)
		else:
			_pagina(par * 2 + 1, meio, 1, -cos(t * PI), base)
	if _folha < 1.0 and _mao != null:   # a mão leva a ponta da folha
		var sx := cos(t * PI) * (1.0 if frente else -1.0)
		var some := smoothstep(0.0, 0.12, _folha) * (1.0 - smoothstep(0.88, 1.0, _folha))
		var ponta := meio + Vector2(sx * _tam.x, _tam.y * (0.8 - 0.05 * sin(t * PI)))
		var esc := _tam.y * 0.62 / _mao.get_width()
		var gira := Transform2D(0.75, Vector2(esc, esc), 0.0, ponta)
		if not frente:
			gira = Transform2D(-0.75, Vector2(-esc, esc), 0.0, ponta)
		draw_set_transform_matrix(base * gira)
		draw_texture(_mao, -_mao.get_size() * Vector2(0.09, 0.5), Color(1, 1, 1, some))
	draw_set_transform_matrix(Transform2D.IDENTITY)
	var dica := tr("[A] e [D] Virar a página   [Esc] Fechar") + ("   " + tr("Roda do mouse: zoom") if livro.has("paginas") else "")
	draw_string_outline(_pequena, Vector2(0, size.y - 14), dica, HORIZONTAL_ALIGNMENT_CENTER, size.x, 16, 6, Color(0, 0, 0, 0.8))
	draw_string(_pequena, Vector2(0, size.y - 14), dica, HORIZONTAL_ALIGNMENT_CENTER, size.x, 16, Color(1, 0.94, 0.82, 0.9))


## Desenha uma página presa na lombada. lado -1 esquerda, 1 direita; aberta 0 a 1 = quanto dela está deitada.
func _pagina(i: int, meio: Vector2, lado: int, aberta: float, base: Transform2D) -> void:
	var sx := maxf(aberta, 0.001)
	draw_set_transform_matrix(base * Transform2D(0.0, Vector2(sx, 1), 0.0, meio + Vector2(-_tam.x * sx if lado < 0 else 0.0, 0)))
	draw_rect(Rect2(Vector2.ZERO, _tam), PAPEL)
	var real := i
	if bool(livro.get("direita_para_esquerda", false)):   # mangá: a primeira página é a da direita
		real = i + 1 if i % 2 == 0 else i - 1
	if real >= 0 and real < _paginas.size() and _paginas[real] != null:
		if livro.has("paginas"):
			var im: Texture2D = _paginas[real]
			var q := im.get_size() * minf((_tam.x - 20) / im.get_size().x, (_tam.y - 34) / im.get_size().y)
			draw_texture_rect(im, Rect2((_tam - q) / 2 - Vector2(0, 5), q), false)
		else:
			for l: Array in _paginas[real]:
				if l[1] == -1:
					draw_texture_rect(l[0], Rect2(l[2], l[3]), false)
					draw_rect(Rect2(l[2], l[3]), Color(TINTA, 0.5), false, 1.5)
					continue
				(l[0] as TextParagraph).draw_line(get_canvas_item(), l[2], l[1], l[3])
		if real > 0:
			draw_string(_serifa, Vector2(0, _tam.y - _tam.y * 0.022), str(real + 1 if livro.has("paginas") else real), HORIZONTAL_ALIGNMENT_CENTER, _tam.x, int(_tam.y * 0.02), Color(TINTA, 0.6))
	# sombra da lombada e da folha que está de pé
	var a := Color(0.25, 0.14, 0.06, 0.34)
	var z := Color(0.25, 0.14, 0.06, 0.0)
	var w := _tam.x * 0.13
	var x0 := _tam.x if lado < 0 else 0.0
	var x1 := _tam.x - w if lado < 0 else w
	draw_polygon(PackedVector2Array([Vector2(x0, 0), Vector2(x1, 0), Vector2(x1, _tam.y), Vector2(x0, _tam.y)]), PackedColorArray([a, z, z, a]))
	if aberta < 0.999:
		draw_rect(Rect2(Vector2.ZERO, _tam), Color(0.12, 0.07, 0.03, 0.42 * (1.0 - aberta)))


func _gui_input(e: InputEvent) -> void:
	if not lendo:
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			fecha()
		return
	var hq: bool = livro.has("paginas")
	if e is InputEventMouseButton and e.pressed:
		match e.button_index:
			MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
				var d := 1 if e.button_index == MOUSE_BUTTON_WHEEL_UP else -1
				if hq:
					_zoom = clampf(_zoom * (1.18 if d > 0 else 0.85), 1.0, 3.0)
					_olha(e.position)
				else:
					vira(-d)
			MOUSE_BUTTON_LEFT:
				if par == 0 and not _sumario.is_empty() and _folha >= 1.0:
					var no: Vector2 = e.position - Vector2(size.x / 2, (size.y - _tam.y) / 2 - 6)
					for k: Array in _sumario:
						if (k[0] as Rect2).has_point(no):
							vira(int(k[1]) / 2 - par)
							return
				vira(_passo(1 if e.position.x > size.x / 2 else -1))
	elif e is InputEventMouseMotion and _zoom > 1.0:
		_olha(e.position)


## Com zoom, a página passeia com o mouse.
func _olha(m: Vector2) -> void:
	_centro = size / 2 + (m - size / 2) * (1.0 - 1.0 / _zoom)
	queue_redraw()


func _passo(d: int) -> int:   # no mangá, seguir em frente é ir para a esquerda
	return -d if bool(livro.get("direita_para_esquerda", false)) else d


func _input(e: InputEvent) -> void:
	if not visible or not e is InputEventKey or not e.pressed:
		return
	var k: int = e.keycode
	if k in [KEY_ESCAPE, KEY_F]:
		fecha()
	elif lendo and k in [KEY_D, KEY_RIGHT, KEY_SPACE, KEY_PAGEDOWN]:
		vira(_passo(1) if k in [KEY_D, KEY_RIGHT] else 1)
	elif lendo and k in [KEY_A, KEY_LEFT, KEY_PAGEUP]:
		vira(_passo(-1) if k in [KEY_A, KEY_LEFT] else -1)
	elif lendo and k == KEY_HOME:
		vira(-par)
	elif k in [KEY_F9, KEY_F11]:
		return
	get_viewport().set_input_as_handled()


func toca(nome: String) -> void:
	_som.stream = Sfx.get_sound(nome)
	_som.volume_db = -8.0
	_som.play()
