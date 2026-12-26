## Folha de fotos das danças: cada linha é uma dança, cada coluna um momento da batida.
## Uso: Godot --path poker res://tests/danca_shot.tscn -- <arquivo.png> [primeira]
extends Node3D
const Toon := preload("res://scripts/toon.gd")
const Chars := preload("res://scripts/characters.gd")


func _ready() -> void:
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.45, 0.5, 0.6)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color.WHITE
	add_child(we)
	var args := OS.get_cmdline_user_args()
	var first := int(args[1]) if args.size() > 1 else 0
	var all: Array = []
	for r in 6:
		var nm: String = Toon.DANCES[first + r]
		for c in 8:
			var t := Toon.new()
			t.standing = true
			t.setup(Chars.by_id(["guaxinim", "gata", "buldogue", "coruja", "raposa", "tartaruga"][r]), 1)
			add_child(t)
			t.position = Vector3(c * 1.0 - 3.4, -r * 1.12, 0)
			t.rotation.y = PI - 0.45
			t.play_emote(nm)
			t._beat0 = 0.0
			t.set_process(false)
			for f in int((3.0 + c * 0.5) * 60.0 / t.Dancas.BPM[nm] * 60.0):
				t._process(1.0 / 60.0)
			all.append(t)
		var l := Label3D.new()
		l.text = nm
		l.pixel_size = 0.005
		l.position = Vector3(-4.35, -r * 1.12 + 0.4, 0)
		add_child(l)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 6.9
	cam.position = Vector3(-0.3, -2.4, 6)
	add_child(cam)
	for _f in 6:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(args[0])
	get_tree().quit()
