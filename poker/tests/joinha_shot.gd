## A mão de perto, bem grande: joinha pelo dorso e pela palma, punho, aberta e segurando. Uso: res://tests/joinha_shot.tscn -- <png> [bichos separados por vírgula] --teste
extends Node3D
const Toon := preload("res://scripts/toon.gd")
const Chars := preload("res://scripts/characters.gd")
const VISTAS := [["joinha", 0], ["joinha", 1], ["aponta", 1], ["punho", 0], ["punho", 1], ["aberta", 0], ["aberta", 1], ["paz", 1],
	["rock", 1], ["ok", 1], ["dedo", 0], ["solta", 1], ["segura", 1], ["arma", 1], ["cartas", 1], ["taco", 1],
	["joinha", 2], ["punho", 2], ["aponta", 2], ["aberta", 2], ["punho", 3], ["dedo", 2], ["rock", 2], ["negativo", 1]]
const COLUNAS := 8


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var ids: Array = ["guaxinim"]
	if a.size() > 1 and not a[1].begins_with("--"):
		ids = Array(a[1].split(","))
	get_window().size = Vector2i(400, 400)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.45, 0.5, 0.6)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.6, 0.6, 0.65)
	add_child(we)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 0.27
	add_child(cam)
	var sol := DirectionalLight3D.new()
	cam.add_child(sol)
	sol.rotation_degrees = Vector3(-40, 25, 0)
	var folha := Image.create(320 * COLUNAS, 960 * ids.size(), false, Image.FORMAT_RGB8)
	for r in ids.size():
		for c in VISTAS.size():
			var t := Toon.new()
			t.standing = true
			t.setup(Chars.by_id(ids[r]), 1)
			add_child(t)
			var joia: bool = VISTAS[c][0] in ["joinha", "aponta", "negativo"]
			for f in 20:
				t.agarra(1, Vector3(0.3, 0.62, -0.38) if joia else Vector3(0.36, 0.98, -0.3), Vector3(0, 0, -1) if joia else Vector3.UP, Vector3(1, 0, 0) if VISTAS[c][0] == "negativo" else Vector3(-1, 0, 0), "joinha" if VISTAS[c][0] == "negativo" else VISTAS[c][0])
				await get_tree().process_frame
			var m: Vector3 = t.palm(1) + (Vector3(0, 0.02, 0) if joia else Vector3(0, 0.03, 0))
			cam.look_at_from_position(m + ([Vector3(1.5, 0.15, -0.5), Vector3(-1.5, 0.15, -0.5), Vector3(-0.35, 0.3, -1.5), Vector3(-0.3, 1.5, -0.4)][VISTAS[c][1]] as Vector3), m)
			cam.near = 1.38
			await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			im.resize(320, 320, Image.INTERPOLATE_LANCZOS)
			folha.blit_rect(im, Rect2i(0, 0, 320, 320), Vector2i(c % COLUNAS * 320, (r * 3 + c / COLUNAS) * 320))
			t.queue_free()
	folha.save_png(a[0])
	get_tree().quit()
