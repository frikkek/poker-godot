extends Node3D
## Foto de modelos lado a lado: res://tests/peca_shot.tscn -- <png> <escala> modelo1 modelo2 ... (de cima/frente e por trás)
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	get_window().size = Vector2i(1600, 900)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.55, 0.6, 0.68)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color.WHITE
	we.environment.ambient_light_energy = 0.5
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 30, 0)
	add_child(sun)
	var nomes := a.slice(2)
	var giro := Vector4(55, 20, 20, 215)
	if nomes[0] == "lado":
		giro = Vector4(10, 100, 10, -60)
		nomes = nomes.slice(1)
	for k in nomes.size():
		for v in 2:
			var n: Node3D = (load("res://assets/models/%s.glb" % nomes[k]) as PackedScene).instantiate()
			var cx := AABB()
			for m in n.find_children("*", "MeshInstance3D", true, false):
				var ab: AABB = (m as MeshInstance3D).get_aabb()
				cx = ab if cx.size == Vector3.ZERO else cx.merge(ab)
			var e := float(a[1]) / maxf(cx.size.x, maxf(cx.size.y, cx.size.z))
			var g := Node3D.new()
			add_child(g)
			g.position = Vector3((k - (nomes.size() - 1) / 2.0) * float(a[1]) * 1.15, 0.6 - v * 1.2, 0)
			g.rotation_degrees = Vector3([giro.x, giro.z][v], [giro.y, giro.w][v], 0)
			g.add_child(n)
			n.scale = Vector3.ONE * e
			n.position = -cx.get_center() * e
	var c := Camera3D.new()
	c.position = Vector3(0, 0, 4)
	c.fov = 45
	add_child(c)
	for _i in 12:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(a[0])
	get_tree().quit()
