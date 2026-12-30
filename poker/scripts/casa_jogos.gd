## A Praça da Sorte (ao norte do cassino): redonda, com o chafariz no meio e uma casinha para cada jogo em volta, de entrada larga e sem porta.
## Também o depósito, o quintal do lado de fora com a pista de dança, e os cantos de conversa do salão.
## Quem monta é o casa.gd; as medidas das salas e das portas estão nas tabelas dele. Fachadas: tools/blender_vegas.py.
extends Node3D

const Mat := preload("res://scripts/materiais.gd")
const Luz := preload("res://scripts/luz.gd")
const JOGOS := ["poker", "domino", "blackjack", "roulette", "cartada", "sinuca", "donos", "pavio", "arena"]
const PORAO := Vector3(21, -3.2, -21.7)   # o meio do porão, no chão
## Cada casinha: [ângulo em volta do chafariz (0 = a entrada, que vem do salão), chão, metros, papel de parede, cor de fora, cor do neon]
const CASINHAS := {
	"domino": [-46.0, "pedras", 2.4, "papel_creme", Color(0.93, 0.82, 0.57), Color(1, 0.8, 0.45)],
	"sinuca": [-110.0, "tabuas", 2.0, "papel_oliva", Color(0.42, 0.15, 0.09), Color(0.65, 0.95, 0.4)],
	"poker": [-145.0, "carpete", 1.6, "papel_vinho", Color(0.3, 0.04, 0.06), Color(1, 0.45, 0.35)],
	"roulette": [145.0, "tabuas_claras", 2.4, "papel_petroleo", Color(0.03, 0.24, 0.24), Color(0.4, 0.95, 0.85)],
	"blackjack": [110.0, "tabuas", 2.4, "papel_noite", Color(0.6, 0.46, 0.27), Color(0.4, 0.6, 1)],
	"donos": [180.0, "tabuas_claras", 2.2, "papel_creme", Color(0.1, 0.42, 0.24), Color(0.4, 1, 0.55)],
	"cartada": [46.0, "xadrez", 1.6, "papel_mostarda", Color(0.75, 0.06, 0.08), Color(0.85, 0.5, 1)]}
const CENTRO := Vector3(0, 0, -24.0)      # o chafariz
const RAIO := 10.9                # do chafariz até as fachadas
const LARG := 6.9
const FUNDO := 5.8
const ESC := 0.8415              # a fachada do Blender tem 8,2 m
const CRIPTA := Vector3(14.5, 0, -10.1)    # entrada do mata-mata, no canto escuro atrás do circo
const GOL := Vector3(-28.0, 0, -18.6)

var casa: Node3D
var _luz_pista: Array = []
var _globo: Node3D
var _focos: Array = []            # luminárias das mesas: só as perto fazem sombra
var _foco_t := 0.0
var _no_gol := {}
var _t := 0.0


## A água da fonte (na placa de vídeo) e a colisão de tudo: espelho d'água, borda, coluna e os dois pratos.
func _fonte(pai: Node3D, n: Node3D) -> void:
	var agua := ShaderMaterial.new()
	agua.shader = preload("res://shaders/agua_fonte.gdshader")
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		for i in m.mesh.get_surface_count():
			if str(m.mesh.surface_get_material(i).resource_name).begins_with("agua"):
				m.set_surface_override_material(i, agua)
	var cai := agua.duplicate() as ShaderMaterial
	cai.set_shader_parameter("queda", true)
	for q in [[0.86, 1.0, 1.31, 0.42], [0.485, 0.56, 1.81, 1.29]]:   # cortina: raio em cima, raio embaixo, de onde, até onde
		var c := CylinderMesh.new()
		c.top_radius = q[0]
		c.bottom_radius = q[1]
		c.height = q[2] - q[3]
		c.cap_top = false
		c.cap_bottom = false
		c.radial_segments = 40
		c.rings = 1
		var mi := _malha(n, c, cai, Vector3(0, (q[2] + q[3]) / 2.0, 0), 0.0)
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var e := n.scale
	for q in [[1.6, 0.0, 0.42], [0.42, 0.42, 0.6], [0.2, 0.6, 1.1], [0.5, 1.08, 1.2], [0.85, 1.2, 1.34], [0.14, 1.34, 1.66], [0.47, 1.66, 1.83], [0.12, 1.83, 2.22]]:   # raio, de baixo, até em cima
		var s := CylinderShape3D.new()
		s.radius = q[0] * e.x
		s.height = (q[2] - q[1]) * e.y
		casa.parede_fis(pai, Vector3.ONE, n.position + Vector3(0, (q[1] + q[2]) / 2.0 * e.y, 0)).get_child(0).shape = s
	for k in 20:   # a borda, em volta da água
		var a := k * TAU / 20.0
		casa.parede_fis(pai, Vector3(0.54 * e.x, 0.54 * e.y, 0.25 * e.x), n.position + Vector3(sin(a) * 1.53 * e.x, 0.27 * e.y, cos(a) * 1.53 * e.x), a)


## O lugar da casinha: origem no meio da entrada, +Z para o chafariz, a casa vai para -Z.
static func lugar(j: String) -> Transform3D:
	var a := deg_to_rad(CASINHAS[j][0])
	return Transform3D(Basis(Vector3.UP, a + PI), CENTRO + Vector3(sin(a), 0, cos(a)) * RAIO)


static func mesa(jogo: String) -> Vector3:
	return PORAO if jogo == "pavio" else CRIPTA + Vector3(0, 0, -0.5) if jogo == "arena" else lugar(jogo) * Vector3(0, 0, -3.2)


## Onde fica de pé quem chega naquele jogo: na entrada, olhando a mesa (o giro é o do giro()).
static func chegada(jogo: String) -> Vector3:
	return PORAO + Vector3(0, 0.05, 2.45) if jogo == "pavio" else CRIPTA + Vector3(0, 0.05, -3.0) if jogo == "arena" else lugar(jogo) * Vector3(0, 0.05, -0.75)


static func giro(jogo: String) -> float:
	return 0.0 if jogo == "pavio" else PI if jogo == "arena" else wrapf(deg_to_rad(CASINHAS[jogo][0]) + PI, -PI, PI)


func monta(c: Node3D) -> void:
	casa = c
	for q in [["jogos", Color(0.62, 0.56, 1.0), 0.5], ["quintal", Color(0.5, 0.6, 1.0), 0.36]]:   # noite: a luz vem dos postes, do neon e um pouco do céu
		var rq: Rect2 = casa.SALAS[q[0]][0]
		casa.ceu.sondas.append(Luz.sonda(casa.salas[q[0]], Vector3(rq.get_center().x, 6.0, rq.get_center().y), Vector3(rq.size.x, 13.0, rq.size.y), q[1], q[2]))
	_praca()
	for j in JOGOS:
		if CASINHAS.has(j):
			_casinha(j)
	_cripta()
	_porao()
	_quintal()
	_conversa()


