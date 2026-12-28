## Donos da Praça: toda a interface. Os painéis ficam nas bordas e o tabuleiro 3D aparece no meio.
## Alto: jogadores. Esquerda: ficha da casa (ou o que se recebe na troca). Direita: minhas propriedades (ou o que se dá).
## Embaixo: de quem é a vez, UM botão principal e a última linha do que aconteceu.
extends Control

signal acao(nome: String, arg: Variant)
signal sair
signal camera(modo: String)            # "cima" ou "mesa"
signal de_novo                         # outra partida (só aparece com pode_de_novo)

const Dados := preload("res://scripts/donos/donos_dados.gd")
const UITheme := preload("res://scripts/ui/ui_theme.gd")
const Hud := preload("res://scripts/ui/hud.gd")
const Ficha := preload("res://scripts/donos/donos_tela_ficha.gd")
const Troca := preload("res://scripts/donos/donos_tela_troca.gd")
const LARG_BOTOES := 350.0              # os botões da cena, no alto à direita
const JOGO := "res://scripts/donos/donos_game.gd"
## Cor de cada jogador (peão, plaquinha de dono, moldura do retrato).
## As mesmas de donos_tabuleiro.gd.
const COR := [Color(0.9, 0.22, 0.2), Color(0.2, 0.52, 0.95), Color(0.25, 0.75, 0.35), Color(0.98, 0.78, 0.15), Color(0.72, 0.36, 0.9), Color(0.98, 0.5, 0.15)]

var s := {}                            # último estado mostrado
var p := {}                            # o que eu posso fazer (DonosGame.pode)
var eu := -1
var visuais: Array = []
var travado := false                   # a cena está animando
var cantos := false                    # botões de câmera e sair (a cena já tem os dela; ligar antes do monta)
var pode_de_novo := false              # a cena liga em quem hospeda
var ficha: Ficha
var troca: Troca

var _faixa: HBoxContainer
var _canto: VBoxContainer
var _esq: PanelContainer               # propriedades de outro jogador, ou a troca
var _dir: PanelContainer               # as minhas
var _baixo: VBoxContainer
var _acoes: VBoxContainer
var _aviso: Label
var _relogio: Label
var _log: Label
var _carta: PanelContainer
var _fim: PanelContainer
var _olhando := -1                     # de quem estou vendo as propriedades
var _sigs := {}
var _antes: Array = []                 # notas de cada um no estado anterior
var _mudou := {}                       # jogador → [quanto, quando]
var _lei := {}                         # peças do leilão, que mudam sem refazer os botões
var _certeza := false
var _de_cima := false
var _abriu_em := ""
var _carta_n := 0
var _erro_ate := 0


# ---------------------------------------------------------------- montagem

func monta(dono: Control) -> void:
	if get_parent() == null:
		dono.add_child(self)
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	theme = UITheme.build()
	troca = Troca.new(self)
	_faixa = Ficha.linha(4, true)
	_prende(_faixa, 0.0, 0.0, 1.0, 0.0, [LARG_BOTOES, 8, -LARG_BOTOES, 8])
	_canto = Ficha.coluna(1)
	_prende(_canto, 0.0, 0.0, 0.0, 0.0, [12, 12, 12, 12])
	if cantos:
		var bots := Ficha.linha(5)
		bots.add_child(UITheme.botao_icone("eye", "Ver de cima", func():
			_de_cima = not _de_cima
			camera.emit("cima" if _de_cima else "mesa"), 34))
		bots.add_child(UITheme.botao_icone("sign-out", "Sair da mesa", func(): preload("res://scripts/ui/sair.gd").pede(self, func(): sair.emit()), 34))
		_prende(bots, 1.0, 0.0, 1.0, 0.0, [-12, 12, -12, 12])
		bots.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	_esq = _lado(false)
	_dir = _lado(true)
	ficha = Ficha.new(self)
	_prende(ficha, 0.0, 0.0, 0.0, 0.0, [10, 82, 10, 82])
	_baixo = Ficha.coluna(6)
	_prende(_baixo, 0.5, 1.0, 0.5, 1.0, [0, -8, 0, -8])
	_baixo.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_baixo.grow_vertical = Control.GROW_DIRECTION_BEGIN
	var vez := Ficha.linha(8, true)
	_baixo.add_child(vez)
	_aviso = Hud.texto("", 16)
	vez.add_child(_aviso)
	_relogio = Hud.texto("", 18, UITheme.INK, true)
	vez.add_child(_relogio)
	_acoes = Ficha.coluna(6)
	_baixo.add_child(_acoes)
	_log = Hud.texto("", 14, Color(0.9, 0.87, 0.8))
	_log.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_log.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	_log.custom_minimum_size.x = 640
	_log.mouse_filter = Control.MOUSE_FILTER_PASS
	_baixo.add_child(_log)
	_carta = PanelContainer.new()
	_prende(_carta, 0.5, 0.0, 0.5, 0.0, [0, 92, 0, 92])
	_carta.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_carta.visible = false
	_carta.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed:
			_carta.visible = false)
	_fim = PanelContainer.new()
	_prende(_fim, 0.5, 0.5, 0.5, 0.5, [0, 0, 0, 0])
	_fim.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_fim.grow_vertical = Control.GROW_DIRECTION_BOTH
	_fim.visible = false


