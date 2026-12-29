## Roda de emotes aberta, uma foto por aba pedida. Uso: --path poker res://tests/rodacara_shot.tscn -- <png> [abas,]
extends Node


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var abas := a[1].split(",") if a.size() > 1 and not a[1].begins_with("--") else PackedStringArray(["0", "1", "2"])
	get_window().size = Vector2i(900, 620)
	RenderingServer.set_default_clear_color(Color(0.3, 0.22, 0.2))
	var c := CanvasLayer.new()
	add_child(c)
	var r: Control = preload("res://scripts/roda_emotes.gd").new()
	c.add_child(r)
	r.visible = true
	r.cara = 33
	var folha: Image = null
	for k in abas.size():
		r.aba = int(abas[k])
		r.escolha = 1
		r.enche()
		r.queue_redraw()
		for _i in 4:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image()
		im.convert(Image.FORMAT_RGB8)
		if folha == null:
			folha = Image.create(im.get_width(), im.get_height() * abas.size(), false, Image.FORMAT_RGB8)
		folha.blit_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i(0, k * im.get_height()))
	folha.save_png(a[0])
	get_tree().quit()
