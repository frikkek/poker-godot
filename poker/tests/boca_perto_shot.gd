## Só a boca, grande: fechada e aberta, de frente, 3/4, de baixo e de lado. res://tests/boca_perto_shot.tscn --teste -- <png> bichos,
extends Node3D
const Toon := preload("res://scripts/toon.gd")
const Chars := preload("res://scripts/characters.gd")
const L := 480


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var ids := a[1].split(",", false)
	get_window().size = Vector2i(L, L)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.45, 0.5, 0.6)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.65, 0.65, 0.7)
	add_child(we)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-35, 200, 0)
	add_child(sol)
	var cam := Camera3D.new()
	cam.fov = 14
	add_child(cam)
	var folha := Image.create(L * 6, L * ids.size(), false, Image.FORMAT_RGB8)
	for r in ids.size():
		var t: Node3D = Toon.new()
		t.standing = true
		t.setup(Chars.by_id(ids[r]), 1)
		add_child(t)
		for q in 40:
			await get_tree().process_frame
		t.set_process(false)
		if a.size() > 2:   # "so": só a cabeça, para saber se o que aparece dentro da boca é do corpo
			for m: MeshInstance3D in t.find_children("*", "MeshInstance3D", true, false):
				m.visible = m.visible and t.head.is_ancestor_of(m)
		for v in 6:
			t._abre = 1.0 if v % 2 == 1 else 0.0
			if t._sorriso != null:
				t._sorriso.visible = v % 2 == 0
			t._aplica_boca()
			await get_tree().process_frame
			var h: Transform3D = t.head.global_transform
			var c: Vector3 = h * Vector3(0, 0.15, -0.16)
			var d: Vector3 = [Vector3(0, 0.05, -1), Vector3(0.75, 0.05, -0.8), Vector3(1, 0, -0.12)][v / 2]
			cam.look_at_from_position(c + h.basis.orthonormalized() * d.normalized() * 1.5, c, h.basis.y)
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			var q := mini(im.get_width(), im.get_height())
			im = im.get_region(Rect2i((im.get_width() - q) / 2, (im.get_height() - q) / 2, q, q))
			im.resize(L, L)
			folha.blit_rect(im, Rect2i(0, 0, L, L), Vector2i(v * L, r * L))
		t.queue_free()
	folha.save_png(a[0])
	get_tree().quit()
