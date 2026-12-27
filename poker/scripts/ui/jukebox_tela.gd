## Tela da jukebox e do rádio: o que está tocando, a lista para escolher, volume e de onde vêm as músicas. Tocar daqui muda só no PC de quem escolheu.
## Também mostra o cartãozinho "♪ nome da música" no canto quando troca.
extends Control

const Tema := preload("res://scripts/ui/ui_theme.gd")
const Musica := preload("res://scripts/musica.gd")
const TAM := Vector2(560, 560)
const NEON := [Color(1, 0.3, 0.25), Color(1, 0.72, 0.2), Color(0.3, 0.9, 0.55), Color(0.3, 0.65, 1), Color(0.85, 0.35, 1)]

var tocador: AudioStreamPlayer
var _nome: Label
var _quem: Label
var _lista: VBoxContainer
var _play: Button
var _titulo: Label
var _fonte_b: Button
var _tempo: Control
var _barras: Array = []
var _cartao: PanelContainer
var _cartao_l: Label
var _cartao_t := 0.0
var _feitas: Array = []
var _espectro: AudioEffectSpectrumAnalyzerInstance


func _ready() -> void:
	theme = Tema.build()
	set_anchors_preset(Control.PRESET_CENTER)
	size = TAM
	offset_left = -TAM.x / 2
	offset_right = TAM.x / 2
	offset_top = -TAM.y / 2
	offset_bottom = TAM.y / 2
	mouse_filter = Control.MOUSE_FILTER_STOP
	visible = false
	for k in 24:
		_barras.append(0.0)
	tocador = Musica.pega()
	Net.hook(self, tocador.trocou, _trocou)
	_monta()
	_monta_cartao.call_deferred()


func _texto(t: String, tam: int, c: Color, r: Rect2, gorda := false) -> Label:
	var l := Label.new()
	l.text = t
	l.add_theme_font_size_override("font_size", tam)
	l.add_theme_color_override("font_color", c)
	if gorda:
		l.add_theme_font_override("font", Tema.title_font())
	l.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	l.position = r.position
	l.size = r.size
	l.clip_text = true
	l.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(l)
	return l


func _monta() -> void:
	_titulo = _texto("Jukebox", 30, Tema.GOLD, Rect2(130, 34, 300, 40), true)
	_nome = _texto("", 23, Color.WHITE, Rect2(70, 86, 420, 32), true)
	_nome.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	_quem = _texto("", 14, Color(1, 0.9, 0.7, 0.8), Rect2(70, 116, 420, 20))
	_tempo = Control.new()
	_tempo.position = Vector2(80, 138)
	_tempo.size = Vector2(400, 62)
	_tempo.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_tempo.draw.connect(_desenha_tempo)
	add_child(_tempo)
	var botoes := HBoxContainer.new()
	botoes.position = Vector2(80, 208)
	botoes.size = Vector2(400, 46)
	botoes.alignment = BoxContainer.ALIGNMENT_CENTER
	botoes.add_theme_constant_override("separation", 14)
	add_child(botoes)
	botoes.add_child(Tema.botao_icone("skip-back", "Anterior", func(): tocador.proxima(-1), 44))
	_play = Tema.botao_icone("pause", "Pausar ou continuar", func(): tocador.pausa(), 44)
	botoes.add_child(_play)
	botoes.add_child(Tema.botao_icone("skip-forward", "Próxima", func(): tocador.proxima(), 44))
	botoes.add_child(Tema.botao_icone("radio", "Voltar para a rádio, igual para todos", func():
		tocador.stop()
		tocador.pausada = false
		tocador.stream_paused = false
		tocador.comeca(), 44))
	botoes.add_child(Tema.figura("speaker-high", 26))
	var v := HSlider.new()
	v.custom_minimum_size = Vector2(120, 30)
	v.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	v.max_value = 1.0
	v.step = 0.01
	v.value = Settings.music_volume
	v.focus_mode = Control.FOCUS_NONE
	v.value_changed.connect(func(x: float):
		Settings.music_volume = x
		Settings.apply())
	v.drag_ended.connect(func(_m: bool): Settings.save_settings())
	visibility_changed.connect(func(): v.set_value_no_signal(Settings.music_volume))
	botoes.add_child(v)
	var rolo := ScrollContainer.new()
	rolo.position = Vector2(62, 268)
	rolo.size = Vector2(436, 200)
	rolo.horizontal_scroll_mode = ScrollContainer.SCROLL_MODE_DISABLED
	add_child(rolo)
	_lista = VBoxContainer.new()
	_lista.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	_lista.add_theme_constant_override("separation", 4)
	rolo.add_child(_lista)
	_fonte_b = Tema.botao("Minhas músicas", "folder-open", Tema.BLUE, 15)
	_fonte_b.position = Vector2(80, 478)
	_fonte_b.custom_minimum_size = Vector2(192, 38)
	_fonte_b.focus_mode = Control.FOCUS_NONE
	_fonte_b.pressed.connect(func():
		Settings.jukebox_fonte = 1 - Settings.jukebox_fonte
		if Settings.jukebox_fonte == 0 and Musica.minhas_musicas().is_empty():
			Net.toast("Coloque músicas (.mp3, .ogg ou .wav) na pasta \"musicas\", ao lado do jogo.", 5.0)
		Settings.save_settings()
		Settings.apply()
		_feitas = [])
	add_child(_fonte_b)
	var p := Tema.botao("Abrir a pasta", "folder-open", Color(0.3, 0.29, 0.34), 15)
	p.position = Vector2(288, 478)
	p.custom_minimum_size = Vector2(192, 38)
	p.focus_mode = Control.FOCUS_NONE
	p.pressed.connect(func():
		var d: String = Musica.music_dirs()[0]
		DirAccess.make_dir_recursive_absolute(d)
		OS.shell_open(d))
	add_child(p)


