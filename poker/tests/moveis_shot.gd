## Todos os cantos com assento do mapa, cada um numa foto, com bonecos sentados e um em pé do lado para comparar alturas.
## res://tests/moveis_shot.tscn --teste -- <base.png> [parte de partes]     (folhas de 12 fotos: base_0.png...)
extends Node


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var parte := int(a[1]) if a.size() > 2 else 0
	var partes := int(a[2]) if a.size() > 2 else 1
	var l: Node3D = (load("res://scenes/lobby.tscn") as PackedScene).instantiate()
	add_child(l)
	await get_tree().create_timer(1.0).timeout
	for c in l.find_children("*", "CanvasLayer", true, false):
		c.visible = false
	for n in l.npcs:
		n._leave_seat()
		n._larga_programa()
		n.set_physics_process(false)
		n.global_position = Vector3(0, 0.05, 60.0)
	l.player.visible = false
	var grupos: Array = []
	for s in l.seats:
		if s.has("deita"):
			continue
		var g = null
		for x in grupos:
			if x.c.distance_to(s.pos) < 2.3:
				g = x
				break
		if g == null:
			g = {"c": s.pos, "s": []}
			grupos.append(g)
		g.s.append(s)
	var cam := Camera3D.new()
	cam.fov = 55
	l.add_child(cam)
	var espaco := l.get_world_3d().direct_space_state
	var folha := Image.create(4 * 480, 3 * 300, false, Image.FORMAT_RGB8)
	var q := 0
	var nf := 0
	for k in grupos.size():
		if k % partes != parte:
			continue
		var g: Dictionary = grupos[k]
		var meio := Vector3.ZERO
		for s in g.s:
			meio += s.pos / g.s.size()
		var bonecos: Array = []
		var ids := ["guaxinim", "gata", "jonento", "coaxo", "burro", "bruna", "leopardo"]
		for i in mini(g.s.size(), 5):
			bonecos.append(_boneco(l, ids[i], g.s[i].pos, g.s[i].yaw, true))
		bonecos.append(_boneco(l, "coruja", g.s[0].out, g.s[0].yaw, false))
		var melhor := -1.0
		var de := meio
		for j in 16:   # o lado com mais vista livre
			var d := Vector3(cos(j * TAU / 16.0), 0.32, sin(j * TAU / 16.0)).normalized()
			var alvo := Vector3(meio.x, bonecos[-1].global_position.y + 0.55, meio.z)
			var r := espaco.intersect_ray(PhysicsRayQueryParameters3D.create(alvo + d * 0.5, alvo + d * 3.4))
			var livre := 3.4 if r.is_empty() else alvo.distance_to(r.position) - 0.2
			if livre > melhor:
				melhor = livre
				de = alvo + d * livre
		l.player.global_position = Vector3(de.x, bonecos[-1].global_position.y, de.z)
		cam.look_at_from_position(de, Vector3(meio.x, bonecos[-1].global_position.y + 0.45, meio.z))
		cam.make_current()
		await get_tree().create_timer(0.5).timeout
		await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image()
		im.resize(480, 300, Image.INTERPOLATE_LANCZOS)
		im.convert(Image.FORMAT_RGB8)
		folha.blit_rect(im, Rect2i(0, 0, 480, 300), Vector2i(q % 4 * 480, q / 4 * 300))
		print("foto %d.%d: %s assentos %d alto %.2f" % [nf, q, meio.snappedf(0.1), g.s.size(), g.s[0].pos.y])
		for b in bonecos:
			b.queue_free()
		q += 1
		if q == 12:
			folha.save_png(a[0].replace(".png", "_%d_%d.png" % [parte, nf]))
			folha.fill(Color.BLACK)
			q = 0
			nf += 1
	if q > 0:
		folha.save_png(a[0].replace(".png", "_%d_%d.png" % [parte, nf]))
	get_tree().quit()


func _boneco(l: Node3D, id: String, onde: Vector3, giro: float, senta: bool) -> Node3D:
	var t: Node3D = preload("res://scripts/toon.gd").new()
	t.standing = true
	t.setup(preload("res://scripts/characters.gd").by_id(id), 1)
	t.scale = Vector3.ONE * 1.25
	l.add_child(t)
	t.global_position = onde
	t.rotation.y = giro
	t.sitting = senta
	return t
