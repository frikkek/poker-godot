## Donos da Praça: ficha de uma casa (cor, preços, aluguéis, dono, obras) e as pecinhas de propriedade usadas nos painéis.
extends PanelContainer

const Dados := preload("res://scripts/donos/donos_dados.gd")
const UITheme := preload("res://scripts/ui/ui_theme.gd")
const Hud := preload("res://scripts/ui/hud.gd")
const Retrato := preload("res://scripts/ui/retrato.gd")
const LARGURA := 262
const FUNDO := Color(0.07, 0.055, 0.07, 0.93)
const CINZA := Color(0.3, 0.27, 0.32)
const SUAVE := Color(0.78, 0.75, 0.7)
const COR_BONDE := Color(0.62, 0.62, 0.66)
const COR_SERVICO := Color(0.62, 0.86, 0.72)
## Nome curto, para caber na pecinha.
const CURTO := {1: "Pipoca", 3: "Jornal", 4: "Bonde", 5: "Caldo", 6: "Barbearia", 7: "Sebo", 9: "Padaria", 10: "Água", 11: "Sorvete",
	12: "Chapéus", 13: "Balsa", 14: "Fliperama", 15: "Estúdio", 17: "Boteco", 19: "Cantina", 20: "Cinema", 21: "Balão", 22: "Circo",
	23: "Teatro", 25: "Hotel", 26: "Luz", 27: "Joalheria", 28: "Trem", 29: "Cassino", 31: "Palácio"}

var t: Control          # a tela
var casa := -1
var _sig := ""


func _init(tela: Control) -> void:
	t = tela
	add_theme_stylebox_override("panel", caixa_lado())
	custom_minimum_size.x = LARGURA
	visible = false


# ---------------------------------------------------------------- pecinhas

static func caixa_lado() -> StyleBoxFlat:
	var sb := Hud.caixa(FUNDO, 14, 10, 10)
	sb.set_border_width_all(1)
	sb.border_color = Color(0.36, 0.31, 0.3)
	return sb


static func cor_casa(c: int) -> Color:
	var d: Dictionary = Dados.TABULEIRO[c]
	match String(d.tipo):
		"lote": return Dados.CORES[int(d.grupo)]
		"transporte": return COR_BONDE
		"servico": return COR_SERVICO
	return UITheme.GOLD


## As fileiras do painel: oito cores, os transportes e os serviços.
static func fileiras() -> Array:
	var l: Array = []
	for g in Dados.CORES.size():
		l.append(Dados.do_grupo(g))
	for tipo in ["transporte", "servico"]:
		l.append(range(Dados.CASAS).filter(func(i): return Dados.TABULEIRO[i].tipo == tipo))
	return l


static func linha(sep := 6, meio := false) -> HBoxContainer:
	var h := HBoxContainer.new()
	h.add_theme_constant_override("separation", sep)
	h.mouse_filter = Control.MOUSE_FILTER_IGNORE
	if meio:
		h.alignment = BoxContainer.ALIGNMENT_CENTER
	return h


static func coluna(sep := 6) -> VBoxContainer:
	var v := VBoxContainer.new()
	v.add_theme_constant_override("separation", sep)
	v.mouse_filter = Control.MOUSE_FILTER_IGNORE
	return v


static func enche(c: Control) -> Control:
	c.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	return c


## Quanto dinheiro: moeda e número.
static func notas(v: int, tam := 18, cor := Hud.CREME) -> HBoxContainer:
	var h := linha(4)
	h.add_child(UITheme.figura("coins", int(tam * 0.95), UITheme.GOLD))
	h.add_child(Hud.texto(str(v), tam, cor, true))
	return h


## Retrato dentro de um quadrinho da cor do jogador.
static func rosto(visual: String, cor: Color, tam := 34) -> PanelContainer:
	var q := PanelContainer.new()
	var sb := Hud.caixa(cor.darkened(0.55), 8, 2, 2)
	sb.set_border_width_all(2)
	sb.border_color = cor
	q.add_theme_stylebox_override("panel", sb)
	q.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	q.mouse_filter = Control.MOUSE_FILTER_IGNORE
	q.add_child(Retrato.novo(visual, tam))
	return q


static func botao(texto: String, icone: String, cor: Color, tam: int, acao: Callable, dica := "") -> Button:
	var b := UITheme.botao(texto, icone, cor, tam)
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = dica
	b.pressed.connect(acao)
	return b