func _placa(pai: Node3D, texto: String, em: Vector3, giro: float, c: Color, tam := 64) -> Label3D:
	var l := Label3D.new()
	l.text = texto
	l.font = preload("res://scripts/ui/ui_theme.gd").title_font()
	l.font_size = tam
	l.pixel_size = 0.0032
	l.modulate = c
	l.outline_size = 14
	l.outline_modulate = Color(c.r * 0.25, c.g * 0.2, c.b * 0.25)
	l.position = em
	l.rotation.y = giro
	pai.add_child(l)
	return l


## Placa de madeira na parede (a frente olha para o giro).
func _tabua(pai: Node3D, texto: String, em: Vector3, giro: float, letra := 0.1) -> Node3D:
	var p: Node3D = preload("res://scripts/plaquinha.gd").nova(texto, letra)
	p.position = em + Basis(Vector3.UP, giro).z * 0.012
	p.rotation.y = giro
	pai.add_child(p)
	return p


## Que chão é este (som dos passos), na praça e no quintal.
static func piso_em(p: Vector3) -> String:
	if p.x < -18.0:
		return "piso" if Rect2(PISTA.x - 2.6, PISTA.z - 2.2, 5.2, 4.4).has_point(Vector2(p.x, p.z)) else "grama"
	if Vector2(p.x - CENTRO.x, p.z - CENTRO.z).length() < RAIO + 0.7:
		return "pedra"
	for j in CASINHAS:
		var l: Vector3 = lugar(j).affine_inverse() * Vector3(p.x, 0, p.z)
		if absf(l.x) < LARG / 2.0 and l.z < 0.3 and l.z > -FUNDO:
			return {"pedras": "pedra", "carpete": "tapete", "xadrez": "piso"}.get(CASINHAS[j][1], "madeira")
	return "pedra" if absf(p.x) < 3.7 and p.z > -15.5 else "grama"


## A praça: mosaico redondo, chafariz com bancos em volta, palmeiras e postes entre as casinhas, a cidade acesa e o céu.
func _praca() -> void:
	var pai: Node3D = casa.salas["jogos"]
	var r: Rect2 = casa.SALAS["jogos"][0]
	var c := r.get_center()
	var ouro := Mat.brass(Color(0.8, 0.58, 0.22))
	var ped: Material = casa._papel("pedras", 2.4, 0.95)
	# caminhos: do salão, do quintal e do depósito até a praça
	casa.caixa(pai, Vector3(7.4, 0.02, 6.4), Vector3(0, 0, -12.0), ped)
	for q in [[Vector3(-18, 0, -18.2), Vector3(-9, 0, -21.1)], [Vector3(17, 0, -16.9), Vector3(9, 0, -20.6)]]:
		var v: Vector3 = q[1] - q[0]
		casa.caixa(pai, Vector3(2.2, 0.018, v.length() + 1.0), (q[0] + q[1]) / 2.0, ped).rotation.y = atan2(v.x, v.z)
	var mos := StandardMaterial3D.new()
	mos.albedo_texture = load("res://assets/casa/mosaico.png")
	mos.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	mos.roughness = 0.8
	mos.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	var disco := QuadMesh.new()
	disco.size = Vector2.ONE * (RAIO + 0.75) * 2.0
	_malha(pai, disco, mos, CENTRO + Vector3(0, 0.016, 0), 0.0).rotation.x = -PI / 2
	# chafariz
	var f := CENTRO
	_fonte(pai, casa._peca(pai, "vegas_chafariz", f, 0.0, 1.3))
	var agua: Material = casa._cor(Color(0.75, 0.93, 1.0, 0.55), 0.35, 0.1)
	var jato: GPUParticles3D = casa._gotas(140, 1.0, Vector3(0.03, 0, 0.03), Vector3.UP, 3.0, 3.8, Vector3(0, -8.5, 0), 0.024, agua, 16.0)
	jato.position = f + Vector3(0, 2.85, 0)
	pai.add_child(jato)
	casa._luzinha(pai, f + Vector3(0, 2.0, 0), Color(0.55, 0.85, 1), 1.2, 6.0)
	for k in 4:   # bancos em volta, de costas para a água; postes entre eles
		var a := PI / 4 + k * PI / 2
		var u := Vector3(sin(a), 0, cos(a))
		casa.movel("jogos", "casa_banco_praca", f + u * 3.1, a)
		for lx in [-0.38, 0.38]:
			casa.assento(f + u * 3.1 + Basis(Vector3.UP, a) * Vector3(lx, 0, 0), a, BANCO_H, {}, "casa_banco_praca")
	casa.programa("jogos", f + Vector3(2.9, 0, 0.3), f, "olhar")
	casa.programa("jogos", f + Vector3(-2.9, 0, -0.3), f, "olhar")
	for q in [[26.0, 12.2], [-26.0, 12.2], [65.0, 10.4], [-65.0, 10.4], [90.0, 10.8], [-90.0, 10.8], [127.5, 10.1], [-127.5, 10.1], [162.5, 10.1], [-162.5, 10.1]]:   # nos cantos entre as casinhas
		var a := deg_to_rad(q[0])
		var p: Vector3 = f + Vector3(sin(a), 0, cos(a)) * float(q[1])
		if absf(q[0]) in [26.0, 90.0, 162.5]:
			casa._peca(pai, "vegas_palmeira", p, a + PI, 1.1)
			casa.parede_fis(pai, Vector3(0.4, 4, 0.4), p + Vector3(0, 2, 0))
		else:
			casa._peca(pai, "casa_poste", p, 0.0, 1.15)
			casa.parede_fis(pai, Vector3(0.24, 2.8, 0.24), p + Vector3(0, 1.4, 0))
			casa.ceu.postes.append([casa._luzinha(pai, p + Vector3(0, 2.95, 0), Color(1, 0.78, 0.48), 3.2, 8.5), 3.2])
			casa.ceu.postes.append([Luz.halo(pai, p + Vector3(0, 2.75, 0), Color(1, 0.74, 0.4), 2.2), 1.0])
	var tij: Material = casa._papel("tijolo", 1.8)
	# paredes de fora, com as passagens
	_muro(pai, true, r.position.x + 0.1, [-18.95, -17.45], r.position.y, r.end.y, casa.PORTA_H, 3.4, tij, ouro)
	_muro(pai, true, r.end.x - 0.1, [-17.55, -16.25], r.position.y, r.end.y, casa.PORTA_H, 3.4, tij, ouro)
	_muro(pai, false, r.end.y - 0.12, [-1.7, 1.7], r.position.x, r.end.x, casa.ARCO_H, 4.2, tij, ouro)
	casa.caixa(pai, Vector3(r.size.x, 1.0, 0.25), Vector3(c.x, 0.5, r.position.y + 0.5), tij)
	casa.caixa(pai, Vector3(r.size.x, 0.08, 0.36), Vector3(c.x, 1.03, r.position.y + 0.5), ouro)
	casa.parede_fis(pai, Vector3(r.size.x, 8, 0.4), Vector3(c.x, 4, r.position.y + 0.5))
	# céu, com a cidade e os morros lá longe
	var ceu := ShaderMaterial.new()
	ceu.shader = preload("res://shaders/ceu.gdshader")
	preload("res://scripts/ceu.gd").longe(ceu, "cidade", 5.5)
	var alto := 11.0
	for q in [[r.size.x, Vector3(c.x, 0, r.position.y + 0.04), 0.0, 0.0], [r.size.x, Vector3(c.x, 0, r.end.y - 0.06), PI, 4.2],
			[r.size.y, Vector3(r.position.x + 0.06, 0, c.y), PI / 2, 3.4], [r.size.y, Vector3(r.end.x - 0.06, 0, c.y), -PI / 2, 3.4]]:
		var qm := QuadMesh.new()
		qm.size = Vector2(q[0], alto - q[3])
		_malha(pai, qm, ceu, q[1] + Vector3(0, q[3] + (alto - q[3]) / 2, 0), q[2])
	var teto := QuadMesh.new()
	teto.size = r.size
	_malha(pai, teto, ceu, Vector3(c.x, alto, c.y), 0.0).rotation.x = PI / 2
	_tabua(pai, "QUINTAL", Vector3(-17.74, 2.4, -18.2), PI / 2)
	_tabua(pai, "DEPÓSITO", Vector3(16.74, 2.4, -16.9), -PI / 2)
	_tabua(pai, "POR-CARIA", Vector3(0, 3.35, -9.08), PI, 0.24)
	if casa.lobby.has_node("Cenario"):
		var l := _tabua(casa.lobby, "PRAÇA DA SORTE", Vector3(0, 3.05, -8.6), 0.0, 0.14)
		l.reparent(casa.lobby.get_node("Cenario"))


