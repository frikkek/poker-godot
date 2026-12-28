## Radar redondo: eu no meio, para cima é para onde olho. Redesenha no máximo 20 vezes por segundo.
extends Control

const RAIO := 62.0
const ALCANCE := 17.0     # metros do meio até a borda

var _planta: Texture2D
var _tam := Rect2()
var _pontos: Array = []
var _quando := 0
var _circ := PackedVector2Array()


func _init() -> void:
	custom_minimum_size = Vector2(RAIO, RAIO) * 2.0
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	for i in 40:
		_circ.append(Vector2.from_angle(TAU * i / 40.0) * (RAIO - 1.0))


func poe(planta: Texture2D, tam: Rect2, pontos: Array) -> void:
	var agora := Time.get_ticks_msec()
	if agora - _quando < 50:
		return
	_quando = agora
	_planta = planta
	_tam = tam
	_pontos = pontos
	queue_redraw()


static func _chao(p: Variant) -> Vector2:
	return Vector2(p.x, p.z) if p is Vector3 else p


func _draw() -> void:
	var m := size / 2.0
	draw_circle(m, RAIO, Color(0.05, 0.05, 0.07, 0.72), true, -1.0, true)
	var eu := Vector2.ZERO
	var giro := 0.0
	for p: Dictionary in _pontos:
		if p.get("eu", false):
			eu = _chao(p.p)
			giro = p.get("giro", 0.0)
	var k := RAIO / ALCANCE
	if _planta != null and _tam.size.x > 0.0:
		var quad := PackedVector2Array()
		for c: Vector2 in [_tam.position, Vector2(_tam.end.x, _tam.position.y), _tam.end, Vector2(_tam.position.x, _tam.end.y)]:
			quad.append((c - eu).rotated(giro) * k)
		for pol in Geometry2D.intersect_polygons(_circ, quad):   # só o pedaço do mapa que cabe na roda
			var uv := PackedVector2Array()
			var pts := PackedVector2Array()
			for v in pol:
				uv.append(((v / k).rotated(-giro) + eu - _tam.position) / _tam.size)
				pts.append(v + m)
			draw_colored_polygon(pts, Color(1, 1, 1, 0.8), uv, _planta)
	draw_arc(m, RAIO, 0.0, TAU, 64, Color(0, 0, 0, 0.7), 3.0, true)
	for p: Dictionary in _pontos:
		if p.get("eu", false):
			continue
		var d: Vector2 = (_chao(p.p) - eu).rotated(giro) * k
		var longe := d.length() > RAIO - 6.0
		if longe:
			d = d.normalized() * (RAIO - 6.0)
		draw_circle(m + d, 3.0 if longe else 4.5, Color(0, 0, 0, 0.7), true, -1.0, true)
		draw_circle(m + d, 2.0 if longe else 3.4, p.get("cor", Color.WHITE), true, -1.0, true)
	draw_colored_polygon(PackedVector2Array([m + Vector2(0, -8), m + Vector2(6, 6), m + Vector2(0, 3), m + Vector2(-6, 6)]), Color(0, 0, 0, 0.8))
	draw_colored_polygon(PackedVector2Array([m + Vector2(0, -6), m + Vector2(4.2, 4.2), m + Vector2(0, 2), m + Vector2(-4.2, 4.2)]), Color.WHITE)
