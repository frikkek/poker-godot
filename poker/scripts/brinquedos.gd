## Brinquedos do salão: bolas, dados, pato, cesta de basquete, cama elástica, caça-níqueis, dardos e o botão vermelho.
## O host simula os objetos soltos e manda as posições; quem segura decide onde o objeto está.
extends Node3D

const Sfx := preload("res://scripts/sfx.gd")
const Roupas := preload("res://scripts/roupas.gd")

const CESTA := Vector3(11.05, 1.95, -3.6)
const CAMA := Vector3(-33.9, 0.0, -9.9)      # no quintal
const ALVO := Vector3(-11.55, 1.2, -6.4)
const BOTAO := Vector3(-2.3, 0.0, 0.75)
const CACA := [Vector3(-11.2, 0, 2.1), Vector3(-11.2, 0, 3.1), Vector3(-11.2, 0, 4.1)]
const APOSTA := 50
const TAMBOR := 0.172                    # raio do tambor dos símbolos
const SIMBOLOS := ["porco", "sete", "cereja", "limao", "sino", "estrela"]
const PAGA := [40, 25, 15, 15, 15, 15]   # três iguais (vezes a aposta); dois iguais devolvem a aposta

var lobby: Node3D                # o lobby.gd
var toys: Array = []             # {body, holder (id de quem segura, 0 = ninguém), r, goal}
var holding := -1                # o que eu estou segurando (índice em toys)
var machines: Array = []         # {node, lever, reels: [[nós]...], busy}
var button: Node3D
var lona: Node3D                 # pano do pula-pula: afunda quando alguém cai nele
var disco := 0.0
var lunar := 0.0
var _btn_cd := 0.0
var _basket_cd := 0.0
var _disco_lights: Array = []
var _snd_t := {}


static func model(name: String) -> Node3D:
	var n := (load("res://assets/models/%s.glb" % name) as PackedScene).instantiate() as Node3D
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var m := (mi as MeshInstance3D).mesh
		for i in m.get_surface_count():
			var src := m.surface_get_material(i) as BaseMaterial3D
			if src == null:
				continue
			src.roughness = 0.5
			if src.resource_name.begins_with("botao") or src.resource_name in ["creme", "seta"]:
				src.emission_enabled = true
				src.emission = src.albedo_color
				src.emission_energy_multiplier = 0.55
			elif src.resource_name in ["carro_vermelho", "acrilico", "bola_vermelha"]:   # laca e acrílico: brilho por cima da cor
				src.roughness = 0.22
				src.clearcoat_enabled = true
				src.clearcoat = 0.9
				src.clearcoat_roughness = 0.08
			elif src.resource_name == "cromado":
				src.metallic = 0.55
				src.roughness = 0.2
			if src.resource_name in ["ouro", "metal"]:
				src.metallic = 0.8
				src.roughness = 0.25
			elif src.resource_name == "luz":
				src.emission_enabled = true
				src.emission = src.albedo_color
				src.emission_energy_multiplier = 1.6
	return n


func _solid(shape: Shape3D, at: Vector3) -> StaticBody3D:
	var b := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = shape
	b.add_child(cs)
	add_child(b)
	b.position = at
	return b


func _cyl_shape(r: float, h: float) -> CylinderShape3D:
	var c := CylinderShape3D.new()
	c.radius = r
	c.height = h
	return c


func _box_shape(s: Vector3) -> BoxShape3D:
	var b := BoxShape3D.new()
	b.size = s
	return b


