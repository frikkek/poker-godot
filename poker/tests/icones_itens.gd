extends Node3D
## Gera assets/icons/item_<nome>.png dos itens da mochila: res://tests/icones_itens.tscn
const Instr := preload("res://scripts/instrumentos.gd")
func _ready() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(512, 512)
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_8X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color.WHITE
	we.environment.ambient_light_energy = 0.6
	vp.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 30, 0)
	vp.add_child(sun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.position = Vector3(0, 0, 3)
	vp.add_child(cam)
	for it in [["livro", Vector3(-20, 25, 10)], ["celular", Vector3(8, 25, 12)], ["sax", Vector3(5, 65, 0)], ["flauta", Vector3(35, 0, 35)], ["ocarina", Vector3(40, 180, 25)], ["escaleta", Vector3(55, 0, 30)], ["keytar", Vector3(70, 0, -35)], ["violao", Vector3(82, 0, -48)], ["bateria", Vector3(62, 0, -14)], ["pistola", Vector3(0, 90, 0)], ["escopeta", Vector3(0, 90, 0)], ["pavio_lupa", Vector3(62, 0, -35)], ["pavio_cerveja", Vector3(18, 195, 8)], ["pavio_cigarro", Vector3(62, 0, -25)], ["pavio_algemas", Vector3(60, 0, 20)],
			["pavio_serra", Vector3(80, 0, -45)], ["pavio_remedio", Vector3(15, 190, 10)], ["pavio_inversor", Vector3(48, 20, 0)], ["pavio_telefone", Vector3(55, 0, -20)], ["pavio_adrenalina", Vector3(75, 0, -45)], ["pavio_controle", Vector3(65, 0, -20)], ["pavio_escopeta", Vector3(0, 90, 0)]]:
		var so := OS.get_cmdline_user_args()   # nomes = só esses
		if so.size() > 0 and not str(it[0]) in so:
			continue
		var g := Node3D.new()
		var n: Node3D = preload("res://scripts/pistola.gd").make(it[0]) if it[0] in ["pistola", "escopeta"] else (load("res://assets/models/%s.glb" % it[0]).instantiate() if str(it[0]).begins_with("pavio_") else Instr.modelo(it[0]))
		Instr._contorno(n)
		g.add_child(n)
		if it[0] == "flauta":
			n.scale = Vector3(0.7, 2, 2)
		g.rotation_degrees = it[1]
		if it[0] in ["pistola", "escopeta"]:
			g.basis = Basis(Vector3.BACK, -0.5) * g.basis
		vp.add_child(g)
		var cx := AABB()
		for m in n.find_children("*", "MeshInstance3D", true, false):
			var ab: AABB = (m as MeshInstance3D).global_transform * (m as MeshInstance3D).get_aabb()
			cx = ab if cx.size == Vector3.ZERO else cx.merge(ab)
		cam.size = maxf(cx.size.x, cx.size.y) * 1.2
		cam.position = Vector3(cx.get_center().x, cx.get_center().y, 3)
		for _i in 6:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img := vp.get_texture().get_image()
		img.convert(Image.FORMAT_RGBA8)
		var u := img.get_used_rect().grow(8)
		var l := maxi(u.size.x, u.size.y)
		var q := Image.create(l, l, false, Image.FORMAT_RGBA8)
		q.blit_rect(img, u, Vector2i((l - u.size.x) / 2, (l - u.size.y) / 2))
		q.resize(128, 128, Image.INTERPOLATE_LANCZOS)
		q.save_png(ProjectSettings.globalize_path("res://assets/icons/item_%s.png" % it[0]))
		g.queue_free()
		await get_tree().process_frame
	get_tree().quit()
