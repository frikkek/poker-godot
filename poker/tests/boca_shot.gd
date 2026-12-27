## Fotos das bocas. Uso: Godot --path poker res://tests/boca_shot.tscn -- <arquivo.png> <0..1 quanto abre> [perfil]
extends Node3D
const Toon := preload("res://scripts/toon.gd")
const Chars := preload("res://scripts/characters.gd")


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.45, 0.5, 0.6)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.6, 0.6, 0.65)
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 30, 0)
	add_child(sun)
	var ids: Array = Chars.LIST.map(func(c): return c.id).filter(func(i): return i != "human")
	for i in ids.size():
		var t := Toon.new()
		t.standing = true
		t.setup(Chars.by_id(ids[i]), 1)
		add_child(t)
		t.position = Vector3((i % 7 - 3) * 0.78, -floori(i / 7.0) * 3.0, 0)
		t.rotation.y = PI - (1.15 if args.has("perfil") else 0.0)
		t.mic_level = float(args[1])
		t.pose_idle = false
	for l in 3:   # cada fileira numa câmera, só as cabeças
		var vp := SubViewport.new()
		vp.size = Vector2i(1540, 360)
		vp.world_3d = get_world_3d()
		vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
		vp.msaa_3d = Viewport.MSAA_4X
		add_child(vp)
		var cam := Camera3D.new()
		cam.projection = Camera3D.PROJECTION_ORTHOGONAL
		cam.size = 1.27
		vp.add_child(cam)
		cam.position = Vector3(0, -l * 3.0 + 0.93, 4)
		cam.name = "C%d" % l
	await get_tree().create_timer(1.2).timeout
	await RenderingServer.frame_post_draw
	var img := Image.create(1540, 1080, false, Image.FORMAT_RGBA8)
	var k := 0
	for vp in get_children():
		if vp is SubViewport:
			var p: Image = vp.get_texture().get_image()
			p.convert(Image.FORMAT_RGBA8)
			img.blit_rect(p, Rect2i(0, 0, 1540, 360), Vector2i(0, k * 360))
			k += 1
	img.save_png(args[0])
	get_tree().quit()
