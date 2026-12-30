## Anda, pula contra a borda e verifica a rota que os bichos usam para dar a volta.
extends Node


func _ready() -> void:
	var sala: Node3D = load("res://scenes/lobby.tscn").instantiate()
	add_child(sala)
	await get_tree().create_timer(1.0).timeout
	sala.set_physics_process(false)
	var p: CharacterBody3D = sala.player
	var centro := Vector3(0, 0, -24)
	var falhas := 0
	for lado in [Vector3.BACK, Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD]:
		p.global_position = centro + lado * 3.7 + Vector3.UP * 0.07
		p.velocity = Vector3.ZERO
		var inicial := p.global_position
		var alto := 0.0
		var perto := INF
		for i in 102:
			await get_tree().physics_frame
			if i == 38:
				sala._jump()
			p.velocity = -lado * 2.8 + Vector3.UP * (p.velocity.y - 9.8 * get_physics_process_delta_time())
			p.move_and_slide()
			alto = maxf(alto, p.position.y)
			perto = minf(perto, (p.position - centro).slide(Vector3.UP).length())
		var rota: Array = sala.casa.rota(inicial, centro - lado * 3.7)
		var folga := INF
		var de := inicial
		for ate in rota:
			folga = minf(folga, Geometry3D.get_closest_point_to_segment(centro, de, ate).distance_to(centro))
			de = ate
		print("FONTE ", lado, " raio ", perto, " pulo ", alto, " rota ", folga)
		if alto < 0.3 or perto < 2.0 or perto > 3.4 or folga < 2.05 or rota.is_empty():
			falhas += 1
	print("FONTE falhas ", falhas)
	get_tree().quit(falhas)
