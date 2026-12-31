## Guarda-roupa: chapéus, óculos, enfeites de pescoço, coisas nas costas, tipos de roupa, estampas e cores.
## O toon.gd chama vestir() depois de montar o boneco. As peças são formas simples montadas aqui.
extends RefCounted

const CHAPEUS := {
	"": "O do boneco", "nada": "Sem chapéu", "cartola": "Cartola", "bone": "Boné", "bone_tras": "Boné para trás", "chapeu": "Chapéu",
	"touca": "Touca", "coroa": "Coroa", "festa": "Festa", "palha": "Palha", "cauboi": "Caubói", "cangaceiro": "Cangaceiro",
	"sombrero": "Sombrero", "cozinheiro": "Cozinheiro", "bruxo": "Bruxo", "obra": "Capacete", "viking": "Viking", "coelho": "Orelha de coelho",
	"aureola": "Auréola", "chifres": "Chifrinhos", "helice": "Hélice", "abacaxi": "Abacaxi", "ovo": "Ovo frito", "panela": "Panela",
	"cone": "Cone de trânsito", "black": "Black power", "moicano": "Moicano", "flor": "Flor", "laco": "Lacinho", "patinho": "Patinho"}
const ROSTOS := {
	"": "Nada", "redondo": "Óculos", "escuros": "Escuros", "coracao": "Coração", "estrela": "Estrela", "3d": "3D", "monoculo": "Monóculo",
	"tapaolho": "Tapa-olho", "palhaco": "Nariz de palhaço", "bigode": "Bigode", "bigodao": "Bigodão", "barba": "Barba", "mergulho": "Mergulho"}
const BOCAS := {
	"": "Do personagem", "nada": "Nada", "cigarro": "Cigarro", "charuto": "Charuto", "cachimbo": "Cachimbo", "palito": "Palito", "capim": "Capim", "pirulito": "Pirulito", "apito": "Apito"}
const PESCOCOS := {
	"": "Nada", "borboleta": "Borboleta", "gravata": "Gravata", "cachecol": "Cachecol", "corrente": "Correntão", "medalha": "Medalha",
	"lenco": "Bandana", "havaiano": "Colar de flores", "guizo": "Guizo", "babador": "Babador", "fone": "Fone de ouvido"}
const COSTAS := {
	"": "Do personagem", "nada": "Nada", "manto": "Manto de rei", "capa": "Capa", "mochila": "Mochila", "asas": "Asas", "morcego": "Asas de morcego", "jato": "Mochila a jato",
	"xale": "Manto de estrelas", "violao": "Violão", "baloes": "Balões", "casco": "Casco", "peixe": "Peixe", "corda": "Corda de boneco",
	"cesto": "Cesto de pães", "escudo": "Escudo", "sax": "Saxofone", "keytar": "Keytar"}
const COSTAS_INSTR := {   # tampo para trás, braço para cima do ombro
	"violao": Transform3D(Basis(Vector3(0, 0, 1), 0.5 + PI) * Basis(Vector3.RIGHT, PI / 2), Vector3(0.0, 0.3, 0.19)),
	"sax": Transform3D(Basis(Vector3(0, 0, 1), 0.4) * Basis(Vector3.UP, PI / 2), Vector3(-0.05, 0.53, 0.175)),
	"keytar": Transform3D(Basis(Vector3(0, 0, 1), 0.6 + PI) * Basis(Vector3.RIGHT, PI / 2), Vector3(0.0, 0.3, 0.17))}
const CASACOS := {"": "Do personagem", "nada": "Sem casaco", "sobretudo": "Sobretudo", "jaleco": "Jaleco", "paleto": "Paletó", "tunica": "Túnica real", "vestido": "Vestido longo", "vidente": "Vestido de vidente", "roupao": "Roupão"}
## O pé some e o calçado entra no lugar (modelos: tools/blender_sapatos.py).
const CALCADOS := {"": "Do personagem", "descalco": "Descalço", "tenis": "Tênis", "bota": "Bota", "social": "Sapato social", "pantufa": "Pantufa"}
const COR_CALCADO := {"tenis": Color(0.84, 0.13, 0.15), "bota": Color(0.55, 0.3, 0.12), "social": Color(0.09, 0.07, 0.065), "pantufa": Color(0.36, 0.05, 0.13)}
## Barra da calça: comprida cobre o tornozelo e encosta no sapato.
const BARRAS := {"": "Do personagem", "comprida": "Comprida", "sino": "Boca de sino"}
## Trajes que não levam barra: vestido, calção, calça rasgada ou com barra própria.
const SEM_BARRA := ["cat", "wolf", "tortoise", "chicken", "dog", "gator", "hippo", "panther"]
## O que cada personagem já traz (dá para tirar com "nada" ou trocar por outro).
const TRAZ := {"ziriguidum": {"costas": "manto", "casaco": "tunica"}, "jubisco": {"casaco": "sobretudo"}, "burro": {"casaco": "jaleco"}, "loba": {"costas": "capa", "casaco": "vestido"}, "gata": {"costas": "xale", "casaco": "vidente"},
	"pantera": {"casaco": "roupao", "calcado": "pantufa"}}
## O que aparece por baixo quando a pessoa tira o casaco que o personagem traz.
const POR_BAIXO := {"jubisco": {"roupa": "longa", "camisa": "f2f2f0", "calca": "33384d", "pescoco": "gravata"}, "burro": {"roupa": "camiseta", "camisa": "74c9a0", "calca": "2f6b57"}}
## casaco: [tecido, cor, forro]
const CASACO := {"sobretudo": ["sarja", "b88f5c", "8f6940"], "jaleco": ["algodao", "f4f5f7", "dfe5ea"], "paleto": ["la", "", ""], "tunica": ["veludo", "800d21", "540819"], "vestido": ["cetim", "261a30", "5c0a1c"], "vidente": ["cetim", "6b2f86", "3a1650"], "roupao": ["veludo", "5c0d21", "3a0815"]}
const Pano := preload("res://scripts/pano.gd")
const ROUPAS := {
	"": "Do personagem", "camiseta": "Camiseta", "regata": "Regata", "longa": "Manga longa", "macacao": "Macacão", "saia": "Saia", "terno": "Terno", "mafia": "Terno de mafioso", "farda": "Farda de general", "sem": "Sem camisa", "nu": "Ao natural"}
const ESTAMPAS := {
	"": "Lisa", "listra": "Listras", "bolinha": "Bolinhas", "xadrez": "Xadrez", "havaiana": "Florida", "naipes": "Naipes", "raio": "Zigue-zague", "camuflada": "Camuflada"}
const CORES := {
	"vermelho": Color(0.86, 0.16, 0.16), "laranja": Color(0.98, 0.5, 0.1), "amarelo": Color(0.98, 0.8, 0.18), "limao": Color(0.6, 0.85, 0.2),
	"verde": Color(0.14, 0.55, 0.28), "agua": Color(0.15, 0.72, 0.68), "celeste": Color(0.35, 0.72, 0.98), "azul": Color(0.16, 0.32, 0.8),
	"roxo": Color(0.48, 0.25, 0.75), "rosa": Color(1.0, 0.5, 0.72), "marrom": Color(0.42, 0.26, 0.14), "bege": Color(0.86, 0.76, 0.58),
	"branco": Color(0.95, 0.95, 0.94), "cinza": Color(0.5, 0.51, 0.55), "preto": Color(0.1, 0.1, 0.12)}

## Ordem dos campos na chave de rede "bicho#chapeu#rosto#...". Campo novo entra sempre no fim.
const CAMPOS := ["hat", "rosto", "pescoco", "costas", "roupa", "estampa", "camisa", "calca", "sapato",
	"pele", "cor_hat", "cor_rosto", "cor_pescoco", "cor_costas", "desenho", "boca", "casaco", "calcado", "barra"]
const DE_COR := ["camisa", "calca", "sapato", "pele", "cor_hat", "cor_rosto", "cor_pescoco", "cor_costas"]

## Desenho da camisa: LADO x LADO pontos, 16 cores (0 = transparente), compactado em texto para viajar na chave.
const LADO := 48
const MAX_DESENHO := 1600
const TINTAS := [Color(0, 0, 0, 0), Color("111116"), Color("ffffff"), Color("8a8d96"), Color("e02b2b"), Color("ff8a1c"), Color("ffd22e"), Color("7ed030"),
	Color("1f9e4b"), Color("22c3c0"), Color("3aa0ff"), Color("2848c8"), Color("8a3fd1"), Color("ff6fb0"), Color("7a4a26"), Color("f2cfa0")]

static var _tex := {}


## Peça que está valendo num campo: a escolhida, a que o personagem já traz, ou "" (nenhuma).
static func peca(look: Dictionary, campo: String) -> String:
	var v := str(look.get(campo, ""))
	if v == "":
		v = str(TRAZ.get(str(look.get("id", "")), {}).get(campo, ""))
		if campo == "casaco" and (mafioso(look) or not padrao(look)):   # outra roupa: o casaco do traje padrão vai embora junto com ele
			v = "paleto" if tipo(look) == "terno" else ""
	return "" if v == "nada" else v


## Calçado que está valendo ("" = o pé do personagem). Quem só escolheu a cor do sapato ganha o social.
static func calcado(look: Dictionary) -> String:
	var v := str(look.get("calcado", ""))
	if v == "" and padrao(look):
		v = str(TRAZ.get(str(look.get("id", "")), {}).get("calcado", ""))
	if v == "" and look.has("sapato") and not str(look.get("species", "")) in ["human", "bulldog", "apple"]:
		v = "social"
	return "" if v == "descalco" else v