## Muro com passagens. vaos = [início, fim, início, fim...] ao longo do muro.
func _muro(pai: Node3D, em_x: bool, plano: float, vaos: Array, de: float, ate: float, vao_h: float, h: float, m: Material, filete: Material) -> void:
	var pts: Array = [de] + vaos + [ate]
	for i in pts.size() - 1:
		var a: float = pts[i]
		var b: float = pts[i + 1]
		var y0 := vao_h if i % 2 == 1 else 0.0
		var t := Vector3(0.2, h - y0, b - a) if em_x else Vector3(b - a, h - y0, 0.2)
		var p := Vector3(plano, y0 + (h - y0) / 2, (a + b) / 2) if em_x else Vector3((a + b) / 2, y0 + (h - y0) / 2, plano)
		casa.caixa(pai, t, p, m, i % 2 == 0)
	var comp := ate - de
	casa.caixa(pai, Vector3(0.36, 0.1, comp) if em_x else Vector3(comp, 0.1, 0.36), Vector3(plano, h + 0.05, (de + ate) / 2) if em_x else Vector3((de + ate) / 2, h + 0.05, plano), filete)


## Canto escuro da praça: uma cripta com luz verde, lápides tortas e uma árvore seca. É por ela que se entra no mata-mata.
func _cripta() -> void:
	var pai: Node3D = casa.salas["jogos"]
	casa._peca(pai, "ala_cripta", CRIPTA, PI)
	for s in [-1.0, 1.0]:
		casa.parede_fis(pai, Vector3(0.95, 3.0, 0.8), CRIPTA + Vector3(s * 1.2, 1.5, 0))
	casa.parede_fis(pai, Vector3(1.6, 3.0, 0.2), CRIPTA + Vector3(0, 1.5, 0.3))
	casa._luzinha(pai, CRIPTA + Vector3(0, 1.3, -0.9), Color(0.3, 1, 0.45), 1.8, 5.5)
	var ped: Material = casa._papel("pedras", 2.4, 0.95)
	casa.caixa(pai, Vector3(1.5, 0.014, 5.6), CRIPTA + Vector3(0.2, 0, -3.2), ped).rotation.y = -0.05
	for q in [["arena_lapide_a", 2.1, -1.5, 0.2, 0.08], ["arena_lapide_b", -2.0, -0.9, -0.25, -0.1], ["arena_lapide_c", 2.0, -3.1, -0.1, 0.12], ["arena_lapide_a", -1.9, -2.4, 0.3, -0.06]]:
		var l: Node3D = casa._peca(pai, q[0], CRIPTA + Vector3(q[1], 0, q[2]), PI + q[3])
		l.rotation.z = q[4]
		casa.parede_fis(pai, Vector3(0.55, 0.9, 0.25), CRIPTA + Vector3(q[1], 0.45, q[2]))
	casa._peca(pai, "arena_abobora", CRIPTA + Vector3(1.55, 0, -0.85), 2.6)
	casa._peca(pai, "arena_abobora", CRIPTA + Vector3(-1.5, 0, -1.7), 3.5, 0.8)
	casa._peca(pai, "arena_arvore", CRIPTA + Vector3(-2.3, 0, -0.3), 1.0, 0.7)
	_tabua(pai, "MATA-MATA", CRIPTA + Vector3(0, 2.72, -0.47), PI, 0.13)
	casa.programa("jogos", CRIPTA + Vector3(0.4, 0, -2.6), CRIPTA, "olhar")


