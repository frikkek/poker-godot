## Sombra leve ao lado da sombra completa (tem que ser igual). Com janela: res://tests/sombra_shot.tscn --teste -- <png> bichos,
extends Node3D
const Toon := preload("res://scripts/toon.gd")
const Chars := preload("res://scripts/characters.gd")


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	get_window().size = Vector2i(1500, 760)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.7, 0.75, 0.8)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.5, 0.5, 0.55)
	add_child(we)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-38, 150, 0)
	sol.shadow_enabled = true
	add_child(sol)
	var chao := MeshInstance3D.new()
	chao.mesh = PlaneMesh.new()
	chao.mesh.size = Vector2(30, 30)
	add_child(chao)
	var ids := a[1].split(",", false)
	var cam := Camera3D.new()
	add_child(cam)
	cam.position = Vector3(0, 2.6, -4.4)
	cam.look_at(Vector3(0, 0.45, 0.3))
	cam.fov = 40
	for k in ids.size():
		var t := Toon.new()
		t.standing = true
		t.setup(Chars.by_id(ids[k]), 1)
		add_child(t)
		t.position.x = (k - (ids.size() - 1) * 0.5) * 1.1
		t.walk_speed = 3.0
	for lado in 2:
		for q in 80:
			await get_tree().process_frame
		if lado == 1:   # de novo com a sombra completa
			for m: MeshInstance3D in find_children("SombraLeve", "MeshInstance3D", true, false):
				m.get_parent().cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
				m.hide()
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(a[0].replace(".png", "_%s.png" % ["leve", "cheia"][lado]))
		if lado == 0:
			print("leves: ", find_children("SombraLeve", "MeshInstance3D", true, false).size())
	get_tree().quit()
