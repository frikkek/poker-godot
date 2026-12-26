## Tira a foto do porco para o ícone do jogo (fundo transparente). Uso: tests/icone_shot.tscn -- <png>
extends Node3D
const Toon := preload("res://scripts/toon.gd")
const Chars := preload("res://scripts/characters.gd")
const CardArt := preload("res://scripts/poker/card_art.gd")
const Carta3D := preload("res://scripts/carta3d.gd")


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var vp := SubViewport.new()
	vp.size = Vector2i(1024, 1024)
	vp.transparent_bg = true
	vp.own_world_3d = true
	vp.msaa_3d = Viewport.MSAA_8X
	vp.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(vp)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(1, 0.9, 0.88)
	we.environment.ambient_light_energy = 0.7
	vp.add_child(we)
	var sol := DirectionalLight3D.new()
	sol.rotation_degrees = Vector3(-35, 30, 0)
	sol.light_energy = 1.1
	vp.add_child(sol)
	var t := Toon.new()
	t.standing = true
	t.setup(Chars.by_id("porco"), 1)
	vp.add_child(t)
	t.rotation.y = PI - 0.18
	var cam := Camera3D.new()
	cam.fov = 24
	vp.add_child(cam)
	for _f in 40:
		await get_tree().process_frame
	var c: Vector3 = t.head.global_position
	print("cabeca ", c)
	var modo := a[1] if a.size() > 1 else "porco"
	if modo == "cartas":
		t.visible = false
		var verso := CardArt.back_texture(0, 0)
		for k in 4:
			var m := Carta3D.nova(Vector2(0.36, 0.504), CardArt.face_texture(0, ["As", "Ah", "Ac", "Ad"][k]), verso, Color(0.96, 0.94, 0.9), 0.006)
			var ang := (1.5 - k) * 0.42
			m.position = c + Vector3(-sin(ang) * 0.42, cos(ang) * 0.42 - 0.1, -0.2 + k * 0.012)
			m.rotation.z = ang
			vp.add_child(m)
	if modo == "porco":
		cam.fov = 14.5
	cam.position = c + Vector3(0, 0.1, 3.3)
	cam.look_at(c + Vector3(0, 0.1, 0))
	for _f in 10:
		await get_tree().process_frame
	vp.get_texture().get_image().save_png(a[0])
	get_tree().quit()
