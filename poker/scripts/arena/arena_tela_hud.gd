## Durante o jogo: vida, munição, tempo, placar curto, quedas e radar. `poe` roda todo quadro: só mexe no que mudou.
extends Control

const P := preload("res://scripts/arena/arena_tela_pecas.gd")
const UITheme := preload("res://scripts/ui/ui_theme.gd")
const Mira := preload("res://scripts/arena/arena_tela_mira.gd")
const Radar := preload("res://scripts/arena/arena_tela_radar.gd")
const QUEDAS := 5
const BARRA := 118.0
const AZUL := Color(0.5, 0.82, 1.0)

var mira: Mira
var radar: Radar
var _v := {}                # último valor de cada coisa
var _borda: TextureRect     # vermelho nas beiradas ao apanhar
var _susto := 0.0
var _fraco := 0.0
var _vida: Label
var _barra: ColorRect
var _perdi: ColorRect       # o pedaço que acabou de sair, some devagar
var _coracao: TextureRect
var _escudo: TextureRect
var _cantos: Array[Control] = []
var _arma: TextureRect
var _pente: Label
var _reserva: Label
var _aba: HBoxContainer
var _aba_n: Label
var _tempo: Label
var _placar: HBoxContainer
var _quedas: VBoxContainer


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	_borda = TextureRect.new()
	var g := GradientTexture2D.new()
	g.width = 128
	g.height = 128
	g.fill = GradientTexture2D.FILL_RADIAL
	g.fill_from = Vector2(0.5, 0.5)
	g.fill_to = Vector2(1.05, 0.95)
	g.gradient = Gradient.new()
	g.gradient.offsets = PackedFloat32Array([0.55, 1.0])
	g.gradient.colors = PackedColorArray([Color(0.85, 0.08, 0.05, 0.0), Color(0.85, 0.08, 0.05, 0.75)])
	_borda.texture = g
	_borda.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_borda.mouse_filter = MOUSE_FILTER_IGNORE
	_borda.visible = false
	add_child(_borda)
	_borda.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mira = Mira.new()
	mira.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(mira)
	mira.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	radar = Radar.new()
	add_child(radar)
	P.prende(radar, 0, 0, 16, 16)
	radar.visible = false
	# vida
	var h := _canto(0.0)
	_coracao = P.icone("heart", 20, UITheme.RED.lightened(0.15))
	_escudo = P.arma("escudo", Vector2(18, 18), AZUL)
	_escudo.visible = false
	h.add_child(_coracao)
	h.add_child(_escudo)
	_vida = P.texto("100", 24, UITheme.INK, true)
	_vida.custom_minimum_size.x = 42
	h.add_child(_vida)
	var trilho := ColorRect.new()
	trilho.color = Color(0, 0, 0, 0.55)
	trilho.custom_minimum_size = Vector2(BARRA, 6)
	trilho.size_flags_vertical = SIZE_SHRINK_CENTER
	trilho.mouse_filter = MOUSE_FILTER_IGNORE
	h.add_child(trilho)
	_perdi = ColorRect.new()
	_perdi.mouse_filter = MOUSE_FILTER_IGNORE
	_perdi.color = Color(1, 0.35, 0.25)
	_perdi.size = Vector2(0, 6)
	trilho.add_child(_perdi)
	_barra = ColorRect.new()
	_barra.mouse_filter = MOUSE_FILTER_IGNORE
	_barra.size = Vector2(BARRA, 6)
	trilho.add_child(_barra)
	# munição
	h = _canto(1.0)
	_aba = P.linha(3)
	_aba.add_child(P.arma("abacaxi", Vector2(20, 22)))
	_aba_n = P.texto("1", 16)
	_aba.add_child(_aba_n)
	h.add_child(_aba)
	_arma = P.arma("pistola", Vector2(72, 27))
	h.add_child(_arma)
	_pente = P.texto("", 24, UITheme.INK, true)
	h.add_child(_pente)
	_reserva = P.texto("", 15, P.FRACO)
	h.add_child(_reserva)
	# alto
	var v := P.coluna(2)
	add_child(v)
	P.prende(v, 0.5, 0, 0, 10)
	_tempo = P.texto("", 24, UITheme.INK, true)
	_tempo.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_tempo)
	_placar = P.linha(6)
	_placar.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(_placar)
	for i in 4:
		var p := PanelContainer.new()
		p.mouse_filter = MOUSE_FILTER_IGNORE
		p.visible = false
		var l := P.linha(6)
		p.add_child(l)
		l.add_child(P.texto("", 13))
		l.add_child(P.texto("", 17, UITheme.INK, true))
		_placar.add_child(p)
	_quedas = P.coluna(4)
	add_child(_quedas)
	P.prende(_quedas, 1, 0, -16, 16)