func _prende(c: Control, l: float, a: float, r: float, b: float, off: Array) -> void:
	add_child(c)
	c.anchor_left = l
	c.anchor_top = a
	c.anchor_right = r
	c.anchor_bottom = b
	c.offset_left = off[0]
	c.offset_top = off[1]
	c.offset_right = off[2]
	c.offset_bottom = off[3]


func _lado(direita: bool) -> PanelContainer:
	var q := PanelContainer.new()
	q.add_theme_stylebox_override("panel", Ficha.caixa_lado())
	q.custom_minimum_size.x = Ficha.LARGURA
	if direita:
		_prende(q, 1.0, 0.0, 1.0, 0.0, [-10 - Ficha.LARGURA, 82, -10, 82])
		q.grow_horizontal = Control.GROW_DIRECTION_BEGIN
	else:
		_prende(q, 0.0, 0.0, 0.0, 0.0, [10, 82, 10 + Ficha.LARGURA, 82])
	q.visible = false
	return q


# ---------------------------------------------------------------- o que a cena chama

## A cena chama depois de animar o que levou a este estado.
func mostra(snap: Dictionary, quem: int, vis: Array) -> void:
	var fase_antes := str([s.get("phase"), s.get("turn")])
	s = snap
	eu = quem if quem < (s.players as Array).size() else -1
	visuais = vis
	p = _calcula()
	if fase_antes != str([s.phase, s.turn]):
		_certeza = false
	for i in s.players.size():
		var n := int(s.players[i].notas)
		if i < _antes.size() and n != int(_antes[i]):
			_mudou[i] = [n - int(_antes[i]), Time.get_ticks_msec()]
			get_tree().create_timer(4.1).timeout.connect(_desenha_faixa)
	_antes = (s.players as Array).map(func(j): return int(j.notas))
	desenha()


## Enquanto a cena anima somem os botões e nada abre sozinho; dinheiro e última linha continuam em dia.
func trava(sim: bool) -> void:
	if travado == sim:
		return
	travado = sim
	if not s.is_empty():
		desenha()


func tempo(segundos: float) -> void:
	var n := ceili(segundos)
	_relogio.visible = segundos >= 0.0 and String(s.get("phase", "")) != "fim"
	_relogio.text = "%d s" % n if n < 60 else "%d:%02d" % [n / 60, n % 60]
	_relogio.add_theme_color_override("font_color", Color(1, 0.4, 0.32) if n <= 5 else UITheme.INK)


## O motivo que DonosGame.acao devolveu, no lugar da última linha, por uns segundos.
func erro(motivo: String) -> void:
	if motivo == "":
		return
	_log.text = motivo
	_log.modulate = Color(1, 0.55, 0.45)
	_erro_ate = Time.get_ticks_msec() + 2900
	await get_tree().create_timer(3.0).timeout
	if not s.is_empty():
		_desenha_baixo()


func casa_clicada(casa: int) -> void:
	if s.is_empty() or casa < 0 or casa >= Dados.CASAS or s.phase == "fim" or troca.casa_clicada(casa) or _em_proposta():
		return
	if ficha.visible and ficha.casa == casa:
		ficha.fecha()
	else:
		ficha.abre(casa)
	_desenha_lados()