func setup(l: Node3D) -> void:
	lobby = l
	# cesta na parede da direita (com uma tabela que rebate)
	var hoop := model("cesta")
	hoop.position = CESTA
	hoop.rotation.y = PI / 2
	add_child(hoop)
	_solid(_box_shape(Vector3(0.06, 0.8, 1.1)), CESTA + Vector3(0.33, 0.3, 0))
	for k in 10:   # aro de bolinhas: a bola bate e escapa de verdade
		var s := SphereShape3D.new()
		s.radius = 0.02
		_solid(s, CESTA + Vector3(cos(TAU * k / 10.0), 0, sin(TAU * k / 10.0)) * 0.235)
	var cama := model("cama_elastica")
	cama.position = CAMA
	add_child(cama)
	lona = cama.find_child("Lona", true, false)
	_solid(_cyl_shape(1.12, 0.36), CAMA + Vector3(0, 0.16, 0))
	var board := model("alvo")
	board.position = ALVO
	board.rotation.y = -PI / 2
	add_child(board)
	_solid(_box_shape(Vector3(0.06, 1.0, 1.0)), ALVO - Vector3(0.02, 0, 0))
	button = model("botao")
	button.position = BOTAO
	add_child(button)
	_solid(_cyl_shape(0.2, 0.8), BOTAO + Vector3(0, 0.4, 0))
	var sign: Node3D = preload("res://scripts/plaquinha.gd").nova("NÃO\nAPERTE", 0.052)   # presa no pedestal, virada para o salão
	sign.position = BOTAO + Vector3(0, 0.52, 0.17)
	sign.rotation.x = -0.12
	add_child(sign)
	for p in CACA:
		_machine(p)
	# objetos soltos
	_toy("praia", CAMA + Vector3(-2.0, 0.4, 1.6), 0.24, 0.12, 0.75)
	_toy("basquete", Vector3(9.4, 0.3, -3.2), 0.14, 0.6, 0.78)
	_toy("basquete", Vector3(9.4, 0.3, -4.1), 0.14, 0.6, 0.78)
	_toy("dado", Vector3(-30.2, 0.3, -3.2), 0.17, 0.5, 0.35)
	_toy("dado", Vector3(-29.7, 0.3, -2.7), 0.17, 0.5, 0.35)
	_toy("pato", Vector3(-28.8, 0.4, -3.4), 0.2, 0.3, 0.6)
	_toy("praia", Vector3(-28.0, 0.4, -14.6), 0.24, 0.16, 0.7)   # bola do quintal
	_toy("basquete", Vector3(-29.2, 0.3, -14.2), 0.14, 0.45, 0.75)


## As bolas soltas (o gol do quintal olha para elas).
func bolas() -> Array:
	return toys.filter(func(t): return t.kind in ["praia", "basquete"]).map(func(t): return t.body)


func _toy(kind: String, at: Vector3, r: float, mass: float, bounce: float) -> void:
	var b := RigidBody3D.new()
	b.mass = mass
	b.collision_layer = 1
	b.collision_mask = 1 | 8
	b.continuous_cd = true
	b.contact_monitor = true
	b.max_contacts_reported = 2
	var pm := PhysicsMaterial.new()
	pm.bounce = bounce
	pm.friction = 0.6
	b.physics_material_override = pm
	b.linear_damp = 0.9 if kind == "praia" else 0.15   # a de praia plana no ar
	b.angular_damp = 0.6
	if kind == "praia":
		b.gravity_scale = 0.45
	var cs := CollisionShape3D.new()
	if kind == "dado":
		cs.shape = _box_shape(Vector3.ONE * r * 2.0)
	else:
		var s := SphereShape3D.new()
		s.radius = r
		cs.shape = s
	b.add_child(cs)
	if kind in ["dado", "pato"]:
		var m := model(kind)
		if kind == "pato":
			m.position.y = -0.06
		b.add_child(m)
	else:
		var mi := MeshInstance3D.new()
		var sm := SphereMesh.new()
		sm.radius = r
		sm.height = r * 2.0
		mi.mesh = sm
		var mt := StandardMaterial3D.new()
		mt.albedo_texture = _ball_texture(kind)
		mt.roughness = 0.35 if kind == "praia" else 0.7
		mi.material_override = mt
		b.add_child(mi)
	add_child(b)
	b.position = at
	b.freeze_mode = RigidBody3D.FREEZE_MODE_KINEMATIC
	b.freeze = Net.is_client()   # no cliente só segue o host
	var i := toys.size()
	toys.append({"body": b, "holder": 0, "r": r, "kind": kind, "goal": Transform3D(Basis.IDENTITY, at), "home": at})
	b.body_entered.connect(func(_o: Node):
		if b.linear_velocity.length() > 0.8:
			_thud(i, clampf(b.linear_velocity.length() / 6.0, 0.1, 1.0)))


func _ball_texture(kind: String) -> ImageTexture:
	const W := 256
	const H := 128
	var img := Image.create(W, H, false, Image.FORMAT_RGB8)
	var cols := [Color(0.95, 0.2, 0.2), Color(1, 1, 1), Color(1, 0.82, 0.15), Color(1, 1, 1), Color(0.15, 0.5, 0.95), Color(1, 1, 1)]
	for y in H:
		for x in W:
			var u := x / float(W)
			var v := y / float(H)
			var c: Color
			if kind == "praia":
				c = cols[int(u * 6.0) % 6] if v > 0.06 and v < 0.94 else Color(1, 1, 1)
			else:   # basquete: gomos com costura preta
				c = Color(0.87, 0.42, 0.13)
				var seam: float = minf(absf(v - 0.5) * 2.0, absf(fposmod(u * 2.0 + 0.5, 1.0) - 0.5) * 2.0 * maxf(sin(v * PI), 0.05))
				var arc: float = absf(absf(sin(u * TAU)) * 0.62 - absf(v - 0.5) * 2.0)
				if seam < 0.022 or (arc < 0.03 and absf(cos(u * TAU)) < 0.85):
					c = Color(0.1, 0.07, 0.05)
			img.set_pixel(x, y, c)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)


