## Bichos andando pelo salão (acelerado): quem fica preso, quem atravessa outro e quem entra em móvel. res://tests/esbarra_teste.tscn
extends Node3D
const SEG := 130.0


func _ready() -> void:
	var L: Node3D = (load("res://scenes/lobby.tscn") as PackedScene).instantiate()
	add_child(L)
	await get_tree().create_timer(1.0).timeout
	var caixas: Array = []   # móveis: caixa de cada malha no espaço dela, mais baixa que a cintura não conta
	for m: MeshInstance3D in L.find_children("*", "MeshInstance3D", true, false):
		if m.mesh == null or not m.is_visible_in_tree():
			continue
		var p: Node = m
		var de_bicho := false
		while p != null and p != L:
			if p is CharacterBody3D or p is RigidBody3D or p is AnimatableBody3D or p.name.begins_with("Porta"):
				de_bicho = true
			p = p.get_parent()
		var a := m.get_aabb()
		var g := m.global_transform * a
		if de_bicho or g.size.length() > 4.0 or g.size.y < 0.35 or g.position.y > 0.6 or g.end.y < 0.45:
			continue
		if a.size.x * a.size.y * a.size.z <= 0.0:
			continue
		caixas.append([m, m.global_transform.affine_inverse(), a.grow(-0.02), g])
	Engine.time_scale = 4.0
	Engine.physics_ticks_per_second = 240
	Engine.max_physics_steps_per_frame = 32
	var preso := {}
	var onde := {}
	var dentro := {}
	var juntos := {}
	var antes := {}
	var t := 0.0
	var amostras := 0
	while t < SEG:
		await get_tree().create_timer(0.25).timeout
		t += 0.25
		for n in L.npcs:
			if not is_instance_valid(n) or n.toon.sitting or n.toon.emote == "dormir":
				antes.erase(n)
				continue
			amostras += 1
			var p: Vector3 = n.global_position
			if n.toon.walk_speed > 0.3 and antes.has(n) and p.distance_to(antes[n]) < 0.03:
				preso[n.look] = int(preso.get(n.look, 0)) + 1
				var k := "%s (%.1f, %.1f) %s" % [n.look, snappedf(p.x, 0.5), snappedf(p.z, 0.5), n.intent]
				onde[k] = int(onde.get(k, 0)) + 1
			antes[n] = p
			for o in L.npcs:
				if o != n and is_instance_valid(o) and not o.toon.sitting and Vector2(p.x - o.global_position.x, p.z - o.global_position.z).length() < 0.36 and absf(p.y - o.global_position.y) < 0.5:
					var k := "%s+%s (%s)" % [n.look, o.look, n.intent]
					juntos[k] = int(juntos.get(k, 0)) + 1
			var peito := p + Vector3(0, 0.45, 0)
			for c in caixas:
				if (c[3] as AABB).has_point(peito) and (c[2] as AABB).has_point(c[1] * peito) and is_instance_valid(c[0]):
					var m: Node = c[0]
					var k := "%s (%.1f, %.1f)" % [m.get_parent().name, c[3].get_center().x, c[3].get_center().z]
					dentro[k] = int(dentro.get(k, 0)) + 1
	Engine.time_scale = 1.0
	print("amostras %d | preso %d | juntos %d | dentro de móvel %d" % [amostras, _soma(onde), _soma(juntos), _soma(dentro)])
	for d in [["PRESO", onde], ["JUNTOS", juntos], ["DENTRO", dentro]]:
		var ks: Array = d[1].keys()
		ks.sort_custom(func(a, b): return d[1][a] > d[1][b])
		for k in ks.slice(0, 12):
			print("  ", d[0], " ", d[1][k], "x ", k)
	print("ESBARRA: %d falhas" % int(_soma(onde) > amostras * 0.035 or _soma(juntos) > 4))
	get_tree().quit()


func _soma(d: Dictionary) -> int:
	var s := 0
	for k in d:
		s += int(d[k])
	return s