## Acerta o visual com o casaco: posto, ele veste o corpo de paletó na cor dele; tirado, aparece o que tem por baixo.
static func veste(look: Dictionary) -> Dictionary:
	var c := str(look.get("casaco", ""))
	if c == "" or c == str(TRAZ.get(str(look.get("id", "")), {}).get("casaco", "")) and padrao(look):
		return look
	var l := look.duplicate()
	if c == "nada":
		if padrao(look):
			l.merge(POR_BAIXO.get(str(look.get("id", "")), {}))
		elif tipo(look) == "terno":   # sem paletó: camisa social
			l.merge({"roupa": "longa", "camisa": "f2f2f0"}, true)
	else:
		l.roupa = "terno"
		if str(CASACO[c][1]) != "":
			l.camisa = CASACO[c][1]
	return l


## A parte solta do casaco e a capa: pano com física (pano.gd).
static func panos(t: Node3D, corpo_: Node3D, atras: Node3D) -> void:
	var look: Dictionary = t.look
	var esp: String = t.species()
	var c := peca(look, "casaco")
	if c != "" and t.standing:
		var proprio := padrao(look) and str(CASACO[c][1]) != ""
		var tinta := Color.html(CASACO[c][1]) if proprio else cor_traje(look)
		var forro := Color.html(CASACO[c][2]) if proprio else tinta.darkened(0.3)
		var s: Node3D = Pano.new()
		corpo_.add_child(s)
		s.monta(t, c, CASACO[c][0], esp, t._grosso, tinta, forro, Color(0.8, 0.54, 0.1) if c in ["tunica", "vidente"] else Color(0.97, 0.93, 0.85) if c == "roupao" else null)
		t.panos.append(s)
		if c == "vidente":   # sobressaia de céu estrelado por cima, com barra de ouro
			var s2: Node3D = Pano.new()
			corpo_.add_child(s2)
			s2.monta(t, "vidente_cima", "algodao", esp, t._grosso, Color.WHITE if proprio else tinta.lightened(0.25), forro, Color(0.95, 0.7, 0.2), Pano.estrelas(Color(0.05, 0.42, 0.45)) if proprio else null)
			t.panos.append(s2)
	var k := peca(look, "costas")
	if k == "xale":   # manto curto de noite estrelada: para acima do rabo
		var x: Node3D = Pano.new()
		atras.add_child(x)
		var tem := look.has("cor_costas")
		x.monta(t, k, "veludo", esp, t._grosso, cor(str(look.cor_costas)) if tem else Color.WHITE, Color(0.45, 0.16, 0.5), Color(0.95, 0.7, 0.2), null if tem else Pano.estrelas(Color(0.11, 0.09, 0.3)))
		t.panos.append(x)
	if k in ["manto", "capa"]:
		var rei := k == "manto"
		var tinta: Color = cor(str(look.cor_costas)) if look.has("cor_costas") else (Color(0.62, 0.06, 0.12) if rei else Color(0.85, 0.1, 0.14))
		var m: Node3D = Pano.new()
		atras.add_child(m)
		m.monta(t, k, "veludo" if rei else "cetim", esp, t._grosso, tinta, Color(0.8, 0.55, 0.16) if rei else tinta.darkened(0.35), Color(0.98, 0.97, 0.94) if rei else null)
		t.panos.append(m)


## Tipo de roupa que a pessoa está usando. O tucano já vem fardado, até alguém escolher outra coisa.
static func tipo(look: Dictionary) -> String:
	var k := str(look.get("roupa", ""))
	if k == "" and str(look.get("species", "")) == "toucan" and not look.has("camisa") and not look.has("estampa") and not look.has("desenho"):
		return "farda"
	if mafioso(look):
		return "terno"
	if padrao(look) and ResourceLoader.exists("res://assets/models/roupa_%s.glb" % look.get("species", "")):
		return "padrao"
	return k


## A pessoa não mexeu na roupa: o bicho usa o traje padrão modelado para ele (tools/alfaiate.py).
static func padrao(look: Dictionary) -> bool:
	return not (look.has("roupa") or look.has("camisa") or look.has("estampa") or look.has("desenho") or look.has("calca"))


## Terno de mafioso (preto como a cartola; gravata e lenço vermelhos como a fita dela). O Barão Toicinho já vem com ele.
static func mafioso(look: Dictionary) -> bool:
	var k := str(look.get("roupa", ""))
	return k == "mafia" or (k == "" and str(look.get("species", "")) == "pig" and not look.has("camisa") and not look.has("estampa") and not look.has("desenho"))


## Cor do paletó: a escolhida, ou o cinza do terno e o verde-oliva da farda.
static func cor_traje(look: Dictionary) -> Color:
	if look.has("camisa"):
		return cor(look.camisa)
	if mafioso(look):
		return Color(0.13, 0.13, 0.165)
	return Color(0.27, 0.33, 0.2) if tipo(look) == "farda" else Color(0.36, 0.37, 0.42)


static func opcoes(campo: String) -> Dictionary:
	match campo:
		"hat": return CHAPEUS
		"rosto": return ROSTOS
		"boca": return BOCAS
		"pescoco": return PESCOCOS
		"costas": return COSTAS
		"casaco": return CASACOS
		"roupa": return ROUPAS
		"estampa": return ESTAMPAS
		"calcado": return CALCADOS
		"barra": return BARRAS
	return CORES


static func valido(campo: String, v: String) -> bool:
	if v == "":
		return false
	if campo == "desenho":
		return v.length() <= MAX_DESENHO and not ler_desenho(v).is_empty()
	if campo in DE_COR:
		return CORES.has(v) or (v.length() == 6 and v.is_valid_hex_number())
	return opcoes(campo).has(v)


## Nome da paleta ou "rrggbb" → cor.
static func cor(v: String) -> Color:
	return CORES[v] if CORES.has(v) else Color.html(v)


## Pontos (um byte por ponto, 0..15) ↔ texto curto.
static func gravar_desenho(px: PackedByteArray) -> String:
	if px.count(0) == px.size():
		return ""
	var b := PackedByteArray()
	b.resize(LADO * LADO / 2)
	for i in b.size():
		b[i] = (px[i * 2] & 15) | ((px[i * 2 + 1] & 15) << 4)
	return Marshalls.raw_to_base64(b.compress(FileAccess.COMPRESSION_DEFLATE))


## Texto → pontos. Vem da rede: qualquer coisa estranha vira vazio.
static func ler_desenho(v: String) -> PackedByteArray:
	if v == "" or v.length() > MAX_DESENHO or v.length() % 4 != 0:
		return PackedByteArray()
	for k in v.length():
		var c := v.unicode_at(k)
		if not ((c >= 48 and c <= 57) or (c >= 65 and c <= 90) or (c >= 97 and c <= 122) or c in [43, 47, 61]):
			return PackedByteArray()
	var raw := Marshalls.base64_to_raw(v)
	if raw.size() < 3:
		return PackedByteArray()
	var b := raw.decompress(LADO * LADO / 2, FileAccess.COMPRESSION_DEFLATE)
	if b.size() != LADO * LADO / 2:
		return PackedByteArray()
	var px := PackedByteArray()
	px.resize(LADO * LADO)
	for i in b.size():
		px[i * 2] = b[i] & 15
		px[i * 2 + 1] = b[i] >> 4
	return px


static func imagem_desenho(px: PackedByteArray) -> Image:
	var img := Image.create_empty(LADO + 2, LADO + 2, false, Image.FORMAT_RGBA8)   # 1 ponto de margem vazia: a borda não estica
	for y in LADO:
		for x in LADO:
			var c := px[y * LADO + x]
			if c > 0:
				img.set_pixel(x + 1, y + 1, TINTAS[c])
	return img


## Troca a cor principal (a da maior peça) de um enfeite, mantendo detalhes de outras cores.
static func tingir(n: Node, c: Color) -> void:
	var mats: Array = []
	var maior := -1.0
	var base := Color.WHITE
	for m in n.find_children("*", "MeshInstance3D", true, false) + ([n] if n is MeshInstance3D else []):
		var mi := m as MeshInstance3D
		var tam := mi.mesh.get_aabb().size.length() * mi.scale.length()
		for i in mi.mesh.get_surface_count():
			var mt := (mi.material_override if mi.material_override != null else mi.get_surface_override_material(i)) as BaseMaterial3D
			if mt == null:
				continue
			mats.append(mt)
			var peso := tam - i * 0.001
			if peso > maior:
				maior = peso
				base = mt.albedo_color
	for mt in mats:
		var a: Color = mt.albedo_color
		if absf(angle_difference(a.h * TAU, base.h * TAU)) < 0.35 and absf(a.s - base.s) < 0.3:   # a mesma cor ou um tom dela
			var k := clampf(a.v / maxf(base.v, 0.05), 0.3, 1.6)
			mt.albedo_color = Color(minf(c.r * k, 1.0), minf(c.g * k, 1.0), minf(c.b * k, 1.0), a.a)


