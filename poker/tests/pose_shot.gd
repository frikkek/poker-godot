## Folha de fotos das poses de braço (de lado e de frente), para conferir o boneco.
## Uso: Godot --path poker res://tests/pose_shot.tscn -- <arquivo.png>
extends Node3D
const Toon := preload("res://scripts/toon.gd")
const Chars := preload("res://scripts/characters.gd")
const Pistola := preload("res://scripts/pistola.gd")
const POSES := [["", 0], ["", 4], ["", 3], ["sentado", 0], ["andando", 0], ["", 1], ["", 2],
	["joinha", 0], ["palmas", 0], ["pensar", 0], ["facepalm", 0], ["flexao", 0], ["chorar", 0], ["acenar", 0], ["robo", 0], ["bravo", 0]]


func _ready() -> void:
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.45, 0.5, 0.6)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color.WHITE
	add_child(we)
	var all: Array = []
	for row in 4:
		for k in 8:
			var i: int = (row / 2) * 8 + k
			var t := Toon.new()
			t.standing = true
			t.setup(Chars.by_id(["guaxinim", "gata", "buldogue", "coruja"][k % 4]), 1)
			add_child(t)
			t.position = Vector3(k * 1.15 - 4.0, -row * 1.35, 0)
			t.rotation.y = (-PI / 2 if row % 2 == 0 else PI - 0.5)   # 1ª fileira de perfil (frente para a direita), 2ª de frente
			var p: Array = POSES[i]
			var l := Label3D.new()
			l.text = str(p[0]) if p[0] != "" else ["parado", "Q/E cima", "Q/E lado", "taco", "pistola"][p[1]]
			l.pixel_size = 0.004
			l.position = t.position + Vector3(0, -0.12, 0.5)
			add_child(l)
			all.append([t, p])
			if p[1] == 4:
				var g := Pistola.make()
				g.position = Vector3(0.01, -0.15, -0.03)
				g.rotation.x = -PI / 2
				t.elbow_pivots[1].add_child(g)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 5.6
	cam.position = Vector3(0, -1.5, 6)
	add_child(cam)
	for _f in 70:
		for a in all:
			var t: Node3D = a[0]
			var p: Array = a[1]
			t.arm_pose = [p[1], p[1]] if p[1] != 4 else [0, 4]
			t.sitting = p[0] == "sentado"
			t.walk_speed = 3.0 if p[0] == "andando" else 0.0
			if not p[0] in ["", "sentado", "andando"] and t.emote == "":
				t.play_emote(p[0])
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
	get_tree().quit()
