## Vitrine: vários modelos numa foto só, com o número de triângulos: res://tests/vitrine_shot.tscn -- <png> nome nome...
extends Node3D


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.22, 0.2, 0.22)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.8, 0.75, 0.72)
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var we := WorldEnvironment.new()
	we.environment = e
	add_child(we)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-40, 35, 0)
	sol.light_energy = 1.6
	sol.shadow_enabled = true
	add_child(sol)
	var nomes: Array = Array(a.slice(1)).filter(func(n): return not str(n).begins_with("--"))
	var col := ceili(sqrt(nomes.size() * 1.75))
	for i in nomes.size():
		var g := Node3D.new()
		g.position = Vector3(i % col, -(i / col) * 1.15, 0)
		add_child(g)
		var m: Node3D = preload("res://scripts/moveis.gd").model(nomes[i])
		var cx := AABB()
		var tri := 0
		for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
			var b := mi.transform * mi.get_aabb()
			cx = b if cx.size == Vector3.ZERO else cx.merge(b)
			tri += mi.mesh.get_faces().size() / 3
		var k := 0.8 / maxf(cx.size.length() * 0.75, 0.001)
		m.scale = Vector3.ONE * k
		var gira := Node3D.new()
		gira.rotation = Vector3(0.38, -0.5, 0)
		g.add_child(gira)
		m.position = -cx.get_center() * k
		gira.add_child(m)
		var l := Label3D.new()
		l.text = "%s  %d" % [nomes[i], tri]
		l.font_size = 20
		l.pixel_size = 0.0028
		l.position = Vector3(0, -0.5, 0.4)
		g.add_child(l)
	var c := Camera3D.new()
	c.projection = Camera3D.PROJECTION_ORTHOGONAL
	var lin := ceili(float(nomes.size()) / col)
	c.size = maxf(lin * 1.15, col / 1.78) + 0.1
	c.position = Vector3((col - 1) / 2.0, -(lin - 1) * 1.15 / 2.0, 6)
	add_child(c)
	await get_tree().create_timer(1.2).timeout
	get_viewport().get_texture().get_image().save_png(a[0])
	get_tree().quit()
