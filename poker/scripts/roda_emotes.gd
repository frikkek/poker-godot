## Roda de emotes, a mesma no salão e nas mesas (segurar B; rodinha do mouse, Tab ou os números trocam a aba).
extends Control

const ABAS := [
	["Gestos", [["acenar", "👋 Acenar"], ["comemorar", "🙌 Comemorar"], ["palmas", "👏 Palmas"], ["joinha", "👍 Joinha"], ["pensar", "🤔 Pensar"], ["flexao", "💪 Músculo"],
		["magia", "🔮 Magia"], ["empurrar", "🧱 Parede invisível"]]],
	["Brasil", [["samba", "🪘 Samba"], ["forro", "🪗 Forró"], ["frevo", "☂ Frevo"], ["passinho", "👟 Passinho"], ["ginga", "🥋 Ginga"], ["lambada", "💃 Lambada"], ["agachadinho", "🍑 Agachadinho"],
		["onda", "🌊 Onda"], ["requebra", "🔥 Requebra"], ["passarinho", "🐤 Passarinho"]]],
	["Clássicos", [["disco", "🕺 Discoteca"], ["twist", "🌪 Twist"], ["macarena", "🙆 Macarena"], ["charleston", "🎩 Charleston"], ["salsa", "🌶 Salsa"], ["cossaco", "🪆 Dança russa"], ["egipcio", "🐫 Egípcio"],
		["sapateado", "👞 Sapateado"], ["deslize", "🌙 Deslize"], ["robo", "🤖 Robô"]]],
	["Festa", [["galinha", "🐔 Galinha"], ["caldeirao", "🍲 Caldeirão"], ["mergulho", "🤿 Mergulho"], ["charme", "😎 Charme"], ["corda", "🧸 Boneco de corda"], ["balanco", "🎵 Balanço"], ["patinete", "🛴 Patinete"],
		["breque", "🧢 Breque"], ["chao", "🌀 Pé no chão"]]],
	["Acrobacia", [["mortal", "🤸 Mortal"], ["estrela", "⭐ Estrela"], ["cambalhota", "🥎 Cambalhota"], ["moinho", "🌬 Moinho"], ["chute", "🦵 Voadora"], ["aviao", "✈ Aviãozinho"], ["boxe", "🥊 Boxe"]]],
	["Zoeira", [["gargalhada", "🤣 Gargalhada"], ["rir", "😂 Rir"], ["facepalm", "🤦 Não acredito"], ["chorar", "😭 Chorar"], ["bravo", "😡 Bravo"], ["desmaiar", "😵 Desmaiar"], ["nadar", "🏊 Nadar no seco"],
		["sorrateiro", "🥷 Sorrateiro"], ["esteira", "🏃 Esteira"]]],
]

var aba := 0
var escolha := -1
var _vec := Vector2.ZERO
var _figs: Array[Control] = []
var _titulo: Label
var _nome: Label              # nome do emote no meio da roda


static func existe(nome: String) -> bool:
	return ABAS.any(func(a): return a[1].any(func(e): return e[0] == nome))


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	visible = false
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var bg := Panel.new()
	var sb := StyleBoxFlat.new()
	sb.bg_color = Color(0.05, 0.03, 0.04, 0.7)
	sb.set_corner_radius_all(195)
	sb.border_color = Color(1, 0.85, 0.4, 0.6)
	sb.set_border_width_all(3)
	bg.add_theme_stylebox_override("panel", sb)
	bg.size = Vector2(390, 390)
	bg.position = Vector2(-195, -195)
	bg.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(bg)
	_titulo = Label.new()
	_titulo.add_theme_font_size_override("font_size", 14)
	_titulo.add_theme_constant_override("outline_size", 6)
	_titulo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_titulo.size = Vector2(420, 30)
	_titulo.position = Vector2(-210, -232)
	add_child(_titulo)
	_nome = Label.new()
	_nome.size = Vector2(170, 90)
	_nome.position = Vector2(-85, -45)
	_nome.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_nome.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_nome.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_nome.add_theme_font_size_override("font_size", 24)
	_nome.add_theme_constant_override("outline_size", 8)
	_nome.add_theme_color_override("font_outline_color", Color(0.05, 0.03, 0.04))
	_nome.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_nome)
	enche()


## Põe os emotes da aba atual em volta da roda.
func enche() -> void:
	for l in _figs:
		l.queue_free()
	_figs.clear()
	var list: Array = ABAS[aba][1]
	for i in list.size():
		var a := -PI / 2 + TAU * i / list.size()
		var l: Control
		var p := "res://assets/icons/emote_%s.png" % list[i][0]
		if ResourceLoader.exists(p):   # silhueta do boneco fazendo a pose
			var tr := TextureRect.new()
			tr.texture = load(p)
			tr.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
			tr.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
			l = tr
		else:
			var lb := Label.new()
			lb.text = str(list[i][1]).split(" ")[0]
			lb.add_theme_font_size_override("font_size", 30)
			lb.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			lb.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			l = lb
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		l.size = Vector2(62, 62)
		l.pivot_offset = l.size / 2
		l.position = Vector2(cos(a), sin(a)) * 140.0 - l.size / 2
		add_child(l)
		_figs.append(l)
	var parts: Array = []
	for k in ABAS.size():
		parts.append(("● %s" if k == aba else "%s") % ABAS[k][0])
	_titulo.text = "   ".join(parts)
	_pinta()


func abre() -> void:
	_vec = Vector2.ZERO
	visible = true
	_pinta()


## Fecha e devolve o emote escolhido ("" = nenhum).
func fecha() -> String:
	if not visible:
		return ""
	visible = false
	return str(ABAS[aba][1][escolha][0]) if escolha != -1 else ""


## Mouse escolhe; rodinha, Tab e números trocam a aba. Devolve se usou o evento.
func evento(e: InputEvent) -> bool:
	if not visible:
		return false
	if e is InputEventMouseMotion:
		_vec = (_vec + e.relative).limit_length(120.0)
		_pinta()
		return true
	var nt := aba
	if e is InputEventMouseButton and e.pressed:
		if e.button_index == MOUSE_BUTTON_WHEEL_DOWN: nt += 1
		elif e.button_index == MOUSE_BUTTON_WHEEL_UP: nt -= 1
	elif e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_TAB: nt += 1
		elif e.keycode >= KEY_1 and e.keycode < KEY_1 + ABAS.size(): nt = e.keycode - KEY_1
	if nt == aba:
		return false
	aba = posmod(nt, ABAS.size())
	enche()
	return true


func _pinta() -> void:
	escolha = -1
	var n := _figs.size()
	if _vec.length() > 30.0 and n > 0:
		escolha = int(fposmod(_vec.angle() + PI / 2 + PI / n, TAU) / (TAU / n)) % n
	for i in n:
		_figs[i].scale = Vector2.ONE * (1.25 if i == escolha else 1.0)
		_figs[i].modulate = Color(1, 0.85, 0.4) if i == escolha else Color(1, 1, 1, 0.85)
	var nome := str(ABAS[aba][1][escolha][1]) if escolha != -1 else ""
	_nome.text = nome.substr(nome.find(" ") + 1) if nome != "" else str(ABAS[aba][0])
	_nome.modulate = Color(1, 0.88, 0.5) if nome != "" else Color(1, 1, 1, 0.55)
