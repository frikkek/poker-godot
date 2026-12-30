## Chat de digitar, no canto de baixo, à esquerda, em todas as cenas (fica na raiz; quem cria é o Settings). "/" abre, Enter manda, Tab troca a aba,
## Esc fecha. O ícone da esquerda (ou "/" duas vezes) guarda o chat; o microfone fica na mesma linha. Mundo = gente e bichos (e os bichos escutam o que se escreve ali); Players = só gente.
extends CanvasLayer

const UITema := preload("res://scripts/ui/ui_theme.gd")
const Hud := preload("res://scripts/ui/hud.gd")
const Teclas := preload("res://scripts/teclas.gd")
const Idioma := preload("res://scripts/idioma.gd")
const LUGAR := Vector2(14, 8)   # da esquerda e de baixo
const MAX := 60
const MOSTRA := 8
const LETRAS := 160
const CORES := ["ffcf6b", "8fd3ff", "ffa28f", "b6e88a", "d9b0ff", "ffb7dc", "9fe8d2", "f2e08a"]

static var aberto := false      # digitando: ninguém anda nem usa atalho (teclas.gd, lobby.gd)
static var guardado := false    # só o ícone e o microfone à mostra
static var linhas: Array = []   # [nome, texto, é gente]
static var eu: CanvasLayer

var so_gente := false
var texto := ""
var _painel: PanelContainer
var _abas: Array = []
var _corpo: RichTextLabel
var _campo: Label
var _icone: TextureRect
var _mic: TextureRect
var _corte: Line2D
var _mic_txt: Label
var _calado := 0.0
var _pisca := 0.0


func _init() -> void:
	layer = 60
	name = "Chat"
	process_mode = Node.PROCESS_MODE_ALWAYS


func _ready() -> void:
	eu = self
	_painel = PanelContainer.new()
	_painel.add_theme_stylebox_override("panel", Hud.caixa(Color(0.06, 0.045, 0.06, 0.42), 10, 9, 6))
	_painel.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_painel.visible = false
	add_child(_painel)
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", 4)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_painel.add_child(v)
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 14)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(h)
	_icone = UITema.figura("chat-circle", 18)
	_icone.mouse_filter = Control.MOUSE_FILTER_STOP
	_icone.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	_icone.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			_icone.accept_event()
			_guarda(not guardado))
	h.add_child(_icone)
	for t in ["Mundo", "Players"]:
		var l := Hud.texto(t, 13, Color.WHITE)
		l.mouse_filter = Control.MOUSE_FILTER_STOP
		l.gui_input.connect(func(e: InputEvent):
			if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
				so_gente = t == "Players"
				_desenha())
		h.add_child(l)
		_abas.append(l)
	_mic = UITema.figura("microphone", 18)
	_mic.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(_mic)
	_corte = Line2D.new()   # cortado = ninguém te ouve
	_corte.points = PackedVector2Array([Vector2(1, 1), Vector2(17, 17)])
	_corte.width = 2.5
	_mic.add_child(_corte)
	_mic_txt = Hud.texto("", 13, Color(1, 1, 1, 0.75))
	h.add_child(_mic_txt)
	_corpo = RichTextLabel.new()
	_corpo.bbcode_enabled = true
	_corpo.fit_content = true
	_corpo.scroll_active = false
	_corpo.custom_minimum_size.x = 250
	_corpo.add_theme_font_size_override("normal_font_size", 13)
	_corpo.add_theme_constant_override("outline_size", 4)   # lê bem mesmo com o fundo transparente
	_corpo.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.75))
	_corpo.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_corpo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	v.add_child(_corpo)
	_campo = Hud.texto("", 13, Color.WHITE)
	_campo.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_campo.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_campo.custom_minimum_size.x = 250
	_campo.add_theme_stylebox_override("normal", Hud.caixa(Color(0, 0, 0, 0.3), 7, 7, 3))
	v.add_child(_campo)
	Net.lobby_event.connect(func(kind: String, d: Array, _de: int):
		if kind == "chat" and d.size() == 2:
			entra(str(d[1]).left(16), str(d[0]).left(LETRAS), true))
	_desenha()


func _process(delta: float) -> void:
	var r := get_parent()
	if get_index() != r.get_child_count() - 1:   # a última da raiz recebe a tecla primeiro
		r.move_child(self, -1)
	_painel.visible = aberto or _no_jogo()
	_painel.modulate.a = 1.0 if aberto else 0.8
	if _painel.visible:   # cresce para cima
		_mic_tick(delta)
		_painel.position = Vector2(LUGAR.x, chao(self) - LUGAR.y - _painel.size.y)
	if aberto:
		_pisca += delta
		_campo.text = texto + ("|" if fmod(_pisca, 1.0) < 0.55 else " ")


