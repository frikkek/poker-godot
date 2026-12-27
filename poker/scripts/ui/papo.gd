## O que os bichos falam durante o jogo, num chatzinho no canto esquerdo. Fica escondido: só o ícone (com quantas falas
## novas). Mouse em cima = abre; clique = deixa aberto. Quem não entende a voz (jogo em inglês enquanto as vozes são em
## português, ou fala sem gravação) vê a última frase aparecer um instante do lado do ícone.
extends CanvasLayer

const UITema := preload("res://scripts/ui/ui_theme.gd")
const Hud := preload("res://scripts/ui/hud.gd")
const Chars := preload("res://scripts/characters.gd")
const Idioma := preload("res://scripts/idioma.gd")
const Fala := preload("res://scripts/fala.gd")
const MAX := 9
const CORES := ["ffcf6b", "8fd3ff", "ffa28f", "b6e88a", "d9b0ff", "ffb7dc", "9fe8d2", "f2e08a"]

var linhas: Array = []        # [nome, texto já na língua da tela]
var novas := 0
var _botao: Button
var _conta: Label
var _painel: PanelContainer
var _texto: RichTextLabel
var _espia: PanelContainer
var _espia_texto: RichTextLabel
var _some: Tween
var _preso := false


## Guarda uma fala no chat da cena (cria o chat na primeira vez).
static func diz(cena: Node, look: String, texto: String) -> void:
	if texto == "" or not cena.is_inside_tree():
		return
	var p: CanvasLayer = cena.get_node_or_null("Papo")
	if p == null:
		p = new()
		p.name = "Papo"
		cena.add_child(p)
	p.entra(look, texto)


func _init() -> void:
	layer = 2


func _ready() -> void:
	_botao = UITema.botao_icone("chat-circle", "", _prende, 38)
	_botao.set_anchors_and_offsets_preset(Control.PRESET_CENTER_LEFT)
	_botao.position.x += 10
	_botao.modulate.a = 0.75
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
	_botao.mouse_entered.connect(_abre)
	_botao.mouse_exited.connect(func(): _painel.visible = _preso)
	_atualiza()


func _quadro(larg: float) -> Array:
	var q := PanelContainer.new()
	q.add_theme_stylebox_override("panel", Hud.caixa(Color(0.06, 0.045, 0.06, 0.9), 12, 14, 9))
	q.set_anchors_preset(Control.PRESET_CENTER_LEFT)
	q.grow_vertical = Control.GROW_DIRECTION_BOTH
	q.offset_left = 58
	q.offset_right = 58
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


func entra(look: String, texto: String) -> void:
	var nome := "Maçã" if look == "maca" else str(Chars.by_id(look).get("name", look))
	linhas.append([Idioma.t(nome), Idioma.t(texto)])
	if linhas.size() > MAX:
		linhas.pop_front()
	if not _painel.visible:
		novas += 1
		if Idioma.ligado() or Fala.recorded(look, texto) == null:
			_mostra_uma(linhas[-1])
	_atualiza()


## Legenda de um instante, do lado do ícone.
func _mostra_uma(l: Array) -> void:
	_espia_texto.text = _linha(l)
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
