## Caixão da sorte sorteando, quadro a quadro. --path poker --resolution 1280x800 res://tests/caixao_shot.tscn -- <png>
extends Node3D


func _ready() -> void:
	Settings.player_name = "Teste"
	Settings.bot_voice = 0
	var png: String = OS.get_cmdline_user_args()[0]
	var m: Node3D = load("res://scenes/arena.tscn").instantiate()
	add_child(m)
	await get_tree().process_frame
	m._regra("modo", "ondas")
	m._regra("mapa", "ossos")
	m._regra("bichos", 1)
	m.comeca()
	await get_tree().create_timer(1.5).timeout
	m.O._pausa = 99.0
	m.tela.visible = false
	var k := 0
	for i in m.O.postos.size():
		if m.O.postos[i].tipo == "caixao":
			k = i
	var g: Node3D = m.O.postos[k].no
	var cam := Camera3D.new()
	cam.fov = 45
	add_child(cam)
	cam.global_position = g.global_transform * Vector3(0.9, 1.5, 2.3)
	cam.look_at(g.global_position + Vector3(0, 0.75, 0))
	cam.make_current()
	m.O._abre_caixao(k, "torradeira")
	var fotos: Array[Image] = []
	for _i in 8:
		await get_tree().create_timer(0.4).timeout
		await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		im.resize(480, 300)
		fotos.append(im)
	var f := Image.create(480 * 4, 600, false, Image.FORMAT_RGB8)
	for i in 8:
		f.blit_rect(fotos[i], Rect2i(0, 0, 480, 300), Vector2i(i % 4 * 480, i / 4 * 300))
	f.save_png(png)
	get_tree().quit()