## Mostra a carta de fofoca por alguns segundos (clicar fecha antes).
func carta(qual: int) -> void:
	if qual < 0 or qual >= Dados.FOFOCAS.size():
		return
	Hud.limpa(_carta)
	var sb := Hud.caixa(Color(0.98, 0.94, 0.84), 12, 18, 12)
	sb.set_border_width_all(3)
	sb.border_color = Color(0.8, 0.32, 0.4)
	_carta.add_theme_stylebox_override("panel", sb)
	var h := Ficha.linha(12)
	_carta.add_child(h)
	h.add_child(UITheme.figura("chat-circle", 30, Color(0.8, 0.32, 0.4)))
	var l := Hud.texto(Dados.FOFOCAS[qual].texto, 16, Color(0.2, 0.13, 0.12))
	l.add_theme_constant_override("outline_size", 0)
	l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	l.custom_minimum_size.x = 260
	l.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	h.add_child(l)
	var faz: Array = Dados.FOFOCAS[qual].faz
	if faz[0] in ["ganha", "paga"]:
		var bom: bool = faz[0] == "ganha"
		var v := Hud.texto(("+%d" if bom else "-%d") % int(faz[1]), 26, Color(0.13, 0.5, 0.24) if bom else Color(0.75, 0.15, 0.13), true)
		v.add_theme_constant_override("outline_size", 0)
		h.add_child(v)
	_carta.visible = true
	_carta.reset_size()
	_carta.modulate.a = 0.0
	create_tween().tween_property(_carta, "modulate:a", 1.0, 0.15)
	_carta_n += 1
	var n := _carta_n
	await get_tree().create_timer(5.0).timeout
	if n == _carta_n:
		_carta.visible = false


# ---------------------------------------------------------------- ajudas

func _calcula() -> Dictionary:
	if s.has("pode"):   # testes
		return s.pode
	if eu < 0 or s.players[eu].fora or not ResourceLoader.exists(JOGO):
		return {}
	var g: Variant = (load(JOGO) as GDScript).call("de_snapshot", s)
	return g.pode(eu) if g != null else {}


func manda(nome_acao: String, arg: Variant = null) -> void:
	if not travado:
		acao.emit(nome_acao, arg)


func nome(i: int) -> String:
	return "Banco" if i < 0 else String(s.players[i].name)


func cor(i: int) -> Color:
	return COR[i % COR.size()] if i >= 0 else UITheme.MUTED


func visual(i: int) -> String:
	return String(visuais[i]) if i < visuais.size() and visuais[i] != null else "human"


func completo(q: int, g: int) -> bool:
	return q >= 0 and Dados.do_grupo(g).all(func(c): return int(s.dono[c]) == q)


func quantos(q: int, tipo: String) -> int:
	return range(Dados.CASAS).filter(func(c): return int(s.dono[c]) == q and Dados.TABULEIRO[c].tipo == tipo).size()


func pode_trocar() -> bool:
	if eu < 0 or travado or s.is_empty() or s.players[eu].fora or not s.phase in ["rolar", "comprar", "acoes", "divida"]:
		return false
	var devo: bool = s.phase == "divida" and int(s.divida.quem) == eu
	return bool(p.get("propor", devo if s.phase == "divida" else int(s.turn) == eu))


func _em_proposta() -> bool:
	return s.phase == "proposta" and not (s.get("proposta", {}) as Dictionary).is_empty()


func _patrimonio(i: int) -> int:
	var l: Variant = s.get("patrimonio")
	return int(l[i]) if l is Array and i < l.size() else int(s.players[i].get("patrimonio", s.players[i].notas))


func _igual(parte: String, valor: Variant) -> bool:
	var h := str(valor)
	if _sigs.get(parte, "") == h:
		return true
	_sigs[parte] = h
	return false


# ---------------------------------------------------------------- desenho

func desenha() -> void:
	if s.is_empty():
		return
	troca.confere()
	_desenha_faixa()
	_desenha_canto()
	_abre_sozinha()
	_desenha_lados()
	_desenha_baixo()
	_desenha_fim()


## Na hora de comprar e no leilão a ficha da casa abre (e depois fecha) sozinha.
func _abre_sozinha() -> void:
	if travado:
		return
	var c := -1
	if s.phase == "comprar":
		c = int(s.players[int(s.turn)].casa)
	elif s.phase == "leilao":
		c = int(s.leilao.casa)
	var chave := "%s %d" % [s.phase, c]
	if chave == _abriu_em:
		return
	var tinha := _abriu_em != "" and not _abriu_em.ends_with(" -1")
	_abriu_em = chave
	if c >= 0:
		_olhando = -1
		ficha.abre(c)
	elif tinha:
		ficha.fecha()


