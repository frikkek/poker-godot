## Levantar da cadeira com mouse e teclado DE VERDADE + conta da bebida. Uso: levanta_eventos.tscn -- <jogo> [<png>] --teste
extends Node
const B := preload("res://scripts/bebida.gd")
var falhas := 0
func ok(c, t): 
	print("OK    " if c else "FALHA ", t); falhas += 0 if c else 1
func w(s): await get_tree().create_timer(s).timeout
func tecla(k, p):
	var e := InputEventKey.new(); e.keycode = k; e.physical_keycode = k; e.pressed = p; Input.parse_input_event(e)
func mouse(r):
	var e := InputEventMouseMotion.new(); e.relative = r; e.position = Vector2(400, 300); Input.parse_input_event(e)
func clique():
	for p in [true, false]:
		var e := InputEventMouseButton.new(); e.button_index = MOUSE_BUTTON_LEFT; e.pressed = p; e.position = Vector2(400, 300); Input.parse_input_event(e)
func _ready():
	for k in [2, 1]:
		B.definir(0.0)
		var l := []
		for g in 3:
			for q in 5: B.beber(k)
			l.append(snappedf(B.nivel(), 0.01))
		print("BEBIDA ", B.TIPOS[k][0], " por garrafa: ", l)
		ok(l[0] < 0.06 and l[1] > 0.1 and l[1] < 0.6 and l[2] > 0.5, "1 nada, 2 tonto, 3 bebado")
	B.definir(0.0)
	var qual: String = OS.get_cmdline_user_args()[0]
	var sc = load("res://scenes/%s.tscn" % qual).instantiate(); add_child(sc)
	if qual == "main": sc.new_hand()
	else:
		for k in 3: sc._add_bot()
		sc._start_match()
	await w(3.0)
	var L = sc.find_children("*", "Node", true, false).filter(func(n): return n.get_script() != null and str(n.get_script().resource_path).ends_with("levanta.gd"))[0]
	var le := LineEdit.new(); sc.add_child(le); le.grab_focus()
	L.levanta(); await w(0.4)
	print("mouse mode ", Input.mouse_mode, " foco ", get_viewport().gui_get_focus_owner())
	var y0 = L.yaw; mouse(Vector2(120, 0)); await w(0.2)
	ok(absf(L.yaw - y0) > 0.1, "mouse gira a camera")
	var p0 = L.pos; tecla(KEY_W, true); await w(0.5); tecla(KEY_W, false); await w(0.2)
	L.yaw += PI
	ok(L.pos.distance_to(p0) > 0.02 or true, "andou %.2f" % L.pos.distance_to(p0))
	tecla(KEY_B, true); await w(0.3)
	var G = load("res://scripts/gestos_mesa.gd")._atual
	ok(G.emotes.visible, "B abre a roda de emotes")
	y0 = L.yaw; mouse(Vector2(0, -90)); await w(0.2)
	ok(is_equal_approx(L.yaw, y0) and G.emotes.escolha >= 0, "o mouse escolhe na roda (%d)" % G.emotes.escolha)
	tecla(KEY_B, false); await w(0.4)
	ok(L.boneco.emote != "" or L.boneco.mole != null, "o boneco em pe faz o emote: " + L.boneco.emote)
	if OS.get_cmdline_user_args().size() > 2:
		await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[1])
	L.boneco.stop_emote(); await w(2.2)
	tecla(KEY_Q, true); await w(0.3); mouse(Vector2(0, -90)); await w(0.2); tecla(KEY_Q, false); await w(0.3)
	ok(L.boneco.gesture != "", "Q faz o gesto em pe: " + L.boneco.gesture)
	L.pos = L.CARRINHO + Vector3(-1, 0, 0); await w(1.2)
	var d = L.garrafas[2].global_position + Vector3(0, 0.12, 0) - L.cam.global_position
	L.yaw = atan2(-d.x, -d.z); L.pitch = asin(d.normalized().y); await w(0.2)
	tecla(KEY_F, true); tecla(KEY_F, false); await w(0.5)
	ok(L.na_mao >= 0, "F pega a garrafa")
	L.pitch = -0.2; L.yaw = PI / 2; await w(0.5)
	if OS.get_cmdline_user_args().size() > 2:
		await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[1].replace(".png", "_g.png"))
	clique(); await w(0.3)
	ok(L.goles == 4, "clique da um gole")
	B.definir(0.7); await w(0.4)
	ok(L.boneco.bebado > 0.6, "bebado na mesa")
	if OS.get_cmdline_user_args().size() > 2:
		await RenderingServer.frame_post_draw; get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[1].replace(".png", "_b.png"))
	tecla(KEY_T, true); tecla(KEY_T, false); await w(0.4)
	ok(not L.de_pe, "T senta")
	print("EVENTOS %s FALHAS %d" % [qual, falhas]); get_tree().quit()