func _canto(x: float) -> HBoxContainer:
	var p := PanelContainer.new()
	p.mouse_filter = MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", P.caixa(Color(0.05, 0.045, 0.06, 0.5), 10, 11, 3))
	add_child(p)
	P.prende(p, x, 1.0, 16 if x == 0.0 else -16, -16)
	var h := P.linha(8)
	p.add_child(h)
	_cantos.append(p)
	return h


func _mudou(k: String, v: Variant) -> bool:
	if _v.has(k) and _v[k] == v:
		return false
	_v[k] = v
	return true


func zera() -> void:
	_v.clear()
	_susto = 0.0
	mira.zera()
	P.limpa(_quedas)


func poe(d: Dictionary) -> void:
	var vida: float = d.get("vida", 0.0)
	var cheia: float = maxf(1.0, d.get("vida_max", 100.0))
	var arma: String = d.get("arma", "")
	var protegido: bool = d.get("protegido", false)
	var ficha: Dictionary = P.Armas.ARMAS.get(arma, {})
	mira.poe(d.get("abre", 10.0), arma == "frigideira", d.get("mirando", false) or vida <= 0.0, bool(d.get("luneta", false)) and vida > 0.0, d.get("recarregando", 0.0), d.get("giro", 0.0))
	if _mudou("vivo", vida > 0.0):
		for c in _cantos:
			c.visible = vida > 0.0
	var mv := _mudou("vida", ceili(vida))
	if _mudou("protegido", protegido) or mv:
		_vida.text = str(ceili(vida))
		var f := clampf(vida / cheia, 0.0, 1.0)
		if BARRA * f < _barra.size.x - 0.5 and f > 0.0:   # o pedaço perdido fica vermelho um instante
			_perdi.size.x = maxf(_perdi.size.x, _barra.size.x)
			var tw := create_tween()
			tw.tween_interval(0.25)
			tw.tween_property(_perdi, "size:x", BARRA * f, 0.35)
		elif BARRA * f > _barra.size.x:
			_perdi.size.x = 0.0
		_barra.size.x = BARRA * f
		var c := AZUL if protegido else (UITheme.INK if f > 0.5 else (UITheme.GOLD if f > 0.3 else UITheme.RED.lightened(0.2)))
		_barra.color = c
		_vida.add_theme_color_override("font_color", c)
		_coracao.visible = not protegido
		_escudo.visible = protegido
		_fraco = 0.8 * (1.0 - f / 0.35) if f < 0.35 and vida > 0.0 else 0.0
		_pinta_borda()
	if _mudou("arma", arma):
		_arma.texture = P.tex_arma(arma)
		_pente.visible = int(ficha.get("pente", 1)) > 0
		_reserva.visible = _pente.visible
	var pente: int = d.get("pente", 0)
	if _mudou("pente", [pente, arma]):
		_pente.text = str(pente)
		var pouco: float = float(pente) / maxf(1.0, ficha.get("pente", 1))
		_pente.add_theme_color_override("font_color", UITheme.RED.lightened(0.2) if pente == 0 else (UITheme.GOLD if pouco <= 0.25 else UITheme.INK))
	if _mudou("reserva", int(d.get("reserva", 0))):
		_reserva.text = str(_v.reserva)
	if _mudou("abacaxis", int(d.get("abacaxis", 0))):
		_aba_n.text = str(_v.abacaxis)
		_aba.visible = _v.abacaxis > 0
	if _mudou("ondas", bool(d.get("ondas", false))):
		_tempo.visible = not _v.ondas
		_placar.visible = not _v.ondas
	if _mudou("esconde", bool(d.get("esconde", false))) and _v.esconde:
		_placar.visible = false
	if _mudou("objeto", bool(d.get("objeto", false))) or bool(d.get("esconde", false)):
		_cantos[1].visible = not _v.objeto and vida > 0.0
		mira.visible = not _v.objeto
	if _mudou("tempo", maxi(0, ceili(d.get("tempo", 0.0)))):
		var s: int = _v.tempo
		_tempo.text = "%d:%02d" % [s / 60, s % 60]
		_tempo.add_theme_color_override("font_color", UITheme.RED.lightened(0.2) if s <= 30 else UITheme.INK)
	var pl: Array = d.get("placar", [])
	if _mudou("placar", pl.hash()):
		_poe_placar(pl)


