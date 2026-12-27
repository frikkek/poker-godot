## Closes dos olhos. Uso: Godot --path poker res://tests/olhos_shot.tscn -- <arquivo.png> [centro|lado|cima|dupla]
extends Node3D
const Toon := preload("res://scripts/toon.gd")
const Chars := preload("res://scripts/characters.gd")


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var modo := args[1] if args.size() > 1 else "centro"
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
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.position = Vector3(0, 0, 6)
	cam.size = 1.7
	add_child(cam)
	var ts: Array = []
	for i in Chars.LIST.size():
		var t := Toon.new()
		t.setup(Chars.by_id(Chars.LIST[i].id), 1)
		add_child(t)
		t.remove_from_group("boneco")
		t.position = Vector3((i % 6 - 2.5) * 0.5, 0.56 - (i / 6) * 0.56 - 1.2, -i / 6 * -0.9)
		t.rotation.y = PI
		if modo == "dupla":   # cada par se olha
			t.rotation.y = PI + (0.6 if i % 2 else -0.6)
		ts.append(t)
	for _f in 50:
		for i in ts.size():
			var t: Node3D = ts[i]
			t._distrai = false
			t._wander_t = 1.0
			var c: Vector3 = t.olhos_mundo()
			match modo:
				"centro": t.olhar_para(c + Vector3(0, 0, 3))
				"lado": t.olhar_para(c + Vector3(3, 0, 2))
				"cima": t.olhar_para(c + Vector3(-1.2, 2, 2))
				"dupla": t.olhar_para(ts[mini(i ^ 1, ts.size() - 1)].olhos_mundo())
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(args[0])
	get_tree().quit()
