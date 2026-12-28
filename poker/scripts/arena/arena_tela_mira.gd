## O meio da tela: mira, luneta, marca de acerto, direção do dano e recarga. Só redesenha quando algo muda.
extends Control

const OURO := Color(0.98, 0.76, 0.3)
const VERMELHO := Color(1.0, 0.3, 0.24)

var abre := 10.0
var ponto := false        # frigideira: só o pontinho
var mirando := false
var luneta := false
var recarga := 0.0
var _acerto := 0.0        # 1 → 0
var _cor := Color.WHITE
var _grande := 1.0
var _danos: Array = []    # [ângulo, quanto resta 1..0, força]


func _ready() -> void:
	set_process(false)


func poe(px: float, so_ponto: bool, mira: bool, lente: bool, rec: float) -> void:
	if absf(px - abre) < 0.3 and so_ponto == ponto and mira == mirando and lente == luneta and rec == recarga:
		return
	abre = px
	ponto = so_ponto
	mirando = mira
	luneta = lente
	recarga = rec
	queue_redraw()


func acertei(cabeca: bool, matou: bool) -> void:
	_acerto = 1.0
	_cor = VERMELHO if matou else (OURO if cabeca else Color.WHITE)
	_grande = 1.5 if matou else 1.0
	set_process(true)


func levei(ang: float, dano: float) -> void:
	for d in _danos:   # o mesmo lado só acende de novo
		if absf(angle_difference(d[0], ang)) < 0.25:
			d[1] = 1.0
			d[2] = clampf(d[2] + dano / 60.0, 0.4, 1.0)
			return
	_danos.append([ang, 1.0, clampf(0.4 + dano / 60.0, 0.4, 1.0)])
	if _danos.size() > 6:
		_danos.pop_front()
	set_process(true)


func zera() -> void:
	_acerto = 0.0
	_danos.clear()
	queue_redraw()


func _process(dt: float) -> void:
	_acerto = maxf(0.0, _acerto - dt * (2.6 if _grande > 1.0 else 4.0))
	for i in range(_danos.size() - 1, -1, -1):
		_danos[i][1] -= dt * 0.9
		if _danos[i][1] <= 0.0:
			_danos.remove_at(i)
	if _acerto <= 0.0 and _danos.is_empty():
		set_process(false)
	queue_redraw()


func _traco(a: Vector2, b: Vector2, c: Color, w := 2.0) -> void:
	var fora := (b - a).normalized()
	draw_line(a - fora, b + fora, Color(0, 0, 0, 0.55 * c.a), w + 2.0)
	draw_line(a, b, c, w)


func _draw() -> void:
	var m := (size / 2.0).floor()
	if luneta:
		_lente(m)
	elif ponto:
		draw_circle(m, 3.0, Color(0, 0, 0, 0.55))
		draw_circle(m, 2.0, Color.WHITE)
	elif not mirando:
		var g := maxf(abre, 3.0)
		for d: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
			_traco(m + d * g, m + d * (g + 8.0), Color(1, 1, 1, 0.95))
		draw_circle(m, 1.5, Color(1, 1, 1, 0.8))
	if recarga > 0.0 and recarga < 1.0:
		draw_arc(m, 24.0, 0.0, TAU, 48, Color(0, 0, 0, 0.4), 5.0, true)
		draw_arc(m, 24.0, -PI / 2.0, -PI / 2.0 + TAU * recarga, 48, OURO, 3.0, true)
	if _acerto > 0.0:
		var c := Color(_cor, minf(1.0, _acerto * 1.6))
		var r := (6.0 + 4.0 * (1.0 - _acerto)) * _grande
		for d: Vector2 in [Vector2(1, 1), Vector2(-1, 1), Vector2(1, -1), Vector2(-1, -1)]:
			var u := d.normalized()
			_traco(m + u * r, m + u * (r + 9.0 * _grande), c, 2.0 * _grande)
	for d in _danos:
		var meio: float = d[0] - PI / 2.0
		var a := minf(1.0, d[1] * 1.5)
		var meia: float = 0.16 + 0.16 * d[2]
		draw_arc(m, 112.0, meio - meia, meio + meia, 20, Color(0.1, 0, 0, 0.45 * a), 11.0, true)
		draw_arc(m, 112.0, meio - meia, meio + meia, 20, Color(VERMELHO, 0.9 * a), 7.0, true)


func _lente(m: Vector2) -> void:
	var r := size.y * 0.46
	var w := size.length()
	draw_arc(m, r + w / 2.0, 0.0, TAU, 128, Color(0.015, 0.015, 0.02), w)
	for i in 14:   # a borda escurece aos poucos
		draw_arc(m, r - 1.2 - i * 2.4, 0.0, TAU, 128, Color(0, 0, 0, 0.5 - i * 0.035), 2.5)
	var c := Color(0.02, 0.02, 0.03, 0.95)
	for d: Vector2 in [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]:
		draw_line(m + d * 7.0, m + d * r, c, 1.4, true)
		draw_line(m + d * r * 0.55, m + d * r, c, 5.0)
		for i in range(1, 5):
			var p := m + d * r * 0.11 * i
			draw_line(p - d.orthogonal() * 5.0, p + d.orthogonal() * 5.0, c, 1.4, true)
	draw_circle(m, 1.8, VERMELHO)
