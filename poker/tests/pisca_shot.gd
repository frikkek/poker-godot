extends Node3D
## Folha das piscadas: uma linha por bicho; aberto, descendo, quase, fechado (frente, 3/4 e lado). Uso: pisca_shot.tscn -- <png> bicho ...
const Toon := preload("res://scripts/toon.gd")
const Chars := preload("res://scripts/characters.gd")
var L := 760 if "--grande" in OS.get_cmdline_user_args() else 270   # --grande: ver de perto

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var ids: Array = Array(args.slice(1)).filter(func(q): return not str(q).begins_with("--"))
	get_window().size = Vector2i(L, L)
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
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 0.45
	add_child(cam)
	var vistas := [[0.0, 0.0], [0.35, 0.0], [0.7, 0.0], [1.0, 0.0], [1.0, 0.6], [1.0, 1.4], [0.0, 1.4]]
	var folha := Image.create(L * vistas.size(), L * ids.size(), false, Image.FORMAT_RGB8)
	for r in ids.size():
		var t := Toon.new()
		t.standing = true
		t.setup(Chars.by_id(ids[r]), 1)
		add_child(t)
		for f in 20:
			await get_tree().process_frame
		t.set_process(false)
		for c in vistas.size():
			t._fecha_olhos(vistas[c][0])
			var g: Transform3D = (t.head_fx.get_parent() as Node3D).global_transform * Transform3D(Basis.IDENTITY, t.head_fx.position)
			var o := g * Vector3(0, 0.22, -0.05)
			var a: float = vistas[c][1]
			cam.look_at_from_position(o + g.basis.orthonormalized() * Vector3(sin(a) * 2, 0.1, -cos(a) * 2), o)
			await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			im.resize(L, L, Image.INTERPOLATE_LANCZOS)
			folha.blit_rect(im, Rect2i(0, 0, L, L), Vector2i(c * L, r * L))
		t.queue_free()
	folha.save_png(args[0])
	get_tree().quit()
