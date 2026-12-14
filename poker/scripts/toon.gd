## Boneco cartoon (bicho ou humano) com "física de desenho animado":
## respira, pisca, estica e amassa, os olhos saltam, sai fumaça, estrelas giram...
## Montado só com formas simples + contorno preto (casca invertida), sombreado "toon".
extends Node3D

var look: Dictionary = {}
var layer := 1
var body: Node3D        # tudo que estica/amassa (pivô no assento da cadeira)
var head: Node3D        # pescoço: o main.gd gira para olhar
var head_fx: Node3D     # efeitos por cima do olhar (tremer, girar, inclinar)
var eyes: Array = []    # nós dos olhos (piscar / saltar)
var mouth: MeshInstance3D
var face_quad: MeshInstance3D   # só humanos: o rosto desenhado pela pessoa
var mic_level := 0.0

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
	body.position = Vector3(0, 0.45, 0)
	add_child(body)
	_build_body()
	head = Node3D.new()
	head.position = Vector3(0, 0.6, 0)
	body.add_child(head)
	head_fx = Node3D.new()
	head.add_child(head_fx)
	_build_head()
	_apply_layer(self)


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
	# tronco gordinho (camisa)
	_ball(body, 0.2, shirt, Vector3(0, 0.3, 0), Vector3(1.0, 1.2, 0.85))
	if sp == "tortoise":   # casco nas costas
		_ball(body, 0.26, Color(0.4, 0.3, 0.15), Vector3(0, 0.33, 0.13), Vector3(1.05, 1.2, 0.7))
		_ball(body, 0.2, Color(0.55, 0.42, 0.2), Vector3(0, 0.34, 0.2), Vector3(1.0, 1.15, 0.5))
	# braços até a mesa, luvas brancas de desenho animado
	for s in [-1.0, 1.0]:
		var shoulder := Vector3(0.17 * s, 0.48, 0)
		var elbow := Vector3(0.26 * s, 0.28, -0.14)
		var hand := Vector3(0.17 * s, 0.4, -0.36)
		_limb(body, shoulder, elbow, 0.045, arm)
		_limb(body, elbow, hand, 0.045, arm)
		_ball(body, 0.065, Color(0.98, 0.98, 0.96), hand, Vector3(1.0, 0.85, 1.2))
		# pernas (quase escondidas pela mesa) e sapatões
		_limb(body, Vector3(0.1 * s, 0.05, 0), Vector3(0.11 * s, 0.05, -0.34), 0.06, shirt.darkened(0.5))
		_limb(body, Vector3(0.11 * s, 0.05, -0.34), Vector3(0.11 * s, -0.36, -0.38), 0.055, shirt.darkened(0.5))
		_ball(body, 0.08, Color(0.12, 0.08, 0.06), Vector3(0.11 * s, -0.4, -0.44), Vector3(1.0, 0.6, 1.5))
	# rabos
	if sp == "raccoon":
		for k in 6:
			var f := k / 5.0
			var col := Color(0.15, 0.15, 0.17) if k % 2 == 0 else skin
			_ball(body, 0.075 - f * 0.015, col, Vector3(0.18 + f * 0.2, 0.05 + f * 0.25 + sin(f * 3.0) * 0.05, 0.15 + f * 0.08))
	elif sp == "cat":
		for k in 7:
			var f := k / 6.0
			_ball(body, 0.04, skin, Vector3(0.2 + f * 0.12, 0.05 + f * 0.4, 0.15 + sin(f * 4.0) * 0.08))