## Desenho repetido da estampa (a cor da camisa multiplica por cima do claro).
static func textura(kind: String) -> ImageTexture:
	if _tex.has(kind):
		return _tex[kind]
	const N := 64
	var img := Image.create(N, N, false, Image.FORMAT_RGB8)
	for y in N:
		for x in N:
			var u := x / float(N)
			var v := y / float(N)
			var on := false
			match kind:
				"listra": on = fposmod(v * 2.0, 1.0) < 0.5
				"bolinha": on = Vector2(fposmod(u * 2.0, 1.0) - 0.5, fposmod(v * 2.0, 1.0) - 0.5).length() < 0.24
				"xadrez": on = (fposmod(u * 2.0, 1.0) < 0.5) != (fposmod(v * 2.0, 1.0) < 0.5)
				"raio": on = fposmod(v * 2.0 + absf(fposmod(u * 2.0, 1.0) - 0.5), 1.0) < 0.45
				"camuflada": on = sin(u * TAU + 1.6 * sin(v * TAU)) + sin(v * TAU * 2.0 + 1.3 * cos(u * TAU)) > 0.25
				"havaiana":
					var p := Vector2(fposmod(u * 2.0 + (0.5 if v > 0.5 else 0.0), 1.0) - 0.5, fposmod(v * 2.0, 1.0) - 0.5)
					on = p.length() < 0.2 + 0.15 * absf(cos(p.angle() * 2.5)) and p.length() > 0.07
				"naipes":   # losangos de ouros
					var p := Vector2(fposmod(u * 2.0 + (0.5 if v > 0.5 else 0.0), 1.0) - 0.5, fposmod(v * 2.0, 1.0) - 0.5)
					on = absf(p.x) * 1.5 + absf(p.y) < 0.36
			img.set_pixel(x, y, Color(1, 1, 1) if on else Color(0.42, 0.42, 0.46))
	img.generate_mipmaps()
	_tex[kind] = ImageTexture.create_from_image(img)
	return _tex[kind]


static func estampar(m: StandardMaterial3D, kind: String) -> void:
	if kind == "" or not ESTAMPAS.has(kind):
		return
	m.albedo_texture = textura(kind)
	m.albedo_color = m.albedo_color.lightened(0.15)
	m.uv1_triplanar = true
	m.uv1_scale = Vector3.ONE * 7.0


# ---------------------------------------------------------------- peças

## Cone/tronco de cone deitado em qualquer lugar.
static func _tap(t: Node3D, p: Node3D, r_top: float, r_bot: float, h: float, c: Color, pos: Vector3, rot := Vector3.ZERO, sc := Vector3.ONE) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.top_radius = r_top
	m.bottom_radius = r_bot
	m.height = h
	m.radial_segments = 24
	return t._put(p, m, c, pos, sc, rot)


static func _box(t: Node3D, p: Node3D, size: Vector3, c: Color, pos: Vector3, rot := Vector3.ZERO, outline := true) -> MeshInstance3D:
	var m := BoxMesh.new()
	m.size = size
	return t._put(p, m, c, pos, Vector3.ONE, rot, outline)


static func _torus(t: Node3D, p: Node3D, big: float, thin: float, c: Color, pos: Vector3, rot := Vector3.ZERO, sc := Vector3.ONE) -> MeshInstance3D:
	var m := TorusMesh.new()
	m.inner_radius = big - thin
	m.outer_radius = big + thin
	m.rings = 28
	m.ring_segments = 10
	return t._put(p, m, c, pos, sc, rot)


