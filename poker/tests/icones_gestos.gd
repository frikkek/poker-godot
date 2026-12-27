extends Node3D
## Gera assets/icons/gesto_<nome>.png (roda de gestos da mesa): res://tests/icones_gestos.tscn
const Toon := preload("res://scripts/toon.gd")
const Chars := preload("res://scripts/characters.gd")


func _ready() -> void:
	var vp := SubViewport.new()
	vp.size = Vector2i(384, 384)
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
	sun.rotation_degrees = Vector3(-35, 160, 0)
	vp.add_child(sun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	vp.add_child(cam)
	for g in [["joinha", 0.27, 0.45], ["apontar", 0.27, 1.05], ["dedo", 0.3, 0.45], ["degola", 0.95, 0.6], ["pirado", 0.95, 0.6]]:
		var t := Toon.new()
		t.standing = true
		t.setup(Chars.by_id("macaco"), 1)
		vp.add_child(t)
		for _i in 10:
			await get_tree().process_frame
		t.gesto(g[0], 9.0, t.global_position + Vector3(0.1, 1.0, -3))
		for _i in 34:
			await get_tree().process_frame
		var m: Vector3 = t.centro_mao(1) if g[1] < 0.5 else t.head.global_position + Vector3(0, 0.1, 0)
		cam.size = g[1]
		cam.look_at_from_position(m + Vector3(1.6 if g[0] == "apontar" else 0.35, 0.15, -1.2 if g[0] != "apontar" else -0.6) * 1.5 + Vector3.UP * 0.02, m + Vector3.UP * 0.02)
		cam.far = cam.position.distance_to(m) + (0.13 if g[1] < 0.5 else 5.0)   # de perto: só a mão, sem a cara atrás
		await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var img := vp.get_texture().get_image()
		img.convert(Image.FORMAT_RGBA8)
		img.resize(128, 128, Image.INTERPOLATE_LANCZOS)
		img.save_png(ProjectSettings.globalize_path("res://assets/icons/gesto_%s.png" % g[0]))
		t.queue_free()
		await get_tree().process_frame
	get_tree().quit()