func _build_head() -> void:
	var skin: Color = look.get("skin", Color.WHITE)
	var sp := species()
	var hs := Vector3.ONE
	match sp:
		"tortoise": hs = Vector3(0.9, 0.95, 1.05)
		"owl": hs = Vector3(1.12, 1.0, 1.0)
		"bulldog": hs = Vector3(1.25, 0.95, 1.0)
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
	for s in [-1.0, 1.0]:
		var eye := Node3D.new()
		eye.position = Vector3(ex * s, ey, -0.15)
		eye.set_meta("base", eye.position)
		head_fx.add_child(eye)
		_ball(eye, er, Color(1, 1, 1), Vector3.ZERO, Vector3(1.0, 1.18, 0.7))
		if iris != Color(0.05, 0.05, 0.05):
			_ball(eye, er * 0.55, iris, Vector3(0, 0, -er * 0.55), Vector3(1, 1, 0.5), false)
		_ball(eye, er * 0.35, Color(0.03, 0.03, 0.03), Vector3(0, 0, -er * 0.7), Vector3(1, 1.2, 0.5), false)
		_ball(eye, er * 0.12, Color(1, 1, 1), Vector3(er * 0.15, er * 0.2, -er * 0.82), Vector3.ONE, false)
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
			# gravata borboleta
			for s in [-1.0, 1.0]:
				_cone(body, 0.05, 0.09, Color(0.85, 0.15, 0.2), Vector3(0.045 * s, 0.56, -0.15), Vector3(0, 0, 90 * s))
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
	mouth.scale = Vector3(1, 0.06, 0.4)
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


## Mexe a boca como se estivesse falando por "secs" segundos.
func talk(secs: float) -> void:
	_talk_until = Time.get_ticks_msec() / 1000.0 + secs


# ---------------------------------------------------------------- reações (física de desenho)

func react(kind: String) -> void:
	match kind:
		"raise": _hop(0.12, 1.18)
		"call": _nod(0.25)
		"check":
			_nod(0.15)
		"allin":
			_hop(0.35, 1.35, true)
			_pop_eyes(1.0)
		"fold": _deflate()
		"win": _victory()
		"lose": _lose()
		"shock":
			_pop_eyes(1.2)
			_hop(0.08, 1.25)
		"think": _think()
		"bust": _bust()


func _squash_to(tw: Tween, sy: float, t: float) -> void:
	var sx := 1.0 / sqrt(maxf(sy, 0.05))
	tw.tween_property(body, "scale", Vector3(sx, sy, sx), t)


func _hop(height: float, stretch: float, spin := false) -> void:
	_busy = true
	var tw := create_tween().set_trans(Tween.TRANS_QUAD)
	_squash_to(tw, 0.75, 0.08)   # agacha antes de pular
	tw.set_ease(Tween.EASE_OUT)
	tw.tween_property(body, "position:y", 0.45 + height, 0.16)
	tw.parallel().tween_property(body, "scale", Vector3(1.0 / sqrt(stretch), stretch, 1.0 / sqrt(stretch)), 0.16)
	if spin:
		tw.parallel().tween_property(head_fx, "rotation:y", TAU, 0.45).from(0.0)
	tw.set_ease(Tween.EASE_IN)
	tw.tween_property(body, "position:y", 0.45, 0.14)
	_squash_to(tw, 0.7, 0.06)    # amassa ao cair
	tw.set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)
	tw.tween_property(body, "scale", Vector3.ONE, 0.45)
	tw.tween_callback(func():
		_busy = false
		head_fx.rotation.y = 0.0)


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
	get_tree().create_timer(t + 0.4).timeout.connect(func(): _popping = false)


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
	tw.parallel().tween_property(body, "rotation:x", TAU * 0.5, 0.3).from(0.0)
	tw.set_ease(Tween.EASE_IN)
	tw.tween_property(self, "position:y", top.y, 0.3)
	tw.parallel().tween_property(body, "rotation:x", TAU, 0.3)
	tw.parallel().tween_property(body, "scale", Vector3.ONE, 0.3)
	tw.tween_callback(func():
		body.rotation.x = 0.0
		_confetti())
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
		tw.tween_property(body, "position:y", 0.45 + 0.3, 0.18)
		tw.parallel().tween_property(body, "scale", Vector3(0.85, 1.3, 0.85), 0.18)
		if k == 1:
			tw.parallel().tween_property(body, "rotation:y", TAU, 0.36).from(0.0)
		tw.set_ease(Tween.EASE_IN)
		tw.tween_property(body, "position:y", 0.45, 0.16)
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
