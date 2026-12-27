## Emotes dentro dos jogos: abre a roda (B), dança eu e um bicho, confere que tudo volta. res://tests/emote_mesa_teste.tscn -- <main|domino|blackjack|roulette|cartada|sinuca> <base png>
extends Node


func _ready() -> void:
	seed(5)
	var a := OS.get_cmdline_user_args()
	var sc: Node = (load("res://scenes/%s.tscn" % a[0]) as PackedScene).instantiate()
	add_child(sc)
	await get_tree().create_timer(1.0).timeout
	if a[0] == "main":
		sc.new_hand()
	await get_tree().create_timer(3.0).timeout
	var g: Control = null
	for n in sc.find_children("*", "Control", true, false):
		if n.get_script() == load("res://scripts/gestos_mesa.gd"):
			g = n
	if g._boneco(sc.my_seat) == null or range(sc.kinds.size()).all(func(s): return sc.kinds[s] != "bot"):
		if sc.has_method("_fill_bots"):
			sc._fill_bots()
		await get_tree().create_timer(1.0).timeout
	var falhas := 0
	var tecla := InputEventKey.new()
	tecla.keycode = KEY_B
	tecla.pressed = true
	Input.parse_input_event(tecla)
	await get_tree().create_timer(0.2).timeout
	if not g.emotes.visible:
		falhas += 1
		print("FALHA: B não abriu a roda (jogo: %s)" % g._b_e_do_jogo())
		g.emotes.abre()
	g.emotes._vec = Vector2(60, -60)
	g.emotes._pinta()
	await _foto(a[1] + "_roda.png")
	var solta := tecla.duplicate()
	solta.pressed = false
	Input.parse_input_event(solta)
	await get_tree().create_timer(1.1).timeout
	var eu: Node3D = g._boneco(sc.my_seat)
	var ativo := func(t: Node3D) -> bool: return t.duble != null or t.emote != ""
	if not ativo.call(eu):
		falhas += 1
		print("FALHA: meu emote não começou")
	for s in sc.kinds.size():
		if sc.kinds[s] == "bot" and g._boneco(s) != null:
			g._faz(s, "emo:" + ["samba", "comemorar", "gargalhada", "robo", "boxe"][s % 5], -1)
	await get_tree().create_timer(1.3).timeout
	await _foto(a[1] + "_danca.png")
	await get_tree().create_timer(6.0).timeout
	for s in sc.kinds.size():
		var t: Node3D = g._boneco(s)
		if t != null and (ativo.call(t) or not t.body.visible):
			falhas += 1
			print("FALHA: cadeira %d não voltou" % s)
	print("RESULTADO %s: %d falhas" % [a[0], falhas])
	get_tree().quit(falhas)


func _foto(p: String) -> void:
	if DisplayServer.get_name() == "headless":
		return
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(p)