func _desenha_faixa() -> void:
	if s.is_empty() or _igual("faixa", [s.players, s.turn, s.phase, s.dono, s.penhor, _olhando, eu, visuais, TranslationServer.get_locale(),
			_mudou.keys().filter(func(i): return Time.get_ticks_msec() - int(_mudou[i][1]) < 4000).map(func(i): return [i, _mudou[i]])]):
		return
	Hud.limpa(_faixa)
	# no meio da tela; com muita gente, encosta na esquerda para não passar por baixo dos botões da cena
	_faixa.offset_left = LARG_BOTOES if s.players.size() * 140 <= size.x - LARG_BOTOES * 2 else 62.0
	for i in s.players.size():
		_faixa.add_child(_jogador(i))


func _jogador(i: int) -> PanelContainer:
	var j: Dictionary = s.players[i]
	var vez: bool = i == int(s.turn) and s.phase != "fim"
	var q := PanelContainer.new()
	var sb := Hud.caixa(Color(0.24, 0.17, 0.07, 0.95) if vez else Color(0.07, 0.055, 0.07, 0.85), 10, 6, 4)
	sb.set_border_width_all(2)
	sb.border_color = UITheme.GOLD if vez else Color(1, 1, 1, 0.35 if i == _olhando else 0.08)
	q.add_theme_stylebox_override("panel", sb)
	q.custom_minimum_size.x = 136
	q.mouse_default_cursor_shape = Control.CURSOR_POINTING_HAND
	q.tooltip_text = "Patrimônio %d" % _patrimonio(i)
	q.gui_input.connect(func(e: InputEvent):
		if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
			_clica_jogador(i))
	var h := Ficha.linha(7)
	q.add_child(h)
	h.add_child(Ficha.rosto(visual(i), cor(i), 32))
	var v := Ficha.coluna(0)
	h.add_child(Ficha.enche(v))
	var alto := Ficha.linha(4)
	v.add_child(alto)
	var n := TranslationServer.translate(nome(i))
	var nl := Hud.texto(n if n.length() <= 11 else n.left(10) + "…", 13, UITheme.GOLD if vez else Ficha.SUAVE)
	nl.text_overrun_behavior = TextServer.OVERRUN_TRIM_ELLIPSIS
	alto.add_child(Ficha.enche(nl))
	if _mudou.has(i) and Time.get_ticks_msec() - int(_mudou[i][1]) < 4000:
		var d := int(_mudou[i][0])
		alto.add_child(Hud.texto("%+d" % d, 14, Color(0.5, 0.95, 0.55) if d > 0 else Color(1, 0.5, 0.42)))
	elif int(j.preso) > 0:
		alto.add_child(Hud.texto("Preso", 11, Color(1, 0.55, 0.4)))
	var meio := Ficha.linha(5)
	v.add_child(meio)
	if j.fora:
		meio.add_child(Hud.texto("Faliu", 17, UITheme.MUTED, true))
		q.modulate = Color(1, 1, 1, 0.5)
	else:
		meio.add_child(Ficha.notas(int(j.notas), 18))
		if int(j.livres) > 0:
			meio.add_child(UITheme.figura("cards", 14, Color(0.6, 0.8, 1)))
	v.add_child(_pinos(i))
	return q


## Um pontinho por grupo em que o jogador tem casa; cheio e com borda quando o grupo está completo.
func _pinos(i: int) -> Control:
	var c := Control.new()
	c.custom_minimum_size = Vector2(84, 8)
	c.mouse_filter = Control.MOUSE_FILTER_IGNORE
	var l: Array = []
	for f: Array in Ficha.fileiras():
		var n := f.filter(func(q): return int(s.dono[q]) == i).size()
		if n > 0:
			l.append([Ficha.cor_casa(f[0]), n, n == f.size()])
	c.draw.connect(func():
		var x := 0.0
		for q in l:
			var w := 7.0 if q[2] else 2.0 * int(q[1])
			if q[2]:
				c.draw_rect(Rect2(x, 0, w, 8), Color.WHITE)
				c.draw_rect(Rect2(x + 1, 1, w - 2, 6), q[0])
			else:
				c.draw_rect(Rect2(x, 2, w, 5), (q[0] as Color).lightened(0.1))
			x += w + 1.5)
	return c


func _clica_jogador(i: int) -> void:
	if _em_proposta() or s.phase == "fim":
		return
	if troca.aberta():
		if i != eu and not s.players[i].fora:
			troca.abre(i)
		return
	_olhando = -1 if _olhando == i or i == eu else i
	if _olhando >= 0:
		ficha.fecha()
	_desenha_faixa()
	_desenha_lados()


