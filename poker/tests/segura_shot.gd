extends Node3D
## Foto de bichos segurando um instrumento: res://tests/segura_shot.tscn -- <png> <inst> bicho1 bicho2 ... [eu] (eu = visão de dentro)
const Toon := preload("res://scripts/toon.gd")
const Chars := preload("res://scripts/characters.gd")
var player: Node3D
var toon: Node3D
var camera: Camera3D
var remotes := {}
var npcs: Array = []
var third := true
var stunned := false
var my_seat := {}
var item := ""
var instr: Node3D
var pause_panel := Control.new()
var options := Control.new()
var inv_panel := Control.new()
var wheel := Control.new()
var armario: Node
func balanco() -> Vector3:
	return Vector3.ZERO
func _set_layer(n: Node, layer: int) -> void:
	if n is VisualInstance3D:
		(n as VisualInstance3D).layers = layer
	for c in n.get_children():
		_set_layer(c, layer)
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	get_window().size = Vector2i(1600, 900)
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
	var eu := a.has("eu")
	var ids := Array(a.slice(2)).filter(func(s): return s != "eu")
	camera = Camera3D.new()
	add_child(camera)
	var ins: Node3D = preload("res://scripts/instrumentos.gd").new()
	ins.process_priority = -10
	add_child(ins)
	instr = ins
	var cel: Node = preload("res://scripts/celular.gd").new()
	cel.process_priority = -9
	add_child(cel)
	cel.lobby = self
	ins.lobby = self
	for v in ins.VOZES:
		ins._vozes.append({"p": AudioStreamPlayer3D.new(), "dono": -999, "nota": -1, "db": 0.0, "solta": 0.0, "t": 0.0})
		ins.add_child(ins._vozes[v].p)
	for k in ids.size():
		for v in (1 if eu else 2):
			var b := Node3D.new()
			add_child(b)
			var t := Toon.new()
			t.standing = true
			t.setup(Chars.by_id(ids[k]), 1)
			t.scale = Vector3.ONE * 1.25
			b.add_child(t)
			b.position = Vector3((k - (ids.size() - 1) / 2.0) * 1.25, 0.0 if v == 0 else -1.65, 0)
			t.rotation.y = 0.35 if v == 0 else -1.15
			player = b
			if eu:
				t.rotation.y = 0.0
				b.position = Vector3.ZERO
				toon = t
				third = false
				t.pose_idle = false
				_set_layer(t.head, 2)
				_set_layer(t.tail, 2)
				if a[1] == "celular":
					cel._fonte = ThemeDB.fallback_font
					cel._titulo = cel._fonte
					cel.mostra(true)
				else:
					ins.pega(0, a[1])
			else:
				remotes[10 + k * 2 + v] = {"node": b, "toon": t}
				if a[1] in ["celular", "orelha"]:
					cel.pega(10 + k * 2 + v, "2f6fe0", a[1] == "orelha")
				else:
					ins.pega(10 + k * 2 + v, a[1])
	if eu:
		camera.position = Vector3(0, 1.45, 0)
		camera.rotation.x = -0.12
		camera.fov = 72
		camera.cull_mask = 0xFFFFF & ~2
		if a[1] != "celular":
			ins.toca(0, a[1], 72, 0.5)
	else:
		camera.position = Vector3(0, -0.05, -4.6)
		camera.rotation.y = PI
		camera.fov = 42
	for _i in 45:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(a[0])
	get_tree().quit()
