## Regras da partida do Pavio Curto, escolhidas por quem abriu a mesa. Os outros veem, mas não mexem.
extends PanelContainer

const UITheme := preload("res://scripts/ui/ui_theme.gd")
const Hud := preload("res://scripts/ui/hud.gd")
const PG := preload("res://scripts/pavio/pavio_game.gd")
## campo → [nome, [[valor, texto]...]]
const LINHAS := {
	"vidas": ["Ferraduras de cada um", [[0, "Sorteio"], [1, "1"], [2, "2"], [3, "3"], [4, "4"], [5, "5"], [6, "6"]]],
	"rodadas": ["Rodadas para ganhar", [[1, "1"], [2, "2"], [3, "3"], [5, "5"]]],
	"max": ["Cartuchos por carga", [[4, "até 4"], [6, "até 6"], [8, "até 8"]]],
	"itens": ["Itens por carga", [[-1, "Padrão"], [0, "Nenhum"], [1, "1"], [2, "2"], [3, "3"], [4, "4"]]],
	"tempo": ["Tempo da vez", [[0, "Livre"], [15, "15 s"], [30, "30 s"], [60, "60 s"]]],
	"conta": ["Mostrar os cartuchos", [[true, "Sim"], [false, "Não"]]]}
const PRONTAS := [["Clássico", {}], ["Rápido", {"vidas": 2, "rodadas": 1, "max": 6, "tempo": 30}], ["Caos", {"vidas": 6, "itens": 4, "max": 8}], ["Só na sorte", {"vidas": 3, "itens": 0, "conta": false}]]

var m: Control
var _corpo: VBoxContainer


func _init(dono: Control) -> void:
	m = dono


func _ready() -> void:
	var sb := Hud.caixa(Color(0.07, 0.055, 0.07, 1.0), 18, 26, 18)
	sb.border_color = UITheme.GOLD.darkened(0.3)
	sb.set_border_width_all(2)
	add_theme_stylebox_override("panel", sb)
	_corpo = VBoxContainer.new()
	_corpo.add_theme_constant_override("separation", 9)
	add_child(_corpo)
	visible = false


func abre() -> void:
	visible = true
	m.refresh()


func _muda(novas: Dictionary) -> void:
	m.muda_regras(PG.limpa(novas))
	desenha()


func desenha() -> void:
	if not visible:
		return
	Hud.limpa(_corpo)
	var r: Dictionary = m.regras
	var dono := not Net.is_client()
	var topo := HBoxContainer.new()
	_corpo.add_child(topo)
	var tit := Hud.texto("Regras da partida", 24, UITheme.GOLD, true)
	tit.size_flags_horizontal = Control.SIZE_EXPAND_FILL
	topo.add_child(tit)
	topo.add_child(UITheme.botao_icone("x", "Fechar", func():
		visible = false
		m.refresh()))
	if dono:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 8)
		_corpo.add_child(h)
		for q in PRONTAS:
			var igual: bool = PG.limpa(q[1]) == r
			var b := UITheme.botao(q[0], "check" if igual else "", UITheme.GREEN if igual else Color(0.3, 0.27, 0.32), 16)
			b.focus_mode = Control.FOCUS_NONE
			b.size_flags_horizontal = Control.SIZE_EXPAND_FILL
			b.pressed.connect(_muda.bind(q[1]))
			h.add_child(b)
	for campo in LINHAS:
		var h := HBoxContainer.new()
		h.add_theme_constant_override("separation", 8)
		_corpo.add_child(h)
		var n := Hud.texto(LINHAS[campo][0], 17, Color(0.9, 0.87, 0.82))
		n.size_flags_horizontal = Control.SIZE_EXPAND_FILL
		n.custom_minimum_size.x = 260
		h.add_child(n)
		var ops: Array = LINHAS[campo][1]
		var k := 0
		for i in ops.size():
			if ops[i][0] == r[campo]:
				k = i
		for lado in [-1, 1]:
			if lado == 1:
				var v := Hud.texto(ops[k][1], 18, Color.WHITE, true)
				v.custom_minimum_size.x = 110
				v.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
				h.add_child(v)
			if dono:
				var novas: Dictionary = r.duplicate(true)
				novas[campo] = ops[posmod(k + lado, ops.size())][0]
				h.add_child(UITheme.botao_icone("caret-left" if lado < 0 else "caret-right", "", _muda.bind(novas), 32))
	_corpo.add_child(Hud.texto("Itens que podem sair", 17, Color(0.9, 0.87, 0.82)))
	var g := HBoxContainer.new()
	g.alignment = BoxContainer.ALIGNMENT_CENTER
	g.add_theme_constant_override("separation", 5)
	_corpo.add_child(g)
	for t in PG.TRUQUES:
		var on: bool = not t in r.fora
		var b := Button.new()
		b.custom_minimum_size = Vector2(50, 50)
		b.icon = load("res://assets/icons/item_pavio_%s.png" % t)
		b.expand_icon = true
		b.focus_mode = Control.FOCUS_NONE
		b.tooltip_text = "%s: %s" % [tr(PG.TRUQUES[t][0]), tr(PG.TRUQUES[t][1])]
		b.modulate = Color.WHITE if on else Color(0.62, 0.58, 0.58, 0.85)
		for st in ["normal", "hover", "pressed"]:
			var sb := Hud.caixa(Color(0.2, 0.13, 0.09, 0.92) if st != "hover" else Color(0.36, 0.23, 0.13, 0.96), 10, 4, 4)
			sb.set_border_width_all(2)
			sb.border_color = UITheme.GOLD if on else Color(0.3, 0.25, 0.22)
			b.add_theme_stylebox_override(st, sb)
		if dono:
			b.pressed.connect(func():
				var novas: Dictionary = r.duplicate(true)
				if on:
					novas.fora.append(t)
				else:
					novas.fora.erase(t)
				_muda(novas))
		if not on:
			var xis := Label.new()
			xis.text = "✕"
			xis.add_theme_font_size_override("font_size", 34)
			xis.add_theme_color_override("font_color", Color(1, 0.3, 0.25))
			xis.add_theme_constant_override("outline_size", 8)
			xis.add_theme_color_override("font_outline_color", Color(0, 0, 0, 0.8))
			xis.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
			xis.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
			xis.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
			b.add_child(xis)
		g.add_child(b)
	_centra.call_deferred()


func _centra() -> void:
	reset_size()
	position = (get_viewport_rect().size - size) / 2.0


## Nome da regra pronta, ou "Do seu jeito".
static func resumo(r: Dictionary) -> String:
	for q in PRONTAS:
		if PG.limpa(q[1]) == r:
			return q[0]
	return "Do seu jeito"