func _desenha_canto() -> void:
	var r: Dictionary = s.get("regras", {})
	var total := int(r.get("rodadas", 0))
	if _igual("canto", [s.rodada, total, s.get("pote", 0), r.get("descanso", false)]):
		return
	Hud.limpa(_canto)
	_canto.add_child(Hud.texto("Rodada", 12, Ficha.SUAVE))
	_canto.add_child(Hud.texto("%d/%d" % [int(s.rodada), total] if total > 0 else str(int(s.rodada)), 19, Hud.CREME, true))
	if r.get("descanso", false):
		var n := Ficha.notas(int(s.get("pote", 0)), 13)
		n.mouse_filter = Control.MOUSE_FILTER_PASS
		n.tooltip_text = "Dinheiro na Rede na Sombra"
		_canto.add_child(n)


func _desenha_lados() -> void:
	ficha.desenha()
	var o: Dictionary = s.get("proposta", {}) if _em_proposta() else {}
	if _igual("lados", [s.players, s.dono, s.nivel, s.penhor, s.phase, s.turn, p, eu, travado, _olhando, ficha.visible, o, s.get("divida"),
			troca.para, troca.da, troca.quer, TranslationServer.get_locale()]):
		return
	if not o.is_empty():
		ficha.fecha()
		# à direita fica sempre o que EU dou; quem só olha vê quem propôs à direita
		var de := int(o.de)
		var para := int(o.para)
		var inv := para == eu
		troca.desenha_lado(_esq, "Você recebe de" if eu in [de, para] else "Dá", de if inv else para, o.da if inv else o.quer, {}, false)
		troca.desenha_lado(_dir, "Você dá" if eu in [de, para] else "Dá", para if inv else de, o.quer if inv else o.da, {}, false)
	elif troca.aberta():
		ficha.fecha()
		troca.desenha_lado(_esq, "Você recebe de", troca.para, troca.quer, troca.da, true)
		troca.desenha_lado(_dir, "Você dá", eu, troca.da, troca.quer, true)
	else:
		_propriedades(_esq, _olhando if not ficha.visible else -1)
		_propriedades(_dir, eu)


## Propriedades de um jogador, por cor. As que faltam nos meus grupos aparecem apagadas, com a cor de quem tem.
func _propriedades(painel: PanelContainer, quem: int) -> void:
	Hud.limpa(painel)
	painel.visible = false
	if quem < 0 or s.phase == "fim":
		return
	var v := Ficha.coluna(4)
	painel.add_child(v)
	if quem != eu:
		var h := Ficha.linha(8)
		v.add_child(h)
		h.add_child(Ficha.rosto(visual(quem), cor(quem), 28))
		h.add_child(Ficha.enche(Hud.texto(nome(quem), 16, cor(quem).lightened(0.4))))
		h.add_child(UITheme.botao_icone("x", "Fechar", _clica_jogador.bind(quem), 26))
	var devendo: bool = quem == eu and s.phase == "divida" and int(s.divida.quem) == eu and not travado
	var tem := false
	for f: Array in Ficha.fileiras():
		if not f.any(func(c): return int(s.dono[c]) == quem):
			continue
		tem = true
		var g := GridContainer.new()
		g.columns = 3
		g.add_theme_constant_override("h_separation", 5)
		g.add_theme_constant_override("v_separation", 4)
		v.add_child(g)
		for c: int in f:
			var d := int(s.dono[c])
			if d != quem and not Dados.TABULEIRO[c].has("grupo"):
				continue
			var op := {}
			if d != quem:
				op.apagada = true
				if d >= 0:
					op.dono = cor(d)
					op.dica = "%s é de %s" % [troca.tr_nome(c), nome(d)]
				else:
					op.dica = "%s está sem dono" % troca.tr_nome(c)
			elif quem == eu and not travado:
				op.mais = c in (p.get("construir", []) as Array)
				if devendo:
					var r := _rende(c)
					op.extra = "%+d" % int(r[1]) if not r.is_empty() else "-"
					op.apagada = r.is_empty()
			g.add_child(Ficha.peca(c, int(s.nivel[c]), s.penhor[c], casa_clicada.bind(c), op))
	if not tem:
		if quem == eu:
			return
		v.add_child(Hud.texto("Nenhuma propriedade", 14, UITheme.MUTED))
	if quem != eu and pode_trocar() and not s.players[quem].fora:
		v.add_child(Ficha.botao("Propor troca", "shuffle", UITheme.BLUE, 15, troca.abre.bind(quem)))
	painel.visible = true
	painel.reset_size.call_deferred()


