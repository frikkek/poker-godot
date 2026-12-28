## Bicho perto da lareira: chega, senta/levanta das poltronas e sai para longe sem ficar preso.
## Uso: --headless --path poker res://tests/lareira_teste.tscn
extends Node3D


func _ready() -> void:
	var L: Node3D = (load("res://scenes/lobby.tscn") as PackedScene).instantiate()
	add_child(L)
	await get_tree().create_timer(1.0).timeout
	var casa: Node3D = L.casa
	while casa._grade == null:
		await get_tree().create_timer(0.2).timeout
	for z in range(12, 18):
		var s := ""
		for x in range(30, 42):
			var p := Vector3(x * 0.5, 0, z * 0.5)
			s += "#" if casa.apertado(p) else "."
		print("z %.1f  %s" % [z * 0.5, s])
	Engine.time_scale = 4.0
	Engine.physics_ticks_per_second = 240
	Engine.max_physics_steps_per_frame = 32
	var falhas := 0
	var n: Node = L.npcs[0]
	for de in [Vector3(17.7, 0, 7.3), Vector3(17.7, 0, 7.75), Vector3(16.3, 0, 7.6), Vector3(19.1, 0, 7.6), Vector3(17.7, 0, 6.3), Vector3(16.6, 0, 6.9), Vector3(18.8, 0, 6.9), Vector3(20.3, 0, 7.9), Vector3(13.0, 0, 7.9)]:
		n.global_position = de + Vector3(0, 0.05, 0)
		n.velocity = Vector3.ZERO
		n._choose_intent()
		n.intent = "andar"
		n._arrived = false
		n._rota = []
		n.target = casa.solto(Vector3(13.6, 0, 1.5))
		n._stay = 30.0
		var t := 0.0
		while t < 25.0 and Vector2(n.global_position.x - n.target.x, n.global_position.z - n.target.z).length() > 1.6 and n.global_position.distance_to(de) < 5.0:
			await get_tree().create_timer(0.2).timeout
			t += 0.2
		var ok: bool = n.global_position.distance_to(de) > 3.0
		falhas += 0 if ok else 1
		print("%s de %s: %.1f s, parou em %s (%s)" % ["OK   " if ok else "FALHA", de, t, n.global_position, n.intent])
	print("LAREIRA: %d falhas" % falhas)
	get_tree().quit()