## Uma casinha: fachada do tema com a placa de neon na entrada, três paredes, teto e só o que combina com aquele jogo.
func _casinha(j: String) -> void:
	var c: Array = CASINHAS[j]
	var g := Node3D.new()
	g.name = "Casinha_" + j
	casa.salas["jogos"].add_child(g)
	g.transform = lugar(j)
	var n: Node3D = casa.lobby.get_node_or_null("Jogo_" + j)
	if n != null:   # a mesa foi montada pelo salão, já no lugar
		n.reparent(casa.salas["jogos"])
		var eixo := Transform3D(Basis.IDENTITY, mesa(j))   # a mesa e as cadeiras viram junto com a casinha
		var vira := eixo * Transform3D(g.transform.basis, Vector3.ZERO) * eixo.affine_inverse()
		n.transform = vira * n.transform
		for q in casa.lobby.seats:
			if q.table and Vector2(q.pos.x - mesa(j).x, q.pos.z - mesa(j).z).length() < 2.6:
				q.pos = vira * q.pos
				q.out = vira * q.out
				q.yaw += giro(j)
		for l in n.find_children("*", "SpotLight3D", true, false):
			_focos.append(l)
	var ouro := Mat.brass(Color(0.85, 0.62, 0.25))
	var h := 3.5
	var m := Vector3(0, 0, -3.2)
	casa._peca(g, "fachada_" + j, Vector3.ZERO).scale = Vector3(ESC, 1, 0.86)
	casa.caixa(g, Vector3(LARG - 0.1, 0.05, FUNDO), Vector3(0, 0, -FUNDO / 2), casa._papel(c[1], c[2], 0.55 if c[1] != "carpete" else 1.0))
	casa.caixa(g, Vector3(3.7, 0.062, 0.1), Vector3(0, 0, -0.02), ouro)
	var pm: Material = casa._papel(c[3], 1.6)
	var fora: Material = casa._cor(c[4], 0.0, 0.85)
	var lam := Mat.wood(Color(0.26, 0.12, 0.06))
	for s in [-1.0, 1.0]:
		casa.caixa(g, Vector3(0.1, h + 0.15, FUNDO - 0.26), Vector3(s * (LARG / 2 - 0.05), (h + 0.15) / 2, -FUNDO / 2 - 0.13), fora)
		casa.caixa(g, Vector3(0.1, h, FUNDO - 0.36), Vector3(s * (LARG / 2 - 0.15), h / 2, -FUNDO / 2 - 0.08), pm)   # acaba antes da parede de fora: no mesmo plano as duas tremiam
		casa.caixa(g, Vector3(0.04, 0.88, FUNDO - 0.3), Vector3(s * (LARG / 2 - 0.21), 0.46, -FUNDO / 2 - 0.13), lam)
		casa.caixa(g, Vector3(0.06, 0.05, FUNDO - 0.3), Vector3(s * (LARG / 2 - 0.22), 0.92, -FUNDO / 2 - 0.13), ouro)
		casa.parede_fis(g, Vector3(0.24, h, FUNDO), Vector3(s * (LARG / 2 - 0.12), h / 2, -FUNDO / 2))
		casa.parede_fis(g, Vector3(1.55, h, 0.4), Vector3(s * 2.64, h / 2, -0.1))
		if j in ["poker", "roulette", "blackjack", "cartada"]:   # colunas e mastros da entrada
			casa.parede_fis(g, Vector3(0.45, h, 0.5), Vector3(s * 2.09, h / 2, 0.3))
	casa.caixa(g, Vector3(LARG, h + 0.15, 0.1), Vector3(0, (h + 0.15) / 2, -FUNDO + 0.05), fora)
	casa.caixa(g, Vector3(LARG - 0.2, h, 0.1), Vector3(0, h / 2, -FUNDO + 0.15), pm)
	casa.caixa(g, Vector3(LARG - 0.3, 0.88, 0.04), Vector3(0, 0.46, -FUNDO + 0.21), lam)
	casa.caixa(g, Vector3(LARG - 0.3, 0.05, 0.06), Vector3(0, 0.92, -FUNDO + 0.22), ouro)
	casa.parede_fis(g, Vector3(LARG, h, 0.24), Vector3(0, h / 2, -FUNDO + 0.12))
	casa.caixa(g, Vector3(LARG - 0.08, 0.12, FUNDO - 0.08), Vector3(0, h + 0.07, -FUNDO / 2), casa._cor(Color(0.2, 0.12, 0.09))).layers = 1 << 18
	casa._luzinha(g, Vector3(0, 2.7, -4.6), Color(1, 0.84, 0.66), 1.6, 7.0)
	Luz.sonda(g, Vector3(0, h / 2, -FUNDO / 2 - 0.1), Vector3(LARG - 0.1, h + 0.1, FUNDO), (c[5] as Color).lerp(Color(1, 0.86, 0.72), 0.7), 0.5)
	# a placa de neon, pendurada na entrada
	for x in [-0.3, 0.3]:
		casa.caixa(g, Vector3(0.05, 0.06, 2.1), Vector3(x, 4.32, 0.3), ouro)
	casa._peca(g, "letreiro_" + j, Vector3(0, 4.3, 1.28), 0.0, 0.98)
	casa._luzinha(g, Vector3(0, 2.9, 1.9), c[5], 1.0, 5.0)
	casa.programa("jogos", g.transform * (m + Vector3(0, 0, 2.3)), g.transform * m, "olhar")
	casa.programa("jogos", g.transform * (m + Vector3(2.3, 0, 1.6)), g.transform * m, "olhar")
	match j:
		"poker":   # sala fina: duas poltronas para assistir e cordas de veludo do lado de fora
			_assistir(j, "poltrona", [Vector3(-2.7, 0, -5.0), Vector3(2.7, 0, -5.0)])
			for x in [-2.85, 2.85]:
				casa._peca(g, "ala_corda", Vector3(x, 0, 0.75), 0.0, 0.9)
				casa.parede_fis(g, Vector3(1.5, 0.9, 0.2), Vector3(x, 0.45, 0.75))
			_quadros(g, j, 0)
		"blackjack":   # tumba do faraó: estátuas guardando o fundo
			for x in [-2.8, 2.8]:
				casa._peca(g, "estatua", Vector3(x, 0, -5.25), 0.0, 0.8)
				casa.parede_fis(g, Vector3(0.6, 1.4, 0.6), Vector3(x, 0.7, -5.25))
			_assistir(j, "poltrona", [Vector3(-2.8, 0, -1.1), Vector3(2.8, 0, -1.1)])
		"roulette":   # templo: colunas nos cantos do fundo
			for x in [-2.8, 2.8]:
				casa._peca(g, "ala_coluna", Vector3(x, 0, -5.25), 0.0, h / 4.2)
				casa.parede_fis(g, Vector3(0.55, h, 0.55), Vector3(x, h / 2, -5.25))
			_assistir(j, "poltrona", [Vector3(-2.8, 0, -1.1), Vector3(2.8, 0, -1.1)])
			_quadros(g, j, 1)
		"domino":   # praça de cidade pequena: bancos, vasos e o varal de luz
			_assistir(j, "casa_banco_praca", [Vector3(-2.85, 0, -3.2), Vector3(2.85, 0, -3.2)])
			for x in [-2.85, 2.85]:
				casa._peca(g, "vaso_planta", Vector3(x, 0, -5.2), x)
				casa.parede_fis(g, Vector3(0.4, 1, 0.4), Vector3(x, 0.5, -5.2))
			_varal([Vector3(-3.15, 0.6, -0.5), Vector3(3.15, 0.6, -5.5), Vector3(3.15, 0.6, -0.5), Vector3(-3.15, 0.6, -5.5)], g)
		"sinuca":   # boteco: barris no fundo e banquetas na parede
			for x in [-2.8, -2.25, 2.8]:
				casa.movel("jogos", "casa_barril", g.transform * Vector3(x, 0, -5.25), x)
			_assistir(j, "banqueta", [Vector3(-0.9, 0, -5.255), Vector3(0.0, 0, -5.255), Vector3(0.9, 0, -5.255)])
		"donos":   # imobiliária: estante, vasos e poltronas
			for x in [-2.75, 2.75]:
				casa._peca(g, "vaso_planta", Vector3(x, 0, -5.2), x)
				casa.parede_fis(g, Vector3(0.4, 1, 0.4), Vector3(x, 0.5, -5.2))
			_assistir(j, "poltrona", [Vector3(-2.8, 0, -1.1), Vector3(2.8, 0, -1.1)])
			_quadros(g, j, 2)
		"cartada":   # circo: bandeirinhas de um lado ao outro
			for z in [-0.9, -3.0, -5.1]:
				_bandeirinhas(Vector3(-3.2, 3.3, z), Vector3(3.2, 3.3, z), g)
			_assistir(j, "casa_banco_praca", [Vector3(-2.85, 0, -3.2), Vector3(2.85, 0, -3.2)])


## Lugares para quem só quer assistir, virados para a mesa (posições dentro da casinha).
func _assistir(j: String, nome: String, onde: Array) -> void:
	var t := lugar(j)
	for q: Vector3 in onde:
		var p := t * q
		var o := mesa(j) - p
		var a := atan2(o.x, o.z)
		var e := 1.0 if nome == "casa_banco_praca" else 0.8
		casa.movel("jogos", nome, p, a, e)
		if nome == "casa_banco_praca":
			for lx in [-0.38, 0.38]:
				casa.assento(p + Basis(Vector3.UP, a) * Vector3(lx, 0, 0), a, BANCO_H, {}, "casa_banco_praca")
		else:
			casa.lobby._seat(p / 0.8, a, Vector3(0, 0, Medidas.FRENTE.get(nome, 0.0) / 0.8), false, "poltrona" if nome == "poltrona" else "banqueta")


