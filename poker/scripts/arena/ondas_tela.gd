## O que aparece na tela durante as ondas: a onda, os dentes, as poções, os prêmios ligados e o que dá para fazer com E.
extends Control

const P := preload("res://scripts/arena/arena_tela_pecas.gd")
const UITheme := preload("res://scripts/ui/ui_theme.gd")
const OR := preload("res://scripts/arena/ondas_regras.gd")
const CORES := {"ferro": Color(0.95, 0.35, 0.3), "cafe": Color(0.85, 0.6, 0.35), "pimenta": Color(1, 0.6, 0.15), "fermento": Color(0.7, 0.95, 0.4)}
const ICONES := {"ferro": "heart", "cafe": "coffee", "pimenta": "pepper", "fermento": "barbell"}
const PREMIO := {"municao": "Munição cheia", "mortal": "Um tiro basta", "dobro": "Dentes em dobro", "bomba": "Limpa geral"}

var _onda: Label
var _restam: Label
var _saldo: Label
var _mais: Label
var _pocoes: HBoxContainer
var _ligados: HBoxContainer
var _dica: PanelContainer
var _dica_t: Label
var _dica_p: Label
var _dica_e: Label
var _barra: ColorRect
var _grande: Label
var _grande_tw: Tween
var _mais_tw: Tween
var _soma := 0
var _v := {}
var _cai: Label
var _cai_t := 0.0


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_IGNORE
	theme = UITheme.build()
	var v := P.coluna(0)
	add_child(v)
	P.prende(v, 0.5, 0, 0, 8)
	_onda = P.texto("", 30, Color(0.96, 0.9, 0.75), true)
	_onda.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_onda)
	_restam = P.texto("", 15, P.FRACO)
	_restam.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	v.add_child(_restam)
	_ligados = P.linha(8)
	_ligados.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(_ligados)
	var e := P.coluna(4)
	add_child(e)
	P.prende(e, 0, 1, 16, -62)
	_pocoes = P.linha(5)
	e.add_child(_pocoes)
	var h := P.linha(7)
	e.add_child(h)
	h.add_child(P.icone("tooth", 24, UITheme.GOLD))
	_saldo = P.texto("0", 26, UITheme.GOLD, true)
	h.add_child(_saldo)
	_mais = P.texto("", 18, UITheme.GOLD.lightened(0.3))
	_mais.modulate.a = 0.0
	h.add_child(_mais)
	_dica = PanelContainer.new()
	_dica.mouse_filter = MOUSE_FILTER_IGNORE
	_dica.add_theme_stylebox_override("panel", P.caixa(Color(0.05, 0.045, 0.06, 0.72), 10, 14, 6))
	add_child(_dica)
	P.prende(_dica, 0.5, 0.66, 0, 0)
	var d := P.coluna(4)
	_dica.add_child(d)
	var l := P.linha(10)
	l.alignment = BoxContainer.ALIGNMENT_CENTER
	d.add_child(l)
	var tecla := PanelContainer.new()
	tecla.add_theme_stylebox_override("panel", P.caixa(Color(0.95, 0.9, 0.78), 5, 7, 0))
	var e_tecla := P.texto("E", 17, Color(0.1, 0.08, 0.1), true)
	e_tecla.add_theme_constant_override("outline_size", 0)
	e_tecla.add_theme_constant_override("shadow_outline_size", 0)
	e_tecla.add_theme_color_override("font_shadow_color", Color.TRANSPARENT)
	tecla.add_child(e_tecla)
	l.add_child(tecla)
	_dica_t = P.texto("", 14)
	l.add_child(_dica_t)
	_dica_p = P.texto("", 18, UITheme.GOLD, true)
	l.add_child(_dica_p)
	_dica_e = P.texto("", 14, P.FRACO)
	_dica_e.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	d.add_child(_dica_e)
	_barra = ColorRect.new()
	_barra.color = UITheme.GREEN
	_barra.custom_minimum_size = Vector2(0, 5)
	_barra.size_flags_horizontal = SIZE_SHRINK_BEGIN
	d.add_child(_barra)
	_dica.visible = false
	_grande = P.texto("", 58, Color(0.98, 0.9, 0.7), true)
	_grande.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_grande.modulate.a = 0.0
	add_child(_grande)
	P.prende(_grande, 0.5, 0.26, 0, 0)
	_cai = P.texto("", 22, Color(1, 0.75, 0.6), true)
	_cai.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_cai.visible = false
	add_child(_cai)
	P.prende(_cai, 0.5, 0.8, 0, 0)


func zera() -> void:
	_v.clear()
	_soma = 0
	_mais.modulate.a = 0.0
	_cai.visible = false
	_onda.text = ""
	_restam.text = ""


func _mudou(k: String, v: Variant) -> bool:
	if _v.has(k) and _v[k] == v:
		return false
	_v[k] = v
	return true


