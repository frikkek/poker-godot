## Peças no corpo, de costas em três quartos: res://tests/costas_shot.tscn --teste -- <png> <campo> <valores,> <bichos,> [frente|lado] [cam=x]
extends Node3D
const Toon := preload("res://scripts/toon.gd")
const Chars := preload("res://scripts/characters.gd")
const L := 420


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var vals := a[2].split(",", false)
	var ids := a[3].split(",", false)
	var giros := {"costas": 0.55, "lado": 1.57, "frente": 2.7}
	get_window().size = Vector2i(L, L)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.45, 0.5, 0.6)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.6, 0.6, 0.65)
	add_child(we)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-35, 25, 0)
	add_child(sol)
	var cam := Camera3D.new()
	cam.fov = 24
	add_child(cam)
	var folha := Image.create(L * vals.size(), L * ids.size(), false, Image.FORMAT_RGB8)
	var g: float = giros.get(a[4] if a.size() > 4 else "costas", 0.55)
	for r in ids.size():
		for c in vals.size():
			var t: Node3D = Toon.new()
			t.standing = true
			t.setup(Chars.by_id(Chars.key_of({"id": ids[r], a[1]: vals[c]})), 1)
			add_child(t)
			if a.size() > 5:
				t.walk_speed = float(a[5])
			await get_tree().create_timer(0.7).timeout
			var alvo := Vector3(0, 0.42 if a[1] in ["barra", "calcado"] else 0.68, 0)
			cam.look_at_from_position(alvo + Vector3(sin(g), 0.12, cos(g)) * (2.1 if a[1] in ["barra", "calcado"] else 3.1), alvo)
			await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			im.resize(L, L)
			folha.blit_rect(im, Rect2i(0, 0, L, L), Vector2i(c * L, r * L))
			t.queue_free()
	folha.save_png(a[0])
	get_tree().quit()
