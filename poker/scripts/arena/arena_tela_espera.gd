## Sala de espera da arena: cinco colunas (sem time e os quatro times), arma e regras. Clicar na coluna troca de time.
extends Control

const P := preload("res://scripts/arena/arena_tela_pecas.gd")
const UITheme := preload("res://scripts/ui/ui_theme.gd")
## campo → [nome, [[valor, texto]...]]
const REGRAS := [
	["alvo", "Pontos", [[10, "10"], [20, "20"], [30, "30"], [50, "50"]]],
	["minutos", "Minutos", [[2, "2"], [3, "3"], [5, "5"], [10, "10"]]],
	["rodadas", "Rodadas", [[1, "1"], [2, "2"], [3, "3"], [4, "4"], [6, "6"]]],
	["bichos", "Bichos", [[0, "0"], [1, "1"], [2, "2"], [3, "3"], [4, "4"], [5, "5"], [6, "6"], [7, "7"], [8, "8"], [9, "9"], [10, "10"]]],
	["nivel", "Nível", [[0, "Fácil"], [1, "Normal"], [2, "Difícil"]]],
	["fogo_amigo", "Fogo amigo", [[false, "Não"], [true, "Sim"]]]]
const MAPAS := [["oeste", "Velho Oeste", ""], ["vegas", "Cassino", "poker-chip"], ["sombrio", "Vila Fantasma", ""], ["ossos", "Engenho dos Ossos", "skull"], ["casa", "A casa", "house"], ["sorteio", "Sorteio", "shuffle"]]

var tela: Control
var _hash := 0
var _corpo: VBoxContainer


func _init(dono: Control) -> void:
	tela = dono


func _ready() -> void:
	set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	mouse_filter = MOUSE_FILTER_STOP
	var fundo := ColorRect.new()
	fundo.color = Color(0.04, 0.035, 0.05, 0.62)
	fundo.mouse_filter = MOUSE_FILTER_IGNORE
	add_child(fundo)
	fundo.set_anchors_and_offsets_preset(PRESET_FULL_RECT)
	_corpo = P.coluna(14)
	add_child(_corpo)
	_corpo.set_anchors_and_offsets_preset(PRESET_FULL_RECT, PRESET_MODE_MINSIZE, 26)


func poe(d: Dictionary) -> void:
	var h := d.hash()
	if h == _hash:
		return
	_hash = h
	P.limpa(_corpo)
	var eu := {}
	for j: Dictionary in d.get("jogadores", []):
		if j.get("eu", false):
			eu = j
	var dono: bool = d.get("anfitriao", false)
	_corpo.add_child(_topo(d.get("regras", {}), dono))
	var modo := str(d.get("regras", {}).get("modo", "mata"))
	_corpo.add_child(_mapas(str(d.get("regras", {}).get("mapa", "oeste")), dono, modo == "esconde"))
	var ondas := modo == "ondas"
	_corpo.add_child(_turma(d.get("jogadores", []), ondas) if modo != "mata" else _times(d.get("jogadores", []), int(eu.get("time", -1))))
	var rec: Variant = Settings.recordes.get("ossos_" + str(d.get("regras", {}).get("mapa", "")))
	if ondas and rec is Dictionary:
		_corpo.add_child(P.recorde(rec, tr("Recorde: onda %d") % int(rec.get("onda", 0))))
	_corpo.add_child(_baixo(str(eu.get("arma", "")), dono, modo, str(eu.get("classe", "sobrevivente"))))