func _quadros(g: Node3D, j: String, k: int) -> void:
	for l in [-1.5, 1.5]:
		var p := g.transform * Vector3(l, 1.9, -FUNDO + 0.22)
		casa._quadro("jogos", (k + int(l > 0.0) * 2) % 4, p, giro(j), 1.0)


## Fio de bandeirinhas de festa entre dois pontos.
func _bandeirinhas(a: Vector3, b: Vector3, pai: Node3D) -> void:
	var tri := PrismMesh.new()
	tri.size = Vector3(0.24, 0.3, 0.012)
	var n := int(a.distance_to(b) / 0.32)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = tri
	mm.instance_count = n
	var cores := [Color(0.95, 0.2, 0.3), Color(1, 0.78, 0.15), Color(0.2, 0.7, 1), Color(0.3, 0.85, 0.4)]
	var antes := a
	for k in n + 1:
		var f := float(k) / n
		var p := a.lerp(b, f) - Vector3(0, sin(f * PI) * 0.4, 0)
		if k < n:
			var q := a.lerp(b, (k + 0.5) / n) - Vector3(0, sin((k + 0.5) / n * PI) * 0.4, 0)
			mm.set_instance_transform(k, Transform3D(Basis(Vector3.RIGHT, PI), q - Vector3(0, 0.16, 0)))
			mm.set_instance_color(k, cores[k % 4])
		if k > 0:
			var fio: MeshInstance3D = casa.caixa(pai, Vector3(0.01, 0.01, antes.distance_to(p)), (antes + p) / 2, casa._cor(Color(0.9, 0.88, 0.8)))
			fio.look_at_from_position(pai.to_global(fio.position), pai.to_global(p))
			fio.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		antes = p
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.roughness = 0.9
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(mi)


# ---------------------------------------------------------------- depósito, alçapão e porão

## O Pavio Curto fica no porão: pela porta do salão de jogos se chega num depósito velho, e no chão dele há um alçapão.
func _porao() -> void:
	var dep: Node3D = casa.salas["deposito"]
	var sala: Node3D = casa.salas["pavio"]
	var mesa_no: Node3D = casa.lobby.get_node_or_null("Jogo_pavio")
	if mesa_no != null:
		mesa_no.reparent(sala)
	var p: Node3D = preload("res://scripts/pavio/porao.gd").new()
	p.no_salao = true
	p.casa = casa
	p.position = PORAO
	sala.add_child(p)
	casa.programa("pavio", PORAO + Vector3(0, 0, 2.5), PORAO, "olhar")
	casa.programa("pavio", PORAO + Vector3(-2.4, 0, 0.6), PORAO, "olhar")
	# a tralha do depósito; a pilha atrás do alçapão tapa o vão por cima da escada
	casa.movel("deposito", "porao_caixotes", Vector3(20.65, 0, -17.0), 0.0, 1.0, false)
	casa.movel("deposito", "casa_caixote", Vector3(21.55, 0.0, -16.75), 0.3, 1.0, false)
	casa.parede_fis(dep, Vector3(1.9, 1.6, 1.25), Vector3(21, 0.8, -16.95))
	casa.movel("deposito", "porao_barris", Vector3(17.9, 0, -13.9), 0.6)
	casa.movel("deposito", "casa_barril", Vector3(23.4, 0, -17.1), 0.4)
	casa.movel("deposito", "casa_barril", Vector3(22.75, 0, -17.25), 1.4)
	casa.movel("deposito", "casa_caixote", Vector3(23.45, 0, -16.2), 0.2)
	casa.movel("deposito", "casa_estante_livros", Vector3(23.58, 0, -14.2), -PI / 2, 1.1)
	casa.movel("deposito", "poltrona", Vector3(22.9, 0, -9.9), -2.4, 0.8)
	casa.lobby._seat(Vector3(22.9, 0, -9.9) / 0.8, -2.4, Vector3(0, 0, Medidas.FRENTE.poltrona / 0.8), false, "poltrona")
	_placa(dep, "NÃO DESÇA SOZINHO", Vector3(17.14, 1.72, -15.3), PI / 2, Color(0.86, 0.82, 0.74), 40)
	_tabua(dep, "SAÍDA", Vector3(17.14, 2.35, -16.9), PI / 2, 0.07)
	casa.movel("deposito", "porao_caixotes", Vector3(19.4, 0, -9.7), 0.2)
	casa.movel("deposito", "casa_barril", Vector3(20.9, 0, -9.4), 1.0)
	casa.programa("deposito", Vector3(21, 0, -13.0), Vector3(21, 0, -15.0), "olhar")


# ---------------------------------------------------------------- quintal