## Placa recortada (coração, estrela, asa...) com um tiquinho de espessura.
static func _plate(t: Node3D, p: Node3D, pts: PackedVector2Array, depth: float, c: Color, pos: Vector3, rot := Vector3.ZERO, outline := false) -> MeshInstance3D:
	var tri := Geometry2D.triangulate_polygon(pts)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for z in [-depth / 2, depth / 2]:
		for i in range(0, tri.size(), 3):
			_tri(st, [pts[tri[i]], pts[tri[i + 1]], pts[tri[i + 2]]].map(func(q: Vector2): return Vector3(q.x, q.y, z)), Vector3(0, 0, signf(z)))
	var out := 1.0 if Geometry2D.is_polygon_clockwise(pts) else -1.0
	for i in pts.size():
		var a := pts[i]
		var b := pts[(i + 1) % pts.size()]
		var n := (b - a).orthogonal().normalized() * -out
		if Geometry2D.is_point_in_polygon((a + b) / 2.0 + n * 0.0005, pts):
			n = -n
		var n3 := Vector3(n.x, n.y, 0)
		var q := [Vector3(a.x, a.y, -depth / 2), Vector3(b.x, b.y, -depth / 2), Vector3(b.x, b.y, depth / 2), Vector3(a.x, a.y, depth / 2)]
		_tri(st, [q[0], q[1], q[2]], n3)
		_tri(st, [q[0], q[2], q[3]], n3)
	var mi: MeshInstance3D = t._put(p, st.commit(), c, pos, Vector3.ONE, rot, outline)
	(mi.material_override as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
	return mi


## Triângulo com a frente virada para "n" (no Godot a frente é no sentido horário).
static func _tri(st: SurfaceTool, v: Array, n: Vector3) -> void:
	st.set_normal(n)
	var flip: bool = ((v[1] - v[0]) as Vector3).cross(v[2] - v[0]).dot(n) > 0.0
	for k in ([0, 2, 1] if flip else [0, 1, 2]):
		st.add_vertex(v[k])


static func _heart(r: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in 24:
		var a := TAU * k / 24.0
		out.append(Vector2(16.0 * pow(sin(a), 3), 13.0 * cos(a) - 5.0 * cos(2 * a) - 2.0 * cos(3 * a) - cos(4 * a)) * r / 16.0)
	return out


static func _star(r: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in 10:
		out.append(Vector2.from_angle(PI / 2 + TAU * k / 10.0) * (r if k % 2 == 0 else r * 0.45))
	return out


static func _disc(r: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for k in 24:
		out.append(Vector2.from_angle(TAU * k / 24.0) * r)
	return out


## Chapéu modelado (tools/blender_chapeus.py): [raio de dentro, altura da boca, quanto afunda na cabeça, altura livre por dentro].
const VESTE := {"cartola": [0.15, 0.0, 0.055, 0.23], "chapeu": [0.15, 0.0, 0.065, 0.085], "cauboi": [0.15, 0.0, 0.065, 0.095], "palha": [0.15, 0.0, 0.06, 0.118],
	"cangaceiro": [0.15, 0.0, 0.065, 0.108], "sombrero": [0.15, 0.0, 0.06, 0.2], "bone": [0.154, 0.0, 0.1, 0.144], "touca": [0.155, 0.0, 0.11, 0.175],
	"coroa": [0.15, 0.0, 0.045, 0.083], "cozinheiro": [0.15, 0.0, 0.05, 0.13], "bruxo": [0.15, 0.0, 0.06, 0.22], "obra": [0.154, 0.0, 0.095, 0.147],
	"viking": [0.154, 0.0, 0.1, 0.165], "helice": [0.154, 0.0, 0.09, 0.131], "panela": [0.152, 0.0, 0.075, 0.117], "coelho": [0.155, -0.03, 0.1, 0.096],
	"chifres": [0.155, -0.03, 0.1, 0.096], "festa": [0.0, 0.0, 0.04, 0.0], "cone": [0.0, 0.0, 0.02, 0.0], "patinho": [0.0, 0.0, 0.012, 0.0], "laco": [0.0, 0.0, 0.03, 0.0],
	"black": [0.225, -0.02, 0.02, 0.2]}
const MEDIDA_A_MAO := ["coaxo", "jacare"]   # olhos no alto da cabeça: o chapéu vai em cima deles
static var _malhas := {}     # bicho → malha da cabeça para medir
static var _secoes := {}     # "bicho:altura" → [meia largura, frente, nuca]
static var _topos := {}


static func _malha(id: String, cabeca: MeshInstance3D) -> TriangleMesh:
	if not _malhas.has(id):
		_malhas[id] = cabeca.mesh.generate_triangle_mesh()
	return _malhas[id]


static func _bate(tm: TriangleMesh, inv: Transform3D, de: Vector3, dir: Vector3) -> Vector3:
	var h: Dictionary = tm.intersect_ray(inv * de, (inv.basis * dir).normalized())
	return Vector3.INF if h.is_empty() else inv.affine_inverse() * (h.position as Vector3)


## Corte da cabeça nessa altura: [meia largura, z da frente, z da nuca]. Usa o raio do meio de cada lado, para um tufo não contar.
static func secao(id: String, cabeca: MeshInstance3D, y: float) -> Array:
	var ch := "%s:%d" % [id, roundi(y * 200.0)]
	if _secoes.has(ch):
		return _secoes[ch]
	var tm := _malha(id, cabeca)
	var inv := cabeca.transform.affine_inverse()
	var lados: Array = []
	for dir in [Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK]:
		var v: Array = []
		for k in 5:
			var de: Vector3 = Vector3(0, y, 0.01) - dir * 0.7 + (dir as Vector3).cross(Vector3.UP) * (k - 2) * 0.022
			var q := _bate(tm, inv, de, dir)
			if q != Vector3.INF:
				v.append(absf(q.x) if dir.x != 0.0 else q.z)
		v.sort()
		lados.append(float(v[v.size() / 2]) if v.size() > 1 else NAN)
	var out: Array = []
	if not lados.any(func(q): return is_nan(q)):
		out = [(float(lados[0]) + float(lados[1])) / 2.0, float(lados[3]), float(lados[2])]   # o raio que vai para trás bate na frente
	_secoes[ch] = out
	return out


## [altura do alto da cabeça, altura do topete].
static func topo(id: String, cabeca: MeshInstance3D) -> Array:
	if not _topos.has(id):
		var tm := _malha(id, cabeca)
		var inv := cabeca.transform.affine_inverse()
		var v: Array = []
		for x in [-0.07, -0.045, 0.0, 0.045, 0.07]:
			for z in [-0.05, 0.0, 0.05]:
				var q := _bate(tm, inv, Vector3(x, 1.0, z), Vector3.DOWN)
				if q != Vector3.INF:
					v.append(q.y)
		v.sort()
		_topos[id] = [float(v[int(v.size() * 0.6)]), float(v[-1])] if v.size() > 0 else []
	return _topos[id]


## Chapéu. t = boneco (toon), top = altura do topo da cabeça, w = largura da cabeça (1 = normal). Com a malha da cabeça, ele é medido e moldado nela.
static func chapeu(t: Node3D, kind: String, top: float, w: float, z := 0.0, cabeca: MeshInstance3D = null, testa := 0.0) -> void:
	if kind == "" or kind == "nada" or not CHAPEUS.has(kind):
		return
	var n := Node3D.new()
	n.position = Vector3(0, top, z)
	n.scale = Vector3(w, 1.0, w)
	var id := str(t.look.get("id", ""))
	var base := "bone" if kind == "bone_tras" else kind
	var v: Array = VESTE.get(base, [])
	var modelo := "res://assets/models/chapeu_%s.glb" % base
	var pronto := ResourceLoader.exists(modelo)
	var alto: Array = topo(id, cabeca) if cabeca != null else []
	if not alto.is_empty() and not id in MEDIDA_A_MAO:
		var tp := clampf(float(alto[0]), top - 0.05, top + 0.05)
		n.position.y = tp
		if not v.is_empty() and float(v[0]) > 0.0:
			var boca := minf(maxf(tp - float(v[2]), testa if float(v[2]) > 0.07 and base not in ["coelho", "chifres"] else 0.0), tp - 0.015)   # a boca do chapéu fica acima dos olhos
			var sc := secao(id, cabeca, boca)
			if not sc.is_empty():
				var ex := clampf(float(sc[0]) * 1.03 / float(v[0]), 0.6, 1.5)
				var ez := clampf((float(sc[2]) - float(sc[1])) * 0.515 / float(v[0]), ex * 0.8, ex * 1.25)
				var cabe := (minf(float(alto[1]), tp + 0.07) - boca + 0.012) / maxf(float(v[3]) + float(v[1]) * 0.0, 0.05)   # o cabelo tem de caber dentro
				var ey := maxf(clampf((ex + ez) * 0.5, 0.8, 1.12), minf(cabe, 1.5)) if float(v[2]) < 0.07 else clampf(cabe, 0.72, 1.5)
				n.position = Vector3(0, boca - float(v[1]) * ey, (float(sc[2]) + float(sc[1])) * 0.5)
				n.scale = Vector3(ex, ey, ez)
	elif not v.is_empty() and pronto:   # sapo, jacaré e boneco de rosto desenhado
		n.position.y = top - float(v[2]) * 0.5
	if not v.is_empty() and float(v[0]) == 0.0:
		n.position.y -= float(v[2])
		n.scale = Vector3.ONE * clampf(w, 0.9, 1.05)
	t.head_fx.add_child(n)
	_tinta_depois(t, n, "cor_hat")
	if pronto:
		_modelado(t, n, modelo)
		if kind == "bone_tras":
			n.get_child(0).rotation.y = PI
		return
	var preto := Color(0.08, 0.08, 0.1)
	var ouro := Color(1.0, 0.8, 0.2)
	match kind:
		"cartola":
			_tap(t, n, 0.225, 0.23, 0.016, preto, Vector3(0, -0.01, 0))
			_tap(t, n, 0.15, 0.13, 0.24, preto, Vector3(0, 0.11, 0))
			_tap(t, n, 0.137, 0.134, 0.045, Color(0.7, 0.1, 0.15), Vector3(0, 0.02, 0))
		"bone", "bone_tras":
			var b := Node3D.new()
			n.add_child(b)
			if kind == "bone_tras":
				b.rotation.y = PI
			var c := Color(0.15, 0.35, 0.85) if kind == "bone" else Color(0.15, 0.6, 0.35)
			t._ball(b, 0.205, c, Vector3(0, -0.085, 0), Vector3(1.0, 0.62, 1.0))
			_tap(t, b, 0.12, 0.12, 0.014, c.darkened(0.15), Vector3(0, -0.065, -0.2), Vector3(-10, 0, 0), Vector3(1.05, 1, 0.95))
			t._ball(b, 0.02, Color.WHITE, Vector3(0, 0.045, 0), Vector3.ONE, false)
		"chapeu", "cauboi", "palha", "sombrero", "cangaceiro":
			var c: Color = {"chapeu": Color(0.35, 0.3, 0.25), "cauboi": Color(0.5, 0.31, 0.14), "palha": Color(0.93, 0.8, 0.45), "sombrero": Color(0.9, 0.72, 0.35), "cangaceiro": Color(0.55, 0.33, 0.15)}[kind]
			var r: float = {"chapeu": 0.25, "cauboi": 0.3, "palha": 0.29, "sombrero": 0.4, "cangaceiro": 0.24}[kind]
			if kind == "cangaceiro":   # aba virada para cima, com estrelas
				_plate(t, n, _arc_brim(r), 0.02, c, Vector3(0, 0.03, -0.12), Vector3(-12, 0, 0), true)
				_plate(t, n, _arc_brim(r), 0.02, c, Vector3(0, 0.03, 0.12), Vector3(12, 0, 0), true)
				_tap(t, n, 0.13, 0.16, 0.1, c.darkened(0.1), Vector3(0, 0.02, 0))
				for k in 3:
					_plate(t, n, _star(0.034), 0.012, ouro, Vector3((k - 1) * 0.09, 0.075 - absf(k - 1.0) * 0.012, -0.15), Vector3(-12, 0, 0))
			else:
				_tap(t, n, r, r * 0.98, 0.016, c, Vector3(0, -0.01, 0))
				_torus(t, n, r, 0.014, c, Vector3(0, 0.006 if kind != "sombrero" else 0.03, 0))
				if kind == "cauboi":
					for s in [-1.0, 1.0]:
						t._ball(n, 0.13, c, Vector3(0.225 * s, 0.03, 0), Vector3(0.35, 0.5, 1.35))
				_tap(t, n, 0.105 if kind != "sombrero" else 0.05, 0.15, 0.13 if kind != "sombrero" else 0.22, c, Vector3(0, 0.055 if kind != "sombrero" else 0.1, 0))
				_tap(t, n, 0.143, 0.152, 0.035, Color(0.1, 0.08, 0.06) if kind == "chapeu" else Color(0.75, 0.15, 0.12), Vector3(0, 0.015, 0))
				if kind == "cauboi":
					_plate(t, n, _star(0.03), 0.012, ouro, Vector3(0, 0.04, -0.145))
				if kind == "sombrero":
					for k in 12:
						var a := TAU * k / 12.0
						t._ball(n, 0.017, [Color(0.9, 0.2, 0.2), Color(0.2, 0.6, 0.3), Color.WHITE][k % 3], Vector3(cos(a) * 0.38, 0.0, sin(a) * 0.38), Vector3.ONE, false)
		"touca":
			t._ball(n, 0.205, Color(0.85, 0.25, 0.2), Vector3(0, -0.075, 0.0), Vector3(1.0, 0.78, 1.0))
			_torus(t, n, 0.185, 0.027, Color(0.95, 0.95, 0.9), Vector3(0, -0.075, 0))
			t._ball(n, 0.05, Color(0.95, 0.95, 0.9), Vector3(0, 0.1, 0))
		"coroa":
			_tap(t, n, 0.145, 0.13, 0.07, ouro, Vector3(0, 0.02, 0))
			for k in 6:
				var a := TAU * k / 6.0
				t._cone(n, 0.03, 0.08, ouro, Vector3(cos(a) * 0.125, 0.085, sin(a) * 0.125))
				t._ball(n, 0.014, Color(0.9, 0.1, 0.2) if k % 2 == 0 else Color(0.2, 0.4, 1.0), Vector3(cos(a) * 0.143, 0.025, sin(a) * 0.143), Vector3.ONE, false)
		"festa":
			t._cone(n, 0.1, 0.25, Color(0.95, 0.3, 0.7), Vector3(0, 0.09, 0))
			for k in 6:
				t._ball(n, 0.014, [Color(1, 0.9, 0.2), Color(0.3, 0.8, 1)][k % 2], Vector3(cos(k * 2.4) * (0.08 - k * 0.01), 0.0 + k * 0.03, sin(k * 2.4) * (0.08 - k * 0.01)), Vector3.ONE, false)
			t._ball(n, 0.032, Color(1.0, 0.9, 0.2), Vector3(0, 0.22, 0))
		"cozinheiro":
			_tap(t, n, 0.14, 0.13, 0.1, Color(0.97, 0.97, 0.97), Vector3(0, 0.03, 0))
			for k in 6:
				var a := TAU * k / 6.0
				t._ball(n, 0.075, Color(0.97, 0.97, 0.97), Vector3(cos(a) * 0.09, 0.12, sin(a) * 0.09))
			t._ball(n, 0.09, Color(0.97, 0.97, 0.97), Vector3(0, 0.15, 0))
		"bruxo":
			var c := Color(0.32, 0.18, 0.55)
			_tap(t, n, 0.28, 0.285, 0.014, c, Vector3(0, -0.01, 0))
			_tap(t, n, 0.08, 0.145, 0.16, c, Vector3(0, 0.07, 0))
			_tap(t, n, 0.012, 0.078, 0.17, c, Vector3(0.035, 0.22, 0.01), Vector3(0, 0, -24))
			_tap(t, n, 0.138, 0.147, 0.03, ouro, Vector3(0, 0.012, 0))
			for k in 5:
				_plate(t, n, _star(0.02), 0.01, ouro, Vector3(sin(k * 1.4 - 2.6) * 0.115, 0.06 + (k % 3) * 0.03, -0.09 - absf(cos(k * 1.4)) * 0.03))
		"obra":
			t._ball(n, 0.2, Color(1.0, 0.75, 0.1), Vector3(0, -0.06, 0), Vector3(1.02, 0.72, 1.08))
			_tap(t, n, 0.23, 0.235, 0.014, Color(1.0, 0.75, 0.1), Vector3(0, -0.06, -0.015))
			_box(t, n, Vector3(0.05, 0.03, 0.36), Color(1.0, 0.68, 0.05), Vector3(0, 0.075, 0), Vector3.ZERO, false)
		"viking":
			t._ball(n, 0.205, Color(0.6, 0.62, 0.67), Vector3(0, -0.07, 0), Vector3(1.0, 0.75, 1.0))
			_torus(t, n, 0.19, 0.02, Color(0.75, 0.55, 0.2), Vector3(0, -0.06, 0))
			for s in [-1.0, 1.0]:
				for k in 6:
					var f := k / 5.0
					t._ball(n, 0.042 * (1.0 - f * 0.75), Color(0.96, 0.92, 0.8), Vector3((0.18 + sin(f * 1.7) * 0.11) * s, -0.03 + f * 0.21, 0))
		"coelho":
			_torus(t, n, 0.185, 0.012, Color(1.0, 0.5, 0.7), Vector3(0, -0.14, 0), Vector3(90, 0, 0))
			for s in [-1.0, 1.0]:
				t._ball(n, 0.05, Color(0.97, 0.95, 0.96), Vector3(0.075 * s, 0.15, 0.0), Vector3(0.85, 2.7, 0.5))
				t._ball(n, 0.03, Color(1.0, 0.6, 0.72), Vector3(0.075 * s, 0.15, -0.018), Vector3(0.8, 3.1, 0.4), false)
		"aureola":
			var h := _torus(t, n, 0.12, 0.015, Color(1, 0.9, 0.35), Vector3(0, 0.13, 0), Vector3(8, 0, 0))
			var hm := h.material_override as StandardMaterial3D
			hm.emission_enabled = true
			hm.emission = Color(1, 0.85, 0.3)
			hm.next_pass = null
		"chifres":
			for s in [-1.0, 1.0]:
				for k in 5:
					var f := k / 4.0
					t._ball(n, 0.032 * (1.0 - f * 0.7), Color(0.85, 0.1, 0.12), Vector3((0.09 + sin(f * 2.2) * 0.035) * s, -0.03 + f * 0.12, -0.03))
		"helice":
			for k in 6:   # gomos coloridos
				var a := TAU * k / 6.0
				t._ball(n, 0.105, [Color(0.9, 0.2, 0.2), Color(1, 0.85, 0.2), Color(0.2, 0.45, 0.9)][k % 3], Vector3(cos(a) * 0.085, -0.055, sin(a) * 0.085), Vector3(1, 0.95, 1), false)
			_tap(t, n, 0.006, 0.006, 0.07, Color(0.7, 0.7, 0.75), Vector3(0, 0.07, 0))
			var pr := Node3D.new()
			pr.position = Vector3(0, 0.105, 0)
			n.add_child(pr)
			for s in [-1.0, 1.0]:
				t._ball(pr, 0.06, Color(0.9, 0.2, 0.2), Vector3(0.06 * s, 0, 0), Vector3(1.0, 0.12, 0.35))
			t.girar.append(pr)
		"abacaxi":
			t._ball(n, 0.11, Color(0.95, 0.68, 0.12), Vector3(0, 0.09, 0), Vector3(1, 1.25, 1))
			for r in 5:
				for k in 8:
					var a := TAU * (k + (r % 2) * 0.5) / 8.0
					var y := -0.02 + r * 0.045
					var rr := 0.11 * sqrt(maxf(0.0, 1.0 - pow((y - 0.09) / 0.137, 2)))
					t._ball(n, 0.011, Color(0.6, 0.38, 0.08), Vector3(cos(a) * rr, y, sin(a) * rr), Vector3.ONE, false)
			for k in 8:
				var a := TAU * k / 8.0
				t._cone(n, 0.022, 0.13, Color(0.2, 0.6, 0.25), Vector3(cos(a) * 0.03, 0.26, sin(a) * 0.03), Vector3(rad_to_deg(sin(a)) * 0.45, 0, -rad_to_deg(cos(a)) * 0.45))
		"ovo":
			t._ball(n, 0.15, Color(1, 1, 0.98), Vector3(0, 0.0, 0), Vector3(1.0, 0.16, 0.95))
			t._ball(n, 0.08, Color(1, 1, 0.98), Vector3(0.12, -0.02, -0.06), Vector3(1.0, 0.25, 0.95), false)
			t._ball(n, 0.055, Color(1.0, 0.72, 0.05), Vector3(0, 0.03, -0.01), Vector3(1, 0.75, 1), false)
		"panela":
			_tap(t, n, 0.19, 0.19, 0.13, Color(0.62, 0.64, 0.68), Vector3(0, 0.0, 0))
			_torus(t, n, 0.19, 0.01, Color(0.75, 0.77, 0.8), Vector3(0, -0.065, 0))
			t._limb(n, Vector3(0.18, 0.02, 0), Vector3(0.38, 0.05, 0), 0.018, Color(0.12, 0.12, 0.13))
		"cone":
			_box(t, n, Vector3(0.24, 0.016, 0.24), Color(1.0, 0.42, 0.08), Vector3(0, -0.005, 0))
			_tap(t, n, 0.02, 0.095, 0.27, Color(1.0, 0.42, 0.08), Vector3(0, 0.13, 0))
			_tap(t, n, 0.056, 0.075, 0.06, Color(0.98, 0.98, 0.98), Vector3(0, 0.1, 0))
		"black":
			t._ball(n, 0.24, Color(0.13, 0.08, 0.06), Vector3(0, -0.02, 0.05), Vector3(1.08, 0.9, 0.95))
			for k in 14:
				var a := TAU * k / 14.0
				t._ball(n, 0.075, Color(0.13, 0.08, 0.06), Vector3(cos(a) * 0.215, 0.0 + sin(a) * 0.17, 0.05), Vector3.ONE, false)
			_box(t, n, Vector3(0.02, 0.1, 0.012), Color(0.9, 0.2, 0.2), Vector3(0.12, 0.19, -0.02), Vector3(0, 0, -25))
		"moicano":
			for k in 7:
				var f := k / 6.0
				t._cone(n, 0.04, 0.17, Color(0.95, 0.15, 0.55).lerp(Color(0.4, 0.2, 0.95), f), Vector3(0, 0.055 - pow(f - 0.35, 2) * 0.3, -0.12 + f * 0.27), Vector3(-28 + f * 75, 0, 0))
		"flor":
			for k in 6:
				var a := TAU * k / 6.0
				t._ball(n, 0.034, Color(1.0, 0.45, 0.65), Vector3(0.13 + cos(a) * 0.043, -0.03 + sin(a) * 0.043, -0.1), Vector3(1, 1, 0.5))
			t._ball(n, 0.026, ouro, Vector3(0.13, -0.03, -0.115), Vector3.ONE, false)
		"laco":
			for s in [-1.0, 1.0]:
				t._ball(n, 0.065, Color(0.95, 0.2, 0.45), Vector3(0.075 * s, 0.03, -0.02), Vector3(1.0, 0.75, 0.45))
			t._ball(n, 0.03, Color(0.75, 0.1, 0.32), Vector3(0, 0.03, -0.03))
		"patinho":
			t._ball(n, 0.075, Color(1, 0.85, 0.15), Vector3(0, 0.045, 0.01), Vector3(1, 0.8, 1.3))
			t._ball(n, 0.052, Color(1, 0.85, 0.15), Vector3(0, 0.125, -0.05))
			t._ball(n, 0.024, Color(1, 0.5, 0.05), Vector3(0, 0.118, -0.105), Vector3(1.1, 0.5, 1.2))
			for s in [-1.0, 1.0]:
				t._ball(n, 0.008, preto, Vector3(0.023 * s, 0.138, -0.092), Vector3.ONE, false)


static func _modelado(t: Node3D, n: Node3D, arq: String) -> void:
	var m := (load(arq) as PackedScene).instantiate() as Node3D
	n.add_child(m)
	for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var sm := mi.mesh.surface_get_material(i) as BaseMaterial3D
			var mt: StandardMaterial3D = t._mat(sm.albedo_color, true)
			if sm.resource_name in ["ouro", "joia", "joia2", "ferro", "bronze", "aluminio", "metal"]:
				mt.metallic = 0.4
				mt.roughness = 0.3
			mi.set_surface_override_material(i, mt)
	var g := m.find_child("Gira*", true, false) as Node3D
	if g != null:
		t.girar.append(g)


static func _arc_brim(r: float) -> PackedVector2Array:
	var out := PackedVector2Array([Vector2(-r, -0.04), Vector2(r, -0.04)])
	for k in 13:
		var a := PI * k / 12.0
		out.append(Vector2(cos(a) * r, sin(a) * r * 0.62 - 0.03))
	return out


## Óculos, bigode, nariz... "olhos" = [centro E, centro D], er = raio do olho, boca = lugar da boca.
static var _cantos := {}      # bicho → canto da boca na superfície do rosto


## Canto da boca: procura com um raio onde a pele está, para a coisa sair do lábio em qualquer focinho.
static func _canto(id: String, cabeca: MeshInstance3D, boca: Vector3, meia: float) -> Vector3:
	if not _cantos.has(id):
		var achou := boca
		var tm := cabeca.mesh.generate_triangle_mesh() if cabeca != null else null
		if tm != null:
			var inv := cabeca.transform.affine_inverse()
			for tenta in [[0.75, 0.0], [0.5, 0.0], [0.5, -0.012], [0.25, -0.006], [0.0, 0.0]]:
				var de := Vector3(boca.x - meia * float(tenta[0]), boca.y + float(tenta[1]), -1.2)
				var h: Dictionary = tm.intersect_ray(inv * de, (inv.basis * Vector3.BACK).normalized())
				if not h.is_empty() and absf((cabeca.transform * (h.position as Vector3)).z - boca.z) < 0.07:
					achou = cabeca.transform * (h.position as Vector3)
					break
		_cantos[id] = achou
	return _cantos[id]


## Onde está a pele (z) na frente de um ponto do rosto; 9 = não tem rosto ali.
static func _pele(tm: TriangleMesh, cabeca: MeshInstance3D, p: Vector3) -> float:
	if tm == null:
		return 9.0
	var inv := cabeca.transform.affine_inverse()
	var h: Dictionary = tm.intersect_ray(inv * Vector3(p.x, p.y, -1.2), (inv.basis * Vector3.BACK).normalized())
	return 9.0 if h.is_empty() else (cabeca.transform * (h.position as Vector3)).z


## Coisa no canto da boca. Quem fuma solta fumacinha (toon.smoke_from).
static func na_boca(t: Node3D, kind: String, cabeca: MeshInstance3D, boca: Vector3, meia: float) -> void:
	if kind in ["", "nada"] or not BOCAS.has(kind):
		return
	var h := Node3D.new()
	var em := _canto(str(t.look.get("id", "")), cabeca, boca, meia)
	h.position = em + Vector3(0, 0, 0.012)
	h.basis = Basis.looking_at(Vector3(-0.55, -0.02, -1.0).normalized())   # a peça sai para -Z
	t.head_fx.add_child(h)
	var brasa := Color(1, 0.35, 0.08)
	match kind:
		"cigarro", "charuto":
			var g := kind == "charuto"
			var r := 0.017 if g else 0.0095
			var comp := 0.12 if g else 0.1
			t._limb(h, Vector3.ZERO, Vector3(0, 0, -comp * 0.32), r, Color(0.36, 0.2, 0.1) if g else Color(0.93, 0.6, 0.28))
			t._limb(h, Vector3(0, 0, -comp * 0.3), Vector3(0, 0, -comp), r * 0.98, Color(0.42, 0.25, 0.13) if g else Color(0.97, 0.96, 0.93))
			if g:
				t._limb(h, Vector3(0, 0, -0.036), Vector3(0, 0, -0.048), r * 1.06, Color(0.95, 0.72, 0.2))
			_acende(t._ball(h, r * 0.95, brasa, Vector3(0, 0, -comp), Vector3(1, 1, 0.7), false), brasa)
			t.smoke_from = h.transform * Vector3(0, 0, -comp - 0.008)
		"cachimbo":
			var m := Color(0.36, 0.18, 0.09)
			t._limb(h, Vector3.ZERO, Vector3(0, -0.012, -0.05), 0.008, Color(0.1, 0.09, 0.09))
			t._limb(h, Vector3(0, -0.012, -0.05), Vector3(0, -0.028, -0.1), 0.012, m)
			t._limb(h, Vector3(0, -0.034, -0.11), Vector3(0, 0.022, -0.118), 0.025, m)
			_acende(t._ball(h, 0.018, brasa, Vector3(0, 0.026, -0.118), Vector3(1, 0.4, 1), false), brasa)
			t.smoke_from = h.transform * Vector3(0, 0.045, -0.118)
		"palito":
			t._limb(h, Vector3.ZERO, Vector3(0, 0, -0.075), 0.0045, Color(0.92, 0.78, 0.5))
		"capim":
			t._limb(h, Vector3.ZERO, Vector3(0, 0.012, -0.08), 0.004, Color(0.45, 0.7, 0.2))
			t._limb(h, Vector3(0, 0.012, -0.08), Vector3(0, 0.0, -0.15), 0.004, Color(0.6, 0.72, 0.25))
			for k in 5:
				t._ball(h, 0.011, Color(0.9, 0.75, 0.3), Vector3(0.007 * (1 if k % 2 == 0 else -1), 0.002 - k * 0.003, -0.13 - k * 0.012), Vector3(0.7, 0.7, 1.2), false)
		"pirulito":
			t._limb(h, Vector3.ZERO, Vector3(0, 0, -0.085), 0.005, Color(0.96, 0.96, 0.94))
			t._ball(h, 0.034, Color(0.95, 0.2, 0.4), Vector3(0, 0, -0.105))
			_torus(t, h, 0.024, 0.006, Color(1, 0.85, 0.9), Vector3(0, 0, -0.105), Vector3(90, 0, 0))
		"apito":
			_box(t, h, Vector3(0.022, 0.012, 0.03), Color(0.9, 0.9, 0.92), Vector3(0, 0, -0.014))
			t._limb(h, Vector3(-0.012, -0.008, -0.042), Vector3(0.012, -0.008, -0.042), 0.02, Color(0.9, 0.9, 0.92))


static func _acende(mi: MeshInstance3D, c: Color) -> void:
	var m := mi.material_override as StandardMaterial3D
	m.emission_enabled = true
	m.emission = c
	m.emission_energy_multiplier = 1.6


static func rosto(t: Node3D, kind: String, olhos: Array, er: float, boca: Vector3, larg: float, cabeca: MeshInstance3D = null) -> void:
	if kind == "" or not ROSTOS.has(kind) or olhos.size() < 2:
		return
	var h := Node3D.new()
	t.head_fx.add_child(h)
	_tinta_depois(t, h, "cor_rosto")
	var preto := Color(0.07, 0.07, 0.09)
	var mid: Vector3 = (olhos[0] + olhos[1]) / 2.0
	var fz: float = mid.z - er * 1.02 - 0.012   # na frente dos olhos
	var r: float = maxf(er * 1.12, 0.055)
	var ex: float = maxf(absf(olhos[1].x), r * 0.98)
	var lado := 0.19 * larg   # meia largura da cabeça na altura dos olhos: a haste encosta nela, sem furar nem sobrar
	if cabeca != null:
		var sec := secao(str(t.look.get("id", "")), cabeca, mid.y)
		if sec.size() > 0:
			lado = maxf(float(sec[0]) + 0.004, ex + r * 0.75)
	match kind:
		"redondo", "escuros", "coracao", "estrela", "3d":
			for s in [-1.0, 1.0]:
				var c := Vector3(ex * s, mid.y, fz)
				match kind:
					"redondo": _torus(t, h, r, 0.007, preto, c, Vector3(90, 0, 0))
					"escuros": _plate(t, h, _disc(r), 0.012, preto, c, Vector3.ZERO, true)
					"coracao": _plate(t, h, _heart(r * 1.12), 0.012, Color(0.95, 0.15, 0.35), c, Vector3.ZERO, true)
					"estrela": _plate(t, h, _star(r * 1.35), 0.012, Color(1, 0.8, 0.15), c, Vector3.ZERO, true)
					"3d":
						_box(t, h, Vector3(r * 2.0, r * 1.5, 0.008), Color(0.96, 0.96, 0.96), c)
						_box(t, h, Vector3(r * 1.55, r * 1.05, 0.012), Color(0.9, 0.15, 0.15) if s < 0 else Color(0.1, 0.55, 0.9), c, Vector3.ZERO, false)
				t._limb(h, c + Vector3(r * 0.9 * s, 0, 0), Vector3(lado * s, mid.y, 0.02), 0.005, preto)
			t._limb(h, Vector3(-ex + r * 0.9, mid.y + 0.01, fz), Vector3(ex - r * 0.9, mid.y + 0.01, fz), 0.006, preto)
		"monoculo":
			var c := Vector3(ex, mid.y, fz)
			_torus(t, h, r, 0.008, Color(1, 0.78, 0.2), c, Vector3(90, 0, 0))
			for k in 9:
				t._ball(h, 0.005, Color(1, 0.78, 0.2), c + Vector3(r + k * 0.006, -k * 0.022, k * 0.012), Vector3.ONE, false)
		"tapaolho":
			_plate(t, h, _disc(r * 1.1), 0.014, preto, Vector3(ex, mid.y, fz), Vector3.ZERO, true)
			t._limb(h, Vector3(ex, mid.y + r, fz + 0.01), Vector3(0.1 * larg, mid.y + 0.13, 0.0), 0.006, preto)
			t._limb(h, Vector3(ex - r, mid.y + r * 0.3, fz + 0.005), Vector3(-lado, mid.y + 0.03, 0.0), 0.006, preto)
		"palhaco":
			t._ball(h, 0.042, Color(0.95, 0.1, 0.12), boca.lerp(mid, 0.42) + Vector3(0, 0, minf(boca.z, mid.z) - boca.lerp(mid, 0.42).z - 0.035))
		"bigode", "bigodao":
			var big := kind == "bigodao"
			var c := Color(0.2, 0.12, 0.07)
			var tm := cabeca.mesh.generate_triangle_mesh() if cabeca != null else null
			for s in [-1.0, 1.0]:
				var z := boca.z
				var antes := Vector3.INF
				for k in 9:
					var f := k / 8.0
					var raio := (0.024 if big else 0.016) * (1.0 - f * 0.65)
					var q := boca + Vector3((0.010 + f * (0.13 if big else 0.07)) * s, 0.03 + (sin(f * 3.6) * -0.02 + f * f * 0.06 if big else -f * 0.012), 0)
					var pele := _pele(tm, cabeca, q)
					if pele < 5.0:   # segue a curva do focinho; onde ele acaba, a ponta sai reta para o lado
						z = pele if k == 0 else clampf(pele, z - 0.004, z + (0.009 if big else 0.02))
					q.z = z - raio * 0.45
					t._ball(h, raio, c, q, Vector3.ONE, k % 2 == 0)
					if antes != Vector3.INF:   # um fio só, sem vão entre as bolinhas
						t._limb(h, antes, q, raio, c)
					antes = q
		"barba":
			var c := Color(0.35, 0.2, 0.1)
			for k in 9:
				var a := PI * (0.06 + 0.88 * k / 8.0)
				t._ball(h, 0.05, c, Vector3(cos(a) * 0.135 * larg, boca.y - 0.005 - sin(a) * 0.055, lerpf(0.0, boca.z + 0.02, sin(a))))
			for k in 3:
				t._ball(h, 0.045, c, Vector3((k - 1) * 0.045, boca.y - 0.1 - (0.03 if k == 1 else 0.0), boca.z + 0.035))
		"mergulho":
			var c := Color(0.1, 0.6, 0.85)
			_box(t, h, Vector3(ex * 2 + r * 2.1, r * 2.1, 0.03), c, Vector3(0, mid.y, fz + 0.012))
			var g := _box(t, h, Vector3(ex * 2 + r * 1.7, r * 1.65, 0.034), Color(0.6, 0.9, 1.0, 0.35), Vector3(0, mid.y, fz + 0.01), Vector3.ZERO, false)
			(g.material_override as StandardMaterial3D).transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
			t._limb(h, Vector3(lado, 0.05, -0.05), Vector3(lado + 0.03, 0.42, 0.02), 0.014, Color(1, 0.55, 0.1))
			t._ball(h, 0.02, Color(1, 0.55, 0.1), Vector3(lado + 0.03, 0.43, 0.02))


## Pescoço, costas e tipo de roupa. p = tronco (já na escala certa); medidas do tronco sem escala (0 a 0,545 de altura).
## Capuz caído: o capuz inteiro dobrado nas costas. Abraça o pescoço, abre a boca para cima e pende num bico; barra de renda na borda.
static func _capuz_baixo(t: Node3D, p: Node3D, cor: Color) -> void:
	const N := 32
	const M := 12
	var sk: Skeleton3D = preload("res://scripts/mole_peca.gd").new()
	p.add_child(sk)
	sk.monta(Vector3(0, 0.39, 0.2))
	t.moles.append(sk)
	for forro: bool in [false, true]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in N + 1:
			var a := lerpf(-2.6, 2.6, float(i) / N)
			var atras := maxf(0.0, cos(a * 0.6))
			var bico := pow(maxf(0.0, cos(a)), 4.0)
			var fim := smoothstep(0.0, 0.12, minf(float(i), float(N - i)) / N)
			var fora := Vector3(sin(a), 0, cos(a))
			var dentro := Vector3(sin(a) * 0.088, 0.452, cos(a) * 0.08 + 0.012)   # encosta no pescoço
			var larg := lerpf(0.022, 0.085, atras * atras) * fim            # quanto o bojo sai para fora
			var fundo := (0.03 + 0.05 * atras * atras + 0.085 * bico) * fim   # quanto pende
			for j in M + 1:   # por fora: da borda de cima, dá a volta por baixo e encosta nas costas
				var q := float(j) / M
				var b := lerpf(0.35, -PI + 0.25, q) if not forro else lerpf(0.35, PI - 0.25, q)
				var x := dentro + fora * larg * (0.5 + 0.5 * cos(b))
				x.y += sin(b) * fundo * (1.0 if not forro else -0.45) + 0.022 * atras
				var w := smoothstep(0.1, 0.95, atras * atras) * smoothstep(0.0, 0.7, fim) * (1.0 - smoothstep(0.75, 1.0, q))   # onde encosta no corpo não mexe
				st.set_smooth_group(0)
				st.set_bones(PackedInt32Array([0, 1, 0, 0]))
				st.set_weights(PackedFloat32Array([1.0 - w, w, 0, 0]))
				st.add_vertex(x)
		for i in N:
			for j in M:
				var k := i * (M + 1) + j
				var o: Array = [k, k + 1, k + M + 1, k + 1, k + M + 2, k + M + 1]
				if not forro:
					o.reverse()
				for q: int in o:
					st.add_index(q)
		st.generate_normals()
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		var mt: StandardMaterial3D = t._mat(cor.darkened(0.45) if forro else cor)
		if forro:
			mt.next_pass = null
		mt.cull_mode = BaseMaterial3D.CULL_DISABLED
		mi.material_override = mt
		sk.add_child(mi)
		mi.skin = sk.create_skin_from_rest_transforms()
		mi.skeleton = NodePath("..")


static func corpo(t: Node3D, p: Node3D, look: Dictionary, camisa: Color, calca: Color) -> void:
	var ouro := Color(1.0, 0.8, 0.2)
	var preto := Color(0.08, 0.08, 0.1)
	match str(look.get("roupa", "")):
		"macacao":
			t._ball(p, 0.1, calca, Vector3(0, 0.27, -0.075), Vector3(0.95, 1.15, 0.52))
			for s in [-1.0, 1.0]:
				t._limb(p, Vector3(0.07 * s, 0.34, -0.108), Vector3(0.085 * s, 0.47, -0.02), 0.014, calca)
				t._limb(p, Vector3(0.085 * s, 0.47, 0.0), Vector3(0.05 * s, 0.15, 0.135), 0.014, calca)
				t._ball(p, 0.013, ouro, Vector3(0.07 * s, 0.345, -0.122), Vector3.ONE, false)
		"saia":
			_tap(t, p, 0.15, 0.225, 0.17, calca, Vector3(0, 0.06, 0), Vector3.ZERO, Vector3(1, 1, 0.92))
		"terno", "farda" when not t._de_traje:
			_plate(t, p, PackedVector2Array([Vector2(-0.055, 0.1), Vector2(0.055, 0.1), Vector2(0, -0.13)]), 0.012, Color(0.96, 0.96, 0.96), Vector3(0, 0.37, -0.122), Vector3(16, 0, 0))
			if str(look.get("pescoco", "")) == "":
				_gravata(t, p, Color(0.75, 0.1, 0.14), 0.75)
	var raiz := p
	p = Node3D.new()
	raiz.add_child(p)
	_tinta_depois(t, p, "cor_pescoco")
	match str(look.get("pescoco", "")):
		"borboleta":
			for s in [-1.0, 1.0]:
				var wing: MeshInstance3D = t._cone(p, 0.044, 0.076, Color(0.85, 0.15, 0.2), Vector3(0.038 * s, 0.455, -0.118), Vector3(0, 0, 90 * s))
				wing.scale = Vector3(1, 1, 0.45)
			t._ball(p, 0.017, Color(0.6, 0.08, 0.13), Vector3(0, 0.455, -0.128))
		"gravata":
			_gravata(t, p, Color(0.15, 0.3, 0.75), 1.0)
		"cachecol":
			var c := Color(0.85, 0.2, 0.2)
			_torus(t, p, 0.105, 0.036, c, Vector3(0, 0.485, -0.005), Vector3(6, 0, 0), Vector3(1.05, 1.2, 0.95))
			_box(t, p, Vector3(0.06, 0.2, 0.024), c, Vector3(0.06, 0.37, -0.135), Vector3(12, 0, 6))
			_box(t, p, Vector3(0.062, 0.03, 0.026), Color(0.97, 0.95, 0.9), Vector3(0.066, 0.3, -0.148), Vector3(12, 0, 6), false)
		"corrente", "medalha":
			for k in 13:
				var a := PI * (0.12 + 0.76 * k / 12.0)
				t._ball(p, 0.014 if kind_is(look, "corrente") else 0.009, ouro if kind_is(look, "corrente") else Color(0.15, 0.35, 0.85), Vector3(cos(a) * 0.1, 0.48 - sin(a) * 0.13, -0.045 - sin(a) * 0.09), Vector3.ONE, false)
			_tap(t, p, 0.045, 0.045, 0.014, ouro, Vector3(0, 0.325, -0.143), Vector3(80, 0, 0))
			if kind_is(look, "medalha"):
				_plate(t, p, _star(0.03), 0.008, Color(0.95, 0.55, 0.1), Vector3(0, 0.325, -0.152), Vector3(10, 0, 0))
		"fone":
			_firme(t, t._part(p, "acess_fone", {}, Vector3(0, 0.482, 0)))
		"lenco":
			_torus(t, p, 0.1, 0.022, Color(0.85, 0.15, 0.15), Vector3(0, 0.485, 0), Vector3(8, 0, 0))
			_plate(t, p, PackedVector2Array([Vector2(-0.095, 0.04), Vector2(0.095, 0.04), Vector2(0, -0.085)]), 0.012, Color(0.85, 0.15, 0.15), Vector3(0, 0.44, -0.122), Vector3(18, 0, 0), true)
			for k in 5:
				t._ball(p, 0.007, Color.WHITE, Vector3((k - 2) * 0.03, 0.45 - (k % 2) * 0.025, -0.134), Vector3.ONE, false)
		"havaiano":
			for k in 14:
				var a := TAU * k / 14.0
				t._ball(p, 0.03, [Color(1, 0.4, 0.6), Color(1, 0.8, 0.2), Color(0.95, 0.95, 0.95), Color(0.6, 0.4, 0.95)][k % 4], Vector3(cos(a) * 0.112, 0.44 - sin(a) * -0.05, sin(a) * 0.112 - 0.012), Vector3(1, 0.8, 1), k % 2 == 0)
		"guizo":
			_torus(t, p, 0.1, 0.013, Color(0.9, 0.15, 0.2), Vector3(0, 0.485, 0), Vector3(8, 0, 0))
			t._ball(p, 0.032, ouro, Vector3(0, 0.45, -0.125))
			_box(t, p, Vector3(0.036, 0.006, 0.01), preto, Vector3(0, 0.44, -0.154), Vector3.ZERO, false)
		"babador":
			t._ball(p, 0.1, Color(0.98, 0.98, 0.97), Vector3(0, 0.4, -0.085), Vector3(0.95, 1.05, 0.45))
			_plate(t, p, _heart(0.032), 0.01, Color(0.9, 0.2, 0.25), Vector3(0, 0.4, -0.134), Vector3(6, 0, 0))
	p = Node3D.new()
	raiz.add_child(p)
	_tinta_depois(t, p, "cor_costas")
	var b := Vector3(0, 0.3, 0.135)
	match peca(look, "costas"):
		"capa":
			if str(look.get("id", "")) == "loba":   # capuz abaixado, dobrado nas costas
				_capuz_baixo(t, p, Color(0.8, 0.05, 0.1))
				var fita := Color(0.76, 0.025, 0.055)
				var no := Vector3(0, 0.448, -0.119)
				t._ball(p, 0.011, fita.darkened(0.18), no, Vector3(1.0, 1.18, 0.72), false)
				for lado in [-1.0, 1.0]:
					var d := float(lado)
					var pontos := [Vector3(d*0.083,0.47,-0.04), Vector3(d*0.065,0.462,-0.081), Vector3(d*0.037,0.458,-0.108), no]
					for i in range(1, 17):
						var a := i * TAU / 16.0
						pontos.append(no + Vector3(d*0.023*(1-cos(a)), 0.012*sin(a)+0.006*(1-cos(a)), -0.002*sin(a)))
					pontos.append(no + Vector3(d*0.013,-0.026,-0.01))
					pontos.append(no + Vector3(d*0.027,-0.051,-0.025))
					for i in pontos.size()-1:
						var v: Vector3 = pontos[i+1] - pontos[i]
						var fio: Node3D = t._ball(p, 1.0, fita, pontos[i]+v*0.5, Vector3.ONE, false)
						fio.basis = Basis(Quaternion(Vector3.UP, v.normalized())) * Basis.from_scale(Vector3(0.004, v.length()*0.59+0.001, 0.003))
			else:
				for q in [-1.0, 1.0]:
					t._ball(p, 0.02, ouro, Vector3(0.07 * q, 0.475, -0.075), Vector3.ONE, false)
		"xale":   # broche de lua e a corrente que fecha o manto
			for q in [-1.0, 1.0]:
				t._ball(p, 0.02, ouro, Vector3(0.07 * q, 0.475, -0.075), Vector3.ONE, false)
			for q in range(-3, 4):
				t._ball(p, 0.0085, ouro, Vector3(0.02 * q, 0.452 + 0.0022 * q * q, -0.108 + 0.0024 * q * q), Vector3.ONE, false)
		"manto":   # gola de arminho deitada nos ombros e a corrente de ouro
			for q in 17:
				var a := lerpf(-2.3, 2.3, q / 16.0)
				t._ball(p, 0.042, Color(0.98, 0.97, 0.94), Vector3(sin(a) * 0.118, 0.452, cos(a) * 0.108), Vector3(1, 0.8, 1))
				if q % 2 == 0:
					t._ball(p, 0.009, preto, Vector3(sin(a) * 0.156, 0.455, cos(a) * 0.146), Vector3(0.8, 1.5, 0.8), false)
			for q in 9:
				var a := PI * (0.18 + 0.64 * q / 8.0)
				t._ball(p, 0.011, ouro, Vector3(cos(a) * 0.092, 0.435 - sin(a) * 0.045, -0.055 - sin(a) * 0.082), Vector3.ONE, false)
		"mochila", "cesto", "escudo":   # tools/blender_costas.py
			_firme(t, t._part(p, "acess_" + str(look.costas), {}, b))
			var al: Node3D = t._part(p, "acess_alcas" if str(look.costas) == "mochila" else "acess_alcas_couro", {}, b)
			if t.species() == "hippo":   # o peito dele é mais cheio que o dos outros
				al.scale = Vector3(1.1, 1.04, 1.24)
				al.position.z += 0.03
		"asas", "morcego":
			var anjo: bool = kind_is(look, "asas", "costas")
			for s in [-1.0, 1.0]:
				var w := Node3D.new()
				w.position = Vector3(0.05 * s, 0.36, 0.13)
				w.rotation.y = -0.5 * s
				var fixo := Node3D.new()   # a asa bate dentro dele, sem esticar com o corpo
				p.add_child(fixo)
				_firme(t, fixo, w.position)
				fixo.add_child(w)
				t.asas.append([w, s])
				if anjo:
					t._part(w, "acess_asas", {}, Vector3.ZERO).scale.x = s
				else:
					var pts := PackedVector2Array([Vector2(0, 0.02), Vector2(0.13 * s, 0.16), Vector2(0.32 * s, 0.1), Vector2(0.27 * s, -0.04), Vector2(0.21 * s, 0.0), Vector2(0.16 * s, -0.09), Vector2(0.1 * s, -0.02), Vector2(0.02 * s, -0.1)])
					_plate(t, w, pts, 0.012, Color(0.22, 0.12, 0.32), Vector3.ZERO, Vector3.ZERO, true)
		"jato":
			for s in [-1.0, 1.0]:
				_tap(t, p, 0.055, 0.055, 0.24, Color(0.72, 0.74, 0.78), b + Vector3(0.062 * s, 0.02, 0.05))
				t._ball(p, 0.055, Color(0.88, 0.15, 0.15), b + Vector3(0.062 * s, 0.14, 0.05))
				_tap(t, p, 0.03, 0.05, 0.05, preto, b + Vector3(0.062 * s, -0.12, 0.05))
				var f: MeshInstance3D = t._cone(p, 0.04, 0.12, Color(1.0, 0.55, 0.1), b + Vector3(0.062 * s, -0.2, 0.05), Vector3(180, 0, 0))
				var fm := f.material_override as StandardMaterial3D
				fm.emission_enabled = true
				fm.emission = Color(1.0, 0.4, 0.05)
				fm.next_pass = null
		"violao", "sax", "keytar":   # o mesmo instrumento que se toca, atravessado nas costas
			var v: Node3D = preload("res://scripts/instrumentos.gd").modelo(str(look.costas))
			p.add_child(v)
			v.transform = COSTAS_INSTR[str(look.costas)]
			_firme(t, v)
		"baloes":
			for k in 4:
				var end := Vector3([-0.16, 0.12, -0.02, 0.24][k], [1.12, 1.22, 1.4, 1.02][k], [0.22, 0.26, 0.2, 0.18][k])
				t._limb(p, b, end - Vector3(0, 0.11, 0), 0.003, Color(0.9, 0.9, 0.9))
				t._ball(p, 0.095, [Color(0.95, 0.2, 0.25), Color(0.25, 0.6, 1.0), Color(1, 0.8, 0.2), Color(0.4, 0.85, 0.35)][k], end, Vector3(1, 1.2, 1))
		"casco":
			t._part(p, "casco", {}, Vector3.ZERO)
		"peixe":
			t._ball(p, 0.1, Color(0.45, 0.65, 0.85), b + Vector3(0, 0, 0.06), Vector3(0.7, 1.7, 0.45))
			_plate(t, p, PackedVector2Array([Vector2(-0.09, -0.08), Vector2(0.09, -0.08), Vector2(0, 0.05)]), 0.014, Color(0.35, 0.55, 0.78), b + Vector3(0, -0.2, 0.06), Vector3.ZERO, true)
			for s in [-1.0, 1.0]:
				t._ball(p, 0.02, Color.WHITE, b + Vector3(0.045 * s, 0.1, 0.09), Vector3.ONE, false)
				t._ball(p, 0.01, preto, b + Vector3(0.05 * s, 0.1, 0.107), Vector3.ONE, false)
		"corda":
			var k := Node3D.new()
			k.position = b + Vector3(0, 0.0, 0.0)
			p.add_child(k)
			_tap(t, k, 0.014, 0.014, 0.14, ouro, Vector3(0, 0, 0.05), Vector3(90, 0, 0))
			for s in [-1.0, 1.0]:
				_torus(t, k, 0.045, 0.014, ouro, Vector3(0.05 * s, 0, 0.13), Vector3(90, 0, 0))
			t.girar_z.append(k)


## Peça dura (mochila, escudo, violão): o corpo largo estica a roupa, mas ela só cresce por igual, em volta do ponto que toca o corpo.
static func _firme(t: Node3D, n: Node3D, onde := Vector3.INF) -> void:
	var s := Vector3.ONE
	var q: Node = n.get_parent()
	while q != null and q != t and q is Node3D:
		s *= (q as Node3D).scale
		q = q.get_parent()
	var k := clampf(pow(absf(s.x * s.y * s.z), 1.0 / 3.0), 0.9, 1.22)
	var volta := Basis.from_scale(Vector3(k / s.x, k / s.y, k / s.z))
	if onde == Vector3.INF:
		n.basis = volta * n.basis
	else:   # caixa em volta de uma peça que se mexe: o ponto "onde" fica no lugar
		n.transform = Transform3D(volta, onde - volta * onde)


static func _tinta_depois(t: Node3D, n: Node3D, campo: String) -> void:
	if t.look.has(campo):
		t.pintar_depois.append([n, cor(str(t.look[campo]))])


static func kind_is(look: Dictionary, v: String, campo := "pescoco") -> bool:
	return str(look.get(campo, "")) == v


static func _gravata(t: Node3D, p: Node3D, c: Color, k: float) -> void:
	_plate(t, p, PackedVector2Array([Vector2(-0.02, 0.02), Vector2(0.02, 0.02), Vector2(0.013, -0.015), Vector2(0.036, -0.17), Vector2(0, -0.21), Vector2(-0.036, -0.17), Vector2(-0.013, -0.015)]) * Transform2D(0, Vector2.ONE * k, 0, Vector2.ZERO), 0.014, c, Vector3(0, 0.455, -0.133), Vector3(11, 0, 0), true)