func abre() -> void:
	visible = true
	_feitas = []
	_trocou(tocador.titulo)
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_cartao_t = 0.0
	pivot_offset = TAM / 2
	scale = Vector2(0.85, 0.85)
	create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT).tween_property(self, "scale", Vector2.ONE, 0.2)


func fecha() -> void:
	visible = false
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


## Quem fez (as do cassino são CC BY: o nome tem que aparecer).
func _autor() -> String:
	if tocador.index < 0 or tocador.index >= tocador.faixas.size() or tocador.titulo == "":
		return ""
	var f: String = tocador.faixas[tocador.index]
	return "Kevin MacLeod (incompetech.com) · CC BY 4.0" if f.begins_with("res://assets/musicas/") and not f.contains("/sala/") else ""


func _trocou(t: String) -> void:
	_nome.text = t if t != "" else tr("Pausa entre uma música e outra")
	_quem.text = _autor()
	_marca()
	if t != "" and not visible and _cartao != null:
		_cartao_l.text = t + ("  ·  Kevin MacLeod" if _autor() != "" else "")
		_cartao_t = 4.5


func _refaz() -> void:
	_feitas = tocador.faixas.duplicate()
	for c in _lista.get_children():
		c.queue_free()
	for i in _feitas.size():
		var b := Button.new()
		b.text = str(_feitas[i]).get_file().get_basename().replace("_", " ")
		b.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		b.alignment = HORIZONTAL_ALIGNMENT_LEFT
		b.clip_text = true
		b.icon = Tema.icone("vinyl-record")
		b.add_theme_constant_override("icon_max_width", 18)
		b.add_theme_constant_override("h_separation", 10)
		b.add_theme_font_size_override("font_size", 16)
		b.custom_minimum_size = Vector2(416, 34)
		b.focus_mode = Control.FOCUS_NONE
		b.pressed.connect(tocador.escolhe.bind(i))
		_lista.add_child(b)
	_marca.call_deferred()
	_titulo.text = "Jukebox" if tocador.lugar != "sala" else "Rádio"
	_fonte_b.visible = tocador.lugar != "sala"
	_fonte_b.text = "Músicas do jogo" if Settings.jukebox_fonte == 0 else "Minhas músicas"


func _marca() -> void:
	var k := 0
	for b in _lista.get_children():
		if b.is_queued_for_deletion():
			continue
		var on: bool = k == tocador.index and tocador.titulo != ""
		for st in ["normal", "hover", "pressed"]:
			var s := StyleBoxFlat.new()
			s.bg_color = Color(0.75, 0.2, 0.2, 0.95) if on else (Color(1, 1, 1, 0.16) if st == "hover" else Color(1, 1, 1, 0.07))
			s.set_corner_radius_all(9)
			s.content_margin_left = 12
			s.content_margin_right = 12
			b.add_theme_stylebox_override(st, s)
		k += 1


func _monta_cartao() -> void:
	_cartao = PanelContainer.new()
	var s := StyleBoxFlat.new()
	s.bg_color = Color(0.08, 0.06, 0.09, 0.86)
	s.border_color = Color(1, 0.8, 0.4, 0.4)
	s.set_border_width_all(2)
	s.set_corner_radius_all(18)
	s.content_margin_left = 12
	s.content_margin_right = 16
	s.content_margin_top = 5
	s.content_margin_bottom = 5
	_cartao.add_theme_stylebox_override("panel", s)
	_cartao.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_cartao.theme = theme
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", 9)
	_cartao.add_child(h)
	h.add_child(Tema.figura("music-notes", 18, Tema.GOLD))
	_cartao_l = Label.new()
	_cartao_l.add_theme_font_size_override("font_size", 15)
	_cartao_l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	h.add_child(_cartao_l)
	get_parent().add_child(_cartao)
	_cartao.position = Vector2(-500, 18)


