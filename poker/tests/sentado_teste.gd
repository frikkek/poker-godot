## Quem está sentado ou deitado também leva tiro: em cada assento do salão um bicho leva 8 tiros de volta. res://tests/sentado_teste.tscn [-- <png base>]
extends Node
var falhas := 0
func ok(c: bool, n: String) -> void:
	print("  OK  " if c else "FALHA ", n)
	falhas += 0 if c else 1
func _ready() -> void:
	_run.call_deferred()
func _run() -> void:
	reparent(get_tree().root)
	get_tree().current_scene = null
	get_tree().change_scene_to_file("res://scenes/lobby.tscn")
	await get_tree().scene_changed
	var L := get_tree().current_scene
	await get_tree().create_timer(1.2).timeout
	for n in L.npcs:
		n._leave_seat()
		n._larga_programa()
		n.set_physics_process(false)
		n.global_position = Vector3(0, 0.05, 60.0)
	var n: Node3D = L.npcs[0]
	var esp: PhysicsDirectSpaceState3D = L.get_world_3d().direct_space_state
	var ruins := 0
	for i in (L.seats.size() if OS.get_cmdline_user_args().is_empty() else 1):
		var s: Dictionary = L.seats[i]
		if s.who != null:
			print("assento ocupado ", i)
			continue
		n.seat = s
		s.who = n
		n._sit_down()
		await get_tree().create_timer(0.7 if s.has("deita") else 0.05).timeout
		n.molda(n._shape, n.toon)
		await get_tree().physics_frame
		await get_tree().physics_frame
		await get_tree().create_timer(0.42).timeout   # sentar é um movimento
		var alvo: Vector3 = n.toon.head.global_position
		var peito: Vector3 = (alvo + n.toon.body.global_position) * 0.5
		var certos := 0
		var quem := ""
		for k in 8:
			var de := alvo + Vector3(sin(k * TAU / 8), 0.12, cos(k * TAU / 8)) * 1.6
			de.y = maxf(de.y, s.out.y + 1.45)
			for a in [alvo + Vector3(0, 0.1, 0), peito]:
				var h: Dictionary = L._mira_em(de, (a - de).normalized(), 5.0) if L.has_method("_mira_em") else esp.intersect_ray(PhysicsRayQueryParameters3D.create(de, de + (a - de) * 1.5, 1 | 8))
				if h.get("collider") == n:
					certos += 1
				elif not h.is_empty():
					quem = "%s forma %s a %.2f m" % ["%s %s" % [h.collider.get_children().map(func(q): return q.shape.get("size") if q is CollisionShape3D else null), h.collider.global_position], h.shape, h.position.distance_to(a)]
		if certos < 12:
			ruins += 1
			print("assento %d %s cabeça %s: %d de 16  %s" % [i, "deitado" if s.has("deita") else "", alvo - n.global_position, certos, quem])
		elif i == 0:
			print("cabeça sentada ", alvo - n.global_position)
		n._leave_seat()
	print("assentos difíceis de acertar: %d de %d" % [ruins, L.seats.size()])
	ok(ruins <= 30, "só parede protege quem está sentado")
	# tiros de verdade: um sentado e um deitado
	var a := OS.get_cmdline_user_args()
	for deita in [false, true]:
		var s: Dictionary = L.seats.filter(func(q): return q.has("deita") == deita and not q.has("piano") and q.who == null)[0]
		n.seat = s
		s.who = n
		n.intent = "sentar"
		n.target = s.pos
		n._arrived = true
		n._sit_down()
		n._stay = 60.0
		n.set_physics_process(true)
		await get_tree().create_timer(1.5).timeout
		var f := Basis(Vector3.UP, s.yaw) * (Vector3(1.6, 0, 0.6) if deita else Vector3(0.3, 0, -2.2))
		L.player.global_position = Vector3(s.pos.x, s.out.y, s.pos.z) + f
		if deita:
			L.player.global_position = s.out + Vector3(0, 0.02, 1.0)
		L.player.velocity = Vector3.ZERO
		if L.item != "pistola":
			L._equip("pistola")
		await get_tree().create_timer(0.8).timeout
		var alvo: Vector3 = n._shape.global_position
		var d: Vector3 = alvo - L.camera.global_position
		L.yaw = atan2(-d.x, -d.z)
		L.pitch = atan2(d.y, Vector2(d.x, d.z).length())
		await get_tree().create_timer(0.2).timeout
		print("  ", n.toon.emote, " cápsula ", n._shape.position, " cabeça ", n.toon.head.global_position - n.global_position)
		L._gun_cd = 0.0
		var antes: Vector3 = n.toon.body.global_position
		L._fire()
		ok(n.down, "caiu do assento" if not deita else "caiu da cama")
		await get_tree().process_frame
		await get_tree().process_frame
		ok(n.toon.mole != null and n.toon.mole.p[0].distance_to(antes) < 0.45, "a queda começa no assento (%.2f m)" % (n.toon.mole.p[0].distance_to(antes) if n.toon.mole != null else 9.0))
		for k in 4:
			await get_tree().create_timer(0.35).timeout
			if a.size() > 0:
				get_viewport().get_texture().get_image().save_png(a[0] + ("d" if deita else "s") + str(k) + ".png")
		ok(n.toon.mole == null or n.toon.mole.p[0].y < s.out.y + (1.3 if deita else 0.6), "foi parar no chão (ou largado na cama)")
		await get_tree().create_timer(3.4).timeout
		ok(not n.down and absf(n.global_position.y - s.out.y) < 0.3 and s.who == null and n.collision_layer == 1, "levantou e largou o assento %s" % n.global_position)
		n._leave_seat()
	print("RESULTADO sentado: %d falhas" % falhas)
	get_tree().quit()
