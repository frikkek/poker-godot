## O que os bichos falam durante o jogo, num chatzinho no canto de cima, à esquerda. Fica escondido: o ícone (com quantas
## falas novas) só aparece com o mouse perto do canto. Clique nele = abre; clique de novo = esconde tudo. Quem não entende a
## voz (jogo em inglês enquanto as vozes são em português, ou fala sem gravação) vê a última frase um instante; clicar nela some.
extends CanvasLayer

const UITema := preload("res://scripts/ui/ui_theme.gd")
const Hud := preload("res://scripts/ui/hud.gd")
const Chars := preload("res://scripts/characters.gd")
const Idioma := preload("res://scripts/idioma.gd")
const Fala := preload("res://scripts/fala.gd")
const Chat := preload("res://scripts/ui/chat.gd")
const MAX := 9
const CANTO := Vector2(14, 92)      # embaixo do enfeite do canto e das fichas de quem joga
const PERTO := Rect2(0, 0, 190, 190)
const CORES := ["ffcf6b", "8fd3ff", "ffa28f", "b6e88a", "d9b0ff", "ffb7dc", "9fe8d2", "f2e08a"]

var linhas: Array = []        # [nome, texto já na língua da tela]
var novas := 0
var _ultimas: Array = []       # [linha, quando]: as que ainda estão à mostra
var _botao: Button
var _conta: Label
var _painel: PanelContainer
var _texto: RichTextLabel
var _espia: PanelContainer
var _espia_texto: RichTextLabel
var _some: Tween
var _preso := false


## Guarda uma fala no chat da cena (cria o chat na primeira vez).
## vivo = as últimas falas ficam à mostra um tempo, sem precisar abrir (salão com "Nomes e falas: no chat").
static func diz(cena: Node, look: String, texto: String, vivo := false) -> void:
	if texto == "" or cena == null or not cena.is_inside_tree():
		return
	var p: CanvasLayer = cena.get_node_or_null("Papo")
	if p == null:
		p = new()
		p.name = "Papo"
		cena.add_child(p)
	p.entra(look, texto, vivo)


func _init() -> void:
	layer = 2


func _ready() -> void:
	_botao = UITema.botao_icone("chat-circle", "", _prende, 38)
	_botao.position = CANTO
	_botao.modulate.a = 0.0
	_botao.visible = false
	add_child(_botao)
	_conta = Hud.texto("", 12, Color.WHITE)
	_conta.position = Vector2(25, -7)
	_conta.custom_minimum_size = Vector2(18, 18)
	_conta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	var bola := StyleBoxFlat.new()
	bola.bg_color = UITema.RED
	bola.set_corner_radius_all(9)
	_conta.add_theme_stylebox_override("normal", bola)
	_conta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_botao.add_child(_conta)
	var a := _quadro(330.0)
	_painel = a[0]
	_texto = a[1]
	a = _quadro(300.0)
	_espia = a[0]
	_espia_texto = a[1]
	_espia.mouse_filter = Control.MOUSE_FILTER_STOP
	_espia.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			_espia.accept_event()
			novas = 0
			_espia.visible = false
			_atualiza())
	_atualiza()


func _process(delta: float) -> void:
	var quer := _preso or (Input.mouse_mode == Input.MOUSE_MODE_VISIBLE and PERTO.has_point(_botao.get_global_mouse_position()))
	quer = quer and (_preso or Chat.eu == null or Chat.guardado)
	_botao.modulate.a = move_toward(_botao.modulate.a, 0.9 if quer else 0.0, delta * 5.0)
	_botao.visible = _botao.modulate.a > 0.01
	_espia.position.x = CANTO.x + (46.0 if _botao.visible else 0.0)


func _quadro(larg: float) -> Array:
	var q := PanelContainer.new()
	q.add_theme_stylebox_override("panel", Hud.caixa(Color(0.06, 0.045, 0.06, 0.9), 12, 14, 9))
	q.position = CANTO + Vector2(46, 0)
	q.mouse_filter = Control.MOUSE_FILTER_IGNORE
	q.visible = false
	add_child(q)
	var r := RichTextLabel.new()
	r.bbcode_enabled = true
	r.fit_content = true
	r.scroll_active = false
	r.custom_minimum_size.x = larg
	r.add_theme_font_size_override("normal_font_size", 16)
	r.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	r.mouse_filter = Control.MOUSE_FILTER_IGNORE
	q.add_child(r)
	return [q, r]


func _prende() -> void:
	_preso = not _preso
	if _preso:
		_abre()
	else:
		_painel.visible = false


func _abre() -> void:
	novas = 0
	_espia.visible = false
	_painel.visible = true
	_atualiza()


func _linha(l: Array) -> String:
	return "[color=#%s]%s[/color]  %s" % [CORES[absi(hash(l[0])) % CORES.size()], l[0], str(l[1]).replace("[", "[lb]")]


func entra(look: String, texto: String, vivo := false) -> void:
	var nome := "Maçã" if look == "maca" else str(Chars.by_id(look).get("name", look))
	linhas.append([Idioma.t(nome), Idioma.t(texto)])
	Chat.bicho(linhas[-1][0], linhas[-1][1])
	if linhas.size() > MAX:
		linhas.pop_front()
	var no_chat: bool = Chat.eu != null and not Chat.guardado   # já está escrito no chat de baixo
	if not _painel.visible and not no_chat:
		novas += 1
		if vivo:
			_ultimas.append([linhas[-1], Time.get_ticks_msec()])
			_ultimas = _ultimas.filter(func(u): return Time.get_ticks_msec() - u[1] < 9000).slice(-4)
			_mostra_uma(linhas[-1], _ultimas.map(func(u): return u[0]))
		elif Idioma.ligado() or Fala.recorded(look, texto) == null:
			_mostra_uma(linhas[-1])
	_atualiza()


## Legenda de um instante, do lado do ícone.
func _mostra_uma(l: Array, varias: Array = []) -> void:
	_espia_texto.text = _linha(l) if varias.is_empty() else "\n".join(varias.map(_linha))
	_espia.visible = true
	_espia.reset_size()
	_espia.modulate.a = 1.0
	if _some != null:
		_some.kill()
	_some = create_tween()
	_some.tween_interval(clampf(1.8 + str(l[1]).length() * 0.06, 2.4, 6.0))
	_some.tween_property(_espia, "modulate:a", 0.0, 0.35)
	_some.tween_callback(func(): _espia.visible = false)


func _atualiza() -> void:
	_conta.visible = novas > 0
	_conta.text = str(novas) if novas < 10 else "9+"
	_texto.text = "\n".join(linhas.map(_linha)) if not linhas.is_empty() else Idioma.t("Ninguém falou nada ainda.")
	_painel.reset_size()
