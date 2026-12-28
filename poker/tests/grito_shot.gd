## Boca no grito: vários bichos falando normal e berrando. Uso (com janela): res://tests/grito_shot.tscn -- <png> <a partir de qual bicho>
extends Node3D
const Chars := preload("res://scripts/characters.gd")
func _ready() -> void:
	var ids := Chars.LIST.map(func(c): return str(c.id)).slice(int(OS.get_cmdline_user_args()[1]), int(OS.get_cmdline_user_args()[1]) + 8)
	var e := WorldEnvironment.new(); e.environment = Environment.new(); e.environment.background_mode = Environment.BG_COLOR; e.environment.background_color = Color(0.4, 0.45, 0.5); e.environment.ambient_light_color = Color.WHITE; e.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR; add_child(e)
	var l := DirectionalLight3D.new(); l.rotation = Vector3(-0.7, 2.6, 0); add_child(l)
	var ts: Array = []
	for k in ids.size():
		var c: Dictionary = Chars.by_id(ids[k])
		for berra in 2:
			var t: Node3D = preload("res://scripts/toon.gd").new()
			t.standing = true
			t.setup(c, 1)
			t.position = Vector3((k % 8 - 3.5) * 0.85, 1.25 * (1 - berra), 0)
			t.rotation.y = 0.75
			add_child(t)
			t.mic_level = 1.0 if berra else 0.6
			ts.append(t)
	var cam := Camera3D.new(); cam.projection = Camera3D.PROJECTION_ORTHOGONAL; cam.size = 2.7; add_child(cam)
	cam.look_at_from_position(Vector3(0, 1.35, -6), Vector3(0, 1.35, 0)); cam.make_current()
	await get_tree().create_timer(1.2).timeout
	get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
	get_tree().quit()
