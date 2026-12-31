## Pistola de pólvora: revólver cartoon próprio (modelo do Blender). O cano aponta para -Z;
## o nó "Boca" fica na saída do tiro.
extends RefCounted

const Sfx := preload("res://scripts/sfx.gd")


static func make(tipo := "pistola") -> Node3D:
	var g := Node3D.new()
	g.name = "Pistola"
	if tipo == "escopeta":   # dois canos (tools/blender_armas.py): os cartuchos acompanham os canos quando ela abre
		var e := (load("res://assets/models/item_escopeta.glb") as PackedScene).instantiate() as Node3D
		e.name = "Escopeta"
		g.add_child(e)
		var canos := e.find_child("Canos", true, false) as Node3D
		for k in 2:
			var c := e.find_child("Cart%d" % k, true, false) as Node3D
			var onde := c.position - canos.position
			c.get_parent().remove_child(c)
			c.owner = null
			canos.add_child(c)
			c.position = onde
		var b := Node3D.new()
		b.name = "Boca"
		b.position = Vector3(0, 0.049, -0.52)
		g.add_child(b)
		return g
	# revólver modelado no Blender (tools/blender_armas.py): peças "Tambor" e "Cao" animam no tiro
	var model := (load("res://assets/models/revolver.glb") as PackedScene).instantiate() as Node3D
	model.name = "Revolver"
	g.add_child(model)
	var mouth := Node3D.new()
	mouth.name = "Boca"
	mouth.position = Vector3(0, 0.03, -0.23)
	g.add_child(mouth)
	return g


## Animação do tiro: o tambor gira uma câmara (1/6 de volta) e o cão bate.
static func fire_anim(g: Node3D) -> void:
	var drum := g.find_child("Tambor", true, false) as Node3D
	if drum != null:
		var tw := drum.create_tween()
		tw.tween_property(drum, "rotation:z", drum.rotation.z + TAU / 6.0, 0.18).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	var hammer := g.find_child("Cao", true, false) as Node3D
	if hammer != null:
		var t2 := hammer.create_tween()
		t2.tween_property(hammer, "rotation:x", 0.6, 0.02)   # armado, bate e volta a armar
		t2.tween_property(hammer, "rotation:x", 0.0, 0.03)
		t2.tween_interval(0.12)
		t2.tween_property(hammer, "rotation:x", 0.0, 0.05)
	var body := g.get_node_or_null("Revolver") as Node3D
	if body != null:   # o revólver todo dá uma esticadinha de desenho
		var t3 := body.create_tween()
		t3.tween_property(body, "scale", Vector3(0.9, 1.1, 1.18), 0.05)
		t3.tween_property(body, "scale", Vector3.ONE, 0.4).set_trans(Tween.TRANS_ELASTIC).set_ease(Tween.EASE_OUT)

static func _m(c: Color, rough: float, metal := 0.0) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = rough
	m.metallic = metal
	return m


static func _cyl(p: Node3D, top: float, bottom: float, h: float, pos: Vector3, m: Material) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = top      # rodado: "top" fica para a frente (-Z)
	cm.bottom_radius = bottom
	cm.height = h
	mi.mesh = cm
	mi.material_override = m
	mi.rotation.x = -PI / 2
	mi.position = pos
	p.add_child(mi)
	return mi


static func _box(p: Node3D, size: Vector3, pos: Vector3, m: Material, rot := Vector3.ZERO) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = m
	mi.position = pos
	mi.rotation = rot
	p.add_child(mi)


## Põe a pistola na mão direita de um boneco em pé (no pivô do cotovelo).
static func na_mao(t: Node3D) -> Node3D:
	if t.elbow_pivots.size() < 2:
		return null
	var g := make()
	g.position = Vector3(0.01, -0.15, -0.03)
	g.rotation.x = -PI / 2   # cano saindo da mão, no rumo do antebraço; com o braço erguido o cabo fica para baixo
	t.elbow_pivots[1].add_child(g)
	return g


## Braço na tela segurando a arma (1ª pessoa): manga da camisa + mão, com as cores do boneco.
static func braco(rig: Node3D, toon: Node3D, look: Dictionary) -> void:
	var skin: Color = look.get("skin", Color(0.98, 0.9, 0.78))
	var shirt: Color = skin   # sem manga comprida o antebraço é a pele (ou o pelo)
	var tipo := preload("res://scripts/roupas.gd").tipo(look)
	if tipo in ["terno", "farda"]:
		shirt = preload("res://scripts/roupas.gd").cor_traje(look)
	elif tipo in ["longa"] or (tipo == "" and look.get("species", "human") == "human"):
		shirt = look.get("shirt", Color(0.9, 0.75, 0.2))
		if look.has("camisa"):
			shirt = preload("res://scripts/roupas.gd").cor(look.camisa)
	var hand := MeshInstance3D.new()
	var hs := SphereMesh.new()
	hs.radius = 0.042
	hs.height = 0.08
	hand.mesh = hs
	hand.material_override = toon._mat(skin)   # mesmo material do boneco (com contorno)
	hand.position = Vector3(0, -0.055, 0.075)
	rig.add_child(hand)
	var sleeve := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.042
	cm.bottom_radius = 0.05
	cm.height = 0.5
	sleeve.mesh = cm
	sleeve.material_override = toon._mat(shirt)
	sleeve.position = Vector3(0.04, -0.22, 0.28)
	sleeve.rotation = Vector3(-0.88, 0.0, -0.15)   # sai da mão para baixo/trás, em direção ao ombro
	rig.add_child(sleeve)


