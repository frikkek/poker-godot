## Microfone no canto de baixo, à esquerda, nos jogos em rede: verde = estão te ouvindo, vermelho cortado = mutado.
extends CanvasLayer

const T := preload("res://scripts/ui/ui_theme.gd")
const Teclas := preload("res://scripts/teclas.gd")
var fig: TextureRect
var barra: Line2D
var h: HBoxContainer
var texto: Label


func _ready() -> void:
	layer = 40
	h = HBoxContainer.new()
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_theme_constant_override("separation", 6)
	add_child(h)
	fig = T.figura("microphone", 22)
	fig.mouse_filter = Control.MOUSE_FILTER_IGNORE
	h.add_child(fig)
	barra = Line2D.new()
	barra.points = PackedVector2Array([Vector2(1, 1), Vector2(21, 21)])
	barra.width = 3.0
	fig.add_child(barra)
	texto = Label.new()
	texto.add_theme_font_size_override("font_size", 13)
	texto.add_theme_constant_override("outline_size", 5)
	texto.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.7))
	texto.modulate = Color(1, 1, 1, 0.75)
	h.add_child(texto)


func _process(_delta: float) -> void:
	if not visible:
		return
	h.position = Vector2(16, preload("res://scripts/ui/chat.gd").chao(self) - 38)   # em cima da barra do jogo e embaixo do chat
	var aberto: bool = Settings.mic_aberto()
	barra.visible = not aberto
	fig.modulate = Color(0.5, 1, 0.6) if aberto and Settings.talking else (Color(1, 1, 1, 0.55) if aberto else Color(1, 0.45, 0.38, 0.9))
	texto.text = "%s  %s" % [Teclas.nome(KEY_Z), tr("falar" if Settings.modo_mic == 1 else ("mutar" if aberto else "abrir"))]
