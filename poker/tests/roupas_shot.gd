## Traje padrão de cada bicho, de frente e de costas: res://tests/roupas_shot.tscn -- <base> [bicho ...]  → <base>1.png, <base>2.png (6 por foto)
extends Node3D
const Toon := preload("res://scripts/toon.gd")
const Chars := preload("res://scripts/characters.gd")


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var ids: Array = args.slice(1) if args.size() > 1 else Chars.LIST.map(func(c): return c.id)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.45, 0.5, 0.6)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.7, 0.7, 0.75)
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 160, 0)
	add_child(sun)
	var vp := SubViewport.new()
	vp.size = Vector2i(1920, 1160)
	vp.msaa_3d = Viewport.MSAA_4X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	vp.world_3d = get_world_3d()
	add_child(vp)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 2.3
	vp.add_child(cam)
	cam.look_at_from_position(Vector3(0, 0.0, -6), Vector3.ZERO)
	for foto in ceili(ids.size() / 6.0):
		var tt := []
		for i in 12:
			var k := foto * 6 + i % 6
			if k >= ids.size():
				continue
			var t := Toon.new()
			t.standing = true
			t.setup(Chars.by_id(ids[k]), 1)
			add_child(t)
			t.position = Vector3((2.5 - i % 6) * 0.63, -0.02 if i < 6 else -1.15, 0)
			t.rotation.y = -0.3 if i < 6 else PI + 0.35
			tt.append(t)
		for _f in 50:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		vp.get_texture().get_image().save_png("%s%d.png" % [args[0], foto + 1])
		for t in tt:
			t.queue_free()
		await get_tree().process_frame
	get_tree().quit()
