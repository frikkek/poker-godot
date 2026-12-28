## Donos da Praça: a troca. Do lado esquerdo o que você recebe, do direito o que você dá, e a conta embaixo, no meio.
## Montar: clicar nas propriedades (no painel ou no tabuleiro), nas notas e nas cartas; "Igualar" acerta a diferença em notas.
extends RefCounted

const Dados := preload("res://scripts/donos/donos_dados.gd")
const UITheme := preload("res://scripts/ui/ui_theme.gd")
const Hud := preload("res://scripts/ui/hud.gd")
const Ficha := preload("res://scripts/donos/donos_tela_ficha.gd")
const VALOR_CARTA := 50

var t: Control                      # a tela
var para := -1                      # com quem estou montando a troca (-1 = fechada)
var da := {}
var quer := {}


func _init(tela: Control) -> void:
	t = tela


func aberta() -> bool:
	return para >= 0


static func _vazio() -> Dictionary:
	return {"casas": [], "notas": 0, "livres": 0}


func abre(com := -1, casa := -1) -> void:
	if com < 0:
		com = _primeiro()
	if com < 0:
		return
	para = com
	da = _vazio()
	quer = _vazio()
	if casa >= 0 and livre(casa):
		quer.casas.append(casa)
	t.ficha.fecha()
	t.desenha()


func fecha() -> void:
	para = -1
	t.desenha()


## O dono de quem mais ajuda: quem tem casas dos grupos que já comecei.
func _primeiro() -> int:
	var melhor := -1
	var pontos := -1
	for i in t.s.players.size():
		if i == t.eu or t.s.players[i].fora:
			continue
		var n := 0
		for c in Dados.CASAS:
			if int(t.s.dono[c]) == i:
				n += 1
				var g := int(Dados.TABULEIRO[c].get("grupo", -1))
				if g >= 0 and Dados.do_grupo(g).any(func(q): return int(t.s.dono[q]) == t.eu):
					n += 5
		if n > pontos:
			pontos = n
			melhor = i
	return melhor


## Pode entrar numa troca? (o grupo não pode ter obra)
func livre(casa: int) -> bool:
	var g := int(Dados.TABULEIRO[casa].get("grupo", -1))
	return g < 0 or not Dados.do_grupo(g).any(func(q): return int(t.s.nivel[q]) > 0)


## Clique no tabuleiro enquanto monta: entra ou sai da troca. Devolve se usou o clique.
func casa_clicada(casa: int) -> bool:
	if not aberta():
		return false
	var d := int(t.s.dono[casa])
	if d < 0 or not livre(casa):
		return true
	if d == t.eu:
		_marca(da, casa)
	elif d == para:
		_marca(quer, casa)
	else:
		abre(d, casa)
	return true


func _marca(lado: Dictionary, casa: int) -> void:
	if casa in lado.casas:
		lado.casas.erase(casa)
	else:
		lado.casas.append(casa)
	t.desenha()


## Tira da oferta o que mudou de mão desde que comecei a montar.
func confere() -> void:
	if not aberta():
		return
	if not t.pode_trocar() or t.s.players[para].fora:
		para = -1
		return
	for par in [[da, t.eu], [quer, para]]:
		var o: Dictionary = par[0]
		var q := int(par[1])
		o.casas = (o.casas as Array).filter(func(c): return int(t.s.dono[c]) == q and livre(c))
		o.notas = clampi(int(o.notas), 0, maxi(0, int(t.s.players[q].notas)))
		o.livres = clampi(int(o.livres), 0, int(t.s.players[q].livres))


func valor(o: Dictionary) -> int:
	var v := int(o.get("notas", 0)) + int(o.get("livres", 0)) * VALOR_CARTA
	for c in o.get("casas", []):
		v += int(Dados.TABULEIRO[c].preco) / (2 if t.s.penhor[c] else 1)
	return v


## Grupos que passam a ficar completos: [[jogador, grupo]...]
func completa(a: int, b: int, a_da: Dictionary, a_quer: Dictionary) -> Array:
	var depois: Array = (t.s.dono as Array).duplicate()
	for c in a_da.get("casas", []):
		depois[c] = b
	for c in a_quer.get("casas", []):
		depois[c] = a
	var l: Array = []
	for g in Dados.CORES.size():
		var casas := Dados.do_grupo(g)
		for q in [a, b]:
			if casas.all(func(c): return int(depois[c]) == q) and not casas.all(func(c): return int(t.s.dono[c]) == q):
				l.append([q, g])
	return l


