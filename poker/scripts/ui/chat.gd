## Chat de digitar, no canto de baixo, à esquerda, em todas as cenas (fica na raiz; quem cria é o Settings). "/" abre, Enter manda, Tab troca a aba,
## Esc fecha. Mundo = gente e bichos (e os bichos escutam o que se escreve ali); Players = só gente.
extends CanvasLayer

const UITema := preload("res://scripts/ui/ui_theme.gd")
const Hud := preload("res://scripts/ui/hud.gd")
const Idioma := preload("res://scripts/idioma.gd")
const LUGAR := Vector2(14, 48)   # da esquerda e de baixo: em cima do microfone
const MAX := 60
const MOSTRA := 8
const LETRAS := 160
const CORES := ["ffcf6b", "8fd3ff", "ffa28f", "b6e88a", "d9b0ff", "ffb7dc", "9fe8d2", "f2e08a"]

static var aberto := false      # digitando: ninguém anda nem usa atalho (teclas.gd, lobby.gd)
static var linhas: Array = []   # [nome, texto, é gente]
static var eu: CanvasLayer

var so_gente := false
var texto := ""
var _painel: PanelContainer
var _abas: Array = []
var _corpo: RichTextLabel
var _campo: Label
var _some := 0.0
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
	for t in ["Mundo", "Players"]:
		var l := Hud.texto(t, 13, Color.WHITE)
		l.mouse_filter = Control.MOUSE_FILTER_STOP
		l.gui_input.connect(func(e: InputEvent):
			if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
				so_gente = t == "Players"
				_desenha())
		h.add_child(l)
		_abas.append(l)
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


func _process(delta: float) -> void:
	var r := get_parent()
	if get_index() != r.get_child_count() - 1:   # a última da raiz recebe a tecla primeiro
		r.move_child(self, -1)
	if _painel.visible:   # cresce para cima
		_painel.position = Vector2(LUGAR.x, chao(self) - LUGAR.y - _painel.size.y)
	if aberto:
		_pisca += delta
		_campo.text = texto + ("|" if fmod(_pisca, 1.0) < 0.55 else " ")
	elif _some > 0.0:
		_some -= delta
		_painel.modulate.a = clampf(_some, 0.0, 1.0)
		if _some <= 0.0:
			_painel.visible = false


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
	return maxf(y, n.get_viewport().get_visible_rect().size.y - 110.0)   # (as bandejas de cartas são altas e vazias dos lados)


## Não abre no menu, com o celular escrevendo ou com outro campo de texto aberto.
func _pode() -> bool:
	var c := get_tree().current_scene
	if c == null or c.scene_file_path.ends_with("menu.tscn"):
		return false
	var cel: Variant = c.get("celular")
	if cel is Object and is_instance_valid(cel) and cel.get("digitando") == true:
		return false
	var f := get_viewport().gui_get_focus_owner()
	return not (f is LineEdit or f is TextEdit)


func _abre() -> void:
	aberto = true
	texto = ""
	_pisca = 0.0
	_painel.modulate.a = 1.0
	_desenha()


func _fecha() -> void:
	aberto = false
	_some = 0.0
	_painel.visible = false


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
	if aberto:
		_desenha()
	elif gente:   # chegou recado: mostra um instante
		_some = 8.0
		_painel.modulate.a = 1.0
		_desenha()


func _desenha() -> void:
	var l := linhas.filter(func(x): return x[2] or (aberto and not so_gente)).slice(-MOSTRA if aberto else -4)
	_corpo.text = "\n".join(l.map(func(x): return "[color=#%s]%s[/color]  %s" % [CORES[absi(hash(x[0])) % CORES.size()], str(x[0]).replace("[", "[lb]"), str(x[1]).replace("[", "[lb]")]))
	if l.is_empty():
		_corpo.text = Idioma.t("Ninguém falou nada ainda.")
	_abas[0].get_parent().visible = aberto
	_campo.visible = aberto
	_abas[0].modulate = Color("ffcf6b") if not so_gente else Color(1, 1, 1, 0.5)
	_abas[1].modulate = Color("ffcf6b") if so_gente else Color(1, 1, 1, 0.5)
	_painel.visible = true
	_painel.reset_size()