## Como a casa vira dinheiro agora: [ação, quanto], ou [].
func _rende(c: int) -> Array:
	if c in (p.get("vender", []) as Array):
		return ["vender", int(Dados.OBRA[int(Dados.TABULEIRO[c].grupo)]) / 2]
	if c in (p.get("penhorar", []) as Array):
		return ["penhorar", int(Dados.TABULEIRO[c].preco) / 2]
	return []


# ---------------------------------------------------------------- embaixo

func _desenha_baixo() -> void:
	var linhas: Array = s.get("log_lines", [])
	if Time.get_ticks_msec() > _erro_ate:   # a mais nova vem primeiro
		_log.text = String(linhas[0]) if not linhas.is_empty() else ""
		_log.modulate = Color.WHITE
	_log.tooltip_text = "\n".join(linhas.slice(0, 8).map(func(l): return tr(String(l))))
	var lei: Dictionary = s.get("leilao", {}) if s.phase == "leilao" else {}
	if not _igual("baixo", [s.phase, s.turn, eu, travado, p if lei.is_empty() else {}, s.players if lei.is_empty() else [], s.get("divida"), s.get("proposta"),
			lei.get("casa"), eu in (lei.get("fora", []) as Array), troca.para, troca.da, troca.quer, _certeza, TranslationServer.get_locale()]):
		Hud.limpa(_acoes)
		_lei = {}
		_aviso.text = ""
		if s.phase != "fim":
			_monta_baixo()
		Hud.aviso(_aviso, _comigo())
		_baixo.reset_size.call_deferred()
	if not lei.is_empty():
		_atualiza_leilao(lei)


## A decisão agora é minha?
func _comigo() -> bool:
	if eu < 0 or travado or s.players[eu].fora:
		return false
	match String(s.phase):
		"leilao": return not eu in (s.leilao.fora as Array)
		"proposta": return int(s.proposta.para) == eu
		"divida": return int(s.divida.quem) == eu
	return int(s.turn) == eu


func _monta_baixo() -> void:
	var h := Ficha.linha(8, true)
	var vez := int(s.turn)
	_aviso.text = "Sua vez" if vez == eu else "Vez de %s" % nome(vez)
	if travado:
		h.free()
		return
	var com := _comigo()
	if troca.aberta():
		_aviso.text = "Troca com %s" % nome(troca.para)
		troca.conta(_acoes, eu, troca.para, troca.da, troca.quer, false)
		troca.botoes(h)
	else:
		match String(s.phase):
			"rolar":
				if com:
					_botoes_rolar(h)
			"comprar":
				if com:
					_botoes_comprar(h)
			"leilao":
				_monta_leilao(h)
			"proposta":
				_monta_proposta(h)
			"divida":
				_monta_divida(h, com)
			"acoes":
				if com:
					_extras(h)
					h.add_child(Ficha.botao("Encerrar a vez", "check", UITheme.GREEN, 21, manda.bind("encerrar")))
	_acoes.add_child(h)


## Trocar e construir, menores, ao lado do botão principal.
func _extras(h: HBoxContainer) -> void:
	if pode_trocar() and range(s.players.size()).any(func(i): return i != eu and not s.players[i].fora):
		h.add_child(Ficha.botao("Trocar", "shuffle", UITheme.BLUE, 15, troca.abre))
	var obras: Array = p.get("construir", [])
	if not obras.is_empty():
		h.add_child(Ficha.botao("Construir", "house", Ficha.CINZA, 15, func():
			ficha.abre(int(obras[-1]))
			_desenha_lados()))


func _botoes_rolar(h: HBoxContainer) -> void:
	var preso := int(s.players[eu].preso) > 0
	if preso:
		_aviso.text = "Você está no Xilindró"
		if p.get("pagar_saida", false):
			h.add_child(Ficha.botao("Pagar 50", "coins", Ficha.CINZA, 15, manda.bind("pagar_saida")))
		if p.get("usar_carta", int(s.players[eu].livres) > 0):
			h.add_child(Ficha.botao("Usar carta", "cards", UITheme.BLUE, 15, manda.bind("usar_carta")))
	_extras(h)
	var b := Ficha.botao("Tentar dupla" if preso else "Jogar os dados", "dice-five", UITheme.BTN, 21, manda.bind("rolar"))
	b.disabled = not p.get("rolar", true)
	h.add_child(b)