func _thud(i: int, vol: float) -> void:
	var now := Time.get_ticks_msec()
	if now - int(_snd_t.get(i, 0)) < 120:
		return
	_snd_t[i] = now
	lobby._play_at(Sfx.get_sound("mola" if toys[i].kind == "pato" else "quique"), toys[i].body.global_position, 0.5, linear_to_db(vol) - 6.0)


# ---------------------------------------------------------------- pegar e jogar

func _me() -> int:
	return 1 if Net.mode == Net.Mode.SOLO else multiplayer.get_unique_id()


## Brinquedo solto mais perto do ponto.
func nearest(p: Vector3, reach: float) -> int:
	var best := -1
	for i in toys.size():
		var d: float = (toys[i].body as Node3D).global_position.distance_to(p) - float(toys[i].r)
		if toys[i].holder == 0 and d < reach:
			reach = d
			best = i
	return best


func grab(i: int) -> void:
	holding = i
	_set_holder(i, _me())
	Net.lobby_event_send("pega", [i])
	lobby._play_at(Sfx.cartoon("guardar"), toys[i].body.global_position, 0.4, -8.0)


func drop(vel: Vector3) -> void:
	if holding < 0:
		return
	var i := holding
	holding = -1
	var p: Vector3 = toys[i].body.global_position
	_release(i, p, vel)
	Net.lobby_event_send("solta", [i, p.x, p.y, p.z, vel.x, vel.y, vel.z])


func _set_holder(i: int, id: int) -> void:
	toys[i].holder = id
	var b: RigidBody3D = toys[i].body
	b.freeze = true
	b.collision_layer = 0


func _release(i: int, p: Vector3, vel: Vector3) -> void:
	var b: RigidBody3D = toys[i].body
	toys[i].holder = 0
	b.collision_layer = 1
	b.global_position = p
	if Net.is_client():
		toys[i].goal.origin = p
		return
	b.freeze = false
	b.linear_velocity = vel.limit_length(14.0)
	b.angular_velocity = Vector3(randf_range(-6, 6), randf_range(-3, 3), randf_range(-6, 6))


## Um amigo saiu do mundo segurando algo.
func forget(id: int) -> void:
	for i in toys.size():
		if toys[i].holder == id:
			_release(i, toys[i].body.global_position, Vector3.ZERO)


func pack() -> Array:
	var out: Array = []
	for t in toys:
		var b: Node3D = t.body
		var q := b.global_basis.get_rotation_quaternion()
		out.append([b.global_position.x, b.global_position.y, b.global_position.z, q.x, q.y, q.z, q.w])
	return out


func unpack(list: Array) -> void:
	for i in mini(list.size(), toys.size()):
		var s: Array = list[i]
		toys[i].goal = Transform3D(Basis(Quaternion(s[3], s[4], s[5], s[6]).normalized() if absf(s[3]) + absf(s[4]) + absf(s[5]) + absf(s[6]) > 0.1 else Quaternion.IDENTITY), Vector3(s[0], s[1], s[2]))


