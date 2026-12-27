## Uma sala para cada jogo (corredor ao norte do cassino), o quintal do lado de fora e a pista de dança do salão.
## Quem monta é o casa.gd; as medidas das salas e das portas estão nas tabelas dele.
extends Node3D

const Mat := preload("res://scripts/materiais.gd")
const JOGOS := ["poker", "domino", "blackjack", "roulette", "cartada", "sinuca", "pavio"]
const MESA_Z := -14.75
const PLACAS := {"poker": ["POKER", "até 8 · bichos completam a mesa", Color(1, 0.35, 0.3)], "domino": ["DOMINÓ", "até 4", Color(1, 0.75, 0.3)],
	"blackjack": ["BLACKJACK", "até 5 contra a banca", Color(0.45, 0.65, 1)], "roulette": ["ROLETA", "até 5", Color(0.35, 0.95, 0.85)],
	"cartada": ["CARTADA MALUCA", "até 8", Color(0.85, 0.5, 1)], "sinuca": ["SINUCA", "1x1 ou 2x2", Color(0.65, 0.95, 0.4)],
	"pavio": ["PAVIO CURTO", "até 4 · desça pelo alçapão", Color(1, 0.6, 0.25)]}
const PORAO := Vector3(21, -3.2, -21.7)   # o meio do porão, no chão
const GOL := Vector3(-28.0, 0, -18.6)

var casa: Node3D
var _luz_pista: Array = []
var _globo: Node3D
var _no_gol := {}
var _t := 0.0


static func mesa(jogo: String) -> Vector3:
	if jogo == "pavio":   # no porão, embaixo do depósito
		return PORAO
	return Vector3(-15.0 + 6.0 * JOGOS.find(jogo), 0, MESA_Z)


## Onde fica de pé quem chega na sala daquele jogo (de costas para a porta, olhando a mesa).
static func chegada(jogo: String) -> Vector3:
	return mesa(jogo) + Vector3(0, 0.05, 2.45)


func monta(c: Node3D) -> void:
	casa = c
	_corredor()
	for j in JOGOS:
		if j != "pavio":
			_sala(j)
	_porao()
	_quintal()
	_pista()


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


func _corredor() -> void:
	var pai: Node3D = casa.salas["jogos"]
	for j in JOGOS:
		var x := mesa(j).x
		var p: Array = PLACAS[j]
		casa.caixa(pai, Vector3(1.75, 0.5, 0.05), Vector3(x, 2.36, -11.05), casa._cor(Color(0.07, 0.05, 0.08), 0.0, 0.5))
		_placa(pai, p[0], Vector3(x, 2.43, -11.015), 0.0, p[2], 58 if str(p[0]).length() < 12 else 44)
		_placa(pai, p[1], Vector3(x, 2.23, -11.015), 0.0, Color(1, 0.95, 0.85), 22)
		casa._luzinha(pai, Vector3(x, 2.3, -10.2), Color(1, 0.82, 0.6), 0.9, 3.6)
	for x in [-12.0, -6.0, 0.0, 6.0, 12.0, 18.0]:   # entre as portas: quadro e planta
		var k := int(x / 6.0) + 2
		casa._quadro("jogos", k % 4, Vector3(x, 1.55, -11.07), 0.0, 0.85)
		if k % 2 == 0:
			casa._peca(pai, "vaso_planta", Vector3(x, 0, -9.25), 0.0, 0.95)
	_tabua(pai, "QUINTAL", Vector3(-17.83, 2.3, -10.0), PI / 2)
	for x in [-7.5, 7.5]:
		_tabua(pai, "SALÃO", Vector3(x, 2.3, -9.03), PI)
		if casa.lobby.has_node("Cenario"):
			var l := _tabua(casa.lobby, "SALAS DE JOGOS", Vector3(x, 2.36, -8.3), 0.0, 0.11)
			l.reparent(casa.lobby.get_node("Cenario"))


func _sala(j: String) -> void:
	var pai: Node3D = casa.salas[j]
	var m := mesa(j)
	var n: Node3D = casa.lobby.get_node_or_null("Jogo_" + j)
	if n != null:   # a mesa foi montada pelo salão, já no lugar
		n.reparent(pai)
	for lado in [-1.0, 1.0]:   # poltronas para quem quer só assistir
		var p := Vector3(m.x + lado * 2.4, 0, -11.95)
		var g := atan2(-lado * 1.6, -2.3)
		casa.movel(j, "poltrona", p, g, 0.8)
		casa.lobby._seat(p / 0.8, g, Vector3(0, 0.58, 0.06))
		casa._peca(pai, "vaso_planta", Vector3(m.x + lado * 2.55, 0, -17.25), lado, 0.95)
	var k := JOGOS.find(j)
	casa._quadro(j, k % 4, Vector3(m.x, 1.7, -17.56), 0.0, 1.1)
	casa._quadro(j, (k + 1) % 4, Vector3(m.x - 2.86, 1.6, -14.6), PI / 2, 0.8)
	casa._quadro(j, (k + 2) % 4, Vector3(m.x + 2.86, 1.6, -14.6), -PI / 2, 0.8)
	_tabua(pai, "SAÍDA", Vector3(m.x, 2.25, -11.345), PI, 0.07)
	casa.programa(j, m + Vector3(0, 0, 2.3), m, "olhar")


