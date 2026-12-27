## Foto da comemoração na mesa: um bicho da frente ganha. Uso: Godot --path poker res://tests/vitoria_shot.tscn -- <png> [cena] [lugar]
extends Node


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	reparent(get_tree().root)
	get_tree().current_scene = null
	Net.leave()
	get_tree().change_scene_to_file("res://scenes/%s.tscn" % (args[1] if args.size() > 1 else "main"))
	await get_tree().scene_changed
	var sc := get_tree().current_scene
	await get_tree().create_timer(2.0).timeout
	var s := int(args[2]) if args.size() > 2 else 3
	var t: Node3D = sc.toons[s]
	var cam := Camera3D.new()
	sc.add_child(cam)
	cam.fov = 45
	var alvo: Vector3 = t.global_position + t.global_basis * Vector3(0, 0.95, -0.4)
	cam.global_position = alvo + t.global_basis * Vector3(1.6, 0.5, -2.1)
	cam.look_at(alvo)
	cam.make_current()
	t.react("win")
	var img: Image = null
	var w := 0
	for k in 10:
		await get_tree().create_timer(0.28 if k < 7 else 0.6).timeout
		await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image()
		im.resize(im.get_width() / 2, im.get_height() / 2)
		if img == null:
			w = im.get_width()
			img = Image.create(w * 5, im.get_height() * 2, false, im.get_format())
		img.blit_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i(w * (k % 5), im.get_height() * (k / 5)))
	img.save_png(args[0])
	print("voltou para a cadeira: ", t.body.visible and not t._busy)
	get_tree().quit()
