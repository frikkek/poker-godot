## Uma peça do cenário bem iluminada, de frente, de lado e de perto: res://tests/movel_shot.tscn -- <base.png> <modelo ou jukebox> [altura do olhar] [distância]
extends Node3D


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.12, 0.09, 0.09)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color(0.6, 0.5, 0.46)
	e.ambient_light_energy = 0.8
	e.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	e.glow_enabled = true
	e.glow_intensity = 0.45
	e.glow_hdr_threshold = 1.7
	var we := WorldEnvironment.new()
	we.environment = e
	add_child(we)
	for q in [[Vector3(2.2, 2.8, 2.6), Color(1, 0.86, 0.7), 3.0], [Vector3(-2.6, 2.0, 1.6), Color(0.7, 0.8, 1), 1.6]]:
		var l := OmniLight3D.new()
		l.position = q[0]
		l.light_color = q[1]
		l.light_energy = q[2]
		l.omni_range = 9.0
		l.shadow_enabled = true
		add_child(l)
	var ch := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(12, 12)
	ch.mesh = pm
	ch.material_override = preload("res://scripts/materiais.gd").wood(Color(0.3, 0.17, 0.1))
	add_child(ch)
	var juke: bool = a[1] == "jukebox"
	var m: Node3D = preload("res://scripts/jukebox.gd").new() if juke else preload("res://scripts/moveis.gd").model(a[1])
	if not juke:
		m.rotation.y = PI if "vira" in a else 0.0
	add_child(m)
	var y := float(a[2]) if a.size() > 2 else 0.9
	var d := float(a[3]) if a.size() > 3 else 2.6
	var c := Camera3D.new()
	c.fov = 45
	add_child(c)
	c.make_current()
	var k := 0
	for q in [[Vector3(0, y + 0.1 * d, d), Vector3(0, y, 0)], [Vector3(d * 0.62, y + 0.2 * d, d * 0.72), Vector3(0, y, 0)], [Vector3(0.12 * d, y + 0.25 * d, d * 0.45), Vector3(0, y + 0.1 * d, 0)]]:
		c.look_at_from_position(q[0], q[1])
		await get_tree().create_timer(0.8).timeout
		get_viewport().get_texture().get_image().save_png(a[0].replace(".png", "_%d.png" % k))
		k += 1
	get_tree().quit()
