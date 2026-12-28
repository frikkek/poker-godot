## Fim da partida: pódio à esquerda, tabela à direita.
extends Control

const P := preload("res://scripts/arena/arena_tela_pecas.gd")
const UITheme := preload("res://scripts/ui/ui_theme.gd")
const Retrato := preload("res://scripts/ui/retrato.gd")
const DEGRAUS := [[1, 96, Color(0.78, 0.8, 0.86)], [0, 140, Color(0.98, 0.76, 0.3)], [2, 66, Color(0.8, 0.52, 0.32)]]   # lugar, altura, cor

var tela: Control


func _init(dono: Control) -> void:
	tela = dono


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP


func poe(d: Dictionary) -> void:
	P.limpa(self)
	var fundo := ColorRect.new()
	fundo.color = Color(0.04, 0.035, 0.05, 0.66)
	fundo.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(fundo)
	fundo.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	var v := P.coluna(24)
	add_child(v)
	P.prende(v, 0.5, 0.5, 0, 0)
	if int(d.get("onda", 0)) > 0:
		var t := P.texto(tr("Vocês chegaram na onda %d") % int(d.onda), 34, UITheme.GOLD, true)
		t.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(t)
		var rec: Dictionary = d.get("recorde", {})
		if int(rec.get("onda", 0)) > 0:
			v.add_child(P.recorde(rec, tr("Recorde da turma!") if bool(rec.get("novo", false)) else tr("Recorde: onda %d") % int(rec.onda)))
	var meio := P.linha(48)
	v.add_child(meio)
	var linhas: Array = d.get("linhas", [])
	var pl := P.em_ordem(d.get("placar", []))
	var podio := P.linha(8)
	podio.size_flags_vertical = SIZE_SHRINK_END
	meio.add_child(podio)
	for g in DEGRAUS:
		if int(g[0]) < pl.size():
			podio.add_child(_degrau(pl[g[0]], linhas, g))
	var tab := P.tabela(linhas, false)
	tab.custom_minimum_size.x = 440
	tab.size_flags_vertical = SIZE_SHRINK_END
	meio.add_child(tab)
	var h := P.linha(12)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	v.add_child(h)
	if d.get("anfitriao", false):
		var b := UITheme.botao("Jogar de novo", "arrow-clockwise", UITheme.GREEN, 18)
		b.pressed.connect(func(): tela.comeca.emit())
		b.focus_mode = FOCUS_NONE
		h.add_child(b)
	else:
		h.add_child(P.texto("Esperando o anfitrião", 15, P.FRACO))
	var s := UITheme.botao("Sair", "sign-out", Color(0.3, 0.27, 0.32), 18)
	s.pressed.connect(func(): tela.sair.emit())
	s.focus_mode = FOCUS_NONE
	h.add_child(s)


## x = linha do placar: {nome, pontos, cor, eu} e `time` (time) ou `id`/`nome` (pessoa).
func _degrau(x: Dictionary, linhas: Array, g: Array) -> Control:
	var t: int = x.get("time", -1)
	var gente := linhas.filter(func(l: Dictionary) -> bool:
		return int(l.get("time", -1)) == t if t >= 0 else (l.get("id") == x.id if x.has("id") else l.get("nome") == x.nome))
	gente.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return a.get("abates", 0) > b.get("abates", 0))
	var v := P.coluna(3)
	v.custom_minimum_size.x = 118
	v.alignment = BoxContainer.ALIGNMENT_END
	var c: Color = x.get("cor", P.SEM)
	if gente.size() == 1:
		var r := Retrato.novo(str(gente[0].get("visual", "")), 92)
		r.size_flags_horizontal = SIZE_SHRINK_CENTER
		v.add_child(r)
	else:
		var gr := GridContainer.new()
		var lado := 44 if gente.size() <= 4 else 30
		gr.columns = 2 if gente.size() <= 4 else 3
		gr.size_flags_horizontal = SIZE_SHRINK_CENTER
		for j: Dictionary in gente:
			gr.add_child(P.cabeca(str(j.get("visual", "")), lado, c))
		v.add_child(gr)
	var n := P.nome({"nome": x.nome, "bicho": t >= 0 or (gente.size() == 1 and gente[0].get("bicho", false))}, 16, UITheme.GOLD if x.get("eu", false) else c.lightened(0.3))
	n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	n.custom_minimum_size.x = 118
	v.add_child(n)
	var p := PanelContainer.new()
	p.custom_minimum_size.y = g[1]
	var cor: Color = g[2]
	var sb := P.caixa(cor.darkened(0.35), 8, 6, 6)
	sb.corner_radius_bottom_left = 0
	sb.corner_radius_bottom_right = 0
	sb.border_width_top = 6
	sb.border_color = cor
	p.add_theme_stylebox_override("panel", sb)
	var num := P.texto(str(int(x.pontos)), 30, Color.WHITE, true)
	num.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	p.add_child(num)
	v.add_child(p)
	return v
