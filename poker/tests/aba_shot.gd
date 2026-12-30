## O Personalizar aberto numa aba: res://tests/aba_shot.tscn --teste -- <png> "<aba>" [bicho]
extends Node


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	get_window().size = Vector2i(1280, 720)
	if a.size() > 2:
		Settings.character = a[2]
	var c: Control = preload("res://scripts/ui/customize.gd").new()
	add_child(c)
	c._open_tab(a[1])
	await get_tree().create_timer(3.0).timeout
	get_viewport().get_texture().get_image().save_png(a[0])
	get_tree().quit()
