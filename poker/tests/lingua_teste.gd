## Língua para fora é mole: balança quando a cabeça mexe: res://tests/lingua_teste.tscn -- [<png>] --teste. Em cima parado, embaixo mexendo. O chihuahua não tem língua para fora.
extends Node3D
const Toon := preload("res://scripts/toon.gd")
const Chars := preload("res://scripts/characters.gd")
const IDS := ["guaxinim", "coaxo", "caramelo", "chihuahua"]


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	get_window().size = Vector2i(1200, 700)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.45, 0.5, 0.6)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.7, 0.7, 0.7)
	add_child(we)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-30, 150, 0)
	add_child(sol)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 1.75
	add_child(cam)
	cam.look_at_from_position(Vector3(1.1, 0.9, -4), Vector3(0, 0.82, 0))
	var ts: Array = []
	for fala in 2:
		for i in IDS.size():
			var t := Toon.new()
			t.standing = true
			t.setup(Chars.by_id(IDS[i]), 1)
			add_child(t)
			t.position = Vector3((i - 1.5) * 0.72, -0.82 * fala + 0.42, 0.0 if fala == 0 else -0.9)
			t.pose_idle = false
			ts.append(t)
	var ruim := 0
	var maior := [Vector2.ZERO, Vector2.ZERO, Vector2.ZERO, Vector2.ZERO]
	for f in 80:
		for i in 4:
			ts[4 + i].mic_level = 0.35 + 0.3 * sin(f * 0.6)
			ts[4 + i].rotation.z = sin(f * 0.25) * 0.3
			ts[4 + i].rotation.y = sin(f * 0.2) * 0.8
			maior[i] = maior[i].max(ts[4 + i]._lingua.abs())
		await get_tree().process_frame
	for i in 4:
		var tem: bool = ts[i]._forma_lingua >= 0
		var certo: bool = not tem if IDS[i] == "chihuahua" else tem and ts[i]._lingua.length() < 0.35 and maior[i].x > 0.2
		ruim += 0 if certo else 1
		print("LINGUA %s tem %s parado %s mexendo %s %s" % [IDS[i], tem, ts[i]._lingua, maior[i], "ok" if certo else "RUIM"])
	if a.size() > 0 and a[0].ends_with(".png"):
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(a[0])
	print("LINGUA fim, %d ruins" % ruim)
	get_tree().quit(1 if ruim else 0)
