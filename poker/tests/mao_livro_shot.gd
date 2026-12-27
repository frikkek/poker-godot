## Mãos no livro de perto, em 1ª e 3ª pessoa e virando a folha: res://tests/mao_livro_shot.tscn -- <base.png>
extends Node


func _ready() -> void:
	var base := OS.get_cmdline_user_args()[0].get_basename()
	var l: Node3D = (load("res://scenes/lobby.tscn") as PackedScene).instantiate()
	add_child(l)
	await get_tree().create_timer(1.2).timeout
	var L: Node = l.livro
	l.player.global_position = Vector3(19.7, 0.05, 3.0)
	L.pega_livro(L.leitor.indice()[0].id)
	L.leitor.fecha()
	l.yaw = PI
	l.pitch = -0.3
	var c := Camera3D.new()
	c.fov = 32
	add_child(c)
	for v in 2:
		if v == 1:
			l._toggle_view()
		await get_tree().create_timer(0.9).timeout
		for k in 4:
			if k > 0:
				L.vira(0, 1)
				await get_tree().create_timer([0.0, 0.2, 0.36, 0.5][k]).timeout
			if v == 1:
				var b: Transform3D = L._na_mao[0].no.global_transform
				c.global_position = b * Vector3(0.3, 0.45, 0.75)
				c.look_at(b.origin)
				c.current = true
			elif k == 0:
				l.camera.fov = 38
				l.pitch = -0.3
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s_%d%d.png" % [base, v, k])
			await get_tree().create_timer(0.7).timeout
	get_tree().quit()
