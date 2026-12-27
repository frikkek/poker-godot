## Fogo e água ligados, de perto: res://tests/casa_shot.tscn -- <base> (lareira, fogao, pia, banheira, chuveiro)
extends Node


func _ready() -> void:
	var base := OS.get_cmdline_user_args()[0]
	var l: Node3D = (load("res://scenes/lobby.tscn") as PackedScene).instantiate()
	add_child(l)
	await get_tree().create_timer(1.0).timeout
	var c := Camera3D.new()
	c.fov = 50
	add_child(c)
	c.make_current()
	l.player.global_position = Vector3(24, 0.05, 5)
	for n in ["fogao", "pia_coz", "pia0", "banheira", "chuveiro"]:
		if int(l.casa.estado.get(n, 0)) == 0:
			l.casa.muda(n, 1)
	var v := {"lareira": [Vector3(17.7, 0.75, 6.7), Vector3(17.7, 0.4, 8.3), Vector3(17.7, 0.05, 5.5)], "fogao": [Vector3(25.75, 1.25, 3.1), Vector3(26.62, 0.82, 3.3), Vector3(24, 0.05, 5)],
		"pia": [Vector3(23.0, 1.1, -4.1), Vector3(22.36, 0.72, -4.4), Vector3(24.5, 0.05, -5)], "banheira": [Vector3(24.9, 1.3, -6.9), Vector3(23.6, 0.4, -8.2), Vector3(24.5, 0.05, -5)],
		"chuveiro": [Vector3(25.6, 1.25, -6.1), Vector3(26.3, 0.85, -8.15), Vector3(24.5, 0.05, -5)]}
	for n in v:
		l.player.global_position = v[n][2]
		c.look_at_from_position(v[n][0], v[n][1])
		await get_tree().create_timer(1.6).timeout
		get_viewport().get_texture().get_image().save_png("%s_%s.png" % [base, n])
	get_tree().quit()