func _soma_notas(lado: Dictionary, outro: Dictionary, quem: int, mais: int) -> void:
	lado.notas = clampi(int(lado.notas) + mais, 0, maxi(0, int(t.s.players[quem].notas)))
	if mais > 0:
		outro.notas = 0   # notas só de um lado
	t.desenha()


func _iguala() -> void:
	da.notas = 0
	quer.notas = 0
	var dif := valor(quer) - valor(da)
	var o := da if dif > 0 else quer
	o.notas = mini(absi(dif), maxi(0, int(t.s.players[t.eu if dif > 0 else para].notas)))
	t.desenha()


# ---------------------------------------------------------------- desenho

## Um lado da troca dentro de "painel". mexe = estou montando (senão só mostra o que está na oferta).
func desenha_lado(painel: PanelContainer, titulo: String, quem: int, o: Dictionary, outro: Dictionary, mexe: bool) -> void:
	Hud.limpa(painel)
	var v := Ficha.coluna(6)
	painel.add_child(v)
	var h := Ficha.linha(8)
	v.add_child(h)
	h.add_child(Ficha.rosto(t.visual(quem), t.cor(quem), 28))
	var nomes := Ficha.coluna(0)
	h.add_child(Ficha.enche(nomes))
	nomes.add_child(Hud.texto(titulo, 13, Ficha.SUAVE))
	nomes.add_child(Hud.texto(t.nome(quem), 16, t.cor(quem).lightened(0.4)))
	h.add_child(Ficha.notas(valor(o), 20))
	if mexe and quem != t.eu:
		var fila := Ficha.linha(5)
		for i in t.s.players.size():
			if i != t.eu and i != quem and not t.s.players[i].fora:
				fila.add_child(_outro(i))
		if fila.get_child_count() > 0:
			v.add_child(fila)
		else:
			fila.free()
	for fileira in Ficha.fileiras():
		var g: GridContainer = null
		for c: int in fileira:
			if int(t.s.dono[c]) != quem or (not mexe and not c in o.casas):
				continue
			if g == null:
				g = GridContainer.new()
				g.columns = 3
				g.add_theme_constant_override("h_separation", 5)
				g.add_theme_constant_override("v_separation", 4)
				v.add_child(g)
			var pronta := livre(c)
			var nome := tr_nome(c)
			g.add_child(Ficha.peca(c, int(t.s.nivel[c]), t.s.penhor[c], _marca.bind(o, c) if mexe else t.ficha.abre.bind(c),
				{"marcada": c in o.casas, "travada": mexe and not pronta,
				"dica": nome + "   " + str(int(Dados.TABULEIRO[c].preco)) if pronta else "Venda as obras do grupo antes de trocar"}))
	if mexe:
		var n := Ficha.linha(4)
		v.add_child(n)
		n.add_child(UITheme.figura("coins", 18, UITheme.GOLD))
		n.add_child(Ficha.enche(Hud.texto(str(int(o.notas)), 18, UITheme.GOLD if int(o.notas) > 0 else UITheme.MUTED, true)))
		for m: int in [-10, 10, 50, 100]:
			var b := UITheme.botao("%+d" % m, "", Ficha.CINZA, 13)
			b.focus_mode = Control.FOCUS_NONE
			for st in ["normal", "hover", "pressed"]:
				var sb: StyleBoxFlat = b.get_theme_stylebox(st)
				sb.content_margin_left = 7
				sb.content_margin_right = 7
			b.pressed.connect(_soma_notas.bind(o, outro, quem, m))
			n.add_child(b)
		var tem := int(t.s.players[quem].livres)
		if tem > 0:
			var usa := int(o.livres)
			var b := Ficha.botao("Carta de saída %d/%d" % [usa, tem], "cards", UITheme.BLUE if usa > 0 else Ficha.CINZA, 13,
				func():
					o.livres = (usa + 1) % (tem + 1)
					t.desenha())
			v.add_child(b)
	else:
		if int(o.get("notas", 0)) > 0:
			v.add_child(Ficha.notas(int(o.notas), 22, UITheme.GOLD))
		for i in int(o.get("livres", 0)):
			v.add_child(Hud.texto("Carta de saída", 15))
		if valor(o) == 0:
			v.add_child(Hud.texto("Nada", 15, UITheme.MUTED))
	painel.visible = true
	painel.reset_size.call_deferred()


