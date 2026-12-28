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
		if i == 8:
			Settings.mira = {"forma": 4, "cor": "Verde", "tam": 9.0}
		o.abre(i)
		await get_tree().create_timer(0.25).timeout
		get_viewport().get_texture().get_image().save_png("%s%d.png" % [base, i])
	# troca de teclas: clica em "pular", aperta K; depois o K pula e o Espaço não
	const Teclas := preload("res://scripts/teclas.gd")
	o.abre(7)
	o._espera = [KEY_SPACE, "salao", Button.new()]
	var k := InputEventKey.new()
	k.keycode = KEY_K
	k.pressed = true
	Input.parse_input_event(k)
	await get_tree().create_timer(0.2).timeout
	var esp := InputEventKey.new()
	esp.keycode = KEY_SPACE
	print("OPCOES: K virou pular -> ", "OK" if Teclas.de(k) == KEY_SPACE and Teclas.de(esp) == 0 and Teclas.de(esp, "mesa") == KEY_SPACE else "FALHOU")
	Teclas.muda(KEY_F, KEY_C, "salao")
	print("OPCOES: F e C trocaram -> ", "OK" if Teclas.nome(KEY_F) == "C" and Teclas.nome(KEY_C) == "F" and Teclas.dica("[F] Pegar  [C] Sentar") == "[C] Pegar  [F] Sentar" else "FALHOU")
	var cfg := ConfigFile.new()
	Teclas.grava(cfg)
	var antes := Teclas.trocas.duplicate(true)
	Teclas.le(cfg)
	print("OPCOES: guarda e lê -> ", "OK" if Teclas.trocas == antes else "FALHOU")
	o.abre(7)
	await get_tree().create_timer(0.2).timeout
	get_viewport().get_texture().get_image().save_png("%steclas.png" % base)
	Teclas.padrao()
	var fechou := [false]
	o.closed.connect(func(): fechou[0] = true)
	var e := InputEventKey.new()
	e.keycode = KEY_ESCAPE
	e.pressed = true
	Input.parse_input_event(e)
	await get_tree().create_timer(0.2).timeout
	print("OPCOES: Esc fecha -> %s" % ("OK" if fechou[0] and not o.visible else "FALHOU"))
	get_tree().quit()