func _process(delta: float) -> void:
	if _cartao != null:
		_cartao_t -= delta
		_cartao.reset_size()
		_cartao.position.x = lerpf(_cartao.position.x, 16.0 if _cartao_t > 0.0 else -_cartao.size.x - 20.0, clampf(delta * 7.0, 0.0, 1.0))
		_cartao.visible = _cartao.position.x > -_cartao.size.x - 10.0 or _cartao_t > 0.0
	if not visible:
		return
	if _feitas != tocador.faixas:
		_refaz()
	_play.icon = Tema.icone("play" if tocador.pausada else "pause")
	if _espectro == null:
		var bus := AudioServer.get_bus_index("Music")
		for i in AudioServer.get_bus_effect_count(bus):
			if AudioServer.get_bus_effect(bus, i) is AudioEffectSpectrumAnalyzer:
				_espectro = AudioServer.get_bus_effect_instance(bus, i)
	for k in _barras.size():
		var a := 45.0 * pow(2.0, k * 0.34)
		var m := _espectro.get_magnitude_for_frequency_range(a, a * 1.27).length() if _espectro != null and tocador.playing and not tocador.pausada else 0.0
		var alvo := clampf((linear_to_db(maxf(m, 0.000001)) + 62.0 + k * 0.7) / 46.0, 0.0, 1.0)
		_barras[k] = maxf(alvo, _barras[k] - delta * 1.6)
	_tempo.queue_redraw()
	queue_redraw()


func _desenha_tempo() -> void:
	var w := _tempo.size.x / _barras.size()
	for k in _barras.size():
		var a := 3.0 + 38.0 * float(_barras[k])
		var c: Color = (NEON[int(k * 5.0 / _barras.size())] as Color).lerp(NEON[mini(4, int(k * 5.0 / _barras.size()) + 1)], fmod(k * 5.0 / _barras.size(), 1.0))
		_tempo.draw_rect(Rect2(k * w + 2, 42 - a, w - 4, a), c)
	var t: float = tocador.get_playback_position() if tocador.stream != null and tocador.playing else 0.0
	var n: float = maxf(1.0, tocador.stream.get_length()) if tocador.stream != null else 1.0
	_tempo.draw_rect(Rect2(0, 50, 400, 5), Color(1, 1, 1, 0.16))
	_tempo.draw_rect(Rect2(0, 50, 400 * t / n, 5), Tema.GOLD)
	_tempo.draw_circle(Vector2(400 * t / n, 52.5), 6, Color.WHITE, true, -1, true)


## Corpo de jukebox: arco em cima, tubos de néon em volta, madeira por fora.
func _arco(m: float, raio: float) -> PackedVector2Array:
	var p := PackedVector2Array()
	var l := m
	var d := TAM.x - m
	var topo := m
	for k in 33:
		var a := PI + PI * k / 32.0
		p.append(Vector2(TAM.x / 2 + cos(a) * (d - l) / 2, topo + raio + sin(a) * raio))
	p.append(Vector2(d, TAM.y - m))
	p.append(Vector2(l, TAM.y - m))
	return p


func _fecha_linha(p: PackedVector2Array) -> PackedVector2Array:
	var q := p.duplicate()
	q.append(p[0])
	return q


func _draw() -> void:
	draw_colored_polygon(_arco(0, 120), Color(0.2, 0.07, 0.04))
	draw_colored_polygon(_arco(5, 118), Color(0.5, 0.2, 0.09))
	var t := Time.get_ticks_msec() / 1000.0
	var g: float = _barras[2]
	for q in [[16.0, 113.0, 9.0], [28.0, 107.0, 5.0]]:
		var p := _arco(q[0], q[1])
		var cores := PackedColorArray()
		for k in p.size():
			var x := fposmod(k / 6.6 - t * 0.35 + q[0] * 0.05, 5.0)
			cores.append((NEON[int(x)] as Color).lerp(NEON[(int(x) + 1) % 5], fmod(x, 1.0)).lightened(0.1 + 0.35 * g))
		cores.append(cores[0])
		var f := _fecha_linha(p)
		var fraco := cores.duplicate()
		for k in fraco.size():
			fraco[k].a = 0.25 + 0.2 * g
		draw_polyline_colors(f, fraco, q[2] * 2.4, true)
		draw_polyline_colors(f, cores, q[2], true)
	draw_colored_polygon(_arco(36, 104), Color(0.1, 0.06, 0.1))
	draw_polyline(_fecha_linha(_arco(36, 104)), Color(0.95, 0.77, 0.4), 3.0, true)