func _topo(r: Dictionary, dono: bool) -> Control:
	var h := P.linha(18)
	var modo := str(r.get("modo", "mata"))
	for m in [["mata", "Mata-mata", "target"], ["ondas", "Noite dos Ossos", "skull"], ["esconde", "Esconde-esconde", "eye-slash"]]:   # os modos da arena
		var b := UITheme.botao(m[1], m[2], UITheme.GREEN if m[0] == modo else UITheme.BTN, 17)
		b.custom_minimum_size = Vector2(0, 40)
		b.focus_mode = FOCUS_NONE
		b.size_flags_vertical = SIZE_SHRINK_CENTER
		b.mouse_filter = MOUSE_FILTER_STOP if dono else MOUSE_FILTER_IGNORE
		if dono:
			b.pressed.connect(func(): tela.regra.emit("modo", m[0]))
		h.add_child(b)
	var vao := Control.new()
	vao.size_flags_horizontal = SIZE_EXPAND_FILL
	h.add_child(vao)
	for g in REGRAS:
		var campo: String = g[0]
		if not campo in {"mata": ["alvo", "minutos", "bichos", "nivel", "fogo_amigo"], "ondas": ["bichos", "nivel"], "esconde": ["rodadas", "minutos", "bichos", "nivel"]}.get(modo, []):
			continue
		var ops: Array = g[2]
		var k := 0
		for i in ops.size():
			if ops[i][0] == r.get(campo, ops[0][0]):
				k = i
		var v := P.coluna(1)
		var n := P.texto(g[1], 13, P.FRACO)
		n.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		v.add_child(n)
		var l := P.linha(2)
		l.alignment = BoxContainer.ALIGNMENT_CENTER
		v.add_child(l)
		var val := P.texto(ops[k][1], 17)
		val.custom_minimum_size = Vector2(56 if campo == "nivel" else 34, 26)
		val.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
		if dono:
			l.add_child(_seta("caret-left", campo, ops[posmod(k - 1, ops.size())][0]))
		l.add_child(val)
		if dono:
			l.add_child(_seta("caret-right", campo, ops[posmod(k + 1, ops.size())][0]))
		h.add_child(v)
	h.add_child(preload("res://scripts/ui/leitor.gd").botao_manual(tela, {"ondas": "arena_ondas", "esconde": "arena_esconde"}.get(modo, "arena")))
	var x := UITheme.botao_icone("sign-out", "Sair", func(): preload("res://scripts/ui/sair.gd").pede(self, func(): tela.sair.emit(), "Quer sair da cripta?", ""), 34)
	x.size_flags_vertical = SIZE_SHRINK_CENTER
	h.add_child(x)
	return h


## Um botão por mapa, e o sorteio. Só o anfitrião troca; os outros veem qual está aceso.
func _mapas(atual: String, dono: bool, casa := false) -> Control:
	var h := P.linha(8)
	h.alignment = BoxContainer.ALIGNMENT_CENTER
	for m in MAPAS:
		if m[0] == "casa" and not casa or m[0] == "ossos" and casa:
			continue
		var b := UITheme.botao(m[1], m[2], UITheme.GREEN if m[0] == atual else UITheme.BTN, 15)
		b.custom_minimum_size = Vector2(0, 32)
		b.disabled = not dono and m[0] != atual
		b.mouse_filter = MOUSE_FILTER_STOP if dono else MOUSE_FILTER_IGNORE
		if dono:
			b.pressed.connect(func(): tela.regra.emit("mapa", m[0]))
		h.add_child(b)
	return h


func _seta(icone: String, campo: String, valor: Variant) -> Button:
	return UITheme.botao_icone(icone, "", func():
		if campo == "bichos":
			tela.bicho.emit(valor)
		else:
			tela.regra.emit(campo, valor), 26)


func _times(js: Array, meu: int) -> Control:
	var h := P.linha(10)
	h.size_flags_vertical = SIZE_EXPAND_FILL
	for t in range(-1, 4):
		var c := P.cor(t)
		var p := PanelContainer.new()
		p.size_flags_horizontal = SIZE_EXPAND_FILL
		p.size_flags_stretch_ratio = 1.0
		p.custom_minimum_size.x = 200
		p.mouse_filter = MOUSE_FILTER_STOP
		p.set_meta("time", t)
		var normal := P.caixa(Color(c.darkened(0.78), 0.86), 12, 8, 8, Color(c, 0.9 if t == meu else 0.22))
		var aceso := P.caixa(Color(c.darkened(0.66), 0.92), 12, 8, 8, Color(c, 0.9 if t == meu else 0.6))
		p.add_theme_stylebox_override("panel", normal)
		if t != meu:
			p.mouse_default_cursor_shape = CURSOR_POINTING_HAND
			p.mouse_entered.connect(func(): p.add_theme_stylebox_override("panel", aceso))
			p.mouse_exited.connect(func(): p.add_theme_stylebox_override("panel", normal))
			p.gui_input.connect(func(e: InputEvent):
				if e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
					tela.escolheu_time.emit(t))
		h.add_child(p)
		var v := P.coluna(3)
		p.add_child(v)
		var dele := js.filter(func(j: Dictionary) -> bool: return int(j.get("time", -1)) == t)
		var topo := P.linha()
		topo.custom_minimum_size.y = 26
		v.add_child(topo)
		var n := P.texto("Sem time" if t < 0 else P.TIMES[t][0], 17, c, true)
		n.size_flags_horizontal = SIZE_EXPAND_FILL
		topo.add_child(n)
		if not dele.is_empty():
			topo.add_child(P.texto(str(dele.size()), 15, c))
		for j: Dictionary in dele:
			v.add_child(_cartao(j, c))
	return h