func _no_jogo() -> bool:
	var c := get_tree().current_scene
	return c != null and not c.scene_file_path.ends_with("menu.tscn")


func _mic_tick(delta: float) -> void:
	_calado = 0.0 if Settings.mic_peak > 0.002 else _calado + delta
	var ouve: bool = Settings.mic_aberto() and _calado < 6.0
	_corte.visible = not ouve
	_mic.modulate = Color(0.5, 1, 0.6) if ouve and Settings.talking else (Color(1, 1, 1, 0.7) if ouve else Color(1, 0.45, 0.38, 0.9))
	var antes := _mic_txt.text
	_mic_txt.text = "%s  %s" % [Teclas.nome(KEY_Z), tr("falar" if Settings.modo_mic == 1 else ("mutar" if Settings.mic_aberto() else "abrir"))]
	if antes != _mic_txt.text:
		_painel.reset_size()


func _guarda(sim: bool) -> void:
	guardado = sim
	aberto = false
	_desenha()


func _input(e: InputEvent) -> void:
	if not e is InputEventKey:
		return
	if not aberto:
		if e.pressed and not e.echo and e.unicode == 47 and _pode():
			_abre()
			get_viewport().set_input_as_handled()
		return
	get_viewport().set_input_as_handled()
	if not e.pressed:
		return
	if texto == "" and e.unicode == 47:   # "/" de novo, sem ter escrito nada: guarda
		_guarda(true)
		return
	match e.keycode:
		KEY_ENTER, KEY_KP_ENTER: _manda()
		KEY_ESCAPE: _fecha()
		KEY_TAB:
			so_gente = not so_gente
			_desenha()
		KEY_BACKSPACE: texto = texto.left(-1)
		_:
			if e.unicode >= 32 and e.unicode != 127 and texto.length() < LETRAS:
				texto += char(e.unicode)


## Altura da tela onde começa a barra de baixo do jogo (ou o fim da tela, se não tem barra).
static func chao(n: Node) -> float:
	var y := n.get_viewport().get_visible_rect().size.y
	for b in n.get_tree().get_nodes_in_group("barra_de_baixo"):
		if b.is_visible_in_tree() and b.size.y > 1.0:
			y = minf(y, b.global_position.y)
	var cena := n.get_tree().current_scene
	if cena != null and cena.scene_file_path.ends_with("/arena.tscn"):
		y = minf(y, n.get_viewport().get_visible_rect().size.y - 64.0)
	return y


## Não abre no menu, com o celular escrevendo ou com outro campo de texto aberto.
func _pode() -> bool:
	var c := get_tree().current_scene
	if not _no_jogo():
		return false
	var cel: Variant = c.get("celular")
	if cel is Object and is_instance_valid(cel) and cel.get("digitando") == true:
		return false
	var f := get_viewport().gui_get_focus_owner()
	return not (f is LineEdit or f is TextEdit)


func _abre() -> void:
	aberto = true
	guardado = false
	texto = ""
	_pisca = 0.0
	_desenha()


func _fecha() -> void:
	aberto = false
	_desenha()


func _manda() -> void:
	var t := texto.strip_edges()
	_fecha()
	if t == "":
		return
	var nome: String = Settings.player_name if Settings.player_name != "" else "Eu"
	entra(nome, t, true)
	Net.lobby_event_send("chat", [t, nome])
	if not so_gente and Settings.ouvido != null:   # no Mundo, os bichos escutam como se fosse falado
		Settings.ouvido.ouvi.emit(t)


## Fala de bicho (papo.gd): só aparece com o chat aberto, na aba Mundo.
static func bicho(nome: String, t: String) -> void:
	if eu != null:
		eu.entra(nome, t, false)


func entra(nome: String, t: String, gente: bool) -> void:
	linhas.append([nome, t.replace("\n", " "), gente])
	if linhas.size() > MAX:
		linhas.pop_front()
	_desenha()


func _desenha() -> void:
	var l := linhas.filter(func(x): return x[2] or not so_gente).slice(-MOSTRA if aberto else -4)
	_corpo.text = "\n".join(l.map(func(x): return "[color=#%s]%s[/color]  %s" % [CORES[absi(hash(x[0])) % CORES.size()], str(x[0]).replace("[", "[lb]"), str(x[1]).replace("[", "[lb]")]))
	_corpo.visible = not guardado and not l.is_empty()
	for x in _abas:
		x.visible = not guardado
	_campo.visible = aberto
	_abas[0].modulate = Color("ffcf6b") if not so_gente else Color(1, 1, 1, 0.5)
	_abas[1].modulate = Color("ffcf6b") if so_gente else Color(1, 1, 1, 0.5)
	_painel.reset_size()
