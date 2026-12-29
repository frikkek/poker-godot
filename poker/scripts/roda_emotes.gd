## Roda de emotes, a mesma no salão e nas mesas (segurar B; rodinha do mouse, Tab ou os números trocam a aba).
extends Control

const ABAS := [
	["Gestos", [["acenar", "Acenar"], ["comemorar", "Comemorar"], ["palmas", "Palmas"], ["joinha", "Joinha"], ["pensar", "Pensar"], ["flexao", "Músculo"],
		["magia", "Magia"], ["empurrar", "Parede invisível"]]],
	["Brasil", [["samba", "Samba"], ["forro", "Forró"], ["frevo", "Frevo"], ["passinho", "Passinho"], ["ginga", "Ginga"], ["lambada", "Lambada"], ["agachadinho", "Agachadinho"],
		["onda", "Onda"], ["requebra", "Requebra"], ["passarinho", "Passarinho"]]],
	["Clássicos", [["disco", "Discoteca"], ["twist", "Twist"], ["macarena", "Macarena"], ["charleston", "Charleston"], ["salsa", "Salsa"], ["cossaco", "Dança russa"], ["egipcio", "Egípcio"],
		["sapateado", "Sapateado"], ["deslize", "Deslize"], ["robo", "Robô"]]],
	["Festa", [["galinha", "Galinha"], ["caldeirao", "Caldeirão"], ["mergulho", "Mergulho"], ["charme", "Charme"], ["corda", "Boneco de corda"], ["balanco", "Balanço"], ["patinete", "Patinete"],
		["breque", "Breque"], ["chao", "Pé no chão"]]],
	["Acrobacia", [["mortal", "Mortal"], ["estrela", "Estrela"], ["cambalhota", "Cambalhota"], ["moinho", "Moinho"], ["chute", "Voadora"], ["aviao", "Aviãozinho"], ["boxe", "Boxe"]]],
	["Olhões", [["olho_salta", "Olho saltado"], ["olho_cone", "Olho de lança"], ["olho_funil", "Olho de funil"], ["olho_fila", "Fila de olhos"], ["olho_soltos", "Olhos fujões"], ["olho_amor", "Apaixonado"]]],
	["Zoeira", [["gargalhada", "Gargalhada"], ["rir", "Rir"], ["facepalm", "Não acredito"], ["chorar", "Chorar"], ["bravo", "Bravo"], ["ragdoll", "Boneco mole"], ["desmaiar", "Desmaiar"], ["nadar", "Nadar no seco"],
		["sorrateiro", "Sorrateiro"], ["esteira", "Esteira"]]],
]

## Caras dos olhos: ligam, desligam e se misturam (clique com a roda aberta); ficam até desligar.
const OLHOS := [["Olhos", [["olho:0", "Bravo"], ["olho:1", "Triste"], ["olho:2", "Desconfiado"], ["olho:3", "Com sono"], ["olho:4", "Maluco"], ["olho:5", "Feliz"], ["olho:x", "Normal"]]]]
static var cara := 0     # as minhas, um bit cada (vale no salão e nas mesas)
var _clicou := false

## Tudo na mesma roda: olhos, mãos e corpo, no salão e nas mesas.
const MAOS := [["Mãos", [["mao:joinha", "Joinha"], ["mao:negativo", "Negativo"], ["mao:ok", "Perfeito"], ["mao:paz", "Paz e amor"], ["mao:rock", "Rock"], ["mao:beijo", "Mandar beijo"], ["mao:xiu", "Silêncio"],
	["mao:vem", "Vem cá"], ["mao:para", "Pode parar"], ["mao:dinheiro", "Dinheiro"], ["mao:pirado", "Pirado"], ["mao:degola", "Já era!"], ["mao:dedo", "Dedo do meio"]]]]
var abas: Array = ABAS
var aba := 0
var escolha := -1
var _vec := Vector2.ZERO
var _figs: Array[Control] = []
var _nome: Label              # nome do emote no meio da roda
var _abas: Array[Label] = []
const RAIO := 158.0
const COR := [Color("f0483e"), Color("2f9e55"), Color("8a5cf0"), Color("e8792b"), Color("2f8fe0"), Color("d9488b"), Color("c79a2a"), Color("3aa6a0"), Color("b8563a")]


static func existe(nome: String) -> bool:
	return ABAS.any(func(a): return a[1].any(func(e): return e[0] == nome))


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	visible = false
	abas = OLHOS + MAOS + ABAS
	aba = 2
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	var x := 0.0
	for k in abas.size():   # abas em cima, cada uma com o seu número
		var l := Label.new()
		l.text = "%d  %s" % [k + 1, tr(abas[k][0])]
		l.add_theme_font_size_override("font_size", 16)
		l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
		l.mouse_filter = Control.MOUSE_FILTER_IGNORE
		var w := l.get_theme_font("font").get_string_size(l.text, HORIZONTAL_ALIGNMENT_LEFT, -1, 16).x + 30.0
		l.size = Vector2(w, 32)
		l.position = Vector2(x, -264)
		x += w + 6.0
		add_child(l)
		_abas.append(l)
	for l in _abas:
		l.position.x -= x / 2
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