## Os quatro primeiros; se eu não estiver entre eles, fico no lugar do último.
func _poe_placar(pl: Array) -> void:
	var ord := P.em_ordem(pl)
	var mostra := ord.slice(0, 4)
	for x: Dictionary in ord.slice(4):
		if x.get("eu", false):
			mostra[3] = x
	for i in 4:
		var p := _placar.get_child(i) as PanelContainer
		p.visible = i < mostra.size()
		if not p.visible:
			continue
		var x: Dictionary = mostra[i]
		var c: Color = x.get("cor", P.SEM)
		p.add_theme_stylebox_override("panel", P.caixa(Color(c.darkened(0.6), 0.7), 7, 8, 1, Color(c, 0.9) if x.get("eu", false) else Color.TRANSPARENT))
		var n := str(x.nome)
		(p.get_child(0).get_child(0) as Label).text = n if n.length() <= 10 else n.left(9) + "…"
		(p.get_child(0).get_child(1) as Label).text = str(int(x.pontos))


func queda(quem: Dictionary, arma: String, vitima: Dictionary, cabeca: bool, meu: bool) -> void:
	while _quedas.get_child_count() >= QUEDAS:
		var velha := _quedas.get_child(0)
		_quedas.remove_child(velha)
		velha.queue_free()
	var p := PanelContainer.new()
	p.mouse_filter = MOUSE_FILTER_IGNORE
	p.size_flags_horizontal = SIZE_SHRINK_END
	p.add_theme_stylebox_override("panel", P.caixa(Color(0.05, 0.045, 0.06, 0.6), 8, 6, 2, Color(UITheme.GOLD, 0.8) if meu else Color.TRANSPARENT))
	var h := P.linha(6)
	p.add_child(h)
	if not quem.is_empty():
		_gente(h, quem)
	h.add_child(P.arma(arma, Vector2(22 if arma == "abacaxi" else 46, 18)))
	if cabeca:
		h.add_child(P.icone("target", 15, UITheme.GOLD))
	_gente(h, vitima)
	_quedas.add_child(p)
	var tw := p.create_tween()
	tw.tween_interval(5.0)
	tw.tween_property(p, "modulate:a", 0.0, 0.5)
	tw.tween_callback(p.queue_free)


func _gente(h: HBoxContainer, j: Dictionary) -> void:
	var c := P.cor(int(j.get("time", -1)))
	h.add_child(P.cabeca(str(j.get("visual", "")), 24, c))
	if not j.get("bicho", false):
		var n := str(j.get("nome", ""))
		var l := P.texto(n if n.length() <= 10 else n.left(9) + "…", 13, c.lightened(0.35))
		l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
		h.add_child(l)


func levei(ang: float, dano: float) -> void:
	mira.levei(ang, dano)
	_susto = clampf(_susto + dano / 80.0, 0.25, 0.7)
	set_process(true)
	_pinta_borda()


func _pinta_borda() -> void:
	var a := maxf(_susto, _fraco)
	_borda.visible = a > 0.01
	_borda.modulate.a = a


func _process(dt: float) -> void:
	if _susto <= 0.0:
		set_process(false)
		return
	_susto = maxf(0.0, _susto - dt * 1.4)
	_pinta_borda()