func _botoes_comprar(h: HBoxContainer) -> void:
	var c := int(s.players[eu].casa)
	var preco := int(Dados.TABULEIRO[c].get("preco", 0))
	var vai: bool = (s.get("regras", {}) as Dictionary).get("leilao", true)
	var da_pra: bool = p.get("comprar", int(s.players[eu].notas) >= preco)
	_aviso.text = Dados.TABULEIRO[c].nome
	h.add_child(Ficha.botao("Leiloar" if vai else "Passar", "hand", Ficha.CINZA if da_pra else UITheme.BTN, 15 if da_pra else 21, manda.bind("recusar"),
		"Todos dão lances, você também" if vai else ""))
	var b := Ficha.botao("Comprar por %d" % preco, "coins", UITheme.GREEN, 21 if da_pra else 15, manda.bind("comprar"))
	b.disabled = not da_pra
	if not da_pra:
		b.tooltip_text = "Faltam %d notas" % (preco - int(s.players[eu].notas))
	h.add_child(b)


func _monta_leilao(h: HBoxContainer) -> void:
	_aviso.text = "Leilão: %s" % TranslationServer.translate(Dados.TABULEIRO[int(s.leilao.casa)].nome)
	var topo := Ficha.linha(8, true)
	_acoes.add_child(topo)
	_lei = {"topo": topo, "botoes": []}
	if eu < 0 or s.players[eu].fora:
		return
	if eu in (s.leilao.fora as Array):
		h.add_child(Hud.texto("Você saiu do leilão", 14, UITheme.MUTED))
		return
	var fora := Ficha.botao("Sair do leilão", "x", Ficha.CINZA, 15, manda.bind("passar_leilao"))
	_lei.fora = fora
	h.add_child(fora)
	for m: int in [100, 50, 10]:
		var b := Ficha.botao("+%d" % m, "", UITheme.GREEN, 21 if m == 10 else 16, _lance.bind(m))
		_lei.botoes.append([b, m])
		h.add_child(b)


func _valor_lance(m: int) -> int:
	return maxi(int(s.leilao.lance) + m, int(p.get("lance_min", 10)))


func _lance(m: int) -> void:
	manda("lance", _valor_lance(m))


func _atualiza_leilao(lei: Dictionary) -> void:
	if _lei.is_empty() or _igual("lance", [lei.lance, lei.quem, _lei.topo.get_instance_id()]):
		return
	Hud.limpa(_lei.topo)
	var q := int(lei.quem) if lei.quem != null else -1
	if q >= 0:
		_lei.topo.add_child(Ficha.rosto(visual(q), cor(q), 26))
		_lei.topo.add_child(Ficha.notas(int(lei.lance), 24))
		_lei.topo.add_child(Hud.texto("O seu é o maior" if q == eu else nome(q), 14, Color(0.55, 0.95, 0.6) if q == eu else Ficha.SUAVE))
	else:
		_lei.topo.add_child(Hud.texto("Nenhum lance ainda", 14, Ficha.SUAVE))
	if _lei.has("fora"):
		_lei.fora.disabled = q == eu   # quem está na frente não sai
	for par in _lei.botoes:
		var b: Button = par[0]
		var v := _valor_lance(par[1])
		b.disabled = q == eu or v > int(s.players[eu].notas)
		b.tooltip_text = "Lance de %d" % v


func _monta_proposta(h: HBoxContainer) -> void:
	var o: Dictionary = s.proposta
	var de := int(o.de)
	var para := int(o.para)
	troca.conta(_acoes, de, para, o.da, o.quer, para == eu)
	if para == eu:
		_aviso.text = "%s quer trocar" % nome(de)
		h.add_child(Ficha.botao("Recusar", "x", Ficha.CINZA, 16, manda.bind("negar")))
		var ok := Ficha.botao("Aceitar", "check", UITheme.GREEN, 21, manda.bind("aceitar"))
		ok.disabled = not p.get("aceitar", true)
		h.add_child(ok)
	elif de == eu:
		_aviso.text = "Esperando %s" % nome(para)
		h.add_child(Ficha.botao("Cancelar", "x", Ficha.CINZA, 15, manda.bind("cancelar")))
	else:
		_aviso.text = "Troca de %s com %s" % [nome(de), nome(para)]