# ---------------------------------------------------------------- depósito, alçapão e porão

## O Pavio Curto fica no porão: pela porta do corredor se chega num depósito velho, e no chão dele há um alçapão.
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
	casa.movel("deposito", "porao_barris", Vector3(18.9, 0, -16.7), 0.6)
	casa.movel("deposito", "casa_barril", Vector3(23.4, 0, -17.1), 0.4)
	casa.movel("deposito", "casa_barril", Vector3(22.75, 0, -17.25), 1.4)
	casa.movel("deposito", "casa_caixote", Vector3(23.45, 0, -16.2), 0.2)
	casa.movel("deposito", "casa_estante_livros", Vector3(23.62, 0, -14.2), -PI / 2, 0.9)
	casa.movel("deposito", "poltrona", Vector3(18.75, 0, -12.1), 2.5, 0.8)
	casa.lobby._seat(Vector3(18.75, 0, -12.1) / 0.8, 2.5, Vector3(0, 0.58, 0.06))
	_placa(dep, "NÃO DESÇA SOZINHO", Vector3(18.14, 1.72, -14.6), PI / 2, Color(0.86, 0.82, 0.74), 40)
	_tabua(dep, "SAÍDA", Vector3(21, 2.25, -11.345), PI, 0.07)
	casa.programa("deposito", Vector3(21, 0, -13.0), Vector3(21, 0, -15.0), "olhar")


# ---------------------------------------------------------------- quintal

func _quintal() -> void:
	var s := "quintal"
	var pai: Node3D = casa.salas[s]
	var r: Rect2 = casa.SALAS[s][0]
	var c := r.get_center()
	var gr: AudioStreamPlayer3D = casa._laco(pai, "grilos", Vector3(c.x, 1.0, c.y), -9.0)   # grilos no quintal inteiro
	gr.unit_size = 9.0
	gr.max_distance = 22.0
	gr.play()
	var ceu := ShaderMaterial.new()
	ceu.shader = preload("res://shaders/ceu.gdshader")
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
	for t in [[r.position.y, -10.75, 0.0], [-10.75, -9.25, casa.PORTA_H], [-9.25, r.end.y, 0.0]]:
		var comp: float = t[1] - t[0]
		casa.caixa(pai, Vector3(0.2, 3.2 - t[2], comp), Vector3(xp, t[2] + (3.2 - t[2]) / 2, (t[0] + t[1]) / 2), tij, t[2] == 0.0)
	casa.caixa(pai, Vector3(0.9, 0.12, r.size.y), Vector3(xp - 0.3, 3.24, c.y), Mat.wood(Color(0.3, 0.16, 0.09)))
	for z in [-16.5, -4.0]:
		casa._janela(s, Vector3(xp - 0.1, 1.6, z), -PI / 2)
	_tabua(pai, "POR-CARIA", Vector3(xp - 0.14, 2.6, -10.0), -PI / 2, 0.16)
	casa._luzinha(pai, Vector3(xp - 0.8, 2.6, -10.0), Color(1, 0.8, 0.5), 1.4, 5.0)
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
	casa.caixa(pai, Vector3(6.4, 0.03, 1.6), Vector3(-21.4, 0.0, -10.0), ped)
	var disco := CylinderMesh.new()
	disco.top_radius = 3.1
	disco.bottom_radius = 3.1
	disco.height = 0.03
	_malha(pai, disco, ped, fog + Vector3(0, 0.002, 0), 0.0)
	casa.caixa(pai, Vector3(1.5, 0.026, 5.0), Vector3(-23.8, 0.0, -13.2), ped)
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
		for lx in [-0.32, 0.32]:
			casa.assento(p + Basis(Vector3.UP, g) * Vector3(lx, 0, 0), g, 0.42)
	casa.programa(s, fog + Vector3(0, 0, 1.3), fog, "fogo")
	casa.programa(s, fog + Vector3(1.3, 0, 0), fog, "fogo")
	# churrasco e mesa de piquenique
	casa.movel(s, "casa_churrasqueira", Vector3(-21.0, 0, -16.8), PI)
	casa.programa(s, Vector3(-21.0, 0, -15.9), Vector3(-21.0, 0, -16.8), "churrasco")
	var brasa: Node3D = casa._luzinha(pai, Vector3(-21.0, 1.0, -16.8), Color(1, 0.45, 0.15), 0.7, 1.8)
	brasa.add_child(casa._gotas(6, 2.2, Vector3(0.12, 0, 0.12), Vector3.UP, 0.15, 0.3, Vector3(0, 0.1, 0), 0.05, casa._cor(Color(1, 1, 1, 0.12), 0.0, 1.0), 12.0, true))
	var mp := Vector3(-24.2, 0, -16.6)
	casa.movel(s, "casa_mesa_piquenique", mp, 0.0)
	for q in [[-0.4, 1.0], [0.4, 1.0], [-0.4, -1.0], [0.4, -1.0]]:
		var g := PI if q[1] > 0.0 else 0.0
		casa.assento(mp + Vector3(q[0], 0, q[1] * 0.68), g, 0.42)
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
		casa.assento(Vector3(x, 0, -14.0), 0.0, 0.4)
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
		casa.assento(bal + Vector3(0, 0, z), PI / 2, 0.44)
		for q in 2:
			var no := arma.find_child("Assento%d" % q, true, false) as Node3D
			if absf((arma.transform * no.transform).origin.z - (bal.z + z)) < 0.1:
				embalo.poe(casa.lobby, casa.lobby.seats[-1], no, bal + Vector3(0, 2.08, z))
	# bancos, postes, árvores e arbustos
	for q in [[Vector3(-22.0, 0, -5.2), PI], [Vector3(-26.5, 0, 0.6), PI], [Vector3(-36.6, 0, -9.6), PI / 2]]:
		casa.movel(s, "casa_banco_praca", q[0], q[1])
		for lx in [-0.4, 0.4]:
			casa.assento(q[0] + Basis(Vector3.UP, q[1]) * Vector3(lx, 0, 0), q[1], 0.43)
	var postes: Array = [Vector3(-23.0, 0, -8.6), Vector3(-31.5, 0, -10.5), Vector3(-25.0, 0, -2.0), Vector3(-26.2, 0, -14.2)]
	for p in postes:
		casa._peca(pai, "casa_poste", p, 0.0, 1.1)
		casa.parede_fis(pai, Vector3(0.24, 2.6, 0.24), p + Vector3(0, 1.3, 0))
		casa._luzinha(pai, p + Vector3(0, 2.85, 0), Color(1, 0.82, 0.55), 1.5, 6.5)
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
	m.albedo_color = Color(1.7, 1.7, 1.7)
	var mi := MultiMeshInstance3D.new()
	mi.multimesh = mm
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pai.add_child(mi)