func tr_nome(c: int) -> String:
	return TranslationServer.translate(Dados.TABULEIRO[c].nome)


func _outro(i: int) -> Button:
	var b := Button.new()
	b.custom_minimum_size = Vector2(36, 36)
	b.focus_mode = Control.FOCUS_NONE
	b.tooltip_text = t.nome(i)
	for st in ["normal", "hover", "pressed"]:
		b.add_theme_stylebox_override(st, StyleBoxEmpty.new())
	var r := Ficha.rosto(t.visual(i), t.cor(i), 30)
	r.modulate = Color(1, 1, 1, 0.75)
	b.add_child(r)
	b.pressed.connect(abre.bind(i))
	UITheme.add_juice(b)
	return b


## O miolo de baixo: o valor dos dois lados e quem fecha grupo. a = quem propõe; esquerda = o que entra para "eu".
func conta(v: VBoxContainer, a: int, b: int, a_da: Dictionary, a_quer: Dictionary, invertido: bool) -> void:
	var esq := valor(a_da if invertido else a_quer)
	var dir := valor(a_quer if invertido else a_da)
	var h := Ficha.linha(10, true)
	v.add_child(h)
	h.add_child(Hud.texto(str(esq), 22, Color(0.55, 0.95, 0.6) if esq >= dir else Hud.CREME, true))
	h.add_child(_balanca(esq, dir))
	h.add_child(Hud.texto(str(dir), 22, Color(0.55, 0.95, 0.6) if dir > esq else Hud.CREME, true))
	var fila := Ficha.linha(6, true)
	for par in completa(a, b, a_da, a_quer):
		var quem := int(par[0])
		var q := PanelContainer.new()
		var cor: Color = Dados.CORES[int(par[1])]
		q.add_theme_stylebox_override("panel", Hud.caixa(cor.darkened(0.25), 10, 10, 3))
		var m := Ficha.linha(5)
		q.add_child(m)
		m.add_child(UITheme.figura("crown", 16, UITheme.GOLD))
		m.add_child(Hud.texto("Você completa um grupo!" if quem == t.eu else "%s completa um grupo" % t.nome(quem), 14, Color.WHITE))
		fila.add_child(q)
	if fila.get_child_count() > 0:
		v.add_child(fila)
	else:
		fila.free()


## Barra dividida: quanto cada lado pesa.
static func _balanca(esq: int, dir: int) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(150, 12)
	c.size_flags_vertical = Control.SIZE_SHRINK_CENTER
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	c.draw.connect(func():
		var f := 0.5 if esq + dir == 0 else float(esq) / float(esq + dir)
		c.draw_rect(Rect2(0, 0, 150, 12), Color.BLACK)
		c.draw_rect(Rect2(1, 1, 148 * f, 10), UITheme.GREEN)
		c.draw_rect(Rect2(1 + 148 * f, 1, 148 * (1.0 - f), 10), UITheme.GOLD.darkened(0.15))
		c.draw_rect(Rect2(74, -2, 2, 16), Color.WHITE))
	return c


## Botões de quem está montando.
func botoes(h: HBoxContainer) -> void:
	var tem := valor(da) + valor(quer) > 0
	var pronto := tem and not ((da.casas as Array).is_empty() and (quer.casas as Array).is_empty() and int(da.livres) + int(quer.livres) == 0)
	h.add_child(Ficha.botao("Voltar", "arrow-u-up-left", Ficha.CINZA, 15, fecha))
	var ig := Ficha.botao("Igualar", "coins", UITheme.BLUE, 15, _iguala, "Acerta a diferença em notas")
	ig.disabled = not tem
	h.add_child(ig)
	var b := Ficha.botao("Propor", "shuffle", UITheme.GREEN, 21, func():
		var arg := {"para": para, "da": da.duplicate(true), "quer": quer.duplicate(true)}
		para = -1
		t.manda("propor", arg)
		t.desenha())
	b.disabled = not pronto
	if not pronto:
		b.tooltip_text = "Escolha uma propriedade ou carta"
	h.add_child(b)
