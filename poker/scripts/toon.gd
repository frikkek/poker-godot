## Boneco cartoon (bicho ou humano) com "física de desenho animado":
## respira, pisca, estica e amassa, os olhos saltam, sai fumaça, estrelas giram...
## Montado só com formas simples + contorno preto (casca invertida), sombreado "toon".
extends Node3D

var look: Dictionary = {}
var standing := false
var arm_pivots: Array[Node3D] = []   # [esquerdo, direito] (só em pé)
var leg_pivots: Array[Node3D] = []
var elbow_pivots: Array[Node3D] = []
var knee_pivots: Array[Node3D] = []
static var _parts := {}
const Dancas := preload("res://scripts/dancas.gd")
const DANCES := ["samba", "forro", "frevo", "passinho", "ginga", "disco", "robo", "deslize", "galinha", "sapateado", "onda", "agachadinho"]
const DANCE_SECS := 16.0   # dança até cansar (ou até a pessoa andar)
var _beat0 := 0.0
var _prop: Node3D          # sombrinha do frevo
const CHIBI := 0.7      # em pé: tronco e membros mais curtos (cabeça grande, estilo chibi)
var body_y := 0.45   # malhas do corpo (Blender), carregadas uma vez
var hand_points: Array[Vector3] = []
var tail: Node3D                     # rabo (à parte: some da câmera de quem é o dono)
## Mão presa num ponto do mundo (taco, copo, corrimão...): Vector3 ou null. [esquerda, direita]
## Se ficar longe demais o braço estica, como em desenho antigo.
var hold: Array = [null, null]
var lean := 0.0                      # curva o corpo para a frente (tacada de sinuca, bêbado...)
var bebado := 0.0                    # 0 sóbrio .. 1 trançando as pernas
var gesture := ""                    # gesto das mãos em andamento (vale sentado e em pé)
var _gest_t := 0.0
var _gest_secs := 1.0
var _gest_at: Variant = null         # ponto do mundo para "jogar" e "apontar"
var _arms: Array = []                # medidas de cada braço em repouso (para dobrar e esticar)
## Braços estilo Big Walk: 0 = solto, 1 = para cima, 2 = aberto para o lado. [esquerdo, direito]
var arm_pose := [0, 0]
var walk_speed := 0.0               # 0 parado; >0 andando (o lobby informa)
var arm_kick := 0.0                 # coice da pistola no braço direito (some sozinho)
var sitting := false                # em pé, mas sentado numa cadeira/sofá do salão (coxa para a frente, canela para baixo)
var _walk_phase := 0.0
var emote := ""                     # emote em andamento (roda do B)
var _emote_t := 0.0   # true = em pé (menu/personalização); false = sentado na mesa
var layer := 1
var body: Node3D        # tudo que estica/amassa (pivô no assento da cadeira)
var head: Node3D        # pescoço: o main.gd gira para olhar
var head_fx: Node3D     # efeitos por cima do olhar (tremer, girar, inclinar)
var eyes: Array = []    # nós dos olhos (piscar / saltar)
var pupils: Array = []  # pupilas: olham para a câmera de quem está jogando
var _gaze := Vector2.ZERO
var _wander := Vector2.ZERO
var _wander_t := 0.0
var mouth: MeshInstance3D
var face_quad: MeshInstance3D   # só humanos: o rosto desenhado pela pessoa
var mic_level := 0.0
var mouth_wide := 1.0          # boca mais larga (sapo, hipopótamo...)
var smoke_from := Vector3.ZERO  # ponta do cigarro (solta fumacinha)
var _smoke_t := 0.0

var _t := 0.0
var _phase := 0.0
var _blink := 2.0
var _busy := false
var _popping := false
var _talk_until := 0.0
var _outline: StandardMaterial3D


func setup(l: Dictionary, lyr: int) -> void:
	look = l
	layer = lyr
	_phase = randf() * TAU
	_blink = randf_range(1.0, 4.0)
	_outline = StandardMaterial3D.new()
	_outline.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_outline.albedo_color = Color(0.05, 0.03, 0.04)
	_outline.cull_mode = BaseMaterial3D.CULL_FRONT
	_outline.grow = true
	_outline.grow_amount = 0.007
	body = Node3D.new()
	body_y = 0.3 if standing else 0.45
	body.position = Vector3(0, body_y, 0)
	add_child(body)
	_build_body()
	head = Node3D.new()
	head.position = Vector3(0, 0.6 * CHIBI - 0.05 if standing else 0.53, 0)   # cabeça encostada no tronco, sem pescoço
	body.add_child(head)
	head_fx = Node3D.new()
	head.add_child(head_fx)
	_build_head()
	_hat(str(look.get("hat", "")))
	_apply_layer(self)


## Chapéu da personalização, por cima da cabeça.
func _hat(kind: String) -> void:
	if kind == "":
		return
	var top := 0.38
	if species() == "frog":   # cabeça achatada
		top = 0.31
	match kind:
		"cartola":
			_cyl(head_fx, 0.24, 0.015, Color(0.08, 0.08, 0.1), Vector3(0, top, 0))
			_cyl(head_fx, 0.14, 0.24, Color(0.08, 0.08, 0.1), Vector3(0, top + 0.12, 0))
			_cyl(head_fx, 0.142, 0.04, Color(0.7, 0.1, 0.15), Vector3(0, top + 0.03, 0))
		"bone":
			_ball(head_fx, 0.2, Color(0.15, 0.35, 0.85), Vector3(0, top - 0.08, 0), Vector3(1.0, 0.6, 1.0))
			var brim := BoxMesh.new()
			brim.size = Vector3(0.24, 0.018, 0.16)
			_put(head_fx, brim, Color(0.15, 0.35, 0.85), Vector3(0, top - 0.05, -0.21), Vector3.ONE, Vector3(-8, 0, 0))
			_ball(head_fx, 0.025, Color(1, 1, 1), Vector3(0, top + 0.04, 0), Vector3.ONE, false)
		"chapeu":
			_cyl(head_fx, 0.27, 0.015, Color(0.35, 0.3, 0.25), Vector3(0, top, 0))
			_cyl(head_fx, 0.14, 0.12, Color(0.35, 0.3, 0.25), Vector3(0, top + 0.06, 0))
			_cyl(head_fx, 0.142, 0.03, Color(0.1, 0.08, 0.06), Vector3(0, top + 0.02, 0))
		"touca":
			_ball(head_fx, 0.2, Color(0.85, 0.25, 0.2), Vector3(0, top - 0.06, 0.0), Vector3(1.03, 0.75, 1.03))
			_cyl(head_fx, 0.2, 0.05, Color(0.95, 0.95, 0.9), Vector3(0, top - 0.1, 0))
			_ball(head_fx, 0.05, Color(0.95, 0.95, 0.9), Vector3(0, top + 0.1, 0))
		"coroa":
			_cyl(head_fx, 0.13, 0.07, Color(1.0, 0.8, 0.2), Vector3(0, top + 0.02, 0))
			for k in 6:
				var a := TAU * k / 6.0
				_cone(head_fx, 0.025, 0.07, Color(1.0, 0.8, 0.2), Vector3(cos(a) * 0.12, top + 0.09, sin(a) * 0.12), Vector3.ZERO)
				_ball(head_fx, 0.014, Color(0.9, 0.1, 0.2), Vector3(cos(a) * 0.13, top + 0.03, sin(a) * 0.13), Vector3.ONE, false)
		"festa":
			_cone(head_fx, 0.09, 0.22, Color(0.95, 0.3, 0.7), Vector3(0, top + 0.08, 0), Vector3.ZERO)
			_ball(head_fx, 0.03, Color(1.0, 0.9, 0.2), Vector3(0, top + 0.2, 0))


func species() -> String:
	return str(look.get("species", "human"))


# ---------------------------------------------------------------- formas

func _mat(c: Color, outline := true) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.diffuse_mode = BaseMaterial3D.DIFFUSE_TOON
	m.specular_mode = BaseMaterial3D.SPECULAR_TOON
	m.roughness = 0.55
	m.rim_enabled = true
	m.rim = 0.35
	if outline:
		m.next_pass = _outline
	return m


