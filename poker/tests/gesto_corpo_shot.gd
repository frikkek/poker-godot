## Corpo inteiro no meio de gestos (g:nome) e emotes: uma linha por bicho. res://tests/gesto_corpo_shot.tscn --teste -- <png> bichos, casos,
extends Node3D
const Toon := preload("res://scripts/toon.gd")
const Chars := preload("res://scripts/characters.gd")
const L := 300


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var ids := a[1].split(",", false)
	var casos := a[2].split(",", false) if a.size() > 2 else PackedStringArray(["parado", "g:vem", "g:beijo", "g:dedo", "g:joinha", "flexao", "mortal"])
	get_window().size = Vector2i(L, L)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.45, 0.5, 0.6)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.6, 0.6, 0.65)
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 150, 0)
	add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 26
	add_child(cam)
	cam.look_at_from_position(Vector3(0.7, 0.75, -2.5), Vector3(0, 0.5, 0))
	var folha := Image.create(L * casos.size(), L * ids.size(), false, Image.FORMAT_RGB8)
	for r in ids.size():
		for c in casos.size():
			var t := Toon.new()
			t.standing = true
			t.setup(Chars.by_id(ids[r]), 1)
			add_child(t)
			t.set_process(false)
			for q in 20:
				t._process(1.0 / 60.0)
			if casos[c].begins_with("g:"):
				t.gesto(casos[c].substr(2))
			elif casos[c] != "parado":
				t.play_emote(casos[c])
			for q in 42:
				t._process(1.0 / 60.0)
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			im.resize(L, L)
			folha.blit_rect(im, Rect2i(0, 0, L, L), Vector2i(c * L, r * L))
			t.free()
	folha.save_png(a[0])
	get_tree().quit()
