## Desenho das peças de dominó (gerado por código): marfim, borda, risco no meio e as bolinhas.
## A metade esquerda da imagem mostra "a", a direita mostra "b".
extends RefCounted

const W := 256
const H := 128
const IVORY := Color(0.97, 0.94, 0.86)
const INK := Color(0.08, 0.07, 0.07)

static var _cache := {}

# posições das bolinhas (grade 3x3, de 0 a 2) para cada número
const PIPS := {
	0: [],
	1: [Vector2(1, 1)],
	2: [Vector2(0, 0), Vector2(2, 2)],
	3: [Vector2(0, 0), Vector2(1, 1), Vector2(2, 2)],
	4: [Vector2(0, 0), Vector2(2, 0), Vector2(0, 2), Vector2(2, 2)],
	5: [Vector2(0, 0), Vector2(2, 0), Vector2(1, 1), Vector2(0, 2), Vector2(2, 2)],
	6: [Vector2(0, 0), Vector2(0, 1), Vector2(0, 2), Vector2(2, 0), Vector2(2, 1), Vector2(2, 2)],
}


static func tile_texture(a: int, b: int) -> ImageTexture:
	var key := "%d_%d" % [a, b]
	if _cache.has(key):
		return _cache[key]
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var r := 18.0   # canto arredondado
	for y in H:
		for x in W:
			var cx := clampf(x, r, W - 1 - r)
			var cy := clampf(y, r, H - 1 - r)
			var d := Vector2(x - cx, y - cy).length()
			if d <= r:
				var edge := d > r - 5.0 or x < 5 or x > W - 6 or y < 5 or y > H - 6
				img.set_pixel(x, y, IVORY.darkened(0.25) if edge else IVORY)
	img.fill_rect(Rect2i(W / 2 - 3, 14, 6, H - 28), INK.lightened(0.25))   # risco do meio
	_pips(img, a, 0)
	_pips(img, b, W / 2)
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex


static func _pips(img: Image, n: int, x0: int) -> void:
	var red := n == 6 or n == 5   # um toque de cor para ler rápido
	var col := Color(0.6, 0.1, 0.1) if red else INK
	for p: Vector2 in PIPS[n]:
		var c := Vector2(x0 + 30 + p.x * 34, 30 + p.y * 34)
		for y in range(int(c.y) - 13, int(c.y) + 14):
			for x in range(int(c.x) - 13, int(c.x) + 14):
				if Vector2(x, y).distance_to(c) <= 12.0:
					img.set_pixel(x, y, col)