## Ondas: todo mundo do mesmo lado, numa turma só.
func _turma(js: Array, ondas := true) -> Control:
	var meio := CenterContainer.new()
	meio.size_flags_vertical = SIZE_EXPAND_FILL
	var p := PanelContainer.new()
	p.add_theme_stylebox_override("panel", P.caixa(Color(0.05, 0.045, 0.06, 0.8), 14, 18, 14, Color(0.93, 0.87, 0.72, 0.35)))
	meio.add_child(p)
	var g := GridContainer.new()
	g.columns = 3
	g.add_theme_constant_override("h_separation", 12)
	g.add_theme_constant_override("v_separation", 8)
	p.add_child(g)
	for j: Dictionary in js:
		if ondas and not bool(j.get("bicho", false)):
			j = j.merged({"arma": "pistola"}, true)
		var c := _cartao(j, P.cor(-1))
		c.custom_minimum_size.x = 230
		g.add_child(c)
	return meio


func _cartao(j: Dictionary, c: Color) -> Control:
	var eu: bool = j.get("eu", false)
	var bicho: bool = j.get("bicho", false)
	var p := PanelContainer.new()
	p.mouse_filter = MOUSE_FILTER_IGNORE
	p.add_theme_stylebox_override("panel", P.caixa(Color(0, 0, 0, 0.2 if bicho else 0.42), 7, 5, 2, UITheme.GOLD if eu else Color.TRANSPARENT))
	var h := P.linha(7)
	p.add_child(h)
	h.add_child(P.cabeca(str(j.get("visual", "")), 28, c))
	var n := P.nome(j, 15, UITheme.GOLD if eu else (P.FRACO if bicho else UITheme.INK))
	n.size_flags_horizontal = SIZE_EXPAND_FILL
	h.add_child(n)
	h.add_child(P.arma(str(j.get("arma", "")), Vector2(42, 16), Color(1, 1, 1, 0.65)))
	return p


func _baixo(arma: String, dono: bool, modo := "mata", classe := "sobrevivente") -> Control:
	var h := P.linha(12)
	if modo == "ondas":
		var dupla := classe == "pistoleiro"
		var botao := UITheme.botao("Pistoleiro · 2 revólveres" if dupla else "Sobrevivente · 1 revólver", "shuffle", UITheme.GREEN if dupla else Color(0.3, 0.27, 0.32), 16)
		botao.tooltip_text = "Trocar classe. O Pistoleiro dispara alternando as mãos e demora mais para recarregar."
		botao.pressed.connect(func(): tela.escolheu_arma.emit("sobrevivente" if dupla else "pistoleiro"))
		h.add_child(botao)
	else:
		h.add_child(P.armas(arma, func(a: String): tela._arma(a)))
	var vao := Control.new()
	vao.size_flags_horizontal = SIZE_EXPAND_FILL
	vao.mouse_filter = MOUSE_FILTER_IGNORE
	h.add_child(vao)
	if dono:
		var e := UITheme.botao("Equilibrar", "shuffle", Color(0.3, 0.27, 0.32), 16)
		e.pressed.connect(func(): tela.equilibra.emit())
		var b := UITheme.botao("Começar", "play", UITheme.GREEN, 20)
		b.pressed.connect(func(): tela.comeca.emit())
		e.visible = modo == "mata"
		for x: Button in [e, b]:
			x.focus_mode = FOCUS_NONE
			x.size_flags_vertical = SIZE_SHRINK_CENTER
			h.add_child(x)
	else:
		h.add_child(P.texto("Esperando o anfitrião", 15, P.FRACO))
	return h
