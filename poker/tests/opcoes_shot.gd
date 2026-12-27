## Todas as abas das configurações e a tecla Esc: res://tests/opcoes_shot.tscn -- <base> (fotos base0.png, base1.png...)
extends Node


func _ready() -> void:
	var base := OS.get_cmdline_user_args()[0]
	var c := ColorRect.new()
	c.color = Color(0.2, 0.3, 0.25)
	c.set_anchors_preset(Control.PRESET_FULL_RECT)
	add_child(c)
	Settings.player_volumes["Ana"] = 1.4
	Settings.player_muted["Beto"] = true
	var o: Control = preload("res://scripts/ui/options_menu.gd").new()
	add_child(o)
	for i in o.ABAS.size():
		o.abre(i)
		await get_tree().create_timer(0.25).timeout
		get_viewport().get_texture().get_image().save_png("%s%d.png" % [base, i])
	var fechou := [false]
	o.closed.connect(func(): fechou[0] = true)
	var e := InputEventKey.new()
	e.keycode = KEY_ESCAPE
	e.pressed = true
	Input.parse_input_event(e)
	await get_tree().create_timer(0.2).timeout
	print("OPCOES: Esc fecha -> %s" % ("OK" if fechou[0] and not o.visible else "FALHOU"))
	get_tree().quit()
