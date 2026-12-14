## Texturas das cartas geradas por código (padrão próprio).
## Verso: borda branca, fundo vermelho/azul (ou preto na skin preta), grade de losangos e medalhão central.
extends RefCounted

const W := 180
const H := 252

const BACK_COLORS := [Color(0.72, 0.1, 0.12), Color(0.1, 0.16, 0.45)]  # vermelho, azul
const NEON := Color(0.15, 0.65, 1.0)

static var _cache := {}


## Pasta de cada skin (mesma ordem de Settings.CARD_SKINS). "" = gerada por código (preta neon).
const SKIN_FOLDERS := ["hd_classic", "hd_4color", "hd_neon"]   # tools/gerar_cartas.py
const BLACK_SKIN := 2


## Frente da carta: recorte das referências do usuário
## (assets/cards/<skin>/<código>.png, gerado por tools/slice_cards.py e slice_more_cards.py).
static func face_texture(skin: int, code: String) -> Texture2D:
	if skin < 0 or skin >= SKIN_FOLDERS.size() or SKIN_FOLDERS[skin] == "":
		return null
	var path := "res://assets/cards/%s/%s.png" % [SKIN_FOLDERS[skin], code]
	return load(path) if ResourceLoader.exists(path) else null


## Ficha com a arte da referência (assets/chips/<valor>.png).
static func chip_texture(value: int) -> Texture2D:
	var path := "res://assets/chips/%d.png" % value
	return load(path) if ResourceLoader.exists(path) else null


## skin: 0 clássica, 1 preta. color: 0 vermelho, 1 azul.
## Clássica usa os versos recortados da referência floral; a preta é gerada por código.
static func back_texture(skin: int, color: int) -> Texture2D:
	if skin != BLACK_SKIN:
		var path := "res://assets/cards/backs_hd/%s.png" % ("red" if color == 0 else "blue")
		if ResourceLoader.exists(path):
			return load(path)
	if skin == BLACK_SKIN and ResourceLoader.exists("res://assets/cards/backs_hd/neon.png"):
		return load("res://assets/cards/backs_hd/neon.png")
	var key := "%d_%d" % [skin, color]
	if _cache.has(key):
		return _cache[key]
	var black := skin == BLACK_SKIN
	var base: Color = Color(0.04, 0.04, 0.05) if black else BACK_COLORS[color]
	var ink: Color = NEON if black else Color(0.97, 0.95, 0.9)
	var border: Color = Color(0.04, 0.04, 0.05) if black else Color(0.97, 0.95, 0.9)
	var img := Image.create(W, H, false, Image.FORMAT_RGBA8)
	var cx := W / 2.0
	var cy := H / 2.0
	for y in H:
		for x in W:
			var c := base
			var m: int = min(min(x, W - 1 - x), min(y, H - 1 - y))  # distância da borda
			if m < 10:
				c = border
			elif m == 13 or m == 14 or m == 22:
				c = ink   # molduras finas
			elif m > 24:
				# grade de losangos
				var u := posmod(x + y, 18)
				var v := posmod(x - y, 18)
				if u == 0 or v == 0:
					c = base.lerp(ink, 0.55)
				# medalhão central: anel + losango
				var dx := (x - cx) / (W * 0.28)
				var dy := (y - cy) / (W * 0.28)
				var r := sqrt(dx * dx + dy * dy)
				if r < 1.0:
					c = base
					if r > 0.86:
						c = ink
					elif abs(dx) + abs(dy) < 0.55 and abs(dx) + abs(dy) > 0.45:
						c = ink
					elif abs(dx) + abs(dy) < 0.2:
						c = ink
			img.set_pixel(x, y, c)
	var tex := ImageTexture.create_from_image(img)
	_cache[key] = tex
	return tex