func _physics_process(delta: float) -> void:
	_btn_cd -= delta
	_basket_cd -= delta
	for i in toys.size():
		var t: Dictionary = toys[i]
		var b: RigidBody3D = t.body
		if t.holder != 0:
			var hand := Vector3.INF
			if i == holding:
				hand = lobby.hand_point(1)
			elif lobby.remotes.has(t.holder):
				hand = lobby.remotes[t.holder].toon.palm(1)
			if hand != Vector3.INF:
				b.global_position = b.global_position.lerp(hand + Vector3(0, float(t.r) * 0.6, 0), clampf(delta * 22.0, 0.0, 1.0))
		elif Net.is_client():
			b.global_transform = b.global_transform.interpolate_with(t.goal, clampf(delta * 14.0, 0.0, 1.0))
		else:
			if b.global_position.y < lobby.casa.chao(b.global_position) - 1.0 or lobby.casa.sala_de(b.global_position) == "" or b.global_position.y > 4.0:
				b.linear_velocity = Vector3.ZERO   # escapou da sala: volta
				b.global_position = t.home
			if absf(b.global_position.y - CAMA.y - 0.35 - t.r) < 0.12 and Vector2(b.global_position.x - CAMA.x, b.global_position.z - CAMA.z).length() < 0.95 and b.linear_velocity.y < -0.5:
				b.linear_velocity.y = minf(absf(b.linear_velocity.y) * 1.05 + 1.0, 6.5)
				_boing(b.global_position)
			_kick(b, t)
		if t.kind == "basquete" and _basket_cd <= 0.0 and t.holder == 0:
			var rel := b.global_position - CESTA
			if Vector2(rel.x, rel.z).length() < 0.17 and rel.y < -0.05 and rel.y > -0.3 and (Net.is_client() or b.linear_velocity.y < 0.0):
				_basket_cd = 1.5
				_basket()
	for i in _disco_lights.size():
		var l: OmniLight3D = _disco_lights[i]
		l.light_color = Color.from_hsv(fposmod(Time.get_ticks_msec() / 900.0 + i * 0.27, 1.0), 0.9, 1.0)
		l.position = Vector3(sin(Time.get_ticks_msec() / 700.0 + i * 1.6) * 6.0, 2.6, cos(Time.get_ticks_msec() / 830.0 + i * 1.6) * 4.0)
	if disco > 0.0:
		disco -= delta
		if disco <= 0.0:
			for l in _disco_lights:
				l.queue_free()
			_disco_lights.clear()
	lunar = maxf(0.0, lunar - delta)


## Quem anda para cima da bola chuta.
func _kick(b: RigidBody3D, t: Dictionary) -> void:
	var who: Array = [[lobby.player, lobby.player.velocity]]
	for r in lobby.remotes.values():
		who.append([r.node, Basis(Vector3.UP, r.yaw) * Vector3(0, 0, -float(r.walk))])
	for n in lobby.npcs:
		who.append([n, n.velocity if not n.down else Vector3.ZERO])
	for w in who:
		if not is_instance_valid(w[0]):
			continue
		var d := b.global_position - (w[0] as Node3D).global_position
		var v: Vector3 = w[1]
		if d.y < 0.9 and d.y > -0.4 and Vector2(d.x, d.z).length() < 0.3 + float(t.r) and Vector2(v.x, v.z).length() > 0.5:
			d.y = 0
			b.linear_velocity = d.normalized() * (Vector2(v.x, v.z).length() * 1.5 + 0.6) + Vector3(0, 1.2, 0)


func _boing(p: Vector3) -> void:
	lobby._play_at(Sfx.get_sound("mola"), p, 0.9, -5.0)
	if lona != null:
		var tw := create_tween()
		tw.tween_property(lona, "position:y", 0.312 - 0.14, 0.07).set_ease(Tween.EASE_OUT)
		tw.tween_property(lona, "position:y", 0.312, 0.7).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)


## Pulo na cama elástica: devolve a velocidade para cima (ou -1 se não estou nela).
func bounce(p: Vector3, vy: float) -> float:
	if Vector2(p.x - CAMA.x, p.z - CAMA.z).length() > 1.0 or p.y < 0.25 or p.y > 0.6:
		return -1.0
	_boing(p)
	return clampf(absf(vy) * 1.1 + 1.0, 3.4, 5.4)


func _basket() -> void:
	popup("CESTA!", CESTA + Vector3(-0.2, 0.45, 0), Color(1, 0.75, 0.2))
	lobby._play_at(Sfx.get_sound("palmas"), CESTA, 2.0, -4.0)
	confetti(CESTA, 24)
	lobby.crowd(CESTA, ["palmas", "win"])


# ---------------------------------------------------------------- interação (tecla F)

## O que dá para fazer aqui: {hint, act} ou {}.
func option(p: Vector3) -> Dictionary:
	if holding >= 0:
		return {}
	if Vector2(p.x - BOTAO.x, p.z - BOTAO.z).length() < 0.95:
		return {"hint": "[F] Apertar mesmo assim", "act": press}
	for i in machines.size():
		if Vector2(p.x - CACA[i].x, p.z - CACA[i].z).length() < 1.05 and absf(p.z - CACA[i].z) < 0.55:
			return {"hint": "[F] Caça-níquel (%d fichas) — você tem %s" % [APOSTA, Settings.fmt(Settings.fichas)], "act": play.bind(i)}
	if Vector2(p.x - ALVO.x, p.z - ALVO.z).length() < 3.6 and lobby.held == null and p.x > ALVO.x + 0.5:
		return {"hint": "[F] Pegar um dardo", "act": lobby.take_dart}
	var t := nearest(p + Vector3(0, 0.4, 0), 0.75)
	if t >= 0 and lobby.held == null:
		return {"hint": "[F] Pegar", "act": grab.bind(t)}
	return {}