## Pecinha de propriedade. op: marcada, apagada, travada (bool), mais (pode construir), extra (segunda linha), dono (cor do dono, se for de outro).
static func peca(c: int, nivel: int, penhor: bool, acao: Callable, op := {}) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(76, 36)
	b.focus_mode = Control.FOCUS_NONE
	b.clip_text = true
	b.text = CURTO.get(c, "")
	b.add_theme_font_size_override("font_size", 12)
	b.add_theme_constant_override("outline_size", 3)
	b.tooltip_text = String(op.get("dica", Dados.TABULEIRO[c].nome))
	var marcada: bool = op.get("marcada", false)
	var cor := cor_casa(c)
	for st in ["normal", "hover", "pressed", "disabled"]:
		var sb := Hud.caixa(Color(0.2, 0.17, 0.2), 6, 3, 2)
		if marcada:
			sb.bg_color = Color(0.5, 0.36, 0.1)
		if st == "hover":
			sb.bg_color = sb.bg_color.lightened(0.14)
		sb.content_margin_top = 11
		b.add_theme_stylebox_override(st, sb)
	b.add_theme_color_override("font_disabled_color", UITheme.INK)
	if penhor:
		b.add_theme_color_override("font_color", UITheme.MUTED)
	var extra := String(op.get("extra", ""))
	if extra != "":
		b.custom_minimum_size.y = 46
		b.text = "%s\n%s" % [b.text, extra]
	b.draw.connect(func():
		var w := b.size.x
		var barra := Hud.caixa(cor.darkened(0.55) if penhor else cor, 6)
		barra.corner_radius_bottom_left = 0
		barra.corner_radius_bottom_right = 0
		b.draw_style_box(barra, Rect2(0, 0, w, 10))
		if nivel >= Dados.ANDARES:
			b.draw_rect(Rect2(w / 2 - 15, 1.5, 30, 7), Color.BLACK)
			b.draw_rect(Rect2(w / 2 - 14, 2.5, 28, 5), UITheme.GOLD)
		else:
			for i in nivel:
				var x := w / 2 - nivel * 5.0 + i * 10.0
				b.draw_rect(Rect2(x, 1.5, 9, 7), Color.BLACK)
				b.draw_rect(Rect2(x + 1, 2.5, 7, 5), Color.WHITE)
		if penhor:
			b.draw_line(Vector2(6, b.size.y - 5), Vector2(w - 6, 14), Color(0.9, 0.3, 0.25, 0.8), 2.0, true)
		if op.has("dono"):
			b.draw_circle(Vector2(w - 8, 18), 4.0, op.dono)
		if op.get("mais", false):
			b.draw_circle(Vector2(w - 8, b.size.y - 8), 6.5, UITheme.GREEN)
			b.draw_rect(Rect2(w - 11.5, b.size.y - 9, 7, 2), Color.WHITE)
			b.draw_rect(Rect2(w - 9, b.size.y - 11.5, 2, 7), Color.WHITE)
		if marcada:
			var m := Hud.caixa(Color.TRANSPARENT, 6)
			m.draw_center = false
			m.set_border_width_all(2)
			m.border_color = UITheme.GOLD
			b.draw_style_box(m, Rect2(Vector2.ZERO, b.size)))
	if op.get("apagada", false):
		b.modulate = Color(1, 1, 1, 0.42)
	if op.get("travada", false):
		b.disabled = true
		b.modulate = Color(1, 1, 1, 0.38)
	b.pressed.connect(acao)
	UITheme.add_juice(b)
	return b


# ---------------------------------------------------------------- a ficha

func abre(c: int) -> void:
	casa = c
	desenha()


func fecha() -> void:
	casa = -1
	visible = false
	_sig = ""