## Efeito do tiro: clarão, BANG!, fumaça na boca do cano e um POF onde acertou. boca() devolve onde está o cano agora (ou null).
static func mecanismo(host: Node, origem: Vector3, tipo: String) -> void:
	if DisplayServer.get_name() == "headless" or not host.is_inside_tree():
		return
	# O estalo vem depois do estampido. Só perto do jogador, sem som extra nas rajadas.
	var cam := host.get_viewport().get_camera_3d()
	if cam == null or cam.global_position.distance_squared_to(origem) > 25.0:
		return
	if tipo == "pistola":
		Net.after(host, 0.09, func(): toca(host, Sfx.get_sound("clique"), origem, 0.0, -13.0))
	elif tipo == "escopeta":
		Net.after(host, 0.13, func(): toca(host, Sfx.get_sound("bate_metal"), origem, 0.0, -17.0))


static func efeito(host: Node, from: Vector3, hit: Vector3, remote: bool, camera: Camera3D, boca: Callable, tipo := "pistola") -> void:
	var grande := tipo == "escopeta"
	toca(host, Sfx.get_sound("escopeta") if grande else Sfx.bang(), from, 0.0, 3.0 if grande else 0.0)
	mecanismo(host, from, tipo)
	clarao(host, from, (0.75 if grande else 0.42) * (1.5 if remote else 1.0))
	bala(host, from, hit)
	for k in 6:   # fiozinho de fumaça saindo do cano depois do tiro
		Net.after(host, 0.12 + k * 0.12, func():
			var q: Variant = boca.call()
			var p: Vector3 = q if q != null else from
			fumaca(host, p, 0.025, Color(0.9, 0.9, 0.88, 0.6), Vector3(randf_range(-0.03, 0.03), 0.25, 0)))
	var flash := OmniLight3D.new()
	flash.light_color = Color(1, 0.75, 0.3)
	flash.light_energy = 1.6
	flash.omni_range = 3.0
	host.add_child(flash)
	flash.global_position = from
	Net.after(flash, 0.08, flash.queue_free)
	for spot in [from, hit]:
		for k in 5:
			var small: bool = spot == from and not remote
			fumaca(host, spot, 0.028 if small else 0.06, Color(0.85, 0.85, 0.8, 0.7) if spot == from else Color(0.15, 0.15, 0.15, 0.8),
				Vector3(randf_range(-0.3, 0.3), randf_range(0.1, 0.5), randf_range(-0.3, 0.3)) * (0.6 if small else 1.0))
	var word := Label3D.new()
	word.text = "KABUM!" if grande else "BANG!"
	word.font_size = 64
	word.pixel_size = 0.0016 if not remote else 0.004
	word.outline_size = 14
	word.modulate = Color(1, 0.85, 0.2)
	word.outline_modulate = Color(0.6, 0.1, 0.05)
	word.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	word.no_depth_test = not remote
	host.add_child(word)
	word.global_position = from + (Vector3(0, 0.25, 0) if remote else Vector3(0, 0.1, 0) - camera.global_transform.basis.x * 0.05)
	word.scale = Vector3.ONE * 0.3
	var tw2 := word.create_tween()
	tw2.tween_property(word, "scale", Vector3.ONE, 0.12).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
	tw2.tween_interval(0.35)
	tw2.tween_property(word, "modulate:a", 0.0, 0.3)
	tw2.tween_callback(word.queue_free)


## A bala que se vê: um risco curto e brilhante que corre do cano até onde bateu.
static func bala(host: Node, de: Vector3, ate: Vector3, tam := 1.0) -> void:
	var d := de.distance_to(ate)
	if d < 0.5 or DisplayServer.get_name() == "headless":
		return
	var n := MeshInstance3D.new()
	var c := CapsuleMesh.new()
	c.radius = 0.014 * tam
	c.height = minf(0.34, d * 0.5) * tam
	c.radial_segments = 6
	c.rings = 2
	n.mesh = c
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(1.0, 0.86, 0.45)
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(n)
	var dir := (ate - de) / d
	n.global_transform = Transform3D(Basis(Quaternion(Vector3.UP, dir)), de + dir * c.height * 0.5)
	var tw := n.create_tween()
	tw.tween_property(n, "global_position", ate - dir * c.height * 0.5, clampf(d / 75.0, 0.04, 0.5))
	tw.tween_callback(n.queue_free)