func _put(parent: Node3D, mesh: Mesh, c: Color, pos: Vector3, sc := Vector3.ONE, rot := Vector3.ZERO, outline := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _mat(c, outline)
	mi.position = pos
	mi.scale = sc
	mi.rotation_degrees = rot
	parent.add_child(mi)
	return mi


func _ball(parent: Node3D, r: float, c: Color, pos: Vector3, sc := Vector3.ONE, outline := true) -> MeshInstance3D:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2
	s.radial_segments = 18
	s.rings = 9
	return _put(parent, s, c, pos, sc, Vector3.ZERO, outline)


func _cone(parent: Node3D, r: float, h: float, c: Color, pos: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.top_radius = 0.0
	m.bottom_radius = r
	m.height = h
	m.radial_segments = 12
	return _put(parent, m, c, pos, Vector3.ONE, rot)


func _cyl(parent: Node3D, r: float, h: float, c: Color, pos: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var m := CylinderMesh.new()
	m.top_radius = r
	m.bottom_radius = r
	m.height = h
	m.radial_segments = 20
	return _put(parent, m, c, pos, Vector3.ONE, rot)


func _ring(parent: Node3D, r: float, c: Color, pos: Vector3) -> MeshInstance3D:
	var m := TorusMesh.new()
	m.inner_radius = r - 0.008
	m.outer_radius = r
	m.rings = 20
	m.ring_segments = 6
	return _put(parent, m, c, pos, Vector3.ONE, Vector3(90, 0, 0), false)


## Cápsula de "a" até "b" (braços, pernas, rabo).
func _limb(parent: Node3D, a: Vector3, b: Vector3, r: float, c: Color) -> MeshInstance3D:
	var m := CapsuleMesh.new()
	m.radius = r
	m.height = a.distance_to(b) + r * 2
	m.radial_segments = 12
	m.rings = 4
	var mi := _put(parent, m, c, Vector3.ZERO)
	var y := (b - a).normalized()
	var x := y.cross(Vector3(0, 0, 1))
	if x.length() < 0.01:
		x = y.cross(Vector3(1, 0, 0))
	x = x.normalized()
	mi.transform = Transform3D(Basis(x, y, x.cross(y)), (a + b) / 2)
	return mi


## Peça do corpo feita no Blender. Com "b": estica de "a" até "b" (a malha mede "length" para baixo).
func _part(parent: Node3D, name: String, cols: Dictionary, a: Vector3, b := Vector3.INF, length := -1.0) -> MeshInstance3D:
	if not _parts.has(name):
		var ps: PackedScene = load("res://assets/models/corpo_%s.glb" % name)
		var inst := ps.instantiate()
		var found := inst.find_children("*", "MeshInstance3D", true, false)
		_parts[name] = (found[0] as MeshInstance3D).mesh
		inst.free()
	var mesh: Mesh = _parts[name]
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	for i in mesh.get_surface_count():
		var sm := mesh.surface_get_material(i)
		var key := sm.resource_name if sm != null else "pele"
		var c: Color = cols.get(key, cols.get("pele", Color.WHITE))
		mi.set_surface_override_material(i, _mat(c, key != "botao"))
	parent.add_child(mi)
	if b == Vector3.INF:
		mi.position = a
		return mi
	var full: float = {"braco_sup": 0.22, "braco_inf": 0.2, "coxa": 0.26, "canela": 0.26}.get(name, 0.2) if length < 0 else length
	var y := (a - b).normalized()
	var x := y.cross(Vector3(0, 0, 1))
	if x.length() < 0.01:
		x = y.cross(Vector3(1, 0, 0))
	x = x.normalized()
	var stretch := a.distance_to(b) / full if length < 0 else 1.0
	mi.transform = Transform3D(Basis(x, y * stretch, x.cross(y)), a)
	return mi


func _apply_layer(n: Node) -> void:
	if n is VisualInstance3D:
		(n as VisualInstance3D).layers = layer
	for c in n.get_children():
		_apply_layer(c)


# ---------------------------------------------------------------- corpo e cabeça

func _build_body() -> void:
	var skin: Color = look.get("skin", Color.WHITE)
	var shirt: Color = look.get("shirt", Color.GRAY)
	var sp := species()
	var arm: Color = skin if sp != "human" else shirt
	if sp == "frog":   # sapo sem camisa: corpo verde com barriga clara
		shirt = skin
	# corpo modelado no Blender (tools/blender_corpo.py): cada material recebe a cor do personagem
	var pants := shirt.darkened(0.5)
	var shoe := Color(1.0, 0.45, 0.1) if sp == "frog" else Color(0.12, 0.08, 0.06)
	var cols := {"camisa": shirt, "calca": pants, "cinto": Color(0.1, 0.07, 0.05), "botao": Color(0.95, 0.85, 0.5),
		"manga": shirt, "pele": arm, "luva": Color(0.98, 0.98, 0.96), "sapato": shoe, "sola": shoe.darkened(0.45)}
	if sp == "frog":   # sapo pelado: sem cinto nem botões, só uma bermudinha
		cols["cinto"] = skin.darkened(0.2)
		cols["botao"] = skin
		cols["calca"] = skin.darkened(0.35)
	var trunk: Node3D = body
	if standing:
		trunk = Node3D.new()
		trunk.scale = Vector3(0.95, CHIBI, 0.95)
		body.add_child(trunk)
	var torso := _part(trunk, "tronco", cols, Vector3.ZERO)
	if sp == "hippo":   # um pouco mais largo, mas sem virar bola
		torso.scale = Vector3(1.12, 1.0, 1.1)
	if sp == "frog":
		_ball(trunk, 0.13, Color(0.86, 0.92, 0.55), Vector3(0, 0.3, -0.06), Vector3(0.95, 1.3, 0.62), false)   # barriga clara
		for k in 7:   # pintinhas nas costas
			var a := k * 1.7
			_ball(trunk, 0.016, skin.darkened(0.3), Vector3(sin(a) * 0.12, 0.22 + k * 0.045, 0.115), Vector3.ONE, false)
	if sp == "lion":   # casaco de pele e correntão de ouro
		for k in 9:
			var a := PI * (0.15 + 0.7 * k / 8.0)
			_ball(trunk, 0.065, Color(0.45, 0.32, 0.22), Vector3(cos(a) * 0.17, 0.5 - sin(a) * 0.02, -0.03 - sin(a) * 0.1))
		for k in 9:
			var a := PI * (0.2 + 0.6 * k / 8.0)
			_ball(trunk, 0.016, Color(1.0, 0.8, 0.2), Vector3(cos(a) * 0.1, 0.47 - sin(a) * 0.12, -0.13), Vector3.ONE, false)
		_ball(trunk, 0.032, Color(1.0, 0.82, 0.25), Vector3(0, 0.34, -0.14))
	if sp == "tortoise":   # casco nas costas
		_ball(trunk, 0.24, Color(0.4, 0.3, 0.15), Vector3(0, 0.32, 0.12), Vector3(1.0, 1.15, 0.65))
		_ball(trunk, 0.19, Color(0.55, 0.42, 0.2), Vector3(0, 0.33, 0.17), Vector3(0.95, 1.1, 0.5))
	for s in [-1.0, 1.0]:
		var shoulder := Vector3(0.148 * s, 0.43, 0)
		var elbow := Vector3(0.26 * s, 0.28, -0.14)
		var hand := Vector3(0.17 * s, 0.4, -0.36)
		var ap: Node3D = body        # pai do braço
		var o := Vector3.ZERO        # origem do pai
		if standing:   # em pé: pivô no ombro (balança, levanta com Q/E) e no cotovelo (dobra)
			shoulder = Vector3(0.145 * s, 0.43 * CHIBI, 0)
			elbow = Vector3(0.2 * s, 0.18, -0.01)
			hand = Vector3(0.21 * s, 0.04, -0.04)
		ap = Node3D.new()
		ap.position = shoulder
		body.add_child(ap)
		o = shoulder
		arm_pivots.append(ap)
		var sup := _part(ap, "braco_sup", cols, Vector3.ZERO, elbow - o)
		var hp := Node3D.new()       # antebraço e mão
		hp.position = elbow - o
		ap.add_child(hp)
		var ho := elbow
		elbow_pivots.append(hp)
		var inf := _part(hp, "braco_inf", cols, Vector3.ZERO, hand - ho)
		if sp == "frog":   # mão laranja com dedos de bolinha
			var orange := Color(1.0, 0.45, 0.1)
			_ball(hp, 0.045, orange, hand - ho, Vector3(1.0, 0.7, 1.1))
			for k in 4:
				var fa := deg_to_rad(-60.0 + k * 40.0)
				var tip := hand + Vector3(sin(fa) * 0.065 * s, 0.0, -cos(fa) * 0.065)
				_limb(hp, hand - ho, tip - ho, 0.011, orange)
				_ball(hp, 0.018, orange, tip - ho, Vector3.ONE, false)
		else:
			_part(hp, "luva", cols, hand - ho, hand - ho + (hand - elbow).normalized() * 0.1, 0.1)
		hand_points.append(hand - o)
		var kids: Array = []
		for c in hp.get_children():
			if c != inf:
				kids.append([c, (c as Node3D).position])
		_arms.append({"sup": sup, "sup_b": sup.basis, "inf": inf, "inf_b": inf.basis, "kids": kids, "elbow": elbow - o, "hand": hand - ho, "f": 1.0})
		# pernas e sapatões
		var hip := Vector3(0.085 * s, 0.08 * (CHIBI if standing else 1.0), 0)
		if standing:   # pivô no quadril e no joelho
			var lp := Node3D.new()
			lp.position = hip
			body.add_child(lp)
			leg_pivots.append(lp)
			_part(lp, "coxa", cols, Vector3.ZERO, Vector3(0.005 * s, -0.16, 0))
			var kp := Node3D.new()
			kp.position = Vector3(0.005 * s, -0.16, 0)
			lp.add_child(kp)
			knee_pivots.append(kp)
			_part(kp, "canela", cols, Vector3.ZERO, Vector3(0, -0.16, 0))
			var sh := _part(kp, "sapato", cols, Vector3(0, -0.17, 0))
			if sp == "frog":
				sh.scale = Vector3(1.25, 0.6, 1.1)
		else:   # sentado: coxa para a frente, canela para baixo
			var knee := Vector3(0.1 * s, 0.06, -0.32)
			var foot := Vector3(0.1 * s, -0.34, -0.36)
			_part(body, "coxa", cols, hip, knee)
			_part(body, "canela", cols, knee, foot)
			_part(body, "sapato", cols, foot + Vector3(0, -0.01, 0))
	# rabos
	tail = Node3D.new()
	body.add_child(tail)
	if sp == "raccoon":
		for k in 6:
			var f := k / 5.0
			var col := Color(0.15, 0.15, 0.17) if k % 2 == 0 else skin
			_ball(tail, 0.075 - f * 0.015, col, Vector3(0.18 + f * 0.2, 0.05 + f * 0.25 + sin(f * 3.0) * 0.05, 0.15 + f * 0.08))
	elif sp == "cat":
		for k in 7:
			var f := k / 6.0
			_ball(tail, 0.04, skin, Vector3(0.2 + f * 0.12, 0.05 + f * 0.4, 0.15 + sin(f * 4.0) * 0.08))


func _build_head() -> void:
	var skin: Color = look.get("skin", Color.WHITE)
	var sp := species()
	var hs := Vector3.ONE
	match sp:
		"tortoise": hs = Vector3(0.9, 0.95, 1.05)
		"owl": hs = Vector3(1.12, 1.0, 1.0)
		"bulldog": hs = Vector3(1.25, 0.95, 1.0)
		"frog": hs = Vector3(1.3, 0.78, 1.05)
		"hippo": hs = Vector3(1.2, 1.05, 1.1)
		"lion": hs = Vector3(1.05, 1.0, 1.0)
		"critter": hs = Vector3(0.95, 1.12, 1.0)
	_ball(head_fx, 0.19, skin, Vector3(0, 0.2, 0), hs)

	if sp == "human":
		var quad := QuadMesh.new()
		quad.size = Vector2(0.3, 0.3)
		face_quad = MeshInstance3D.new()
		face_quad.mesh = quad
		face_quad.position = Vector3(0, 0.2, -0.193)
		face_quad.rotation_degrees = Vector3(0, 180, 0)
		head_fx.add_child(face_quad)
		_mouth(Vector3(0, 0.13, -0.19))
		mouth.visible = false
		return

	# olhos grandes de desenho animado
	var er := 0.058
	var ex := 0.072
	var ey := 0.25
	var iris := Color(0.05, 0.05, 0.05)
	match sp:
		"owl":
			er = 0.08
			ex = 0.088
			iris = Color(1.0, 0.6, 0.1)
		"bulldog":
			er = 0.05
			ex = 0.085
			ey = 0.26
		"cat":
			iris = Color(0.3, 0.85, 0.3)
		"tortoise":
			er = 0.052
		"frog":
			er = 0.085
			ex = 0.11
			ey = 0.36
			iris = Color(0.95, 0.3, 0.05)
		"hippo":
			er = 0.047
			ex = 0.085
			ey = 0.32
		"critter":
			er = 0.064
			ex = 0.066
			ey = 0.27
			iris = Color(0.2, 0.6, 0.25)
	for s in [-1.0, 1.0]:
		var eye := Node3D.new()
		eye.position = Vector3(ex * s, ey, -0.15)
		eye.set_meta("base", eye.position)
		head_fx.add_child(eye)
		_ball(eye, er, Color(1, 1, 1), Vector3.ZERO, Vector3(1.0, 1.18, 0.7))
		var pupil := Node3D.new()   # íris + pupila + brilho: anda dentro do olho seguindo quem está olhando
		eye.add_child(pupil)
		pupil.set_meta("range", er * (0.18 if sp == "frog" else 0.32))
		pupils.append(pupil)
		if iris != Color(0.05, 0.05, 0.05):
			_ball(pupil, er * 0.55, iris, Vector3(0, 0, -er * 0.55), Vector3(1, 1, 0.5), false)
		if sp == "frog":   # olho vermelho grande, pupila horizontal e pálpebra verde por cima
			_ball(pupil, er * 0.82, iris, Vector3(0, 0, -er * 0.3), Vector3(1, 1, 0.6), false)
			_ball(pupil, er * 0.3, Color(0.03, 0.03, 0.03), Vector3(0, 0, -er * 0.72), Vector3(1.6, 0.8, 0.5), false)
			_ball(eye, er * 1.06, skin, Vector3(0, er * 0.52, 0.01), Vector3(1.0, 0.55, 0.8))
		else:
			_ball(pupil, er * 0.35, Color(0.03, 0.03, 0.03), Vector3(0, 0, -er * 0.7), Vector3(1, 1.2, 0.5), false)
		_ball(pupil, er * 0.12, Color(1, 1, 1), Vector3(er * 0.15, er * 0.2, -er * 0.82), Vector3.ONE, false)
		eyes.append(eye)

	match sp:
		"tortoise":
			_mouth(Vector3(0, 0.12, -0.175))
			_ball(head_fx, 0.08, Color(0.85, 0.85, 0.88), Vector3(0, 0.37, 0.06))   # coque de vó
			_glasses(ex, ey, er)
		"raccoon":
			_ball(head_fx, 0.192, Color(0.12, 0.12, 0.14), Vector3(0, 0.25, -0.005), Vector3(1.03, 0.36, 0.92), false)  # máscara
			_ball(head_fx, 0.075, Color(0.95, 0.95, 0.95), Vector3(0, 0.15, -0.17), Vector3(1.0, 0.75, 1.2))
			_ball(head_fx, 0.028, Color(0.05, 0.05, 0.05), Vector3(0, 0.18, -0.255))
			_mouth(Vector3(0, 0.1, -0.2))
			for s in [-1.0, 1.0]:
				_cone(head_fx, 0.065, 0.13, skin, Vector3(0.12 * s, 0.37, 0.02), Vector3(0, 0, -25 * s))
			# boné virado pra frente
			_ball(head_fx, 0.2, Color(0.85, 0.2, 0.18), Vector3(0, 0.29, 0.0), Vector3(1.0, 0.6, 1.0))
			var brim := BoxMesh.new()
			brim.size = Vector3(0.24, 0.018, 0.16)
			_put(head_fx, brim, Color(0.85, 0.2, 0.18), Vector3(0, 0.32, -0.21), Vector3.ONE, Vector3(-8, 0, 0))
		"owl":
			_cone(head_fx, 0.035, 0.1, Color(1.0, 0.65, 0.15), Vector3(0, 0.16, -0.2), Vector3(-150, 0, 0))
			_mouth(Vector3(0, 0.09, -0.17))
			for s in [-1.0, 1.0]:
				_cone(head_fx, 0.045, 0.12, skin.darkened(0.25), Vector3(0.14 * s, 0.38, 0), Vector3(0, 0, -30 * s))
			_glasses(ex, ey, er)
			# gravata borboleta: no colarinho, logo abaixo do queixo (o tronco em pé é mais curto que o sentado)
			var tie := Node3D.new()
			tie.position = Vector3(0, 0.455 * (CHIBI if standing else 1.0), -0.118)
			tie.rotation.x = 0.35   # acompanha a curva do peito
			body.add_child(tie)
			for s in [-1.0, 1.0]:
				var wing := _cone(tie, 0.038, 0.066, Color(0.85, 0.15, 0.2), Vector3(0.034 * s, 0, 0), Vector3(0, 0, 90 * s))
				wing.scale = Vector3(1, 1, 0.45)
			_ball(tie, 0.015, Color(0.62, 0.08, 0.13), Vector3(0, 0, -0.006), Vector3(1, 1.15, 0.9))
		"bulldog":
			for s in [-1.0, 1.0]:
				_ball(head_fx, 0.085, skin.lightened(0.15), Vector3(0.075 * s, 0.11, -0.14))   # bochechas
				_ball(head_fx, 0.075, Color(0.35, 0.22, 0.12), Vector3(0.22 * s, 0.24, 0.0), Vector3(0.5, 1.2, 0.9))  # orelhas
				var tooth := BoxMesh.new()
				tooth.size = Vector3(0.022, 0.035, 0.015)
				_put(head_fx, tooth, Color(1, 1, 0.95), Vector3(0.04 * s, 0.1, -0.215))
			_ball(head_fx, 0.04, Color(0.05, 0.05, 0.05), Vector3(0, 0.18, -0.21), Vector3(1.4, 0.8, 1.0))
			_mouth(Vector3(0, 0.06, -0.19))
			# chapéu de caubói
			_cyl(head_fx, 0.31, 0.015, Color(0.45, 0.28, 0.12), Vector3(0, 0.36, 0))
			_cyl(head_fx, 0.14, 0.13, Color(0.45, 0.28, 0.12), Vector3(0, 0.43, 0))
			_cyl(head_fx, 0.142, 0.03, Color(0.15, 0.1, 0.05), Vector3(0, 0.38, 0))
		"cat":
			_ball(head_fx, 0.022, Color(1.0, 0.55, 0.65), Vector3(0, 0.18, -0.19))
			_mouth(Vector3(0, 0.12, -0.18))
			for s in [-1.0, 1.0]:
				_cone(head_fx, 0.07, 0.15, skin, Vector3(0.15 * s, 0.37, 0.02), Vector3(0, 0, -32 * s))
				for k in 3:
					var a := Vector3(0.05 * s, 0.16, -0.18)
					var b := Vector3(0.2 * s, 0.13 + k * 0.03, -0.16)
					var w := _limb(head_fx, a, b, 0.004, Color(0.95, 0.95, 0.95))
					w.material_override.next_pass = null
			# turbante com joia
			_ball(head_fx, 0.19, Color(0.1, 0.6, 0.58), Vector3(0, 0.33, 0.0), Vector3(1.05, 0.55, 1.05))
			_ball(head_fx, 0.035, Color(0.9, 0.1, 0.2), Vector3(0, 0.36, -0.2))
		"frog":
			mouth_wide = 2.4
			_mouth(Vector3(0, 0.12, -0.2))
			_ball(head_fx, 0.15, Color(0.86, 0.92, 0.55), Vector3(0, 0.08, -0.06), Vector3(1.2, 0.6, 1.0))   # papo claro
			for k in 8:   # pintinhas na cabeça
				var a := k * 0.8 - 2.8
				_ball(head_fx, 0.014, skin.darkened(0.28), Vector3(sin(a) * 0.2, 0.3 + cos(k * 2.1) * 0.03, 0.06 + cos(a) * 0.1), Vector3.ONE, false)
			# fone de DJ: arco por cima da cabeça e conchas nos lados
			for k in 9:
				var a := PI * k / 8.0
				_ball(head_fx, 0.022, Color(0.12, 0.12, 0.13), Vector3(cos(a) * 0.25, 0.22 + sin(a) * 0.24, 0.03), Vector3.ONE, false)
			for s in [-1.0, 1.0]:
				_cyl(head_fx, 0.075, 0.06, Color(0.85, 0.85, 0.82), Vector3(0.25 * s, 0.2, 0.03), Vector3(0, 0, 90))
				_cyl(head_fx, 0.055, 0.065, Color(0.3, 0.3, 0.32), Vector3(0.25 * s, 0.2, 0.03), Vector3(0, 0, 90))
		"hippo":
			_ball(head_fx, 0.17, skin.lightened(0.12), Vector3(0, 0.1, -0.12), Vector3(1.35, 0.85, 1.05))   # focinho largo
			for s in [-1.0, 1.0]:
				_ball(head_fx, 0.022, Color(0.2, 0.12, 0.15), Vector3(0.06 * s, 0.2, -0.26), Vector3(1, 0.7, 1), false)   # narinas
				_ball(head_fx, 0.045, skin.darkened(0.15), Vector3(0.14 * s, 0.38, 0.03))   # orelhinhas
				var tooth := BoxMesh.new()
				tooth.size = Vector3(0.03, 0.04, 0.02)
				_put(head_fx, tooth, Color(1, 1, 0.95), Vector3(0.07 * s, 0.035, -0.27))
			_ball(head_fx, 0.03, Color(1.0, 0.6, 0.65), Vector3(0.16, 0.12, -0.2), Vector3(1, 0.6, 0.5), false)
			_ball(head_fx, 0.03, Color(1.0, 0.6, 0.65), Vector3(-0.16, 0.12, -0.2), Vector3(1, 0.6, 0.5), false)
			mouth_wide = 2.0
			_mouth(Vector3(0, 0.04, -0.24))
		"lion":
			var mane := Color(0.8, 0.78, 0.74)
			for k in 14:   # juba grisalha comprida
				var a := TAU * k / 14.0
				_ball(head_fx, 0.1, mane, Vector3(cos(a) * 0.2, 0.18 + sin(a) * 0.2, 0.06), Vector3(1, 1.2, 0.8))
			for k in 5:    # barbona
				_ball(head_fx, 0.07, mane.lightened(0.1), Vector3((k - 2) * 0.05, 0.02 - absf(k - 2) * -0.02, -0.12))
			_ball(head_fx, 0.07, skin.lightened(0.2), Vector3(0, 0.14, -0.16), Vector3(1.2, 0.8, 1.0))
			_ball(head_fx, 0.03, Color(0.3, 0.15, 0.12), Vector3(0, 0.19, -0.23), Vector3(1.4, 0.9, 1))
			_mouth(Vector3(0, 0.09, -0.2))
			for k in 4:    # dentes de diamante
				var tooth := BoxMesh.new()
				tooth.size = Vector3(0.018, 0.02, 0.01)
				var dm := _put(head_fx, tooth, Color(0.85, 0.95, 1.0), Vector3((k - 1.5) * 0.02, 0.1, -0.215), Vector3.ONE, Vector3.ZERO, false)
				var dmm := dm.material_override as StandardMaterial3D
				dmm.metallic = 0.8
				dmm.emission_enabled = true
				dmm.emission = Color(0.6, 0.8, 1.0)
			_glasses(ex, ey, er)
			# coroa de ouro com joias
			var gold := Color(1.0, 0.78, 0.2)
			_cyl(head_fx, 0.15, 0.07, gold, Vector3(0, 0.39, 0.0))
			for k in 6:
				var a := TAU * k / 6.0
				_cone(head_fx, 0.03, 0.08, gold, Vector3(cos(a) * 0.13, 0.46, sin(a) * 0.13))
				_ball(head_fx, 0.016, Color(0.2, 0.35, 1.0) if k % 2 == 0 else Color(0.9, 0.1, 0.2), Vector3(cos(a) * 0.152, 0.39, sin(a) * 0.152), Vector3.ONE, false)
		"critter":
			for s in [-1.0, 1.0]:   # orelhonas pontudas
				_cone(head_fx, 0.07, 0.2, skin, Vector3(0.17 * s, 0.36, 0.02), Vector3(0, 0, -40 * s))
			_ball(head_fx, 0.12, Color(0.95, 0.8, 0.65), Vector3(0, 0.12, -0.12), Vector3(1.3, 0.75, 1.0))   # focinho claro
			_ball(head_fx, 0.03, Color(0.1, 0.05, 0.08), Vector3(0, 0.17, -0.24), Vector3(1.4, 1.0, 1.0))
			mouth_wide = 2.2
			_mouth(Vector3(0, 0.08, -0.22))
			# fedora cinza com fita preta
			_cyl(head_fx, 0.25, 0.014, Color(0.3, 0.3, 0.33), Vector3(0, 0.37, 0.02), Vector3(-8, 0, 0))
			_cyl(head_fx, 0.13, 0.11, Color(0.3, 0.3, 0.33), Vector3(0, 0.43, 0.02))
			_cyl(head_fx, 0.132, 0.03, Color(0.06, 0.06, 0.07), Vector3(0, 0.395, 0.02))
			# cigarro no canto da boca com a ponta acesa
			var cig := _cyl(head_fx, 0.009, 0.1, Color(0.97, 0.97, 0.95), Vector3(0.09, 0.07, -0.25), Vector3(80, -30, 0))
			cig.material_override.next_pass = null
			var tip := _ball(head_fx, 0.011, Color(1.0, 0.35, 0.1), Vector3(0.115, 0.07, -0.3), Vector3.ONE, false)
			var tm := tip.material_override as StandardMaterial3D
			tm.emission_enabled = true
			tm.emission = Color(1.0, 0.3, 0.05)
			smoke_from = Vector3(0.115, 0.08, -0.3)


func _mouth(pos: Vector3) -> void:
	var s := SphereMesh.new()
	s.radius = 0.05
	s.height = 0.1
	mouth = MeshInstance3D.new()
	mouth.mesh = s
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.25, 0.03, 0.06)
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	mouth.material_override = m
	mouth.position = pos
	mouth.scale = Vector3(mouth_wide, 0.06, 0.4)
	head_fx.add_child(mouth)


func _glasses(ex: float, ey: float, er: float) -> void:
	for s in [-1.0, 1.0]:
		_ring(head_fx, er + 0.012, Color(0.1, 0.1, 0.1), Vector3(ex * s, ey, -0.2))
	var bridge := BoxMesh.new()
	bridge.size = Vector3(ex * 2 - (er + 0.012) * 2 + 0.01, 0.008, 0.008)
	_put(head_fx, bridge, Color(0.1, 0.1, 0.1), Vector3(0, ey, -0.2), Vector3.ONE, Vector3.ZERO, false)


# ---------------------------------------------------------------- vida (respirar, piscar, boca)

func _process(delta: float) -> void:
	_t += delta
	_move_pupils(delta)
	if gesture != "":
		_gest_t += delta
		if _gest_t >= _gest_secs:
			gesture = ""
	if standing:
		_animate_standing(delta)
	else:
		_animate_seated(delta)
	if tail != null:   # rabo abana devagar
		tail.rotation.y = sin(_t * 1.9 + _phase) * 0.18
	if not _busy:
		var b := 1.0 + sin(_t * 2.4 + _phase) * 0.025
		body.scale = Vector3(1.0 + (1.0 - b) * 0.6, b, 1.0 + (1.0 - b) * 0.6)
	_blink -= delta
	if _blink <= 0.0:
		_blink = randf_range(1.8, 4.5)
		if not _popping and not eyes.is_empty():
			for e in eyes:
				var tw := create_tween()
				tw.tween_property(e, "scale:y", 0.1, 0.05)
				tw.tween_property(e, "scale:y", 1.0, 0.07)
	if mouth != null:
		var level := mic_level
		if Time.get_ticks_msec() / 1000.0 < _talk_until:
			level = maxf(level, absf(sin(_t * 17.0)) * 0.75)
		var target := 0.06 + level * 0.9
		mouth.scale.y = lerpf(mouth.scale.y, target, clampf(delta * 20.0, 0.0, 1.0))
		if face_quad != null:
			mouth.visible = mouth.scale.y > 0.1
	if smoke_from != Vector3.ZERO and body.visible:
		_smoke_t -= delta
		if _smoke_t <= 0.0:
			_smoke_t = randf_range(0.5, 1.1)
			var p := _fx_mesh(_sphere_mesh(0.015), Color(0.85, 0.85, 0.88), smoke_from)
			var st := create_tween()
			st.tween_property(p, "position", smoke_from + Vector3(randf_range(-0.03, 0.03), 0.22, 0.02), 1.4)
			st.parallel().tween_property(p, "scale", Vector3.ONE * 2.5, 1.4)
			st.tween_callback(p.queue_free)


## Em pé: anda balançando braços e pernas, ginga o corpo; parado respira e olha em volta;
## braços levantados pelo jogador (Q/E) e emotes por cima.
func _animate_standing(delta: float) -> void:
	if arm_pivots.size() < 2 or leg_pivots.size() < 2:
		return
	arm_kick = move_toward(arm_kick, 0.0, delta * 3.0)
	var moving := walk_speed > 0.1
	if emote in DANCES:
		if moving or sitting:
			stop_emote()
		else:
			_emote_t += delta
			_dance(delta)
			return
	_walk_phase += delta * (5.0 + walk_speed * 2.6) if moving else 0.0
	var amp := clampf(walk_speed / 3.0, 0.0, 1.0)
	var sw := sin(_walk_phase)
	var k := clampf(delta * 12.0, 0.0, 1.0)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var leg := leg_pivots[i]
		leg.rotation.y = lerpf(leg.rotation.y, 0.0, k)
		if sitting:   # sentado: coxa na horizontal, canela para baixo, pés balançando de leve
			leg.rotation.x = lerpf(leg.rotation.x, PI / 2, k)
			leg.rotation.z = lerpf(leg.rotation.z, side * -0.08, k)
			if knee_pivots.size() == 2:
				knee_pivots[i].rotation = knee_pivots[i].rotation.lerp(Vector3(-PI / 2 + sin(_t * 1.3 + i * 2.0) * 0.08, 0, 0), k)
		elif emote in ["bravo", "desmaiar", "mortal"]:
			var lg := _emote_leg(i, side)
			leg.rotation.x = lerpf(leg.rotation.x, lg.x, k)
			leg.rotation.z = lerpf(leg.rotation.z, lg.z, k)
			if knee_pivots.size() == 2:
				knee_pivots[i].rotation = knee_pivots[i].rotation.lerp(Vector3(lg.y, 0, 0), k)
		else:
			leg.rotation.x = lerpf(leg.rotation.x, sw * 0.7 * amp * side, k)
			leg.rotation.z = lerpf(leg.rotation.z, 0.0, k)
			if knee_pivots.size() == 2:   # joelho dobra quando a perna volta (passo de verdade)
				knee_pivots[i].rotation = knee_pivots[i].rotation.lerp(Vector3(-maxf(0.0, cos(_walk_phase) * side) * 1.1 * amp, 0, 0), k)
		var bend := 0.18 + 0.1 * sin(_t * 1.3 + i) if not moving else 0.35 + maxf(0.0, -sw * side) * 0.5
		if sitting:
			bend = 0.8
		var goal: Variant = _hand_goal(i, side)
		if goal != null and emote == "":   # mão no taco, no copo, fazendo um gesto...
			_point_arm(i, side, goal, clampf(delta * 16.0, 0.0, 1.0))
			continue
		_set_stretch(i, lerpf(_arms[i].f, 1.0, k))
		if int(arm_pose[i]) != 0 or emote != "":
			bend = 0.05
		if emote == "palmas":
			bend = 1.15
		elif emote == "pensar" or emote == "facepalm":
			bend = 1.75 if i == 1 else 1.2
		elif emote == "chorar":
			bend = 1.6
		elif emote == "flexao":
			bend = 1.9 if fmod(_emote_t, 0.6) < 0.3 else 1.3
		if elbow_pivots.size() == 2:
			elbow_pivots[i].rotation = elbow_pivots[i].rotation.lerp(Vector3(bend, 0, 0), k)
		var arm := arm_pivots[i]
		# nas poses abaixo x negativo = braço para a FRENTE (-1,5 = reto, na altura do ombro)
		var target := Vector3(sw * 0.7 * amp * side, 0, 0)   # andando: braço contrário à perna do mesmo lado
		if not moving:   # parado: braços pendurados com um balanço leve
			target = Vector3(sin(_t * 1.6 + i) * 0.05, 0, side * (0.06 + sin(_t * 1.1) * 0.03))
		if sitting and int(arm_pose[i]) == 0:   # sentado: mãos no colo
			target = Vector3(-0.3, 0, side * 0.08)
		match int(arm_pose[i]):
			1: target = Vector3(-2.9, 0, side * 0.3)      # para cima
			2: target = Vector3(-0.2, 0, side * 1.45)        # aberto para o lado
			3: target = Vector3(-1.25, 0, side * -0.3)       # para a frente (segurando o taco)
			4: target = Vector3(-1.5, 0, side * -0.12)       # mirando a pistola
		if emote != "":
			target = _emote_arm(i, side, target)
		if i == 1 and arm_kick > 0.0:
			target.x -= arm_kick
		target.x = -target.x   # no Godot, girar +x é que leva para a frente (sem isto todo gesto ia para as costas)
		arm.rotation = arm.rotation.lerp(target, k if arm_kick < 0.05 else minf(1.0, k * 2.5))
	# ginga do corpo e da cabeça
	if not _busy:
		var bob := absf(sw) * 0.06 * amp
		body.position = body.position.lerp(Vector3(0, body_y + bob, 0), k)
		var tonto := Vector2(sin(_t * 1.7 + _phase) + sin(_t * 2.9) * 0.4, sin(_t * 1.2) * 0.7) * bebado * 0.17
		body.rotation.y = lerpf(body.rotation.y, 0.0, k)
		body.rotation.z = lerpf(body.rotation.z, sw * (0.08 + bebado * 0.16) * amp + tonto.x, k)
		body.rotation.x = lerpf(body.rotation.x, -0.08 * amp - lean + tonto.y, k)
		if head_fx != null and bebado > 0.05 and emote == "":
			head_fx.rotation.z = lerpf(head_fx.rotation.z, sin(_t * 1.1 + 1.0) * 0.4 * bebado, delta * 3.0)
		if head_fx != null and emote == "":
			head_fx.rotation.y = lerpf(head_fx.rotation.y, 0.0 if moving else sin(_t * 0.4 + _phase) * 0.35, delta * 2.0)
	if emote != "":
		_emote_t += delta
		_emote_body()


## Sentado na mesa: mãos em repouso, ou presas em algo, ou fazendo um gesto.
func _animate_seated(delta: float) -> void:
	if _arms.size() < 2:
		return
	var k := clampf(delta * 13.0, 0.0, 1.0)
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		var goal: Variant = _hand_goal(i, side)
		if goal != null:
			_point_arm(i, side, goal, k)
			continue
		_set_stretch(i, lerpf(_arms[i].f, 1.0, k))
		var idle := Quaternion.from_euler(Vector3(sin(_t * 1.5 + i * 2.0 + _phase) * 0.03, 0, 0))   # respira com as mãos
		arm_pivots[i].quaternion = arm_pivots[i].quaternion.slerp(idle, k)
		elbow_pivots[i].quaternion = elbow_pivots[i].quaternion.slerp(Quaternion.IDENTITY, k)
	if not _busy:
		body.rotation.z = lerpf(body.rotation.z, (sin(_t * 1.5 + _phase) + sin(_t * 2.6) * 0.4) * bebado * 0.14, k)
		body.rotation.x = lerpf(body.rotation.x, -lean, k)


## Onde a mão deve estar agora, no espaço do corpo (ou null = solta).
func _hand_goal(i: int, side: float) -> Variant:
	if hold[i] != null:
		return body.global_transform.affine_inverse() * (hold[i] as Vector3)
	if gesture == "":
		return null
	var t := _gest_t
	var o := Vector3.INF   # a partir do ombro; x positivo = para fora
	match gesture:
		"palmas":
			o = Vector3(-0.115 + absf(sin(t * 13.0)) * 0.09, 0.02, -0.24)
		"comemorar":
			o = Vector3(0.07 + sin(t * 11.0) * 0.03, 0.27 + absf(sin(t * 11.0)) * 0.07, -0.05)
		"susto":   # mãos para o alto, tremendo
			o = Vector3(0.1 + sin(t * 40.0) * 0.008, 0.24, -0.1)
		"rosto":   # mãos na cara (perdeu feio)
			o = Vector3(-0.07, 0.24 + sin(t * 9.0) * 0.01, -0.25)
		"facepalm":
			if i == 1:
				o = Vector3(-0.12, 0.33, -0.24)
		"pensar":
			o = Vector3(-0.11, 0.12, -0.25) if i == 1 else Vector3(-0.1, -0.06, -0.24)
		"roer":   # nervoso, roendo as unhas
			o = Vector3(-0.1 + sin(t * 23.0) * 0.006, 0.2 + sin(t * 31.0) * 0.008, -0.27)
		"soco":   # soca a mesa
			o = Vector3(0.02, 0.02 + absf(sin(t * 9.0 + i * 1.5)) * 0.18, -0.3)
		"tamborilar":
			if i == 1:
				o = hand_points[i] * Vector3(side, 1, 1) + Vector3(0, maxf(0.0, sin(t * 16.0)) * 0.035, 0)
		"ombros":   # "fazer o quê?"
			o = Vector3(0.17, 0.04 + sin(minf(t * 4.0, PI)) * 0.05, -0.15)
		"beber":   # leva à boca, inclina e volta
			if i == 1:
				o = Vector3(-0.115, 0.17, -0.3)
		"jogar", "apontar":
			if i == 1 and _gest_at != null:
				var to: Vector3 = body.global_transform.affine_inverse() * (_gest_at as Vector3)
				var from: Vector3 = arm_pivots[i].position + hand_points[i]
				if gesture == "apontar":
					var sh: Vector3 = arm_pivots[i].position
					return sh + (to - sh).normalized() * 0.3
				return from.lerp(to, sin(PI * clampf(t / _gest_secs, 0.0, 1.0)))
	if o == Vector3.INF:
		return null
	return arm_pivots[i].position + Vector3(o.x * side, o.y, o.z)


## Faz um gesto com as mãos: palmas, comemorar, susto, rosto, facepalm, pensar, roer, soco, tamborilar,
## ombros, beber, jogar (leva a mão até "at") e apontar.
func gesto(name: String, secs := 1.4, at: Variant = null) -> void:
	gesture = name
	_gest_t = 0.0
	_gest_secs = secs
	_gest_at = at


## Leva a mão ao ponto (espaço do corpo). Longe demais: o braço estica (até 3x) e afina.
func _point_arm(i: int, side: float, goal: Vector3, k: float) -> void:
	var a: Vector3 = _arms[i].elbow
	var b: Vector3 = _arms[i].hand
	var need := (goal - arm_pivots[i].position).length() / ((a.length() + b.length()) * 0.98)
	_set_stretch(i, lerpf(_arms[i].f, clampf(need, 1.0, 3.0), k))
	var f: float = _arms[i].f
	_reach(arm_pivots[i], elbow_pivots[i], a * f, b * f, goal, Vector3(0.9 * side, -0.8, 0.25), k)


func _set_stretch(i: int, f: float) -> void:
	var m: Dictionary = _arms[i]
	if absf(float(m.f) - f) < 0.0005:
		return
	m.f = f
	var thin := 1.0 / sqrt(f)
	for part in ["sup", "inf"]:
		var b: Basis = m[part + "_b"]
		(m[part] as Node3D).basis = Basis(b.x * thin, b.y * f, b.z * thin)
	elbow_pivots[i].position = (m.elbow as Vector3) * f
	for kd in m.kids:
		(kd[0] as Node3D).position = (kd[1] as Vector3) + (m.hand as Vector3) * (f - 1.0)


## Ponto do mundo onde está a palma da mão.
func palm(i: int) -> Vector3:
	return elbow_pivots[i].global_transform * ((_arms[i].hand as Vector3) * float(_arms[i].f))


func play_emote(name: String) -> void:
	stop_emote()
	emote = name
	_emote_t = 0.0
	if name in DANCES:   # entra na batida: quem dança junto fica no mesmo tempo
		_beat0 = fposmod(Time.get_ticks_msec() / 1000.0 * Dancas.BPM[name] / 60.0, 1.0)
		if name == "frevo":
			_umbrella()
	Net.after(self, DANCE_SECS if name in DANCES else 2.4, func():
		if emote == name and _emote_t > 2.0:
			stop_emote())


func stop_emote() -> void:
	if emote == "":
		return
	var was_dance := emote in DANCES
	emote = ""
	if _prop != null:
		_prop.queue_free()
		_prop = null
	body.scale = Vector3.ONE
	if head_fx != null:
		head_fx.position = Vector3.ZERO
	if not was_dance:   # (a dança volta sozinha, suave)
		body.rotation = Vector3.ZERO
		body.position.y = body_y
		if head_fx != null:
			head_fx.rotation = Vector3.ZERO


# ---------------------------------------------------------------- danças (coreografias em dancas.gd)

func _dance(delta: float) -> void:
	if _busy:
		return
	var p := Dancas.pose(emote, _beat0 + _emote_t * Dancas.BPM[emote] / 60.0)
	var k := clampf(delta * lerpf(8.0, 26.0, clampf(_emote_t * 2.0, 0.0, 1.0)), 0.0, 1.0)   # começa macio, depois firme na batida
	body.position = body.position.lerp(Vector3(0, body_y, 0) + p.hip, k)
	body.quaternion = body.quaternion.slerp(Quaternion.from_euler(p.rot), k)
	if head_fx != null:
		head_fx.quaternion = head_fx.quaternion.slerp(Quaternion.from_euler(p.head), k)
	var to_body := body.transform.affine_inverse()
	for i in 2:
		var side := -1.0 if i == 0 else 1.0
		# perna: o pé fica no chão (espaço do boneco), o joelho dobra para a frente
		var foot: Vector3 = to_body * (Vector3(0.09 * side, body_y - 0.264, 0) + p.feet[i])
		_reach(leg_pivots[i], knee_pivots[i], Vector3(0.005 * side, -0.16, 0), Vector3(0, -0.16, 0), foot, Vector3(0.12 * side, 0, -1), k)
		# braço: a mão vai ao ponto pedido, o cotovelo aponta para "pole"
		var h: Vector3 = p.hands[i]
		var po: Vector3 = p.pole
		_set_stretch(i, 1.0)
		_reach(arm_pivots[i], elbow_pivots[i], _arms[i].elbow, _arms[i].hand,
			Vector3(h.x * side, h.y, h.z), Vector3(po.x * side, po.y, po.z), k)


## Dobra um membro de duas partes (a, b = ossos em repouso) para a ponta chegar em "target" (no espaço do corpo).
func _reach(root: Node3D, mid: Node3D, a: Vector3, b: Vector3, target: Vector3, pole: Vector3, k: float) -> void:
	var la := a.length()
	var lb := b.length()
	var d := target - root.position
	var dist := clampf(d.length(), absf(la - lb) + 0.02, (la + lb) * 0.998)
	d = d.normalized() if d.length() > 0.001 else Vector3.DOWN
	var perp := pole - d * pole.dot(d)
	perp = perp.normalized() if perp.length() > 0.001 else d.cross(Vector3.RIGHT).normalized()
	var x := (la * la - lb * lb + dist * dist) / (2.0 * dist)
	var elbow := d * x + perp * sqrt(maxf(la * la - x * x, 0.0))
	var q1 := _turn(a, elbow)
	root.quaternion = root.quaternion.slerp(q1, k)
	mid.quaternion = mid.quaternion.slerp(_turn(b, q1.inverse() * (d * dist - elbow)), k)


static func _turn(from: Vector3, to: Vector3) -> Quaternion:
	var f := from.normalized()
	var t := to.normalized()
	if f.dot(t) < -0.9999:
		return Quaternion(Vector3.BACK, PI)
	return Quaternion(f, t)


## Sombrinha colorida do frevo na mão direita.
func _umbrella() -> void:
	_prop = Node3D.new()
	elbow_pivots[1].add_child(_prop)
	_prop.position = hand_points[1] - elbow_pivots[1].position
	_prop.rotation.x = PI
	_cyl(_prop, 0.006, 0.2, Color(0.9, 0.9, 0.9), Vector3(0, 0.1, 0))
	var cols := [Color(0.9, 0.12, 0.15), Color(1, 0.8, 0.05), Color(0.1, 0.6, 0.25), Color(0.1, 0.35, 0.85)]
	for c in 4:   # cúpula em gomos
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for g in [c, c + 4]:
			var a0: float = g * TAU / 8.0
			var a1: float = (g + 1) * TAU / 8.0
			for v in [Vector3(0, 0.25, 0), Vector3(cos(a0) * 0.17, 0.17, sin(a0) * 0.17), Vector3(cos(a1) * 0.17, 0.17, sin(a1) * 0.17)]:
				st.add_vertex(v)
		st.generate_normals()
		var mi := MeshInstance3D.new()
		mi.mesh = st.commit()
		var m := StandardMaterial3D.new()
		m.albedo_color = cols[c]
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.roughness = 0.6
		mi.material_override = m
		_prop.add_child(mi)
	_apply_layer(_prop)


func _emote_arm(i: int, side: float, cur: Vector3) -> Vector3:
	var t := _emote_t
	match emote:
		"acenar":   # tchau com a mão direita
			if i == 1:
				return Vector3(-2.7, 0, 0.55 + sin(t * 14.0) * 0.4)
		"comemorar":
			return Vector3(-2.9 + sin(t * 12.0) * 0.2, 0, side * 0.35)
		"palmas":
			return Vector3(-0.7, side * (0.42 + sin(t * 18.0) * 0.28), 0)   # palma na frente do peito
		"joinha":
			if i == 1:
				return Vector3(-1.3, 0, -0.2)
		"facepalm":
			if i == 1:
				return Vector3(-1.35, 0.55, 0)   # mão na testa
		"flexao":   # mostra os músculos
			return Vector3(-1.2, 0, side * 1.5) if fmod(t, 0.6) < 0.3 else Vector3(-1.6, 0, side * 1.2)
		"pensar":
			if i == 1:
				return Vector3(-0.85, 0.6, 0)   # mão no queixo
		"chorar":   # mãos no rosto
			return Vector3(-1.35, side * 0.42, 0)
		"bravo":   # braços duros para baixo, punhos tremendo
			return Vector3(0.2 + sin(t * 30.0) * 0.08, 0, side * 0.3)
		"desmaiar":
			return Vector3(-0.3, 0, side * 1.2)
		"mortal":   # agacha com braços para trás, abraça os joelhos no ar, pousa com ta-dá
			if t < 0.25:
				return Vector3(0.9, 0, side * 0.2)
			if t < 1.05:
				return Vector3(-1.3, 0, side * -0.2)
			return Vector3(-2.8, 0, side * -0.55)
	return cur


## Pernas nas danças: x = coxa (frente/trás), y = joelho, z = abrir para o lado.
func _emote_leg(i: int, side: float) -> Vector3:
	var t := _emote_t
	match emote:
		"bravo":   # bate o pé
			return Vector3(0.6 if i == 1 and fmod(t, 0.5) < 0.25 else 0.0, 0, 0)
		"desmaiar":
			return Vector3(0.3, -0.2, side * -0.2)
		"mortal":
			if t < 0.25 or (t > 1.05 and t < 1.25):   # agachado (impulso / pouso)
				return Vector3(0.9, -1.6, side * -0.12)
			if t < 1.05:   # encolhido no ar
				return Vector3(1.4, -2.0, side * -0.1)
			return Vector3(0, 0, side * -0.18)
	return Vector3.ZERO


func _emote_body() -> void:
	var t := _emote_t
	match emote:
		"comemorar":
			body.position.y = body_y + absf(sin(t * 7.0)) * 0.18
		"chorar":
			if head_fx != null:
				head_fx.rotation.x = 0.4 + sin(t * 14.0) * 0.06
			body.scale = Vector3.ONE * (1.0 + sin(t * 14.0) * 0.02)
		"bravo":
			if head_fx != null:
				head_fx.rotation.z = sin(t * 30.0) * 0.06
			body.scale = Vector3(1.05, 0.95, 1.05)
		"mortal":   # mortal para trás: agacha, pula, gira 360° no ar e pousa amassando
			if t < 0.25:
				body.position.y = body_y - t / 0.25 * 0.12
				body.scale = Vector3(1.1, 0.9, 1.1)
			elif t < 1.05:
				var u := (t - 0.25) / 0.8
				body.position.y = body_y + sin(PI * u) * 0.75
				body.rotation.x = TAU * (u * u * (3.0 - 2.0 * u))
				body.scale = Vector3(0.95, 1.08, 0.95)
			elif t < 1.25:
				body.rotation.x = 0.0
				body.position.y = body_y - 0.1
				body.scale = Vector3(1.2, 0.82, 1.2)
			else:
				body.position.y = lerpf(body.position.y, body_y, 0.3)
				body.scale = body.scale.lerp(Vector3.ONE, 0.25)
		"desmaiar":   # cai de costas devagar e volta num pulo
			body.rotation.x = -minf(t * 1.4, 1.3) if t < 1.9 else lerpf(-1.3, 0.0, minf((t - 1.9) * 4.0, 1.0))
		"facepalm", "pensar":
			if head_fx != null:
				head_fx.rotation.x = 0.3
		"rir":
			if head_fx != null:
				head_fx.rotation.x = -0.3 + sin(t * 20.0) * 0.08
			body.scale = Vector3.ONE * (1.0 + sin(t * 20.0) * 0.04)
			talk(0.1)


## Pupilas seguem a câmera (você). Se a câmera estiver atrás da cabeça, os olhos passeiam.
func _move_pupils(delta: float) -> void:
	if pupils.is_empty() or layer == 2:
		return
	_wander_t -= delta
	if _wander_t <= 0.0:   # olhadinhas rápidas para os lados de vez em quando
		_wander_t = randf_range(0.8, 2.6)
		_wander = Vector2(randf_range(-0.7, 0.7), randf_range(-0.4, 0.4))
	var goal := _wander
	var cam := get_viewport().get_camera_3d()
	if cam != null and not eyes.is_empty():
		var e: Node3D = eyes[0]
		var local := e.global_transform.affine_inverse() * cam.global_position
		var dir := local.normalized()
		if dir.z < -0.15:   # câmera na frente do rosto: olha para ela
			goal = Vector2(dir.x, dir.y) / maxf(0.35, -dir.z) * 0.9
			if randf() < 0.004:
				_wander_t = 0.4
	goal = goal.limit_length(1.0)
	_gaze = _gaze.lerp(goal, clampf(delta * 14.0, 0.0, 1.0))
	for p in pupils:
		var r: float = p.get_meta("range", 0.02)
		p.position = Vector3(_gaze.x * r, _gaze.y * r, 0)


## Mexe a boca como se estivesse falando por "secs" segundos.
func talk(secs: float) -> void:
	_talk_until = Time.get_ticks_msec() / 1000.0 + secs


# ---------------------------------------------------------------- reações (física de desenho)

func react(kind: String) -> void:
	if hold[0] == null and hold[1] == null:   # as mãos acompanham
		match kind:
			"win": gesto("comemorar", 2.4)
			"lose": gesto(["rosto", "facepalm", "soco"].pick_random(), 1.8)
			"shock": gesto("susto", 1.1)
			"think": gesto("pensar", 1.6)
			"fold": gesto("ombros", 1.1)
			"allin": gesto("soco", 0.9)
			"check": gesto("tamborilar", 0.7)
	match kind:
		"palmas":
			gesto("palmas", 1.8)
			_nod(0.1)
		"nervoso":
			gesto("roer", 2.2)
			_fidget()
		"rir":
			gesto("facepalm" if randf() < 0.3 else "soco", 1.5)
			_laugh()
		"olho":
			_pop_eyes(0.8)
		"raise": _hop(0.12, 1.18)
		"call": _nod(0.25)
		"tell_good": _smug()      # tell: gostou das cartas (queixo pra cima, estufa o peito)
		"tell_bad": _fidget()     # tell: não gostou (balança a cabeça, inquieto)
		"check":
			_nod(0.15)
		"allin":
			_hop(0.35, 1.35, true)
			_pop_eyes(1.0)
		"fold": _deflate()
		"win": _victory()
		"lose": _lose_species()
		"shock": _shock_species()
		"think": _think()
		"bust": _bust()


## Gargalhada: cabeça para trás e barriga pulando.
func _laugh() -> void:
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_property(head_fx, "rotation:x", -0.35, 0.15)
	for k in 6:
		tw.tween_property(body, "scale", Vector3(1.05, 0.94, 1.05), 0.09)
		tw.tween_property(body, "scale", Vector3(0.97, 1.04, 0.97), 0.09)
	tw.tween_property(head_fx, "rotation:x", 0.0, 0.25)
	tw.parallel().tween_property(body, "scale", Vector3.ONE, 0.2)
	talk(1.2)


func _squash_to(tw: Tween, sy: float, t: float) -> void:
	var sx := 1.0 / sqrt(maxf(sy, 0.05))
	tw.tween_property(body, "scale", Vector3(sx, sy, sx), t)


func _hop(height: float, stretch: float, spin := false) -> void:
	_busy = true
	var tw := create_tween().set_trans(Tween.TRANS_QUAD)
	_squash_to(tw, 0.75, 0.08)   # agacha antes de pular
	tw.set_ease(Tween.EASE_OUT)
	tw.tween_property(body, "position:y", body_y + height, 0.16)
	tw.parallel().tween_property(body, "scale", Vector3(1.0 / sqrt(stretch), stretch, 1.0 / sqrt(stretch)), 0.16)
	if spin:
		tw.parallel().tween_property(head_fx, "rotation:y", TAU, 0.45).from(0.0)
	tw.set_ease(Tween.EASE_IN)
	tw.tween_property(body, "position:y", body_y, 0.14)
	_squash_to(tw, 0.7, 0.06)    # amassa ao cair
	tw.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(body, "scale", Vector3.ONE, 0.45)
	tw.tween_callback(func():
		_busy = false
		head_fx.rotation.y = 0.0)


func _smug() -> void:
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_property(head_fx, "rotation:x", -0.2, 0.18)
	tw.parallel().tween_property(body, "scale", Vector3(1.05, 1.05, 1.05), 0.18)
	tw.tween_interval(0.6)
	tw.tween_property(head_fx, "rotation:x", 0.0, 0.3)
	tw.parallel().tween_property(body, "scale", Vector3.ONE, 0.3)


func _fidget() -> void:
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	for k in 3:
		tw.tween_property(head_fx, "rotation:y", 0.14, 0.09)
		tw.tween_property(head_fx, "rotation:y", -0.14, 0.09)
	tw.tween_property(head_fx, "rotation:y", 0.0, 0.1)


func _nod(amount: float) -> void:
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_property(head_fx, "rotation:x", amount, 0.12)
	tw.tween_property(head_fx, "rotation:x", 0.0, 0.2)


func _pop_eyes(t: float) -> void:
	if eyes.is_empty():
		return
	_popping = true
	for e in eyes:
		var base: Vector3 = e.get_meta("base")
		var tw := create_tween().set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
		tw.tween_property(e, "scale", Vector3(2.0, 2.0, 2.0), 0.35)
		tw.parallel().tween_property(e, "position", base + Vector3(0, 0.03, -0.12), 0.35)
		tw.tween_interval(t * 0.5)
		tw.set_trans(Tween.TRANS_BACK)
		tw.tween_property(e, "scale", Vector3.ONE, 0.25)
		tw.parallel().tween_property(e, "position", base, 0.25)
	if mouth != null:   # queixo cai
		var mt := create_tween()
		mt.tween_property(mouth, "scale:y", 1.6, 0.15)
		mt.tween_interval(t * 0.6)
		mt.tween_property(mouth, "scale:y", 0.06, 0.2)
	Net.after(self, t + 0.4, func(): _popping = false)


func _deflate() -> void:
	_busy = true
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	_squash_to(tw, 0.72, 0.35)
	tw.parallel().tween_property(head_fx, "rotation:x", 0.45, 0.35)
	tw.tween_interval(0.7)
	tw.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(body, "scale", Vector3.ONE, 0.6)
	tw.parallel().tween_property(head_fx, "rotation:x", 0.0, 0.6)
	tw.tween_callback(func(): _busy = false)
	_drop(Color(0.5, 0.8, 1.0), Vector3(0.13, 0.4, -0.08))   # gota de suor


## Vitória: sobe em cima da mesa, esbugalha os olhos, dá um mortal para trás e volta para a cadeira.
func _victory() -> void:
	_busy = true
	var home := position
	var top := home + Vector3(0, 0.78, -0.55)   # pés em cima do tampo da mesa
	var tw := create_tween().set_trans(Tween.TRANS_QUAD)
	_squash_to(tw, 0.7, 0.1)                          # agacha
	tw.set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "position", home.lerp(top, 0.5) + Vector3(0, 0.45, 0), 0.22)
	tw.parallel().tween_property(body, "scale", Vector3(0.82, 1.35, 0.82), 0.22)
	tw.set_ease(Tween.EASE_IN)
	tw.tween_property(self, "position", top, 0.18)   # pousa na mesa
	_squash_to(tw, 0.65, 0.06)
	tw.tween_callback(func(): _pop_eyes(1.6))         # olhos saltam
	tw.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(body, "scale", Vector3.ONE, 0.35)
	# mortal para trás
	tw.set_trans(Tween.TRANS_QUAD)
	_squash_to(tw, 0.7, 0.08)
	tw.set_ease(Tween.EASE_OUT)
	tw.tween_property(self, "position:y", top.y + 0.55, 0.3)
	tw.parallel().tween_property(body, "scale", Vector3(0.85, 1.25, 0.85), 0.3)
	var axis := "rotation:x"   # mortal para trás (padrão)
	match species():
		"cat", "raccoon", "critter": axis = "rotation:y"   # pirueta
		"owl", "lion": axis = "rotation:z"                # estrela de lado
	tw.parallel().tween_property(body, axis, TAU * 0.5, 0.3).from(0.0)
	tw.set_ease(Tween.EASE_IN)
	tw.tween_property(self, "position:y", top.y, 0.3)
	tw.parallel().tween_property(body, axis, TAU, 0.3)
	tw.parallel().tween_property(body, "scale", Vector3.ONE, 0.3)
	tw.tween_callback(func():
		body.rotation = Vector3.ZERO
		_confetti()
		if species() == "hippo" or species() == "frog":   # barriga balança / pulinhos extras
			_wobble())
	_squash_to(tw, 0.7, 0.06)
	tw.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(body, "scale", Vector3.ONE, 0.4)
	tw.tween_interval(1.0)
	# volta para a cadeira
	tw.set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(self, "position", home.lerp(top, 0.5) + Vector3(0, 0.35, 0), 0.25)
	tw.tween_property(self, "position", home, 0.2)
	_squash_to(tw, 0.75, 0.06)
	tw.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(body, "scale", Vector3.ONE, 0.4)
	tw.tween_callback(func(): _busy = false)


func _confetti() -> void:
	for i in 18:
		var c := Color.from_hsv(randf(), 0.8, 1.0)
		var bx := BoxMesh.new()
		bx.size = Vector3(0.03, 0.03, 0.005)
		var p := _fx_mesh(bx, c, Vector3(0, 0.45, 0))
		var dir := Vector3(randf_range(-1, 1), randf_range(0.8, 1.6), randf_range(-1, 1)).normalized() * randf_range(0.4, 0.7)
		var ct := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		ct.tween_property(p, "position", p.position + dir, 0.5)
		ct.parallel().tween_property(p, "rotation", Vector3(randf() * 9, randf() * 9, randf() * 9), 1.1)
		ct.set_ease(Tween.EASE_IN)
		ct.tween_property(p, "position:y", p.position.y + dir.y - 0.6, 0.6)
		ct.tween_callback(p.queue_free)


func _win() -> void:
	_busy = true
	var tw := create_tween().set_trans(Tween.TRANS_QUAD)
	for k in 2:
		_squash_to(tw, 0.75, 0.07)
		tw.set_ease(Tween.EASE_OUT)
		tw.tween_property(body, "position:y", body_y + 0.3, 0.18)
		tw.parallel().tween_property(body, "scale", Vector3(0.85, 1.3, 0.85), 0.18)
		if k == 1:
			tw.parallel().tween_property(body, "rotation:y", TAU, 0.36).from(0.0)
		tw.set_ease(Tween.EASE_IN)
		tw.tween_property(body, "position:y", body_y, 0.16)
	_squash_to(tw, 0.7, 0.06)
	tw.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(body, "scale", Vector3.ONE, 0.5)
	tw.tween_callback(func():
		_busy = false
		body.rotation.y = 0.0)
	# confete
	for i in 14:
		var c := Color.from_hsv(randf(), 0.8, 1.0)
		var bx := BoxMesh.new()
		bx.size = Vector3(0.03, 0.03, 0.005)
		var p := _fx_mesh(bx, c, Vector3(0, 0.45, 0))
		var dir := Vector3(randf_range(-1, 1), randf_range(0.8, 1.6), randf_range(-1, 0.3)).normalized() * randf_range(0.35, 0.6)
		var ct := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		ct.tween_property(p, "position", p.position + dir, 0.5)
		ct.parallel().tween_property(p, "rotation", Vector3(randf() * 9, randf() * 9, randf() * 9), 1.1)
		ct.set_ease(Tween.EASE_IN)
		ct.tween_property(p, "position:y", p.position.y + dir.y - 0.5, 0.6)
		ct.tween_callback(p.queue_free)


func _lose() -> void:
	_busy = true
	var tw := create_tween()
	_squash_to(tw, 0.85, 0.1)
	for k in 8:   # treme de raiva
		tw.tween_property(head_fx, "position:x", 0.02 if k % 2 == 0 else -0.02, 0.04)
	tw.tween_property(head_fx, "position:x", 0.0, 0.04)
	tw.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(body, "scale", Vector3.ONE, 0.4)
	tw.tween_callback(func(): _busy = false)
	# fumaça saindo pelas orelhas
	for i in 6:
		for s in [-1.0, 1.0]:
			var p := _fx_mesh(_sphere_mesh(0.03), Color(0.95, 0.95, 0.95), Vector3(0.2 * s, 0.25, 0))
			p.scale = Vector3.ZERO
			var st := create_tween()
			st.tween_interval(i * 0.12)
			st.tween_property(p, "scale", Vector3.ONE * 1.6, 0.4)
			st.parallel().tween_property(p, "position", Vector3(0.32 * s, 0.5, 0), 0.4)
			st.tween_property(p, "scale", Vector3.ZERO, 0.2)
			st.tween_callback(p.queue_free)


func _wobble() -> void:
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	for k in 4:
		tw.tween_property(body, "scale", Vector3(1.15, 0.88, 1.15), 0.1)
		tw.tween_property(body, "scale", Vector3(0.9, 1.1, 0.9), 0.1)
	tw.tween_property(body, "scale", Vector3.ONE, 0.15)


func _tears() -> void:
	for i in 8:
		for s in [-1.0, 1.0]:
			var d := _fx_mesh(_sphere_mesh(0.018), Color(0.4, 0.7, 1.0), Vector3(0.08 * s, 0.6, -0.18))
			d.scale = Vector3.ZERO
			var st := create_tween()
			st.tween_interval(i * 0.15)
			st.tween_property(d, "scale", Vector3.ONE, 0.05)
			st.tween_property(d, "position", Vector3(0.16 * s, 0.2, -0.2), 0.4).set_ease(Tween.EASE_IN)
			st.tween_callback(d.queue_free)


## Perder a mão: cada bicho do seu jeito.
func _lose_species() -> void:
	var tw := create_tween().set_trans(Tween.TRANS_BACK)
	match species():
		"tortoise":   # se esconde no casco
			_busy = true
			tw.tween_property(head_fx, "scale", Vector3(0.35, 0.35, 0.35), 0.25)
			tw.parallel().tween_property(head_fx, "position:y", -0.2, 0.25).as_relative()
			tw.tween_interval(1.2)
			tw.tween_property(head_fx, "scale", Vector3.ONE, 0.35)
			tw.parallel().tween_property(head_fx, "position:y", 0.2, 0.35).as_relative()
			tw.tween_callback(func(): _busy = false)
		"owl":   # cabeça girando, tonta
			tw.set_trans(Tween.TRANS_SINE)
			tw.tween_property(head_fx, "rotation:y", TAU * 2.0, 1.2).from(0.0)
			tw.tween_callback(func(): head_fx.rotation.y = 0.0)
		"frog":   # derrete numa poça
			_busy = true
			tw.tween_property(body, "scale", Vector3(1.6, 0.35, 1.6), 0.4)
			tw.tween_interval(1.0)
			tw.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
			tw.tween_property(body, "scale", Vector3.ONE, 0.7)
			tw.tween_callback(func(): _busy = false)
		"bulldog", "hippo", "lion":   # murcha e chora
			tw.set_trans(Tween.TRANS_SINE)
			tw.tween_property(head_fx, "rotation:x", 0.45, 0.3)
			tw.tween_interval(1.3)
			tw.tween_property(head_fx, "rotation:x", 0.0, 0.4)
			_tears()
		"critter":   # chapéu voa e ele balança a cabeça
			tw.set_trans(Tween.TRANS_SINE)
			for k in 6:
				tw.tween_property(head_fx, "rotation:y", 0.4 if k % 2 == 0 else -0.4, 0.09)
			tw.tween_property(head_fx, "rotation:y", 0.0, 0.1)
			_hop(0.06, 1.1)
		_:
			tw.kill()
			_lose()


## Susto: cada bicho do seu jeito.
func _shock_species() -> void:
	var tw := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	match species():
		"owl":   # cabeça vira 180°
			tw.tween_property(head_fx, "rotation:y", PI, 0.2)
			tw.tween_interval(0.6)
			tw.tween_property(head_fx, "rotation:y", 0.0, 0.3)
		"tortoise":   # pescoço estica
			tw.tween_property(head_fx, "position:y", 0.18, 0.2).as_relative()
			tw.tween_interval(0.7)
			tw.tween_property(head_fx, "position:y", -0.18, 0.3).as_relative()
			_pop_eyes(0.8)
		"frog":   # olhos gigantes
			tw.kill()
			_pop_eyes(1.8)
			for e in eyes:
				var et := create_tween().set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
				et.tween_property(e, "scale", Vector3(3.0, 3.0, 3.0), 0.4)
		"hippo":   # cai para trás
			tw.tween_property(body, "rotation:x", -0.9, 0.25)
			tw.tween_interval(0.8)
			tw.set_trans(Tween.TRANS_ELASTIC)
			tw.tween_property(body, "rotation:x", 0.0, 0.6)
		"cat":   # pulo de gato assustado
			tw.kill()
			_hop(0.45, 1.5)
			_pop_eyes(1.0)
		"bulldog":   # bochechas tremendo
			tw.set_trans(Tween.TRANS_SINE)
			for k in 10:
				tw.tween_property(head_fx, "rotation:z", 0.15 if k % 2 == 0 else -0.15, 0.04)
			tw.tween_property(head_fx, "rotation:z", 0.0, 0.05)
		"lion":   # juba arrepia
			tw.tween_property(head_fx, "scale", Vector3(1.3, 1.3, 1.3), 0.15)
			tw.tween_interval(0.6)
			tw.tween_property(head_fx, "scale", Vector3.ONE, 0.3)
			_pop_eyes(0.8)
		"critter":   # gira no lugar
			tw.kill()
			_hop(0.2, 1.3, true)
		_:
			tw.kill()
			_pop_eyes(1.2)
			_hop(0.08, 1.25)


func _think() -> void:
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	tw.tween_property(head_fx, "rotation:z", 0.25, 0.3)
	tw.tween_interval(0.5)
	tw.tween_property(head_fx, "rotation:z", 0.0, 0.3)


## Eliminado: estrelinhas girando na cabeça, depois some numa nuvem ("puf!").
func _bust() -> void:
	_busy = true
	var orbit := Node3D.new()
	orbit.position = Vector3(0, 0.45, 0)
	head_fx.add_child(orbit)
	for k in 5:
		var star := BoxMesh.new()
		star.size = Vector3(0.05, 0.05, 0.05)
		var a := TAU * k / 5.0
		var mi := MeshInstance3D.new()
		mi.mesh = star
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = Color(1, 0.9, 0.2)
		mi.material_override = m
		mi.position = Vector3(cos(a) * 0.2, 0, sin(a) * 0.2)
		mi.rotation_degrees = Vector3(45, 0, 45)
		mi.layers = layer
		orbit.add_child(mi)
	var tw := create_tween()
	tw.tween_property(orbit, "rotation:y", TAU * 4, 2.2)
	tw.parallel().tween_property(head_fx, "rotation:z", 0.3, 0.3)
	tw.tween_callback(orbit.queue_free)
	tw.tween_callback(func():
		for i in 10:   # nuvem de fumaça
			var p := _fx_mesh(_sphere_mesh(0.09), Color(0.85, 0.85, 0.85), Vector3(randf_range(-0.2, 0.2), randf_range(-0.4, 0.1), randf_range(-0.1, 0.1)))
			p.scale = Vector3.ZERO
			var pt := create_tween().set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
			pt.tween_property(p, "scale", Vector3.ONE * randf_range(1.2, 2.0), 0.25)
			pt.tween_property(p, "scale", Vector3.ZERO, 0.4)
			pt.tween_callback(p.queue_free))
	tw.tween_property(body, "scale", Vector3(1.4, 0.02, 1.4), 0.2)
	tw.tween_callback(func(): body.visible = false)


## Volta ao normal (depois de ser eliminado e receber fichas de novo).
func revive() -> void:
	body.visible = true
	body.scale = Vector3.ONE
	head_fx.rotation = Vector3.ZERO
	_busy = false


func _drop(c: Color, pos: Vector3) -> void:
	var p := _fx_mesh(_sphere_mesh(0.025), c, pos)
	p.scale = Vector3(1, 1.4, 1)
	var tw := create_tween().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.tween_property(p, "position:y", pos.y - 0.3, 0.7)
	tw.tween_callback(p.queue_free)


func _sphere_mesh(r: float) -> SphereMesh:
	var s := SphereMesh.new()
	s.radius = r
	s.height = r * 2
	s.radial_segments = 10
	s.rings = 5
	return s


## Efeito solto (fumaça, confete...) preso à cabeça.
func _fx_mesh(mesh: Mesh, c: Color, pos: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = c
	mi.material_override = m
	mi.position = pos
	mi.layers = layer
	head_fx.add_child(mi)
	return mi


# ---------------------------------------------------------------- pólvora (levou tiro da pistola)

var _scorched := {}   # material → cor original

## Fica todo preto de pólvora, só o branco dos olhos aparece; solta fumacinha. Volta ao normal depois de secs.
## (cada boneco tem os próprios materiais: só escurece a cor deles e depois devolve)
func scorch(secs := 3.6) -> void:
	if not _scorched.is_empty():
		return
	var keep := {}
	for p in pupils:   # pupila e brilhinho continuam
		for m in (p as Node).find_children("*", "MeshInstance3D", true, false):
			keep[m] = true
	for e in eyes:   # branco do olho continua branco
		for c in (e as Node).get_children():
			if c is MeshInstance3D:
				keep[c] = true
				break
	for m in find_children("*", "MeshInstance3D", true, false):
		var mat := (m as MeshInstance3D).material_override as BaseMaterial3D
		if keep.has(m) or mat == null or mat == _outline:
			continue
		_scorched[mat] = mat.albedo_color
		mat.albedo_color = Color(0.05, 0.04, 0.035, mat.albedo_color.a)
		mat.rim = 0.1
	for k in 6:   # fumaça saindo da cabeça
		Net.after(self, k * 0.35, _soot_puff)
	Net.after(self, secs, func():
		for mat in _scorched:
			(mat as BaseMaterial3D).albedo_color = _scorched[mat]
			(mat as BaseMaterial3D).rim = 0.35
		_scorched.clear())

func _soot_puff() -> void:
	if head == null or not is_inside_tree():
		return
	var mi := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.06
	sm.height = 0.12
	mi.mesh = sm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.25, 0.25, 0.25, 0.8)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mi.material_override = m
	mi.layers = layer
	get_tree().current_scene.add_child(mi)
	mi.global_position = head.global_position + Vector3(randf_range(-0.1, 0.1), 0.25, randf_range(-0.1, 0.1))
	var tw := mi.create_tween().set_parallel()
	tw.tween_property(mi, "global_position", mi.global_position + Vector3(randf_range(-0.2, 0.2), 0.7, 0), 1.2)
	tw.tween_property(mi, "scale", Vector3.ONE * 2.5, 1.2)
	tw.tween_property(m, "albedo_color:a", 0.0, 1.2)
	tw.chain().tween_callback(mi.queue_free)