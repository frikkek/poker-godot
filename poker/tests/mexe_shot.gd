## Roupa em movimento: o bicho anda, corre, vira e pula de verdade (pano, capuz e rabo com física) e a folha guarda 8 momentos,
## de frente e de costas. Uso: --fixed-fps 60 --path poker res://tests/mexe_shot.tscn -- <png> bicho,bicho
extends Node3D
const Toon := preload("res://scripts/toon.gd")
const Chars := preload("res://scripts/characters.gd")
const L := 480


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var ids := a[1].split(",")
	get_window().size = Vector2i(L, L)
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
	var cam := Camera3D.new()
	cam.fov = 27
	add_child(cam)
	var folha := Image.create(L * 4, L * 2 * ids.size(), false, Image.FORMAT_RGB8)
	for r in ids.size():
		var t := Toon.new()
		t.standing = true
		t.setup(Chars.by_id(ids[r]), 1)
		add_child(t)
		var fotos := {40: 0, 52: 1, 64: 2, 130: 3, 142: 4, 190: 5, 230: 6, 290: 7}   # anda, corre, vira, pula, para
		var lado := {0: 0.6, 1: 2.6, 2: -1.6, 3: 0.7, 4: 2.5, 5: 2.8, 6: 0.5, 7: 2.9}
		for f in 300:
			var v := 2.6 if f < 80 else 5.0 if f < 160 else 0.0
			t.walk_speed = v
			t.position -= t.basis.z * v / 60.0
			if f >= 160 and f < 200:
				t.rotation.y += 0.08
			t.position.y = sin(clampf((f - 205) / 40.0, 0.0, 1.0) * PI) * 0.7
			if fotos.has(f):
				var k: int = fotos[f]
				var d := Vector3(0, 0.15, -1).normalized().rotated(Vector3.UP, t.rotation.y + float(lado[k]))
				cam.look_at_from_position(t.position + Vector3(0, 0.68, 0) + d * 2.9, t.position + Vector3(0, 0.68, 0))
			await get_tree().process_frame
			if fotos.has(f):
				await RenderingServer.frame_post_draw
				var im := get_viewport().get_texture().get_image()
				im.convert(Image.FORMAT_RGB8)
				var m := mini(im.get_width(), im.get_height())
				im = im.get_region(Rect2i((im.get_width() - m) / 2, (im.get_height() - m) / 2, m, m))
				im.resize(L, L, Image.INTERPOLATE_LANCZOS)
				folha.blit_rect(im, Rect2i(0, 0, L, L), Vector2i(int(fotos[f]) % 4 * L, (r * 2 + int(fotos[f]) / 4) * L))
		t.queue_free()
	folha.save_png(a[0])
	get_tree().quit()
