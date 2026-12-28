## O meio da tela: mira, luneta, marca de acerto, direção do dano e recarga. Só redesenha quando algo muda.
extends Control

const Desenho := preload("res://scripts/mira_desenho.gd")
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
var giro := 0.0           # para onde eu olho: o aviso continua apontando para o lado certo quando viro
var _danos: Array = []    # [ângulo no mundo, quanto resta 1..0, força, há quanto tempo]


func _ready() -> void:
	set_process(false)
	Settings.changed.connect(queue_redraw)


func poe(px: float, so_ponto: bool, mira: bool, lente: bool, rec: float, olho := 0.0) -> void:
	giro = olho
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
	ang -= giro
	for d in _danos:   # o mesmo lado só acende de novo
		if absf(angle_difference(d[0], ang)) < 0.35:
			d[0] = ang
			d[1] = 1.0
			d[2] = clampf(d[2] + dano / 90.0, 0.4, 1.0)
			d[3] = 0.0
			return
	_danos.append([ang, 1.0, clampf(0.35 + dano / 70.0, 0.4, 1.0), 0.0])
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
		_danos[i][1] -= dt * 0.75
		_danos[i][3] += dt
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
	elif not mirando or Desenho.arruma(Settings.mira).mirando:
		Desenho.desenha(self, m, Desenho.arruma(Settings.mira), abre)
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
		_golpe(m, d[0] + giro - PI / 2.0, minf(1.0, d[1] * 1.6), d[2], d[3])


## De onde veio o golpe: a beirada da tela acende daquele lado e uma lâmina curva aponta para lá.
func _golpe(m: Vector2, meio: float, a: float, forca: float, idade: float) -> void:
	var fora := size.length() * 0.52
	var meia := 0.5 + 0.25 * forca
	var antes := PackedVector2Array()
	for i in 13:
		var u := i / 6.0 - 1.0
		var dir := Vector2.from_angle(meio + u * meia)
		var borda := minf(size.x * 0.5 / maxf(absf(dir.x), 0.001), size.y * 0.5 / maxf(absf(dir.y), 0.001))   # até a beirada
		var par := PackedVector2Array([m + dir * borda * lerpf(0.9, 0.6, forca * (1.0 - u * u)), m + dir * minf(borda + 40.0, fora)])
		if i > 0:
			var v := (i - 1) / 6.0 - 1.0
			var c0 := Color(0.9, 0.05, 0.03, 0.75 * a * forca * (1.0 - v * v))
			var c1 := Color(0.9, 0.05, 0.03, 0.75 * a * forca * (1.0 - u * u))
			draw_polygon(PackedVector2Array([antes[0], antes[1], par[1], par[0]]), PackedColorArray([Color(c0, 0.0), c0, c1, Color(c1, 0.0)]))
		antes = par
	# a lâmina entra com um tranco e assenta
	var r := 150.0 + 34.0 * exp(-idade * 14.0)
	var aba := 0.24 + 0.2 * forca
	var grossa := 15.0 + 13.0 * forca
	for camada in 2:
		var g := grossa + (5.0 if camada == 0 else 0.0)
		var e := aba + (0.02 if camada == 0 else 0.0)
		var pts := PackedVector2Array()
		for i in 17:
			var u := i / 8.0 - 1.0
			pts.append(m + Vector2.from_angle(meio + u * e) * (r + g * 0.5 * (1.0 - u * u) + g * 0.45 * pow(1.0 - absf(u), 6.0)))
		for i in 15:
			var u := 1.0 - (i + 1) / 8.0
			pts.append(m + Vector2.from_angle(meio + u * e) * (r - g * 0.5 * (1.0 - u * u)))
		draw_colored_polygon(pts, Color(0.12, 0, 0, 0.6 * a) if camada == 0 else Color(VERMELHO.lerp(Color(1, 0.9, 0.8), exp(-idade * 10.0) * 0.8), 0.95 * a))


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
