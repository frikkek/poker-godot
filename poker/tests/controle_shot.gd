## O controle da TV na mão, em 1ª e 3ª pessoa, e o letreiro do volume: res://tests/controle_shot.tscn --teste -- <png> [bicho] [icone]
extends Node


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	if "icone" in a:
		var vp := SubViewport.new()
		vp.size = Vector2i(256, 256)
		vp.transparent_bg = true
		vp.own_world_3d = true
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		add_child(vp)
		var n: Node3D = preload("res://scripts/controle.gd").modelo()
		vp.add_child(n)
		n.rotation_degrees = Vector3(62, 28, 0)
		var s := DirectionalLight3D.new()
		s.rotation_degrees = Vector3(-40, 30, 0)
		s.light_energy = 2.0
		vp.add_child(s)
		var k := Camera3D.new()
		k.position = Vector3(0, 0, 0.42)
		k.fov = 28
		vp.add_child(k)
		await get_tree().create_timer(0.5).timeout
		await RenderingServer.frame_post_draw
		var im := vp.get_texture().get_image()
		im.resize(128, 128, Image.INTERPOLATE_LANCZOS)
		im.save_png(a[0])
		get_tree().quit()
		return
	if a.size() > 1:
		Settings.character = a[1]
	var l: Node3D = (load("res://scenes/lobby.tscn") as PackedScene).instantiate()
	add_child(l)
	await get_tree().create_timer(1.0).timeout
	for n in l.npcs:
		n._leave_seat()
		n._larga_programa()
		n.set_physics_process(false)
		n.global_position = Vector3(0, 0.05, 60.0)
	l.player.global_position = Vector3(15.6, 0.05, 2.2)
	l.yaw = 0.05
	l.pitch = -0.05
	l.casa.controle.usa_mesa()
	l.casa.controle.aperta(MOUSE_BUTTON_LEFT)
	await get_tree().create_timer(1.6).timeout
	l.casa.controle.aperta(MOUSE_BUTTON_WHEEL_UP)
	await get_tree().create_timer(0.12).timeout
	await _tira(a[0].replace(".png", "_0.png"))
	var cam := Camera3D.new()
	cam.fov = 40
	l.add_child(cam)
	l.third = true
	await get_tree().create_timer(0.5).timeout
	for i in 3:
		var g: float = l.toon.rotation.y + [0.0, 0.9, -1.2][i]
		var alvo: Vector3 = l.player.global_position + Vector3(0, 0.62, 0)
		cam.look_at_from_position(alvo + Vector3(-sin(g), 0.2, -cos(g)) * 1.7, alvo)
		cam.make_current()
		await get_tree().create_timer(0.3).timeout
		await _tira(a[0].replace(".png", "_%d.png" % (i + 1)))
	get_tree().quit()


func _tira(p: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(p)
