## Pegar o revólver e apontar: o mouse passeia, a mira gruda em quem está mais perto e o clique atira.
## Atirar em si mesmo é no botão (e ninguém vê antes da hora). Serve também para escolher quem vai de algema (sem o revólver).
extends Control

const UITheme := preload("res://scripts/ui/ui_theme.gd")
const GRUDA := 70.0              # para trocar de alvo o outro tem que estar bem mais perto (a mira não fica pulando)
const VERMELHO := Color(1, 0.3, 0.22)
const AZUL := Color(0.5, 0.75, 1)

var m: Control                   # pavio_main.gd
var modo := ""                   # "" | "arma" | "prende"
var alvo := -1                   # jogador na mira
var _p := Vector2()              # onde a mira está desenhada
var _fecha := 0.0                # 1 = acabou de grudar (os cantos fecham)
var _desde := 0.0
var usos := 0                    # quantas vezes já peguei (a dica some depois de aprender)
var destaque: Node3D
var dica := ""
var _na_arma := false            # mouse em cima do revólver da mesa
var _aperta := Vector2(-1, -1)


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE


var teste := Vector2(-1, -1)      # foto de teste: mouse de mentira


func _rato() -> Vector2:
	return teste if teste.x >= 0.0 else get_global_mouse_position()


func _livre() -> bool:
	return m.minha_vez() and m._cena.is_empty() and not m.options.visible


func liga(qual: String) -> void:
	modo = qual
	alvo = -1
	_desde = 0.0
	_p = _rato()
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	if qual == "arma":
		m._som("sacar", m.arma.global_position)
		m.manda_mira(-1)
	m.refresh()


func _exit_tree() -> void:
	Input.set_default_cursor_shape(Input.CURSOR_ARROW)


func desliga(avisa := true) -> void:
	if modo == "":
		return
	var era := modo
	modo = ""
	alvo = -1
	if era == "arma" and avisa:
		m.manda_mira(-2)
	m.refresh()


## [[jogador, ponto na tela]]: a cara de cada um (na beirada, se estiver fora da tela) e eu, embaixo.
func pontos() -> Array:
	var l: Array = []
	var cam: Camera3D = m._cam()
	var eu: int = m.order.find(m.my_seat)
	var ps: Array = m.state.players
	for gi in ps.size():
		if gi == eu or int(ps[gi].vidas) <= 0 or modo == "prende" and ps[gi].preso:
			continue
		var t: Node3D = m.toons[m.order[gi]]
		if t == null:
			continue
		var o: Vector3 = t.olhos_mundo()
		var q := cam.unproject_position(o)
		if cam.is_position_behind(o):
			q = Vector2(0.0 if cam.to_local(o).x < 0.0 else size.x, size.y * 0.4)
		l.append([gi, q.clamp(Vector2(70, 90), size - Vector2(70, 260))])
	return l


func _item(p: Vector2) -> Array:
	var cam: Camera3D = m._cam()
	var eu: int = m.order.find(m.my_seat)
	var roubo: bool = m._pendente == "adrenalina"
	var melhor := INF
	var achou := []
	for gi in m.state.players.size():
		var jogador: Dictionary = m.state.players[gi]
		if (gi == eu) == roubo or jogador.vidas <= 0:
			continue
		for k in jogador.truques.size():
			var t: String = jogador.truques[k]
			if roubo and (t == "adrenalina" or not m._serve(t)):
				continue
			var obj := m.center.get_node_or_null("J%d/I%d" % [gi, k]) as Node3D
			if obj == null:
				continue
			var centro: Vector3 = m.lugar_item(gi, k).origin + Vector3.UP * 0.025
			if cam.is_position_behind(centro):
				continue
			var q := cam.unproject_position(centro)
			var raio := maxf(16, q.distance_to(cam.unproject_position(centro + cam.global_basis.x * 0.074)))
			var d := q.distance_to(p)
			if d < raio and d < melhor:
				melhor = d
				achou = [gi, t, obj]
	return achou


func _process(delta: float) -> void:
	if is_instance_valid(destaque):
		destaque.position.y = m.TABLE_Y
	destaque = null
	dica = ""
	if _na_arma and not _livre():
		Input.set_default_cursor_shape(Input.CURSOR_ARROW)
	_na_arma = false
	if not _livre():
		if modo != "" and not (modo == "arma" and m.minha_vez()):
			m._pendente = ""
			desliga(m.minha_vez())
		queue_redraw()
		return
	var rato := _rato()
	if modo == "":
		var item := _item(rato)
		if not item.is_empty():
			destaque = item[2]
			destaque.position.y += 0.032
			var dados: Array = m.PG.TRUQUES[item[1]]
			dica = tr(dados[0]) + "  ·  " + tr(dados[1])
		_na_arma = item.is_empty() and _perto_da_arma(rato)
		Input.set_default_cursor_shape(Input.CURSOR_POINTING_HAND if _na_arma or destaque != null else Input.CURSOR_ARROW)
		queue_redraw()
		return
	_desde += delta
	_fecha = move_toward(_fecha, 1.0, delta * 5.0)
	var melhor := -1
	var dist := INF
	var onde := rato
	for q in pontos():
		var d: float = rato.distance_to(q[1]) - (GRUDA if q[0] == alvo else 0.0)
		if d < dist:
			dist = d
			melhor = q[0]
			onde = q[1]
	if melhor != alvo:
		alvo = melhor
		_fecha = 0.0
		if modo == "arma":
			m.manda_mira(alvo)
		m._som("clique", m.arma.global_position, -14.0)
	_p = _p.lerp(onde + (rato - onde).limit_length(9.0), clampf(delta * 16.0, 0.0, 1.0))
	queue_redraw()


