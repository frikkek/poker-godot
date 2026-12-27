## Como cada bicho segura as armas, de fora (dois lados) e nos próprios olhos.
## res://tests/pega_shot.tscn -- <png> <pistola|escopeta> bicho bicho ...
extends Node3D
const Toon := preload("res://scripts/toon.gd")
const Chars := preload("res://scripts/characters.gd")
const ArmaMao := preload("res://scripts/arma_mao.gd")


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	get_window().size = Vector2i(1600, 1600)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.55, 0.6, 0.68)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color.WHITE
	we.environment.ambient_light_energy = 0.55
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, 200, 0)
	add_child(sun)
	var ids := a.slice(2)
	var folha := SubViewport.new()
	folha.size = Vector2i(1600, 1600)
	folha.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(folha)
	var pertos: Array = []
	for k in ids.size():
		for v in 4:
			var sv := SubViewport.new()
			sv.size = Vector2i(1600 / ids.size(), 400)
			sv.render_target_update_mode = SubViewport.UPDATE_ALWAYS
			sv.msaa_3d = Viewport.MSAA_4X
			sv.positional_shadow_atlas_size = 0
			var tr := TextureRect.new()
			add_child(sv)
			tr.texture = sv.get_texture()
			tr.position = Vector2(k * sv.size.x, v * 400)
			folha.add_child(tr)
			var b := Node3D.new()
			add_child(b)
			b.position = Vector3(k * 60.0, 0, v * 60.0)
			var t := Toon.new()
			t.standing = true
			t.pose_idle = false
			t.setup(Chars.by_id(ids[k]), 1)
			t.scale = Vector3.ONE * 1.25
			b.add_child(t)
			var cam := Camera3D.new()
			sv.add_child(cam)
			cam.fov = 40
			if v == 1 or v == 2:   # a mão do gatilho de perto, dos dois lados
				cam.fov = 16
				pertos.append([cam, ArmaMao.nova(t, a[1]), v])
			elif v == 0:
				ArmaMao.nova(t, a[1])
				cam.look_at_from_position(b.position + Vector3(1.5, 1.0, -1.1), b.position + Vector3(0, 0.62, -0.2))
			else:
				cam.fov = 72
				cam.position = b.position + Vector3(0, 1.05, -0.13)
				for n in [t.head, t.tail]:
					if n != null:
						n.visible = false
				var ar: Node3D = ArmaMao.nova(t, a[1], cam)
				ar.olhos = true
				ar.manual = false
	await get_tree().create_timer(1.6).timeout
	for q in pertos:
		var x: Transform3D = q[1].global_transform
		var c := x * Vector3(0, -0.03, 0.08)
		q[0].look_at_from_position(c + x.basis.orthonormalized() * Vector3(1.3 if q[2] == 1 else -1.3, -0.25, -0.35), c)
	await get_tree().create_timer(0.3).timeout
	await RenderingServer.frame_post_draw
	folha.get_texture().get_image().save_png(a[0])
	get_tree().quit()