static var _nuvem: GradientTexture2D
static var _raios: ImageTexture


static func _macio(tex: Texture2D, tam: float, cor: Color) -> MeshInstance3D:
	var n := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * tam
	n.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	m.billboard_keep_scale = true
	m.albedo_texture = tex
	m.albedo_color = cor
	n.material_override = m
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return n


## Bafo macio de fumaça que sobe, cresce e some.
static func fumaca(host: Node, at: Vector3, r: float, c: Color, drift: Vector3, secs := 0.9) -> void:
	if _nuvem == null:
		_nuvem = GradientTexture2D.new()
		_nuvem.fill = GradientTexture2D.FILL_RADIAL
		_nuvem.fill_from = Vector2(0.5, 0.5)
		_nuvem.fill_to = Vector2(1.0, 0.5)
		var g := Gradient.new()
		g.colors = [Color(1, 1, 1, 0.85), Color(1, 1, 1, 0.4), Color(1, 1, 1, 0)]
		g.offsets = [0.0, 0.45, 1.0]
		_nuvem.gradient = g
	var n := _macio(_nuvem, r * 3.0, c)
	host.add_child(n)
	n.global_position = at
	var tw := n.create_tween().set_parallel().set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(n, "global_position", at + drift, secs)
	tw.tween_property(n, "scale", Vector3.ONE * 3.4, secs)
	tw.tween_property(n.material_override, "albedo_color:a", 0.0, secs).set_ease(Tween.EASE_IN)
	tw.chain().tween_callback(n.queue_free)


## Clarão do tiro: miolo branco e pontas de fogo desiguais.
static func clarao(host: Node, at: Vector3, tam: float) -> void:
	if _raios == null:
		var im := Image.create(128, 128, true, Image.FORMAT_RGBA8)
		var pontas := [1.0, 0.55, 0.8, 0.5, 0.95, 0.6, 0.75, 0.45, 0.9, 0.5]
		for y in 128:
			for x in 128:
				var v := Vector2(x - 63.5, y - 63.5) / 64.0
				var a := fposmod(v.angle() / TAU, 1.0) * pontas.size()
				var i := int(a)
				var f := absf(a - i - 0.5) * 2.0
				var raio: float = lerpf(float(pontas[i]), 0.26, pow(f, 0.6))
				var k := clampf(1.0 - v.length() / raio, 0.0, 1.0)
				im.set_pixel(x, y, Color(1, lerpf(0.42, 1.0, minf(1.0, k * 2.2)), lerpf(0.05, 0.9, clampf(k * 2.4 - 0.6, 0.0, 1.0)), minf(1.0, k * 4.0)))
		im.generate_mipmaps()
		_raios = ImageTexture.create_from_image(im)
	var n := _macio(_raios, tam, Color.WHITE)
	n.material_override.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	n.material_override.billboard_mode = BaseMaterial3D.BILLBOARD_DISABLED
	host.add_child(n)
	var cam := host.get_viewport().get_camera_3d()
	n.global_transform = Transform3D((cam.global_basis.orthonormalized() if cam != null else Basis.IDENTITY) * Basis(Vector3.BACK, randf() * TAU), at)
	n.scale = Vector3.ONE * 0.3
	var tw := n.create_tween()
	tw.tween_property(n, "scale", Vector3.ONE, 0.04)
	tw.tween_property(n, "scale", Vector3.ONE * 0.5, 0.09)
	tw.parallel().tween_property(n.material_override, "albedo_color:a", 0.0, 0.09)
	tw.tween_callback(n.queue_free)


## Som num ponto da sala (corta os compridos com fade).
static func toca(host: Node, stream: AudioStream, at: Vector3, max_secs := 0.0, vol_db := 0.0) -> void:
	if stream == null:
		return
	var p := AudioStreamPlayer3D.new()
	p.volume_db = vol_db
	p.stream = stream
	p.bus = "SFX"
	p.add_to_group("abafa")
	p.unit_size = 6.0
	host.add_child(p)
	p.global_position = at
	p.play()
	p.finished.connect(p.queue_free)
	if max_secs > 0.0 and stream.get_length() > max_secs:   # corta sons compridos com fade
		var tw := p.create_tween()
		tw.tween_interval(maxf(0.0, max_secs - 0.25))
		tw.tween_property(p, "volume_db", -50.0, 0.25)
		tw.tween_callback(p.queue_free)
