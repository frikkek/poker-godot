## Olhos esbugalhados: uma linha por bicho, um jeito por coluna. res://tests/olhoes_shot.tscn --teste -- <png> bichos, [segundos] [giro em graus]
extends Node3D
const Toon := preload("res://scripts/toon.gd")
const Chars := preload("res://scripts/characters.gd")
const L := 480


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var ids := a[1].split(",", false)
	var quando := float(a[2]) if a.size() > 2 else 1.0
	var giro := deg_to_rad(float(a[3]) if a.size() > 3 else 50.0)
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
	cam.fov = 30
	add_child(cam)
	var jeitos := ["olho_salta", "olho_cone", "olho_funil", "olho_fila", "olho_soltos", "olho_amor"]
	if a.size() > 4:   # só um jeito, de corpo inteiro
		jeitos = [a[4]]
	var folha := Image.create(L * jeitos.size(), L * ids.size(), false, Image.FORMAT_RGB8)
	for r in ids.size():
		for c in jeitos.size():
			var t := Toon.new()
			t.standing = true
			t.setup(Chars.by_id(ids[r]), 1)
			add_child(t)
			for q in 20:
				await get_tree().process_frame
			t.play_emote(jeitos[c])
			await get_tree().create_timer(quando).timeout
			var o: Vector3 = t.head_fx.global_position + Vector3(0, 0.05, -0.2)
			if a.size() > 4:
				o = t.global_position + Vector3(0, 0.55, -0.1)
			cam.look_at_from_position(o + Vector3(sin(giro) * 2.6, 0.25, -cos(giro) * 2.6), o)
			await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			im.resize(L, L)
			folha.blit_rect(im, Rect2i(0, 0, L, L), Vector2i(c * L, r * L))
			t.queue_free()
	folha.save_png(a[0])
	get_tree().quit()