func _perto_da_arma(p: Vector2) -> bool:
	var cam: Camera3D = m._cam()
	if m._pendente != "" or cam.is_position_behind(m.arma.global_position) or get_viewport().gui_get_hovered_control() is BaseButton:
		return false
	var g: Transform3D = m.arma.global_transform
	var a := cam.unproject_position(m._boca())
	var b := cam.unproject_position(g * Vector3(0, -0.07, 0.1))
	return p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b)) < 34.0


func _confirma() -> void:
	if modo == "arma" and alvo >= 0 and _desde > 0.2:
		usos += 1
		var a := alvo
		modo = ""
		alvo = -1
		m._mine("atira", "", a)
		m.refresh()
	elif modo == "prende" and alvo >= 0 and _desde > 0.2:
		m.prende(alvo)


## Antes da interface: a tela do jogo é um painel inteiro e engolia o clique (por isso só o espaço atirava).
func _input(e: InputEvent) -> void:
	if not (e is InputEventMouseButton and e.button_index == MOUSE_BUTTON_LEFT) or not _livre():
		return
	var em := get_viewport().gui_get_hovered_control()
	if em != null and em != m and em != self:   # botão, item, chat: o clique é deles
		_aperta = Vector2(-1, -1)
		return
	if e.pressed:
		_aperta = e.position
		if m.third_person:   # ali arrastar gira a câmera: só atira ao soltar no mesmo lugar
			return
	elif not m.third_person or _aperta.x < 0.0 or _aperta.distance_to(e.position) > 14.0:
		return
	if modo != "":
		_confirma()
	else:
		var item := _item(e.position)
		if not item.is_empty():
			m.clicar_item(item[0], item[1])
			get_viewport().set_input_as_handled()
		elif _perto_da_arma(e.position):
			liga("arma")


func _draw() -> void:
	if dica != "":
		var fonte := UITheme.title_font()
		var tam := mini(21, int(20 * (size.x - 40) / fonte.get_string_size(dica, HORIZONTAL_ALIGNMENT_LEFT, -1, 20).x))
		var pos := Vector2(0, size.y * 0.22)
		draw_string_outline(fonte, pos, dica, HORIZONTAL_ALIGNMENT_CENTER, size.x, tam, 10, Color.BLACK)
		draw_string(fonte, pos, dica, HORIZONTAL_ALIGNMENT_CENTER, size.x, tam, Color("ffda8a"))
	if m._prazo > 0.0 and _livre():   # tempo da vez acabando
		var falta := ceili(m._prazo - m._relogio)
		if falta <= 10 and falta >= 0:
			if falta != m._bipe:
				m._bipe = falta
				if falta <= 5:
					m._som("clique", m.arma.global_position, -4.0)
			var fo := UITheme.title_font()
			var tx := str(falta)
			var w2 := fo.get_string_size(tx, HORIZONTAL_ALIGNMENT_LEFT, -1, 40).x
			var bt: Control = m.alvos_box.get_child(0) if m.alvos_box.get_child_count() > 0 else m.alvos_box
			var em2: Vector2 = bt.get_global_rect().position + Vector2(-w2 - 18, bt.size.y / 2 + 14)   # ao lado do botão da vez
			draw_string_outline(fo, em2, tx, HORIZONTAL_ALIGNMENT_LEFT, -1, 40, 12, Color(0, 0, 0, 0.8))
			draw_string(fo, em2, tx, HORIZONTAL_ALIGNMENT_LEFT, -1, 40, VERMELHO if falta <= 5 else Color.WHITE)
	if modo != "prende" or alvo < 0 or not _livre():   # com o revólver na mão, quem mostra o alvo é o cano
		return
	var cor := AZUL
	var eu: bool = m.order[alvo] == m.my_seat
	var lado := lerpf(74.0, 44.0 if not eu else 34.0, 1.0 - pow(1.0 - _fecha, 3.0)) + sin(m._relogio * 4.0) * 1.5
	for s in [[-1, -1], [1, -1], [-1, 1], [1, 1]]:   # quatro cantos que fecham no alvo
		var q := _p + Vector2(s[0], s[1]) * lado
		for d in [Vector2(-s[0] * 17.0, 0), Vector2(0, -s[1] * 17.0)]:
			draw_line(q, q + d, Color(0, 0, 0, 0.6), 7.0, true)
			draw_line(q, q + d, cor, 3.5, true)
	draw_circle(_p, 3.0, cor)
	var nome: String = tr("Em mim mesmo") if eu else tr(str(m.state.players[alvo].name))
	var f := UITheme.title_font()
	var w := f.get_string_size(nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 22).x
	var em := _p + Vector2(-w / 2, lado + 30.0)
	draw_string_outline(f, em, nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, 9, Color(0, 0, 0, 0.8))
	draw_string(f, em, nome, HORIZONTAL_ALIGNMENT_LEFT, -1, 22, Color.WHITE)
