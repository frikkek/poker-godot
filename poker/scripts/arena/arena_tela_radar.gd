## Mapa do canto: a planta inteira, parada, com o norte para cima. O desenho é feito uma vez só;
## por cima andam os pontos e a minha seta, que segue o jogador a cada quadro (só muda de lugar, não redesenha).
extends Control

const LADO := 230.0       # o lado maior da planta na tela
const BORDA := 5.0
const RAIO := LADO / 2.0

var _planta: Texture2D
var _tam := Rect2()
var _pontos: Array = []
var _quem: Node3D
var _marcas: Control
var _seta: Control


func _init() -> void:
	custom_minimum_size = Vector2(LADO, LADO)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marcas = Control.new()
	_marcas.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_marcas.draw.connect(_desenha_marcas)
	add_child(_marcas)
	_seta = Control.new()
	_seta.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_seta.draw.connect(func():
		_seta.draw_colored_polygon(PackedVector2Array([Vector2(0, -11), Vector2(8, 8), Vector2(0, 4), Vector2(-8, 8)]), Color(0, 0, 0, 0.85))
		_seta.draw_colored_polygon(PackedVector2Array([Vector2(0, -8), Vector2(5.4, 5.6), Vector2(0, 2.4), Vector2(-5.4, 5.6)]), Color(1, 0.9, 0.3)))
	add_child(_seta)


## "quem": o jogador, para a seta andar lisa; sem ele vale o ponto marcado com "eu".
func poe(planta: Texture2D, tam: Rect2, pontos: Array, quem: Node3D = null) -> void:
	if planta != _planta or tam != _tam:
		_planta = planta
		_tam = tam
		queue_redraw()
	_pontos = pontos
	_quem = quem
	_marcas.queue_redraw()
	for p: Dictionary in pontos:
		if p.get("eu", false):
			_poe_seta(_chao(p.p), p.get("giro", 0.0))


func _process(_delta: float) -> void:
	if is_visible_in_tree() and is_instance_valid(_quem):
		_poe_seta(_chao(_quem.global_position), _quem.yaw)


func _poe_seta(p: Vector2, giro: float) -> void:
	_seta.position = _na_tela(p)
	_seta.rotation = -giro


static func _chao(p: Variant) -> Vector2:
	return Vector2(p.x, p.z) if p is Vector3 else p


func _escala() -> float:
	return (LADO - BORDA * 2.0) / maxf(1.0, maxf(_tam.size.x, _tam.size.y))


func _na_tela(p: Vector2) -> Vector2:
	var fim := _tam.size * _escala()
	return Vector2(BORDA, BORDA) + ((p - _tam.position) * _escala()).clamp(Vector2(4, 4), fim - Vector2(4, 4))


func _draw() -> void:
	if _planta == null:
		return
	var t := _tam.size * _escala()
	var caixa := StyleBoxFlat.new()
	caixa.bg_color = Color(0.05, 0.05, 0.07, 0.85)
	caixa.set_corner_radius_all(8)
	draw_style_box(caixa, Rect2(Vector2.ZERO, t + Vector2(BORDA, BORDA) * 2.0))
	draw_texture_rect(_planta, Rect2(Vector2(BORDA, BORDA), t), false, Color(1, 1, 1, 0.9))


func _desenha_marcas() -> void:
	for p: Dictionary in _pontos:
		if p.get("eu", false):
			continue
		var d := _na_tela(_chao(p.p))
		_marcas.draw_circle(d, 4.8, Color(0, 0, 0, 0.8), true, -1.0, true)
		_marcas.draw_circle(d, 3.5, p.get("cor", Color.WHITE), true, -1.0, true)