func desenha() -> void:
	if casa < 0 or t.s.is_empty():
		visible = false
		return
	visible = true
	var s: Dictionary = t.s
	var p: Dictionary = t.p
	var sig := str([casa, s.dono, s.nivel, s.penhor, p, t.eu, t.travado, s.phase, s.turn])
	if sig == _sig:
		return
	_sig = sig
	Hud.limpa(self)
	var d: Dictionary = Dados.TABULEIRO[casa]
	var tipo := String(d.tipo)
	var v := coluna(7)
	add_child(v)
	var faixa := PanelContainer.new()
	var cor := cor_casa(casa)
	faixa.add_theme_stylebox_override("panel", Hud.caixa(cor.darkened(0.12), 9, 10, 5))
	v.add_child(faixa)
	var topo := linha()
	faixa.add_child(topo)
	var nome := Hud.texto(d.nome, 17, Color.WHITE, true)
	nome.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	topo.add_child(enche(nome))
	if not (String(s.phase) == "comprar" and int(s.turn) == t.eu and int(s.players[t.eu].casa) == casa):
		var x := UITheme.botao_icone("x", "Fechar", fecha, 26)
		x.size_flags_vertical = Control.SIZE_SHRINK_CENTER
		topo.add_child(x)
	if not d.has("preco"):
		var l := Hud.texto(_explica(tipo, d, s), 14, SUAVE)
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.custom_minimum_size.x = LARGURA - 24
		v.add_child(l)
		reset_size.call_deferred()
		return
	var dono := int(s.dono[casa])
	var nivel := int(s.nivel[casa])
	var penhor: bool = s.penhor[casa]
	if dono >= 0:
		var h := linha(8)
		h.add_child(rosto(t.visual(dono), t.cor(dono), 26))
		h.add_child(enche(Hud.texto(t.nome(dono), 15, t.cor(dono).lightened(0.35))))
		if penhor:
			h.add_child(Hud.texto("Penhorada", 13, Color(0.95, 0.45, 0.38)))
		v.add_child(h)
	v.add_child(_par("Preço", str(d.preco), false, UITheme.GOLD))
	var agora := -1   # a linha do aluguel que vale hoje
	if tipo == "lote":
		var cheio: bool = t.completo(dono, int(d.grupo))
		agora = -1 if dono < 0 or penhor else (nivel + 1 if nivel > 0 or cheio else 0)
		var nomes := ["Aluguel", "Grupo completo", "1 andar", "2 andares", "3 andares", "4 andares", "Prédio"]
		for i in nomes.size():
			var val := Dados.aluguel_lote(casa, maxi(i - 1, 0), i == 1)
			v.add_child(_par(nomes[i], str(val), i == agora))
		v.add_child(_par("Cada andar custa", str(Dados.OBRA[int(d.grupo)]), false, SUAVE))
	elif tipo == "transporte":
		agora = t.quantos(dono, tipo) - 1 if dono >= 0 and not penhor else -1
		for i in 4:
			v.add_child(_par("%d transporte" % 1 if i == 0 else "%d transportes" % (i + 1), str(Dados.ALUGUEL_TRANSPORTE[i]), i == agora))
	else:
		agora = t.quantos(dono, tipo) - 1 if dono >= 0 and not penhor else -1
		for i in 2:
			v.add_child(_par("%d serviço" % 1 if i == 0 else "%d serviços" % (i + 1), "%d × dados" % Dados.MULT_SERVICO[i], i == agora))
	_botoes(v, d, dono, p)
	reset_size.call_deferred()


func _botoes(v: VBoxContainer, d: Dictionary, dono: int, p: Dictionary) -> void:
	if t.travado or t.eu < 0:
		return
	var g := GridContainer.new()
	g.columns = 2
	g.add_theme_constant_override("h_separation", 6)
	g.add_theme_constant_override("v_separation", 6)
	var obra := int(Dados.OBRA[int(d.grupo)]) if d.has("grupo") else 0
	var meio := int(d.preco) / 2
	for q in [["construir", "Construir", -obra, "house", UITheme.GREEN, "Mais um andar: o aluguel sobe"],
			["vender", "Vender andar", obra / 2, "arrow-u-up-left", CINZA, "Devolve metade do custo do andar"],
			["resgatar", "Resgatar", -roundi(meio * 1.1), "check", UITheme.GREEN, "Volta a cobrar aluguel"],
			["penhorar", "Penhorar", meio, "coins", CINZA, "Recebe metade do preço, mas para de cobrar aluguel"]]:
		if casa in (p.get(q[0], []) as Array):
			var b := botao("%s\n%+d" % [tr(q[1]), int(q[2])], q[3], q[4], 14, t.manda.bind(q[0], casa), q[5])
			g.add_child(enche(b))
	if g.get_child_count() == 1:
		g.columns = 1
	if g.get_child_count() > 0:
		v.add_child(enche(g))
	else:
		g.free()
	if dono >= 0 and dono != t.eu and t.pode_trocar() and not t.troca.aberta():
		v.add_child(botao("Propor troca", "shuffle", UITheme.BLUE, 15, t.troca.abre.bind(dono, casa)))


static func _par(a: String, b: String, aceso := false, cor := UITheme.INK) -> PanelContainer:
	var q := PanelContainer.new()
	q.add_theme_stylebox_override("panel", Hud.caixa(Color(0.98, 0.76, 0.3, 0.2) if aceso else Color.TRANSPARENT, 5, 6, 0))
	var h := linha()
	q.add_child(h)
	h.add_child(enche(Hud.texto(a, 14, UITheme.GOLD if aceso else SUAVE)))
	h.add_child(Hud.texto(b, 15, UITheme.GOLD if aceso else cor))
	return q


func _explica(tipo: String, d: Dictionary, s: Dictionary) -> String:
	var r: Dictionary = s.get("regras", {})
	match tipo:
		"largada": return "Passou, ganhou %d." % int(r.get("salario", 200))
		"cadeia": return "Só de visita. Preso sai pagando 50, com carta ou tirando dupla."
		"vai_preso": return "Direto para o Xilindró."
		"fofoca": return "Tire uma carta."
		"taxa": return "Pague %d." % int(d.valor)
		"descanso":
			return "Leva o dinheiro juntado: %d." % int(s.get("pote", 0)) if r.get("descanso", false) else "Descanse. Nada acontece."
	return ""
