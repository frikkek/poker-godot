## Um acessório em todos os bichos, cabeça de perto. Uso: res://tests/acessorio_shot.tscn -- <png> <campo=valor,...> [giro] ("todos:<campo>" = cada valor num bicho)
extends Node3D
const Toon := preload("res://scripts/toon.gd")
const Chars := preload("res://scripts/characters.gd")
const Roupas := preload("res://scripts/roupas.gd")
const COLS := 8


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var giro := deg_to_rad(float(a[2]) if a.size() > 2 else 25.0)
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
	var ids: Array = Chars.LIST.map(func(c): return c.id)
	var looks: Array = []
	if a[1].begins_with("todos:"):
		var campo := a[1].substr(6)
		for v in Roupas.opcoes(campo):
			looks.append({"id": ids[looks.size() % ids.size()], campo: v})
	else:
		for id in ids:
			var d := {"id": id}
			for p in a[1].split(","):
				if "=" in p:
					d[p.split("=")[0]] = p.split("=")[1]
			looks.append(d)
	var linhas := ceili(looks.size() / float(COLS))
	for i in looks.size():
		var t: Node3D = Toon.new()
		t.standing = true
		add_child(t)
		t.setup(Chars.by_id(Chars.key_of(looks[i])), 1)
		t.position = Vector3((i % COLS - (COLS - 1) / 2.0) * 0.74, -(i / COLS) * 0.8, (i / COLS) * 1.2)   # a fila da frente cobre o corpo da de trás
		t.rotation.y = PI + giro
	var c := Camera3D.new()
	c.projection = Camera3D.PROJECTION_ORTHOGONAL
	c.size = maxf(linhas * 0.8 + 0.1, COLS * 0.74 * 9.0 / 16.0)
	c.position = Vector3(0, 1.02 - (linhas - 1) * 0.4, 9)
	c.rotation.x = -0.0
	add_child(c)
	c.make_current()
	await get_tree().create_timer(1.6).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(a[0])
	get_tree().quit()
