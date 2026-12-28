## Folha do passo: cada linha um bicho andando (de lado), 10 momentos do passo. Uso: res://tests/anda_shot.tscn -- <png>
extends Node3D
const Toon := preload("res://scripts/toon.gd")
const Chars := preload("res://scripts/characters.gd")


func _ready() -> void:
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.45, 0.5, 0.6)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.55, 0.55, 0.6)
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 30, 0)
	add_child(sun)
	# bicho, velocidade (m/s), rumo, giro para a foto; "pulo" = um pulo inteiro, do chão ao pouso
	var linhas := [["jacare", 2.6, Vector3.FORWARD, -PI / 2], ["coelho", 5.0, Vector3.FORWARD, -PI / 2], ["gata", 2.6, Vector3.RIGHT, PI], ["porco", 2.0, Vector3.UP, -PI / 2]]
	for r in 4:
		for c in 10:
			var t := Toon.new()
			t.standing = true
			t.setup(Chars.by_id(linhas[r][0]), 1)
			add_child(t)
			t.rotation.y = linhas[r][3]
			t.set_process(false)
			var pulo: bool = linhas[r][2] == Vector3.UP
			var v: Vector3 = t.basis * (Vector3.FORWARD if pulo else linhas[r][2]) * float(linhas[r][1]) / 1.25
			t.walk_speed = linhas[r][1]
			var ciclo: float = 0.44 if r == 0 else 0.42 if r == 1 else 0.4
			var alt := 0.0
			for f in int((1.0 + (c * 0.085 if pulo else ciclo * c / 9.0)) * 120.0):
				var q := f / 120.0 - 1.0
				alt = maxf(0.0, 3.3 * q - 4.9 * q * q) if pulo and q > 0.0 else 0.0
				t.voando = alt > 0.0
				t.position += v / 120.0
				t._process(1.0 / 120.0)
			t.position = Vector3(c * 0.82 - 3.7, -r * 1.15 + alt * 0.4, 0)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 4.75
	cam.position = Vector3(0, -1.2, 6)
	add_child(cam)
	for _f in 6:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
	get_tree().quit()