func _monta_divida(h: HBoxContainer, com: bool) -> void:
	var d: Dictionary = s.divida
	var quem := int(d.quem)
	if not com:
		_aviso.text = "%s deve %d" % [nome(quem), int(d.valor)]
		return
	var falta := maxi(0, int(d.valor) - int(s.players[eu].notas))
	_aviso.text = "Faltam %d para pagar %s" % [falta, nome(int(d.credor))]
	# sugestão: o menor sacrifício que resolve; se nenhum resolve sozinho, o que rende mais
	var melhor: Array = []
	for c in Dados.CASAS:
		var r := _rende(c)
		if r.is_empty():
			continue
		var v := int(r[1])
		if melhor.is_empty() or (v >= falta and (int(melhor[1]) < falta or v < int(melhor[1]))) or (v < falta and int(melhor[1]) < v):
			melhor = [r[0], v, c]
	h.add_child(Ficha.botao("Desistir mesmo?" if _certeza else "Desistir", "x", UITheme.BTN if _certeza else Ficha.CINZA, 15, func():
		if _certeza:
			manda("desistir")
		else:
			_certeza = true
			_desenha_baixo(), "Sai da partida e entrega tudo"))
	if pode_trocar():
		h.add_child(Ficha.botao("Trocar", "shuffle", UITheme.BLUE, 15, troca.abre))
	if not melhor.is_empty():
		var curto := TranslationServer.translate(Ficha.CURTO[melhor[2]])
		h.add_child(Ficha.botao(("Penhorar %s: +%d" if melhor[0] == "penhorar" else "Vender andar de %s: +%d") % [curto, int(melhor[1])],
			"coins", UITheme.GREEN, 19, manda.bind(melhor[0], melhor[2])))


# ---------------------------------------------------------------- fim

func _desenha_fim() -> void:
	_fim.visible = s.phase == "fim" and not travado
	if not _fim.visible or _igual("fim", [s.players, s.winner, pode_de_novo, TranslationServer.get_locale()]):
		return
	Hud.limpa(_fim)
	_relogio.visible = false
	ficha.fecha()
	var sb := Hud.caixa(FUNDO_FIM, 16, 22, 16)
	sb.set_border_width_all(2)
	sb.border_color = UITheme.GOLD.darkened(0.3)
	_fim.add_theme_stylebox_override("panel", sb)
	var v := Ficha.coluna(7)
	_fim.add_child(v)
	var w := int(s.winner)
	var topo := Ficha.linha(10, true)
	v.add_child(topo)
	topo.add_child(UITheme.figura("trophy", 30, UITheme.GOLD))
	topo.add_child(Hud.texto("Você venceu!" if w == eu and w >= 0 else "%s venceu!" % nome(w), 23, UITheme.GOLD, true))
	var ordem := range(s.players.size())
	ordem.sort_custom(func(a, b):
		if (a == w) != (b == w):
			return a == w
		if s.players[a].fora != s.players[b].fora:
			return not s.players[a].fora
		return _patrimonio(a) > _patrimonio(b))
	for k in ordem.size():
		var i: int = ordem[k]
		var q := PanelContainer.new()
		q.add_theme_stylebox_override("panel", Hud.caixa(Color(0.98, 0.76, 0.3, 0.16) if i == eu else Color(1, 1, 1, 0.04), 8, 10, 4))
		v.add_child(q)
		var h := Ficha.linha(10)
		q.add_child(h)
		var pos := Hud.texto(str(k + 1), 18, UITheme.GOLD if k == 0 else Ficha.SUAVE, true)
		pos.custom_minimum_size.x = 16
		h.add_child(pos)
		h.add_child(Ficha.rosto(visual(i), cor(i), 28))
		var n := Hud.texto(nome(i), 16)
		n.custom_minimum_size.x = 150
		h.add_child(Ficha.enche(n))
		h.add_child(Hud.texto("Faliu", 15, UITheme.MUTED) if s.players[i].fora else Ficha.notas(_patrimonio(i), 18))
	var bs := Ficha.linha(8, true)
	v.add_child(bs)
	bs.add_child(Ficha.botao("Sair da mesa", "sign-out", Ficha.CINZA if pode_de_novo else UITheme.BTN, 15 if pode_de_novo else 19, func(): sair.emit()))
	if pode_de_novo:
		bs.add_child(Ficha.botao("Jogar de novo", "arrow-clockwise", UITheme.GREEN, 20, func(): de_novo.emit()))
	_fim.reset_size.call_deferred()


const FUNDO_FIM := Color(0.07, 0.055, 0.07, 0.97)