# ---------------------------------------------------------------- pista de dança (no salão, onde ficavam as mesas)

const PISTA := Vector3(0, 0, 5.6)

func _pista() -> void:
	var pai := Node3D.new()
	casa.lobby.get_node("Cenario").add_child(pai)
	pai.scale = Vector3.ONE / casa.lobby.get_node("Cenario").scale.x
	var q := PlaneMesh.new()
	q.size = Vector2(4.8, 4.0)
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/pista.gdshader")
	_malha(pai, q, m, PISTA + Vector3(0, 0.022, 0), 0.0)
	var ouro := Mat.brass(Color(0.85, 0.62, 0.25))
	for z in [-2.05, 2.05]:
		casa.caixa(pai, Vector3(5.0, 0.03, 0.1), PISTA + Vector3(0, 0.012, z), ouro)
	for x in [-2.45, 2.45]:
		casa.caixa(pai, Vector3(0.1, 0.03, 4.2), PISTA + Vector3(x, 0.012, 0), ouro)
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
		casa.programa("cassino", PISTA + p, PISTA + Vector3(0, 0, -6), "danca")
	# onde ficavam as outras mesas: rodas de poltronas para conversar
	for c in [Vector3(-4.1, 0, -4.6), Vector3(4.1, 0, -4.6), Vector3(6.6, 0, 4.9)]:
		casa._peca(pai, "mesinha", c, 0.0, 0.8)
		casa.parede_fis(pai, Vector3(0.75, 0.5, 0.75), c + Vector3(0, 0.25, 0))
		for k in 3:
			var a: float = k * TAU / 3 + (PI / 2 if c.z < 0 else -PI / 2)
			var p: Vector3 = c + Vector3(cos(a), 0, sin(a)) * 1.25
			var g := atan2(-cos(a), -sin(a))
			casa._peca(pai, "poltrona", p, g, 0.8)
			casa.parede_fis(pai, Vector3(0.7, 0.8, 0.7), p + Vector3(0, 0.4, 0), g)
			casa.lobby._seat(p / 0.8, g, Vector3(0, 0.58, 0.06))


func _process(delta: float) -> void:
	if casa == null or casa.lobby.toys == null:
		return
	_t += delta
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
