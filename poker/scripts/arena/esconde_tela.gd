## O que aparece na tela no esconde-esconde: rodada, quantos faltam, as teclas de quem virou objeto e os olhos fechados de quem procura.
extends Control

const P := preload("res://scripts/arena/arena_tela_pecas.gd")
const UITheme := preload("res://scripts/ui/ui_theme.gd")

var _venda: ColorRect
var _conta: Label
var _rod: Label
var _faltam: Label
var _teclas: HBoxContainer
var _vira: Control
var _grande: Label
var _tw: Tween
var _v := {}


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	theme = UITheme.build()
	_venda = ColorRect.new()
	_venda.color = Color(0.02, 0.015, 0.03, 1.0)
	_venda.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(_venda)
	_venda.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var c := P.coluna(10)
	_venda.add_child(c)
	P.prende(c, 0.5, 0.5, 0, 0)
	var olho := P.icone("eye-slash", 64, P.FRACO)
	olho.size_flags_horizontal = SIZE_SHRINK_CENTER
	c.add_child(olho)
	_conta = P.texto("", 90, UITheme.GOLD, true)
	_conta.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	c.add_child(_conta)
	_venda.visible = false
	var h := P.linha(14)
	add_child(h)
	P.prende(h, 0.5, 0, 0, 50)
	_rod = P.texto("", 15, P.FRACO)
	h.add_child(_rod)
	h.add_child(P.icone("eye-slash", 20, Color(0.55, 0.75, 1.0)))
	_faltam = P.texto("", 20, UITheme.INK, true)
	h.add_child(_faltam)
	_teclas = P.linha(16)
	add_child(_teclas)
	P.prende(_teclas, 0.5, 1.0, 0, -22)
	for q in [["E", "virar isto"], ["Q", "outra coisa"], ["T", "provocar"]]:
		var g := _tecla(q[0], q[1])
		_teclas.add_child(g)
		if q[0] == "E":
			_vira = g
	var roda := P.linha(5)
	roda.add_child(P.icone("arrow-clockwise", 18, P.FRACO))
	roda.add_child(P.texto("rodinha", 15, P.FRACO))
	_teclas.add_child(roda)
	_grande = P.texto("", 54, UITheme.GOLD, true)
	_grande.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_grande.modulate.a = 0.0
	add_child(_grande)
	P.prende(_grande, 0.5, 0.26, 0, 0)


func _tecla(k: String, texto: String) -> Control:
	var h := P.linha(6)
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", P.caixa(Color(0.95, 0.9, 0.78), 5, 7, 0))
	var l := P.texto(k, 15, Color(0.1, 0.08, 0.1), true)
	l.add_theme_constant_override("outline_size", 0)
	l.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
	p.add_child(l)
	h.add_child(p)
	h.add_child(P.texto(texto, 15))
	return h


func zera() -> void:
	_v.clear()
	_grande.modulate.a = 0.0


func _mudou(k: String, v: Variant) -> bool:
	if _v.has(k) and _v[k] == v:
		return false
	_v[k] = v
	return true


func poe(d: Dictionary) -> void:
	_venda.visible = d.cego
	if d.cego and _mudou("conta", ceili(d.tempo)):
		_conta.text = str(ceili(d.tempo))
	if _mudou("rod", [d.rodada, d.total]):
		_rod.text = "%d/%d" % [d.rodada, d.total]
	if _mudou("faltam", d.faltam):
		_faltam.text = str(d.faltam)
	_teclas.visible = d.disfarcado
	_vira.modulate.a = 1.0 if d.mira else 0.35


func anuncia(t: String, cor: Color, secs := 2.0) -> void:
	_grande.text = t
	_grande.add_theme_color_override("font_color", cor)
	if _tw != null:
		_tw.kill()
	_grande.modulate.a = 0.0
	_tw = create_tween()
	_tw.tween_property(_grande, "modulate:a", 1.0, 0.25)
	_tw.tween_interval(secs)
	_tw.tween_property(_grande, "modulate:a", 0.0, 0.5)