func _quintal() -> void:
	var s := "quintal"
	var pai: Node3D = casa.salas[s]
	var r: Rect2 = casa.SALAS[s][0]
	var c := r.get_center()
	var gr: AudioStreamPlayer3D = casa._laco(pai, "grilos", Vector3(c.x, 1.0, c.y), -23.0)   # grilos no quintal inteiro
	gr.unit_size = 9.0
	gr.max_distance = 22.0
	gr.play()
	var ceu := ShaderMaterial.new()
	ceu.shader = preload("res://shaders/ceu.gdshader")
	preload("res://scripts/ceu.gd").longe(ceu, "cidade")
	var alto := 9.0
	for q in [[Vector2(r.size.x, alto), Vector3(c.x, alto / 2, r.position.y), 0.0], [Vector2(r.size.x, alto), Vector3(c.x, alto / 2, r.end.y), PI],
			[Vector2(r.size.y, alto), Vector3(r.position.x, alto / 2, c.y), PI / 2], [Vector2(r.size.y, alto - 3.3), Vector3(r.end.x - 0.05, 3.3 + (alto - 3.3) / 2, c.y), -PI / 2]]:
		var qm := QuadMesh.new()
		qm.size = q[0]
		_malha(pai, qm, ceu, q[1], q[2])
	var teto := QuadMesh.new()
	teto.size = r.size
	_malha(pai, teto, ceu, Vector3(c.x, alto, c.y), 0.0).rotation.x = PI / 2
	# a casa vista de fora: parede de tijolo, beiral e a porta
	var tij: Material = casa._papel("tijolo", 1.8)
	var xp := r.end.x - 0.1
	for t in [[r.position.y, -18.95, 0.0], [-18.95, -17.45, casa.PORTA_H], [-17.45, r.end.y, 0.0]]:
		var comp: float = t[1] - t[0]
		casa.caixa(pai, Vector3(0.2, 3.2 - t[2], comp), Vector3(xp, t[2] + (3.2 - t[2]) / 2, (t[0] + t[1]) / 2), tij, t[2] == 0.0)
	casa.caixa(pai, Vector3(0.9, 0.12, r.size.y), Vector3(xp - 0.3, 3.24, c.y), Mat.wood(Color(0.3, 0.16, 0.09)))
	for z in [-11.0, -4.0]:
		casa._janela(s, Vector3(xp - 0.1, 1.6, z), -PI / 2, true)
	_tabua(pai, "POR-CARIA", Vector3(xp - 0.14, 2.6, -18.2), -PI / 2, 0.16)
	casa._luzinha(pai, Vector3(xp - 0.8, 2.6, -18.2), Color(1, 0.8, 0.5), 1.4, 5.0)
	# cerca em volta e parede invisível alta
	for k in 10:
		casa._peca(pai, "casa_cerca", Vector3(r.position.x + 1.0 + k * 2.0, 0, r.position.y + 0.25), 0.0)
		casa._peca(pai, "casa_cerca", Vector3(r.position.x + 1.0 + k * 2.0, 0, r.end.y - 0.25), PI)
	for k in 11:
		casa._peca(pai, "casa_cerca", Vector3(r.position.x + 0.25, 0, r.position.y + 1.0 + k * 2.0), PI / 2)
	casa.parede_fis(pai, Vector3(r.size.x, alto, 0.3), Vector3(c.x, alto / 2, r.position.y + 0.2))
	casa.parede_fis(pai, Vector3(r.size.x, alto, 0.3), Vector3(c.x, alto / 2, r.end.y - 0.2))
	casa.parede_fis(pai, Vector3(0.3, alto, r.size.y), Vector3(r.position.x + 0.2, alto / 2, c.y))
	# caminho de pedra: da porta até a fogueira e os lados
	var ped: Material = casa._papel("pedras", 2.0, 0.95)
	var fog := Vector3(-27.5, 0, -8.0)
	casa.caixa(pai, Vector3(5.0, 0.03, 1.5), Vector3(-20.5, 0.0, -18.2), ped)
	casa.caixa(pai, Vector3(2.4, 0.024, 1.4), Vector3(-23.6, 0.0, -10.0), ped)
	var disco := CylinderMesh.new()
	disco.top_radius = 3.1
	disco.bottom_radius = 3.1
	disco.height = 0.03
	_malha(pai, disco, ped, fog + Vector3(0, 0.002, 0), 0.0)
	casa.caixa(pai, Vector3(1.4, 0.026, 9.0), Vector3(-22.4, 0.0, -13.7), ped)
	# fogueira com troncos em volta
	casa.movel(s, "casa_fogueira", fog)
	casa.fogueira = fog
	casa._fogo(s, fog + Vector3(0, 0.06, 0), 0.34, 2.2)
	casa._fogos[-1][1].omni_range = 6.5
	for k in 4:
		var a := PI / 4 + k * PI / 2
		var p := fog + Vector3(cos(a), 0, sin(a)) * 1.75
		var g := atan2(-cos(a), -sin(a))
		casa.movel(s, "casa_tronco_banco", p, g)
		for lx in [-0.38, 0.38]:
			casa.assento(p + Basis(Vector3.UP, g) * Vector3(lx, 0, 0), g, BANCO_H, {}, "casa_tronco_banco")
	casa.programa(s, fog + Vector3(0, 0, 1.3), fog, "fogo")
	casa.programa(s, fog + Vector3(1.3, 0, 0), fog, "fogo")
	# churrasco e mesa de piquenique
	casa.movel(s, "casa_churrasqueira", Vector3(-21.0, 0, -16.8), PI, 1.15)
	casa.programa(s, Vector3(-21.0, 0, -15.9), Vector3(-21.0, 0, -16.8), "churrasco")
	var brasa: Node3D = casa._luzinha(pai, Vector3(-21.0, 1.0, -16.8), Color(1, 0.45, 0.15), 0.7, 1.8)
	brasa.add_child(casa._gotas(6, 2.2, Vector3(0.12, 0, 0.12), Vector3.UP, 0.15, 0.3, Vector3(0, 0.1, 0), 0.05, casa._cor(Color(1, 1, 1, 0.12), 0.0, 1.0), 12.0, true))
	var mp := Vector3(-24.2, 0, -16.6)
	casa.movel(s, "casa_mesa_piquenique", mp, 0.0)
	for q in [[-0.4, 1.0], [0.4, 1.0], [-0.4, -1.0], [0.4, -1.0]]:
		var g := PI if q[1] > 0.0 else 0.0
		casa.assento(mp + Vector3(q[0] * 0.85, 0, q[1] * 0.55), g, BANCO_H, {}, "casa_mesa_piquenique")
		casa.lobby.seats[-1].out = mp + Vector3(q[0], 0.05, q[1] * 1.25)
	# gol com bola
	casa._peca(pai, "casa_gol", GOL, 0.0)
	for x in [-1.3, 1.3]:
		casa.parede_fis(pai, Vector3(0.1, 1.5, 0.1), GOL + Vector3(x, 0.75, 0))
	casa.parede_fis(pai, Vector3(2.7, 1.5, 0.1), GOL + Vector3(0, 0.75, -0.7))
	casa.parede_fis(pai, Vector3(2.7, 0.08, 0.1), GOL + Vector3(0, 1.5, 0))
	casa.programa(s, GOL + Vector3(0, 0, 0.6), GOL + Vector3(0, 0, 5), "goleiro")
	# descanso: espreguiçadeiras e guarda-sol
	for x in [-34.6, -32.6]:
		casa.movel(s, "casa_espreguicadeira", Vector3(x, 0, -14.0), 0.0)
		casa.assento(Vector3(x, 0, -14.0), 0.0, BANCO_H, {}, "casa_espreguicadeira")
		casa.lobby.seats[-1].out = Vector3(x, 0.05, -12.7)
	casa._peca(pai, "casa_guarda_sol", Vector3(-33.6, 0, -14.5))
	casa.parede_fis(pai, Vector3(0.2, 2, 0.2), Vector3(-33.6, 1, -14.5))
	# balanço
	var bal := Vector3(-34.0, 0, -5.5)
	var arma: Node3D = casa._peca(pai, "casa_balanco", bal, PI / 2)
	var embalo := preload("res://scripts/balancos.gd").new()
	casa.balancos = embalo
	pai.add_child(embalo)
	for z in [-1.15, 1.15]:
		for x in [-0.7, 0.7]:
			casa.parede_fis(pai, Vector3(0.12, 1.2, 0.12), bal + Vector3(x, 0.6, z))
	for z in [-0.5, 0.5]:
		casa.assento(bal + Vector3(0, 0, z), PI / 2, 0.44, {}, "casa_balanco")
		for q in 2:
			var no := arma.find_child("Assento%d" % q, true, false) as Node3D
			if absf((arma.transform * no.transform).origin.z - (bal.z + z)) < 0.1:
				embalo.poe(casa.lobby, casa.lobby.seats[-1], no, bal + Vector3(0, 2.08, z))
	# bancos, postes, árvores e arbustos
	for q in [[Vector3(-22.0, 0, -5.2), PI], [Vector3(-26.5, 0, 0.6), PI], [Vector3(-36.6, 0, -9.6), PI / 2]]:
		casa.movel(s, "casa_banco_praca", q[0], q[1])
		for lx in [-0.38, 0.38]:
			casa.assento(q[0] + Basis(Vector3.UP, q[1]) * Vector3(lx, 0, 0), q[1], BANCO_H, {}, "casa_banco_praca")
	var postes: Array = [Vector3(-23.0, 0, -8.6), Vector3(-31.5, 0, -10.5), Vector3(-25.8, 0, -2.4), Vector3(-26.2, 0, -14.2)]
	for p in postes:
		casa._peca(pai, "casa_poste", p, 0.0, 1.1)
		casa.parede_fis(pai, Vector3(0.24, 2.6, 0.24), p + Vector3(0, 1.3, 0))
		casa.ceu.postes.append([casa._luzinha(pai, p + Vector3(0, 2.85, 0), Color(1, 0.78, 0.48), 3.2, 8.0), 3.2])
		casa.ceu.postes.append([Luz.halo(pai, p + Vector3(0, 2.65, 0), Color(1, 0.74, 0.4), 2.2), 1.0])
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for p in [Vector3(-36.0, 0, -18.0), Vector3(-19.6, 0, 0.2), Vector3(-36.2, 0, 0.0), Vector3(-30.5, 0, -0.6), Vector3(-32.8, 0, -18.4), Vector3(-19.4, 0, -13.2)]:
		casa._peca(pai, "casa_arvore", p, rng.randf() * TAU, rng.randf_range(1.05, 1.4))
		casa.parede_fis(pai, Vector3(0.45, 3, 0.45), p + Vector3(0, 1.5, 0))
	for q in [[-18.55, -7.6, PI / 2], [-18.55, -12.4, PI / 2], [-18.55, -2.0, PI / 2], [-28.5, 1.35, 0.0], [-23.5, 1.35, 0.0], [-34.0, 1.35, 0.0], [-37.35, -12.5, PI / 2], [-37.35, -3.0, PI / 2], [-30.8, -19.35, 0.0], [-25.4, -19.35, 0.0]]:
		casa._peca(pai, "casa_arbusto", Vector3(q[0], 0, q[1]), q[2], rng.randf_range(0.9, 1.25))
	_varal([postes[0], postes[2], postes[1], postes[3], postes[0]], pai)
	for p in [Vector3(-33, 1.0, -2), Vector3(-22, 1.0, -1), Vector3(-34, 1.0, -16)]:   # vaga-lumes
		var v: GPUParticles3D = casa._gotas(9, 5.0, Vector3(3, 0.7, 2), Vector3.UP, 0.05, 0.2, Vector3.ZERO, 0.014, casa._cor(Color(0.75, 1, 0.3), 4.0), 180.0)
		v.position = p
		pai.add_child(v)


