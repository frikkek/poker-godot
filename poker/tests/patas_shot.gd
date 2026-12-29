extends Node3D
## Patas de perto no modelo puro: palma, palma de lado, sola e o pé por 4 lados. Uso (com janela): patas_shot.tscn -- <png> cat wolf ... --teste
const L := 320


func _ready() -> void:
	var a: Array = Array(OS.get_cmdline_user_args()).filter(func(q): return not str(q).begins_with("--"))
	get_window().size = Vector2i(L, L)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.45, 0.5, 0.6)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.5, 0.5, 0.55)
	add_child(we)
	var sun := DirectionalLight3D.new()
	add_child(sun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	add_child(cam)
	var folha := Image.create(L * 7, L * (a.size() - 1), false, Image.FORMAT_RGB8)
	for r in a.size() - 1:
		var no := (load("res://assets/models/roupa_%s.glb" % a[r + 1]) as PackedScene).instantiate()
		add_child(no)
		var mao := [Vector3.ZERO, Vector3.ZERO, 0]
		var pe := AABB()
		for m: MeshInstance3D in no.find_children("*", "MeshInstance3D", true, false):
			for i in m.mesh.get_surface_count():
				var arr := m.mesh.surface_get_arrays(i)
				var vs: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
				for k in vs.size():
					if vs[k].x > 0.0 and vs[k].y < -0.27:
						pe = AABB(vs[k], Vector3.ZERO) if pe.size == Vector3.ZERO and pe.position == Vector3.ZERO else pe.expand(vs[k])
					if vs[k].x > 0.0 and vs[k].y > -0.2 and m.mesh.surface_get_material(i).resource_name == "cor_almofada":
						mao[0] += vs[k]; mao[1] += arr[Mesh.ARRAY_NORMAL][k]; mao[2] += 1
		var cm: Vector3 = mao[0] / maxf(1, mao[2])
		var n: Vector3 = (mao[1] as Vector3).normalized() if mao[2] > 0 else Vector3.BACK
		var pc := pe.get_center()
		var up := Vector3.DOWN if absf(n.y) < 0.8 else Vector3.RIGHT
		no.find_children("*", "Skeleton3D", true, false)[0].reset_bone_poses()
		var v := [[cm, n, 0.26, up], [cm, (n + n.cross(up) * 1.6).normalized(), 0.26, up], [pc, Vector3(0, -1, 0.01), 0.42, Vector3.FORWARD],
			[pc, Vector3(0.5, 0.45, -1), 0.42, Vector3.UP], [pc, Vector3(1, 0.1, 0), 0.42, Vector3.UP], [pc, Vector3(0, 0.15, -1), 0.42, Vector3.UP], [pc, Vector3(0, 1, 0.01), 0.42, Vector3.FORWARD]]
		for c in 7:
			cam.size = v[c][2]
			cam.look_at_from_position(v[c][0] + (v[c][1] as Vector3).normalized() * (0.13 if c < 2 else 1.5), v[c][0], v[c][3])
			sun.global_basis = cam.global_basis * Basis.from_euler(Vector3(-0.7, -0.6, 0))
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			im.resize(L, L, Image.INTERPOLATE_LANCZOS)
			folha.blit_rect(im, Rect2i(0, 0, L, L), Vector2i(c * L, r * L))
		no.free()
	folha.save_png(a[0])
	get_tree().quit()