# ---------------------------------------------------------------- caça-níquel

func _machine(p: Vector3) -> void:
	var n := model("caca_niquel")
	n.position = p
	n.rotation.y = -PI / 2
	add_child(n)
	_solid(_box_shape(Vector3(0.6, 1.7, 0.75)), p + Vector3(0, 0.85, 0))
	var reels: Array = []
	for k in 3:
		var holder := Node3D.new()   # tambor de verdade: roda no eixo e os seis símbolos vão passando pela janela
		holder.position = Vector3((k - 1) * 0.175, 1.12, -0.115)
		n.add_child(holder)
		var back := MeshInstance3D.new()
		var bm := CylinderMesh.new()
		bm.top_radius = TAMBOR
		bm.bottom_radius = TAMBOR
		bm.height = 0.156
		bm.radial_segments = 48
		back.mesh = bm
		back.rotation.z = PI / 2
		back.material_override = _flat(Color(1, 0.97, 0.88), 0.3)
		holder.add_child(back)
		for q in 6:
			var casa := Node3D.new()
			casa.rotation.x = -TAU * q / 6.0
			holder.add_child(casa)
			var sy := _symbol(SIMBOLOS[q])
			sy.position.z = -TAMBOR - 0.006
			casa.add_child(sy)
		holder.rotation.x = TAU * ((k + machines.size()) % 6) / 6.0
		reels.append(holder)
	machines.append({"node": n, "lever": n.find_child("Alavanca", true, false), "reels": reels, "busy": false})


