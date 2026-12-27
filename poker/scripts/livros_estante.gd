## Os livros de verdade na prateleira da altura dos olhos: lombada redonda com etiqueta e título.
## Mirou, o livro se adianta; F ou clique pega (livro.gd).
extends Node3D

const UITema := preload("res://scripts/ui/ui_theme.gd")
const PRAT := 1.152          # altura da prateleira livre (tools/blender_moveis_casa.py estante_titulos)
const FRENTE := 0.115
const LARGO := 1.165
const FUNDO := 0.19
const OURO := Color(0.86, 0.66, 0.3)
const CREME := Color(0.95, 0.89, 0.75)

var livros: Array = []       # {id, no, x, w, h, f (ficha), sai (0 a 1)}


func enche(fichas: Array) -> void:
	var w := minf(0.074, LARGO / maxf(1.0, fichas.size()))
	var x := -LARGO / 2
	var rng := RandomNumberGenerator.new()
	for f: Dictionary in fichas:
		rng.seed = hash(str(f.id))
		var h := rng.randf_range(0.255, 0.292)
		var n := MeshInstance3D.new()
		n.mesh = _livro(w - 0.0025, h, Color(str(f.cor)))
		n.position = Vector3(x + w / 2, PRAT, FRENTE)
		add_child(n)
		n.add_child(_titulo(str(f.titulo), w - 0.0025, h))
		livros.append({"id": str(f.id), "no": n, "x": x + w / 2, "w": w, "h": h, "f": f, "sai": 0.0})
		x += w


## Contorno da lombada (meia cana) mais o corpo do livro, cor no vértice: uma malha só por livro.
static func _livro(w: float, h: float, cor: Color) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	_cana(st, w, 0.0, h, 0.0, cor)
	_caixa(st, Vector3(-w / 2 + 0.003, 0.004, -FUNDO + 0.004), Vector3(w / 2 - 0.003, h - 0.005, -0.004), Color(0.93, 0.88, 0.76))
	_caixa(st, Vector3(-w / 2, 0, -FUNDO), Vector3(-w / 2 + 0.003, h, 0), cor.darkened(0.12))
	_caixa(st, Vector3(w / 2 - 0.003, 0, -FUNDO), Vector3(w / 2, h, 0), cor.darkened(0.12))
	for q in [0.045, 0.075, 0.925, 0.955]:   # filetes dourados
		_cana(st, w, h * q - 0.0015, h * q + 0.0015, 0.0012, OURO)
	_cana(st, w * 0.9, h * 0.115, h * 0.885, 0.0018, OURO)
	_cana(st, w * 0.86, h * 0.123, h * 0.877, 0.0026, CREME)   # a etiqueta
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.roughness = 0.7
	st.set_material(m)
	return st.commit()


const BOJO := 0.009
const GOMOS := 8


static func _cana(st: SurfaceTool, w: float, y0: float, y1: float, sobe: float, c: Color) -> void:
	for i in GOMOS:
		var p: Array = []
		for k in [i, i + 1]:
			var a := PI * float(k) / GOMOS
			p.append([Vector3(-cos(a) * w / 2, 0, sin(a) * BOJO + sobe), Vector3(-cos(a) * 0.45, 0, sin(a) + 0.3).normalized()])
		var q := [p[0], p[1]]
		_face(st, [q[0][0] + Vector3(0, y0, 0), q[0][0] + Vector3(0, y1, 0), q[1][0] + Vector3(0, y1, 0), q[1][0] + Vector3(0, y0, 0)], [q[0][1], q[0][1], q[1][1], q[1][1]], c)
		for y: float in [y0, y1]:   # tampas de cima e de baixo
			var s := Vector3.UP if y == y1 else Vector3.DOWN
			var t := [Vector3(0, y, 0), q[0][0] + Vector3(0, y, 0), q[1][0] + Vector3(0, y, 0)]
			if y == y1:
				t = [t[0], t[2], t[1]]
			for v in t:
				st.set_color(c)
				st.set_normal(s)
				st.add_vertex(v)


static func _face(st: SurfaceTool, p: Array, n: Array, c: Color) -> void:
	for i in [0, 1, 2, 0, 2, 3]:
		st.set_color(c)
		st.set_normal(n[i])
		st.add_vertex(p[i])


static func _caixa(st: SurfaceTool, a: Vector3, b: Vector3, c: Color) -> void:
	for e: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.FORWARD, Vector3.BACK]:
		var u := Vector3.UP if absf(e.y) < 0.5 else Vector3.BACK
		var v := e.cross(u)
		var m := (a + b) / 2
		var d := (b - a) / 2
		_face(st, [m + (e - u - v) * d, m + (e + u - v) * d, m + (e + u + v) * d, m + (e - u + v) * d], [e, e, e, e], c)


## O título deitado na etiqueta, em uma ou duas linhas: vale a que couber maior.
static func _titulo(t: String, w: float, h: float) -> Label3D:
	var l := Label3D.new()
	var fonte := UITema.title_font()
	var cabe := Vector2(h * 0.71, w * 0.74)
	var melhor := 0.0
	var opcoes := [t]
	for i in t.length():
		if t[i] == " ":
			opcoes.append(t.substr(0, i) + "\n" + t.substr(i + 1))
	for o: String in opcoes:
		var s := fonte.get_multiline_string_size(o, HORIZONTAL_ALIGNMENT_CENTER, -1, 64)
		var k := minf(cabe.x / s.x, cabe.y / s.y)
		if k > melhor:
			melhor = k
			l.text = o
	l.auto_translate_mode = Node.AUTO_TRANSLATE_MODE_DISABLED
	l.font = fonte
	l.font_size = 64
	l.outline_size = 0
	l.pixel_size = minf(melhor, 0.00052)
	l.modulate = Color(0.2, 0.1, 0.07)
	l.shaded = true
	l.double_sided = false
	l.alpha_cut = Label3D.ALPHA_CUT_DISABLED
	l.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	l.position = Vector3(0, h / 2, BOJO + 0.0042)
	l.rotation.z = -PI / 2
	l.visibility_range_end = 9.0
	return l


## O que está na mira: {livro} (ou vazio dentro da estante), null se nem é a estante.
func mira(o: Vector3, d: Vector3, de: Vector3) -> Variant:
	var a := to_local(o)
	var v := to_local(o + d) - a
	if v.z > -0.01:
		return null
	var p := a + v * ((FRENTE - a.z) / v.z)
	if absf(p.x) > 0.65 or p.y < 0.0 or p.y > 1.9 or Vector2(de.x, de.z).distance_to(Vector2(to_global(p).x, to_global(p).z)) > 2.1:
		return null
	for l: Dictionary in livros:
		if absf(p.x - l.x) < l.w / 2 and p.y > PRAT - 0.03 and p.y < PRAT + l.h + 0.03:
			return l
	return {}


func anima(delta: float, olhado: String, fora: String) -> void:
	for l: Dictionary in livros:
		l.sai = move_toward(l.sai, 1.0 if l.id == olhado else 0.0, delta * 7.0)
		l.no.position.z = FRENTE + 0.045 * smoothstep(0.0, 1.0, l.sai)
		l.no.visible = l.id != fora