func _malha(pai: Node3D, me: Mesh, m: Material, em: Vector3, giro: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = me
	mi.material_override = m
	mi.position = em
	mi.rotation.y = giro
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(mi)
	return mi


## Varal de luzinhas de festa, com barriga, de poste em poste.
func _varal(postes: Array, pai: Node3D) -> void:
	var em: Array = []
	for i in postes.size() - 1:
		var a: Vector3 = postes[i] + Vector3(0, 2.7, 0)
		var b: Vector3 = postes[i + 1] + Vector3(0, 2.7, 0)
		var n := int(a.distance_to(b) / 0.55)
		var antes := a
		for k in range(1, 9):   # o fio
			var f := k / 8.0
			var q := a.lerp(b, f) - Vector3(0, sin(f * PI) * 0.55 - 0.05, 0)
			var fio: MeshInstance3D = casa.caixa(pai, Vector3(0.012, 0.012, antes.distance_to(q)), (antes + q) / 2, casa._cor(Color(0.05, 0.05, 0.06)))
			fio.look_at_from_position(pai.to_global(fio.position), pai.to_global(q))
			fio.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			antes = q
		for k in range(1, n):
			var f := float(k) / n
			em.append(a.lerp(b, f) - Vector3(0, sin(f * PI) * 0.55, 0))
	var bola := SphereMesh.new()
	bola.radius = 0.04
	bola.height = 0.09
	bola.radial_segments = 8
	bola.rings = 4
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.use_colors = true
	mm.mesh = bola
	mm.instance_count = em.size()
	var cores := [Color(1, 0.75, 0.3), Color(1, 0.35, 0.3), Color(0.4, 0.8, 1), Color(0.5, 1, 0.45)]
	for i in em.size():
		mm.set_instance_transform(i, Transform3D(Basis.IDENTITY, em[i]))
		mm.set_instance_color(i, cores[i % 4])
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.vertex_color_use_as_albedo = true
	m.albedo_color = Color(1.5, 1.5, 1.5)
	casa.ceu.ao_mudar.append(func(p: Dictionary): m.albedo_color = Color.WHITE * lerpf(0.75, 1.5, p.noite))   # de dia, lâmpada apagada
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(mi)


# ---------------------------------------------------------------- pista de dança (no quintal) e cantos de conversa (no salão)

const Medidas := preload("res://scripts/medidas.gd")
const BANCO_H := 0.262   # altura do assento do banco da praça, na medida dos bonecos
const PISTA := Vector3(-22.5, 0, -1.9)

func _pista() -> void:
	var pai: Node3D = casa.salas["quintal"]
	var q := PlaneMesh.new()
	q.size = Vector2(4.8, 4.0)
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/pista.gdshader")
	_malha(pai, q, m, PISTA + Vector3(0, 0.03, 0), 0.0)
	var ouro := Mat.brass(Color(0.85, 0.62, 0.25))
	for z in [-2.05, 2.05]:
		casa.caixa(pai, Vector3(5.0, 0.03, 0.1), PISTA + Vector3(0, 0.012, z), ouro)
	for x in [-2.45, 2.45]:
		casa.caixa(pai, Vector3(0.1, 0.03, 4.2), PISTA + Vector3(x, 0.012, 0), ouro)
	var ferro: Material = casa._cor(Color(0.08, 0.08, 0.1), 0.0, 0.4)   # trave que segura o globo
	for x in [-2.55, 2.55]:
		casa.caixa(pai, Vector3(0.1, 3.2, 0.1), PISTA + Vector3(x, 1.6, 0), ferro, true)
	casa.caixa(pai, Vector3(5.2, 0.1, 0.1), PISTA + Vector3(0, 3.2, 0), ferro)
	_globo = Node3D.new()
	_globo.position = PISTA + Vector3(0, 2.55, 0)
	pai.add_child(_globo)
	var b := SphereMesh.new()
	b.radius = 0.24
	b.height = 0.48
	b.radial_segments = 18
	b.rings = 10
	var esp := StandardMaterial3D.new()
	esp.albedo_color = Color(0.9, 0.92, 1)
	esp.metallic = 1.0
	esp.roughness = 0.12
	_malha(_globo, b, esp, Vector3.ZERO, 0.0)
	var brilho := MultiMesh.new()   # espelhinhos
	brilho.transform_format = MultiMesh.TRANSFORM_3D
	var pl := BoxMesh.new()
	pl.size = Vector3(0.036, 0.036, 0.012)
	brilho.mesh = pl
	brilho.instance_count = 160
	for i in 160:   # espalhados por igual na esfera
		var y := 1.0 - 2.0 * (i + 0.5) / 160.0
		var a := i * 2.39996
		var d := Vector3(cos(a) * sqrt(1 - y * y), y, sin(a) * sqrt(1 - y * y))
		brilho.set_instance_transform(i, Transform3D(Basis.looking_at(d, Vector3.RIGHT if absf(y) > 0.95 else Vector3.UP), d * 0.242))
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = brilho
	mi.material_override = casa._cor(Color(0.85, 0.9, 1), 0.7, 0.1)
	_globo.add_child(mi)
	casa.caixa(_globo, Vector3(0.015, 0.6, 0.015), Vector3(0, 0.5, 0), ouro)
	for k in 2:
		_luz_pista.append(casa._luzinha(pai, PISTA + Vector3(0, 1.9, 0), Color.WHITE, 1.3, 4.2))
	for p in [Vector3(-1.3, 0, -0.9), Vector3(1.3, 0, -0.9), Vector3(-1.2, 0, 1.0), Vector3(1.2, 0, 1.0), Vector3.ZERO]:
		casa.programa("quintal", PISTA + p, PISTA + Vector3(0, 0, -6), "danca")


var rodas: Array = []           # os centros, para os garçons


## Cantos de conversa do salão: tapete, mesinha e poltronas em roda, com o caminho do meio livre até a praça.
func _conversa() -> void:
	var cen: Node3D = casa.lobby.get_node("Cenario")
	var pai := Node3D.new()
	cen.add_child(pai)
	pai.scale = Vector3.ONE / cen.scale.x
	# passadeira vermelha da entrada até a praça
	casa.caixa(pai, Vector3(2.3, 0.02, 12.6), Vector3(0, 0.004, -2.2), casa._cor(Color(0.45, 0.04, 0.06), 0.0, 0.95))
	for x in [-1.08, 1.08]:
		casa.caixa(pai, Vector3(0.07, 0.024, 12.6), Vector3(x, 0.004, -2.2), Mat.brass(Color(0.85, 0.62, 0.25)))
	# rodas de poltronas e mesas do restaurante: [centro, quantas, giro]
	for d in [[Vector3(-4.9, 0, -5.3), 4, PI / 4], [Vector3(4.9, 0, -5.3), 4, PI / 4], [Vector3(-5.0, 0, 0.2), 4, PI / 4], [Vector3(4.9, 0, 0.2), 3, 0.0],
			[Vector3(-4.6, 0, 4.2), 4, PI / 4], [Vector3(4.6, 0, 4.2), 4, PI / 4]]:
		var c: Vector3 = d[0]
		rodas.append(c)
		var tap := CylinderMesh.new()
		tap.height = 0.016
		for q in [[1.95, Color(0.75, 0.55, 0.2)], [1.86, Color(0.13, 0.2, 0.16) if c.z > -2.0 and c.z < 2.0 else Color(0.3, 0.05, 0.08)]]:
			var t: CylinderMesh = tap.duplicate()
			t.top_radius = q[0]
			t.bottom_radius = q[0]
			_malha(pai, t, casa._cor(q[1], 0.0, 0.95), c + Vector3(0, 0.006 if q[0] > 1.9 else 0.01, 0), 0.0)
		var bistro := absf(c.z) > 2.0   # as quatro rodas das pontas são as mesas do restaurante (garcons.gd)
		if bistro:
			casa._peca(pai, "rest_mesa", c, c.x + c.z)
			casa._luzinha(pai, c + Vector3(0, 0.95, 0), Color(1, 0.62, 0.3), 0.55, 1.9)
			for l in 2:
				casa.parede_fis(pai, Vector3(0.98, 0.5, 0.56), c + Vector3(0, 0.225, 0), l * PI / 2)
			for k in 4:
				var a: float = k * PI / 2 + PI / 4
				var p: Vector3 = c + Vector3(cos(a), 0, sin(a)) * 0.98
				var g := atan2(-cos(a), -sin(a))
				casa._peca(pai, "rest_cadeira", p, g)
				casa.parede_fis(pai, Vector3(0.48, 0.6, 0.44), p + Vector3(0, 0.3, 0), g)
				casa.lobby._seat(p / 0.8, g, Vector3(0, BANCO_H / 0.8, Medidas.FRENTE.rest_cadeira / 0.8), true, "rest_cadeira")
			continue
		casa._peca(pai, "mesinha", c, 0.0, 0.8)
		casa.parede_fis(pai, Vector3(0.75, 0.31, 0.75), c + Vector3(0, 0.155, 0))
		for k in int(d[1]):
			var a: float = k * TAU / d[1] + d[2]
			var p: Vector3 = c + Vector3(cos(a), 0, sin(a)) * 1.3
			var g := atan2(-cos(a), -sin(a))
			casa._peca(pai, "poltrona", p, g, 0.8)
			casa.parede_fis(pai, Vector3(0.86, 0.6, 0.74), p + Vector3(0, 0.25, 0), g)
			casa.lobby._seat(p / 0.8, g, Vector3(0, 0, Medidas.FRENTE.poltrona / 0.8), false, "poltrona")
	# vasos ao lado da passadeira
	for x in [-1.75, 1.75]:
		for z in [-2.6]:
			casa._peca(pai, "vaso_planta", Vector3(x, 0, z), x * z, 0.95)
			casa.parede_fis(pai, Vector3(0.4, 1, 0.4), Vector3(x, 0.5, z))


func _process(delta: float) -> void:
	if casa == null or casa.lobby.toys == null:
		return
	_t += delta
	_foco_t -= delta
	if _foco_t <= 0.0 and casa.salas["jogos"].visible:
		_foco_t = 0.4
		var cam: Vector3 = casa.lobby.get_viewport().get_camera_3d().global_position
		for l in _focos:
			l.shadow_enabled = l.global_position.distance_to(cam) < 8.5
	if _globo != null and _globo.is_visible_in_tree():
		_globo.rotation.y += delta * 0.6
		for k in _luz_pista.size():
			var l: OmniLight3D = _luz_pista[k]
			l.light_color = Color.from_hsv(fmod(_t * 0.09 + k * 0.45, 1.0), 0.75, 1.0)
			l.position = PISTA + Vector3(cos(_t * 0.8 + k * PI) * 1.5, 1.9, sin(_t * 0.8 + k * PI) * 1.2)
	for b in casa.lobby.toys.bolas():   # GOL!
		var p: Vector3 = b.global_position - GOL
		var dentro := absf(p.x) < 1.25 and p.y < 1.45 and p.z < -0.1 and p.z > -0.75
		if dentro and not _no_gol.get(b, false):
			casa.lobby.toys.popup("GOOOL!", GOL + Vector3(0, 1.8, 0.2), Color(1, 0.85, 0.3))
			casa.lobby.toys.confetti(GOL + Vector3(0, 1.2, 0.4), 26)
			casa.lobby._play_at(casa.Sfx.get_sound("palmas"), GOL, 2.5, -3.0)
			casa.lobby.crowd(GOL, ["palmas", "win"])
		_no_gol[b] = dentro