func anuncia(t: String, cor := Color(0.98, 0.9, 0.7), secs := 2.0) -> void:
	_grande.text = t
	_grande.add_theme_color_override("font_color", cor)
	if _grande_tw != null:
		_grande_tw.kill()
	_grande.pivot_offset = _grande.size / 2.0
	_grande.scale = Vector2.ONE * 1.25
	_grande.modulate.a = 0.0
	_grande_tw = create_tween()
	_grande_tw.tween_property(_grande, "modulate:a", 1.0, 0.25)
	_grande_tw.parallel().tween_property(_grande, "scale", Vector2.ONE, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	_grande_tw.tween_interval(secs)
	_grande_tw.tween_property(_grande, "modulate:a", 0.0, 0.6)


func nova_onda(n: int, especial: bool, chefe: bool) -> void:
	anuncia(tr("Só Canelas!") if especial else (tr("O Rei dos Ossos") if chefe else tr("Onda %d") % n), Color(0.5, 0.85, 1) if especial else (Color(1, 0.75, 0.3) if chefe else Color(0.98, 0.9, 0.7)))


func paz() -> void:
	anuncia(tr("Respira"), Color(0.6, 0.95, 0.6), 1.2)


func premio(t: String) -> void:
	anuncia(tr(str(PREMIO.get(t, ""))), Color(1, 0.85, 0.35), 1.2)


func mais(n: int) -> void:
	_soma = n if _mais.modulate.a < 0.1 else _soma + n
	_mais.text = "+%d" % _soma
	_mais.modulate.a = 1.0
	if _mais_tw != null:
		_mais_tw.kill()
	_mais_tw = create_tween()
	_mais_tw.tween_interval(0.7)
	_mais_tw.tween_property(_mais, "modulate:a", 0.0, 0.4)


func falta() -> void:
	var tw := create_tween()
	_dica_p.modulate = Color(1, 0.3, 0.25)
	tw.tween_property(_dica_p, "modulate", Color.WHITE, 0.6)


func cai(segundos: float, sozinho: bool) -> void:
	_cai_t = segundos
	_v["cai"] = sozinho
	_cai.visible = true


func _process(delta: float) -> void:
	if _cai.visible:
		_cai_t = maxf(0.0, _cai_t - delta)
		_cai.text = (tr("Segunda chance") if bool(_v.get("cai", false)) else tr("Peça ajuda")) + "  %d" % ceili(_cai_t) if _cai_t > 0.0 else tr("Você volta na próxima onda")


func poe(d: Dictionary) -> void:
	if bool(d.vivo) and _cai.visible:
		_cai.visible = false
	if _mudou("onda", d.onda):
		_onda.text = "" if int(d.onda) == 0 else tr("Onda %d") % int(d.onda)
	if _mudou("restam", d.restam):
		_restam.text = "" if int(d.restam) <= 0 else tr("%d de pé") % int(d.restam)
	if _mudou("saldo", d.saldo):
		_saldo.text = str(int(d.saldo))
	if _mudou("pocoes", (d.pocoes as Array).duplicate()):
		P.limpa(_pocoes)
		for p: String in d.pocoes:
			var c := PanelContainer.new()
			c.add_theme_stylebox_override("panel", P.caixa(Color((CORES[p] as Color).darkened(0.65), 0.85), 14, 6, 4, CORES[p]))
			c.add_child(P.icone(ICONES[p], 18, CORES[p]))
			_pocoes.add_child(c)
	var lig := [ceili(d.mortal), ceili(d.dobro)]
	if _mudou("ligados", lig):
		P.limpa(_ligados)
		for q in [[lig[0], "skull", Color(1, 0.45, 0.4)], [lig[1], "tooth", UITheme.GOLD]]:
			if int(q[0]) > 0:
				var c := P.linha(4)
				c.add_child(P.icone(q[1], 22, q[2]))
				c.add_child(P.texto(str(q[0]), 18, q[2], true))
				_ligados.add_child(c)
	var p: Dictionary = d.perto
	_dica.visible = not p.is_empty()
	if p.is_empty():
		_v.erase("perto")
		return
	_barra.visible = p.has("amigo") or p.has("janela")
	if _barra.visible:
		_barra.custom_minimum_size.x = maxf(1.0, _dica.size.x - 28.0) * clampf(float(d.segura), 0.0, 1.0)
	if _mudou("perto", [p, int(d.saldo) >= int(p.get("preco", 0))]):
		if p.has("amigo"):
			_dica_t.text = tr("Segure para levantar %s") % str(p.nome)
			_dica_p.text = ""
			_dica_e.visible = false
		elif p.has("janela"):
			_dica_t.text = tr("Segure para pregar as tábuas")
			_dica_p.text = "%d/6" % (6 - int(p.faltam))
			_dica_p.add_theme_color_override("font_color", UITheme.GOLD)
			_dica_e.visible = false
		elif p.has("porta"):
			_dica_t.text = tr("Abrir")
			_dica_p.text = str(int(p.preco))
			_dica_p.add_theme_color_override("font_color", UITheme.GOLD if int(d.saldo) >= int(p.preco) else UITheme.RED.lightened(0.25))
			_dica_e.visible = false
		else:
			var t: String = p.tipo
			_dica_t.text = tr(str(OR.VENDE[t][0])) + (" (%s)" % tr("munição") if bool(p.municao) else "")
			_dica_p.text = tr("Já tem") if bool(p.tem) else str(int(p.preco))
			_dica_p.add_theme_color_override("font_color", UITheme.GOLD if int(d.saldo) >= int(p.preco) and not bool(p.tem) else UITheme.RED.lightened(0.25))
			_dica_e.visible = OR.EFEITO.has(t) or t in ["forja", "caixao"]
			_dica_e.text = tr(str(OR.EFEITO.get(t, ("Uma arma em cada mão" if p.get("dupla", false) else "A arma na mão fica bem mais forte") if t == "forja" else "Uma arma no sorteio")))
		_dica.reset_size()
