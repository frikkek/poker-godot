## Um passo inteiro em 8 quadros, bem grande e no chão: cada linha um bicho. Uso (janela): res://tests/passada_shot.tscn --teste -- <png> <velocidade m/s> <bicho,bicho> [frente|costas]
extends Node3D
const Toon := preload("res://scripts/toon.gd")
const Chars := preload("res://scripts/characters.gd")


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var vel := float(a[1])
	var ids: PackedStringArray = a[2].split(",")
	var gira := 0.0 if a.has("costas") else PI if a.has("frente") else -PI / 2
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.62, 0.68, 0.76)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.6, 0.6, 0.65)
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 30, 0)
	add_child(sun)
	var alto := 1.32
	for r in ids.size():
		var chao := MeshInstance3D.new()
		chao.mesh = BoxMesh.new()
		(chao.mesh as BoxMesh).size = Vector3(12, 0.02, 0.02)
		chao.position = Vector3(0, -r * alto - 0.01, 0.6)
		add_child(chao)
		for c in 8:
			var t := Toon.new()
			t.standing = true
			t.setup(Chars.by_id(ids[r]), 1)
			add_child(t)
			t.rotation.y = gira
			t.set_process(false)
			var v: Vector3 = t.basis * Vector3.FORWARD * vel / 1.25
			t.walk_speed = vel
			for f in 120:
				t.position += v / 60.0
				t._process(1.0 / 60.0)
			var alvo := c / 8.0   # anda até a fase pedida (0 = pé esquerdo pisando)
			for f in 200:
				var u: float = fposmod(t._walk_phase / TAU + t._apoio * 0.5, 1.0)
				if absf(wrapf(u - alvo, -0.5, 0.5)) < 0.02:
					break
				t.position += v / 120.0
				t._process(1.0 / 120.0)
			t.position = Vector3(c * 0.98 - 3.43, -r * alto, 0)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.keep_aspect = Camera3D.KEEP_WIDTH
	cam.size = 8.0
	cam.position = Vector3(0, alto * (0.5 - ids.size() * 0.5) + alto * 0.46, 8)
	add_child(cam)
	await get_tree().create_timer(0.8).timeout
	get_viewport().get_texture().get_image().save_png(a[0])
	get_tree().quit()