## Fatias de anel, como na rodinha de instrumentos.
func _draw() -> void:
	var n := _figs.size()
	for i in n:
		var c := -PI / 2 + TAU * i / n
		var m := PI / n - 0.015
		var pts := PackedVector2Array()
		for q in 13:
			pts.append(Vector2.from_angle(c - m + 2.0 * m * q / 12) * (218.0 if i == escolha else 211.0))
		for q in 13:
			pts.append(Vector2.from_angle(c + m - 2.0 * m * q / 12) * 97.0)
		draw_colored_polygon(pts, Color(COR[aba], 0.95) if i == escolha else Color(COR[aba], 0.5) if _ligada(i) else Color(0.06, 0.05, 0.07, 0.86))
	draw_circle(Vector2.ZERO, 91.0, Color(0.06, 0.05, 0.07, 0.9), true, -1.0, true)


## Põe os emotes da aba atual em volta da roda.
func enche() -> void:
	for l in _figs:
		l.queue_free()
	_figs.clear()
	var list: Array = abas[aba][1]
	for i in list.size():
		var tr_ := TextureRect.new()
		tr_.texture = load(figura(list[i][0]))
		tr_.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		tr_.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_CENTERED
		tr_.mouse_filter = Control.MOUSE_FILTER_IGNORE
		tr_.size = Vector2(70, 70)
		tr_.pivot_offset = tr_.size / 2
		tr_.position = Vector2.from_angle(-PI / 2 + TAU * i / list.size()) * RAIO - tr_.size / 2
		add_child(tr_)
		_figs.append(tr_)
	for k in _abas.size():
		var sb := StyleBoxFlat.new()
		sb.bg_color = Color(COR[k], 0.95) if k == aba else Color(0.06, 0.05, 0.07, 0.8)
		sb.set_corner_radius_all(16)
		_abas[k].add_theme_stylebox_override("normal", sb)
		_abas[k].modulate.a = 1.0 if k == aba else 0.75
	_pinta()


static func figura(id: String) -> String:
	if id.contains(":"):
		return "res://assets/icons/%s_%s.svg" % ["gesto" if id.begins_with("mao:") else "olhos", id.get_slice(":", 1)]
	return "res://assets/icons/emote_%s.svg" % id


func _ligada(i: int) -> bool:
	var id := str(abas[aba][1][i][0])
	return id.begins_with("olho:") and id != "olho:x" and cara & (1 << int(id.substr(5))) != 0


## Liga ou desliga uma cara (no máximo três juntas).
static func troca_cara(id: String) -> void:
	if id == "olho:x":
		cara = 0
		return
	var b := 1 << int(id.substr(5))
	if cara & b == 0:
		var n := 0
		for k in 6:
			n += (cara >> k) & 1
		if n >= 3:
			return
	cara ^= b


func abre() -> void:
	_clicou = false
	_vec = Vector2.ZERO
	visible = true
	_pinta()


## Fecha e devolve o emote escolhido ("" = nenhum).
func fecha() -> String:
	if not visible:
		return ""
	visible = false
	var id := str(abas[aba][1][escolha][0]) if escolha != -1 else ""
	if id.begins_with("olho:"):   # já ligou no clique: soltar a tecla só fecha
		if not _clicou:
			troca_cara(id)
		return ""
	return id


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
		elif e.button_index == MOUSE_BUTTON_LEFT:
			if escolha != -1 and str(abas[aba][1][escolha][0]).begins_with("olho:"):
				troca_cara(str(abas[aba][1][escolha][0]))
				_clicou = true
				_pinta()
			return true
	elif e is InputEventKey and e.pressed and not e.echo:
		if e.keycode == KEY_TAB: nt += 1
		elif e.keycode >= KEY_1 and e.keycode < KEY_1 + abas.size(): nt = e.keycode - KEY_1
	if nt == aba:
		return false
	aba = posmod(nt, abas.size())
	enche()
	return true


func _pinta() -> void:
	escolha = -1
	var n := _figs.size()
	if _vec.length() > 30.0 and n > 0:
		escolha = int(fposmod(_vec.angle() + PI / 2 + PI / n, TAU) / (TAU / n)) % n
	for i in n:
		_figs[i].scale = Vector2.ONE * (1.2 if i == escolha else 1.0)
	_nome.text = str(abas[aba][1][escolha][1]) if escolha != -1 else str(abas[aba][0])
	if aba == 0 and escolha == -1:
		_nome.text = tr("Clique liga e mistura")
	_nome.add_theme_font_size_override("font_size", 19 if aba == 0 and escolha == -1 else 24)
	_nome.modulate = Color.WHITE if escolha != -1 else Color(1, 1, 1, 0.55)
	queue_redraw()