func _flat(c: Color, glow := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.4
	if glow > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = glow
	return m


func _piece(p: Node3D, mesh: Mesh, c: Color, at: Vector3, sc := Vector3.ONE) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = _flat(c, 0.25)
	mi.position = at
	mi.scale = sc
	p.add_child(mi)
	return mi


func _symbol(kind: String) -> Node3D:
	var n := Node3D.new()
	var s := SphereMesh.new()
	s.radius = 0.05
	s.height = 0.1
	s.radial_segments = 16
	s.rings = 8
	match kind:
		"porco":
			_piece(n, s, Color(1, 0.62, 0.7), Vector3.ZERO, Vector3(1.15, 1.05, 0.4))
			_piece(n, s, Color(0.95, 0.4, 0.52), Vector3(0, -0.01, -0.015), Vector3(0.55, 0.4, 0.3))
			for x in [-1.0, 1.0]:
				_piece(n, s, Color(1, 0.62, 0.7), Vector3(0.042 * x, 0.05, 0), Vector3(0.35, 0.45, 0.25))
				_piece(n, s, Color(0.05, 0.03, 0.04), Vector3(0.022 * x, 0.02, -0.018), Vector3(0.14, 0.18, 0.12))
		"sete":
			var l := Label3D.new()
			l.text = "7"
			l.font_size = 72
			l.pixel_size = 0.0022
			l.outline_size = 14
			l.modulate = Color(0.95, 0.08, 0.1)
			l.outline_modulate = Color(1, 0.85, 0.3)
			l.rotation.y = PI
			n.add_child(l)
		"cereja":
			for x in [-1.0, 1.0]:
				_piece(n, s, Color(0.9, 0.05, 0.12), Vector3(0.03 * x, -0.025, 0), Vector3(0.6, 0.6, 0.35))
			var c := CylinderMesh.new()
			c.top_radius = 0.003
			c.bottom_radius = 0.003
			c.height = 0.07
			for x in [-1.0, 1.0]:
				_piece(n, c, Color(0.2, 0.55, 0.2), Vector3(0.016 * x, 0.02, 0)).rotation.z = 0.45 * x
		"limao":
			_piece(n, s, Color(1, 0.9, 0.15), Vector3.ZERO, Vector3(1.05, 0.75, 0.4))
			_piece(n, s, Color(1, 0.9, 0.15), Vector3(0.05, 0, 0), Vector3(0.3, 0.25, 0.25))
		"sino":
			var c := CylinderMesh.new()
			c.top_radius = 0.018
			c.bottom_radius = 0.052
			c.height = 0.08
			_piece(n, c, Color(1, 0.76, 0.15), Vector3(0, 0.005, 0), Vector3(1, 1, 0.35))
			_piece(n, s, Color(1, 0.76, 0.15), Vector3(0, 0.04, 0), Vector3(0.42, 0.42, 0.3))
			_piece(n, s, Color(0.6, 0.35, 0.05), Vector3(0, -0.045, 0), Vector3(0.25, 0.25, 0.25))
		"estrela":
			var st := SurfaceTool.new()
			st.begin(Mesh.PRIMITIVE_TRIANGLES)
			var pts := Roupas._star(0.062)
			var tri := Geometry2D.triangulate_polygon(pts)
			for i in range(0, tri.size(), 3):
				Roupas._tri(st, [Vector3(pts[tri[i]].x, pts[tri[i]].y, 0), Vector3(pts[tri[i + 1]].x, pts[tri[i + 1]].y, 0), Vector3(pts[tri[i + 2]].x, pts[tri[i + 2]].y, 0)], Vector3.FORWARD)
			_piece(n, st.commit(), Color(0.55, 0.3, 0.95), Vector3.ZERO)
	return n


## Quanto paga este resultado (vezes a aposta).
static func pays(r: Array) -> int:
	if r[0] == r[1] and r[1] == r[2]:
		return PAGA[r[0]]
	return 1 if r[0] == r[1] or r[1] == r[2] or r[0] == r[2] else 0


func play(i: int) -> void:
	if machines[i].busy:
		return
	if Settings.fichas < APOSTA:
		popup("sem fichas", CACA[i] + Vector3(0.5, 1.9, 0), Color(1, 0.4, 0.3))
		return
	Settings.set_fichas(Settings.fichas - APOSTA)
	var r := [randi() % 6, randi() % 6, randi() % 6]
	spin(i, r, true)
	Net.lobby_event_send("caca", [i, r[0], r[1], r[2]])


func spin(i: int, r: Array, mine: bool) -> void:
	var m: Dictionary = machines[i]
	if m.busy:
		return
	m.busy = true
	var at: Vector3 = CACA[i] + Vector3(0.3, 1.2, 0)
	lobby._play_at(Sfx.get_sound("alavanca"), at, 1.2, -4.0)
	if m.lever != null:
		var tw := create_tween().set_trans(Tween.TRANS_BACK)
		tw.tween_property(m.lever, "rotation:x", -1.1, 0.18)
		tw.tween_property(m.lever, "rotation:x", 0.0, 0.45)
	for k in 3:
		var h: Node3D = m.reels[k]
		var de := h.rotation.x
		var ate := TAU * (3 + k * 2 + floorf(de / TAU)) + TAU * int(r[k]) / 6.0
		var tw := create_tween()
		tw.tween_property(h, "rotation:x", ate + 0.09, 1.1 + k * 0.62).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
		tw.tween_property(h, "rotation:x", ate, 0.16).set_trans(Tween.TRANS_SINE)
		tw.tween_callback(func(): lobby._play_at(Sfx.get_sound("dardo"), at, 0.3, -8.0))
	Net.after(self, 2.75, func():
		m.busy = false
		var x := pays(r)
		if x > 0:
			if mine:
				Settings.set_fichas(Settings.fichas + APOSTA * x)
			popup("+%s" % Settings.fmt(APOSTA * x), CACA[i] + Vector3(0.45, 1.75, 0), Color(1, 0.85, 0.3))
			lobby._play_at(Sfx.get_sound("moedas"), at, 1.7, -2.0)
			if x > 1:
				lobby._play_at(Sfx.get_sound("sino"), at, 2.0)
				confetti(at, 40)
				lobby.crowd(at, ["win", "palmas", "shock"]))


# ---------------------------------------------------------------- botão vermelho

func press() -> void:
	if _btn_cd > 0.0:
		return
	var k := randi() % 6
	button_effect(k)
	Net.lobby_event_send("botao", [k])


func button_effect(k: int) -> void:
	_btn_cd = 9.0
	var cap := button.find_child("Botao", true, false) as Node3D
	if cap != null:
		var y := cap.position.y
		var tw := create_tween()
		tw.tween_property(cap, "position:y", y - 0.06, 0.07)
		tw.tween_property(cap, "position:y", y, 0.25).set_trans(Tween.TRANS_ELASTIC)
	var at := BOTAO + Vector3(0, 1.3, 0)
	lobby._play_at(Sfx.get_sound("botao"), at, 0.5)
	Net.after(self, 0.35, _surprise.bind(k, at))


func _surprise(k: int, at: Vector3) -> void:
	lobby._play_at(Sfx.get_sound("gongo" if k in [1, 3] else "esquisito"), at, 2.5, 0.0)
	match k:
		0:
			popup("FESTA!", at, Color(1, 0.5, 0.8))
			for q in 5:
				confetti(Vector3(randf_range(-7, 7), 2.4, randf_range(-5, 5)), 40)
			lobby.crowd(at, ["palmas", "win"], 99.0)
		1:
			popup("PISTA DE DANÇA!", at, Color(0.5, 0.9, 1))
			_start_disco()
		2:
			popup("QUÁ?", at, Color(1, 0.85, 0.2))
			_ducks()
		3:
			popup("GRAVIDADE DA LUA", at, Color(0.8, 0.85, 1))
			lunar = 14.0
		4:
			popup("CABEÇUDOS!", at, Color(0.7, 1, 0.6))
			lobby.big_heads(12.0)
		_:
			popup("Eu avisei para não apertar.", at, Color(1, 1, 1))
			Net.after(self, 2.0, popup.bind("(não aconteceu nada)", at, Color(0.7, 0.7, 0.7)))


func _start_disco() -> void:
	disco = 14.0
	if not _disco_lights.is_empty():
		return
	for i in 4:
		var l := OmniLight3D.new()
		l.omni_range = 7.0
		l.light_energy = 5.0
		add_child(l)
		_disco_lights.append(l)
	lobby.everyone_dance()


## Chuva de patinhos (cada PC tem a sua; somem depois).
func _ducks() -> void:
	for q in 16:
		Net.after(self, q * 0.12, func():
			var b := RigidBody3D.new()
			b.mass = 0.1
			b.collision_layer = 0
			b.collision_mask = 1
			var pm := PhysicsMaterial.new()
			pm.bounce = 0.6
			b.physics_material_override = pm
			var cs := CollisionShape3D.new()
			var s := SphereShape3D.new()
			s.radius = 0.09
			cs.shape = s
			b.add_child(cs)
			var m := model("pato")
			m.scale = Vector3.ONE * 0.45
			b.add_child(m)
			add_child(b)
			b.global_position = Vector3(BOTAO.x + randf_range(-3, 3), 2.8, BOTAO.z + randf_range(-3, 3))
			b.angular_velocity = Vector3(randf_range(-5, 5), randf_range(-5, 5), randf_range(-5, 5))
			lobby._play_at(Sfx.get_sound("mola"), b.global_position, 0.6, -12.0)
			var tw := b.create_tween()
			tw.tween_interval(9.0)
			tw.tween_property(m, "scale", Vector3.ONE * 0.01, 0.4)
			tw.tween_callback(b.queue_free))


# ---------------------------------------------------------------- dardos

func throw_dart(from: Vector3, vel: Vector3, mine: bool) -> void:
	var d := model("dardo")
	add_child(d)
	d.global_position = from
	d.scale = Vector3.ONE * 1.6
	d.set_meta("v", vel)
	d.set_meta("mine", mine)
	_fly.call_deferred(d)


func _fly(d: Node3D) -> void:
	var v: Vector3 = d.get_meta("v")
	var age := 0.0
	while age < 3.0 and is_instance_valid(d) and is_inside_tree():
		await get_tree().physics_frame
		if not is_instance_valid(d) or not is_inside_tree():
			return
		var dt := get_physics_process_delta_time()
		age += dt
		v.y -= 4.0 * dt
		var next := d.global_position + v * dt
		d.look_at(d.global_position + v, Vector3.UP if absf(v.normalized().y) < 0.99 else Vector3.RIGHT)
		if d.global_position.x > ALVO.x and next.x <= ALVO.x + 0.04:   # chegou na parede do alvo
			var f := (d.global_position.x - ALVO.x - 0.04) / maxf(d.global_position.x - next.x, 0.0001)
			d.global_position = d.global_position.lerp(next, clampf(f, 0.0, 1.0))
			var r := Vector2(d.global_position.y - ALVO.y, d.global_position.z - ALVO.z).length()
			var pts := score(r)
			lobby._play_at(Sfx.get_sound("dardo"), d.global_position, 0.4)
			popup("NA MOSCA! 100" if pts == 100 else (str(pts) if pts > 0 else "errou"), d.global_position + Vector3(0.2, 0.25, 0), Color(1, 0.85, 0.3) if pts > 0 else Color(0.8, 0.8, 0.8))
			if pts == 100:
				confetti(d.global_position, 30)
				lobby.crowd(ALVO, ["palmas", "shock"])
			break
		var q := PhysicsRayQueryParameters3D.create(d.global_position, next, 1)
		var hit := get_world_3d().direct_space_state.intersect_ray(q)
		if not hit.is_empty():
			d.global_position = hit.position
			lobby._play_at(Sfx.get_sound("dardo"), d.global_position, 0.4, -4.0)
			if hit.collider.has_method("say"):   # espetou um bicho
				hit.collider.toon.react("shock")
				hit.collider.say("Ai! Isso é meu traseiro, não o alvo!", 2.0)
			break
		d.global_position = next
	if is_instance_valid(d):
		Net.after(d, 14.0, d.queue_free)


static func score(r: float) -> int:
	for s in [[0.06, 100], [0.15, 50], [0.25, 30], [0.35, 20], [0.45, 10]]:
		if r <= s[0]:
			return s[1]
	return 0


# ---------------------------------------------------------------- efeitos

func popup(text: String, at: Vector3, c: Color) -> void:
	var l := Label3D.new()
	l.text = text
	l.font_size = 64
	l.pixel_size = 0.0035
	l.outline_size = 16
	l.modulate = c
	l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	l.no_depth_test = true
	l.add_to_group("rotulo")
	add_child(l)
	l.global_position = at
	l.scale = Vector3.ONE * 0.2
	var tw := l.create_tween()
	tw.tween_property(l, "scale", Vector3.ONE, 0.3).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw.tween_interval(1.1)
	tw.tween_property(l, "position:y", at.y + 0.35, 0.5)
	tw.parallel().tween_property(l, "modulate:a", 0.0, 0.5)
	tw.tween_callback(l.queue_free)


func confetti(at: Vector3, n: int) -> void:
	var p := CPUParticles3D.new()
	p.one_shot = true
	p.explosiveness = 0.9
	p.amount = n
	p.lifetime = 2.2
	p.direction = Vector3.UP
	p.spread = 70.0
	p.initial_velocity_min = 1.5
	p.initial_velocity_max = 3.6
	p.gravity = Vector3(0, -3.2, 0)
	p.damping_min = 0.6
	p.damping_max = 1.4
	p.particle_flag_rotate_y = true
	p.angle_max = 360.0
	p.scale_amount_min = 0.6
	var q := QuadMesh.new()
	q.size = Vector2(0.045, 0.03)
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	q.material = m
	p.mesh = q
	var g := Gradient.new()
	g.offsets = [0.0, 0.2, 0.4, 0.6, 0.8]
	g.colors = [Color(1, 0.25, 0.3), Color(1, 0.8, 0.2), Color(0.3, 0.85, 0.4), Color(0.3, 0.6, 1), Color(0.9, 0.4, 0.95)]
	g.interpolation_mode = Gradient.GRADIENT_INTERPOLATE_CONSTANT
	p.color_initial_ramp = g
	add_child(p)
	p.global_position = at
	p.emitting = true
	Net.after(p, 3.0, p.queue_free)


func event(kind: String, data: Array, from: int) -> void:
	match kind:
		"pega":
			if data.size() == 1 and int(data[0]) >= 0 and int(data[0]) < toys.size():
				var i := int(data[0])
				if i == holding:   # os dois pegaram ao mesmo tempo: fica com quem o host viu
					if Net.is_host():
						return
					holding = -1
				_set_holder(i, from)
		"solta":
			if data.size() == 7 and int(data[0]) >= 0 and int(data[0]) < toys.size() and toys[int(data[0])].holder == from:
				_release(int(data[0]), Vector3(data[1], data[2], data[3]), Vector3(data[4], data[5], data[6]))
		"caca":
			if data.size() == 4 and int(data[0]) >= 0 and int(data[0]) < machines.size():
				spin(int(data[0]), [posmod(int(data[1]), 6), posmod(int(data[2]), 6), posmod(int(data[3]), 6)], false)
		"botao":
			if data.size() == 1 and _btn_cd <= 0.5:
				button_effect(int(data[0]))
		"dardo":
			if data.size() == 6:
				throw_dart(Vector3(data[0], data[1], data[2]), Vector3(data[3], data[4], data[5]).limit_length(20.0), false)
