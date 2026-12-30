## O Personalizar aberto numa aba: res://tests/aba_shot.tscn --teste -- <png> "<aba>" [bicho]
extends Node


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	get_window().size = Vector2i(1280, 720)
	if a.size() > 2:
		Settings.character = a[2]
	var c: Control = preload("res://scripts/ui/customize.gd").new()
	add_child(c)
	if a[1] == "Meus visuais":   # guarda três visuais de mentira e veste o primeiro
		Settings.visuais = []
		for v in [["pantera", ""], ["guaxinim", "cartola"], ["loba", ""]]:
			Settings.character = v[0]
			Settings.hat = v[1]
			Settings.visual = {"costas": "mochila"} if v[0] == "guaxinim" else {}
			c._rebuild()
			await get_tree().create_timer(0.6).timeout
			await c._salva_visual()
		c._veste_visual(Settings.visuais[1])
		print("OK" if Settings.visuais.size() == 3 and Settings.character == "guaxinim" and Settings.visual.get("costas") == "mochila" and Settings.visuais.all(func(v): return v.foto != "") else "FALHOU", " visuais guardados")
	c._open_tab(a[1])
	await get_tree().create_timer(3.0).timeout
	get_viewport().get_texture().get_image().save_png(a[0])
	get_tree().quit()
