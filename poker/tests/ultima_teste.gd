## Cartada: quem fica com uma carta grita (jogador e bicho), e o quadro da rodada só abre com o mouse no botão "i".
## Uso: --path poker res://tests/ultima_teste.tscn -- <png base>
extends Node

var falhas := 0


func ok(c: bool, o: String) -> void:
	print(("ok     " if c else "FALHA  ") + o)
	if not c:
		falhas += 1


func _ready() -> void:
	seed(5)
	var a := OS.get_cmdline_user_args()
	var sc: Node = (load("res://scenes/cartada.tscn") as PackedScene).instantiate()
	add_child(sc)
	await get_tree().create_timer(1.0).timeout
	if sc.game == null:
		for k in 3:
			sc._add_bot()
		sc._start_match()
	await get_tree().create_timer(3.0).timeout
	var g: RefCounted = sc.game
	for quem in 2:   # 0 = eu, 1 = um bicho
		var gi: int = sc._gi(sc.my_seat) if quem == 0 else (sc._gi(sc.my_seat) + 1) % sc.order.size()
		var cor: String = g.color
		g.turn = gi
		g.pending = {}
		g.vulnerable = -1
		g.called = -1
		g.players[gi].hand = [cor + "1", cor + "2"]
		sc._after_change()
		if quem == 0:
			await get_tree().create_timer(0.3).timeout
			ok(sc.btn_call.visible, "botão ÚLTIMA! aparece com 2 cartas na minha vez")
			sc._mine("call")
		else:
			sc._do(gi, "call")
		var t: Node3D = sc.toons[sc.order[gi]]
		ok(t.gesture == "comemorar", "levantou o braço para gritar")
		var b: Variant = t.get_meta("balao") if t.has_meta("balao") else null
		ok(is_instance_valid(b) and "LTIMA" in b.text, "gritou: " + (b.text.replace("\n", " ") if is_instance_valid(b) else "nada"))
		await get_tree().create_timer(0.7).timeout
		if a.size() > 0:
			get_viewport().get_texture().get_image().save_png(a[0] + "%d.png" % quem)
		if quem == 0:
			sc._mine("play", cor + "1")
			ok(g.players[gi].hand.size() == 1 and g.vulnerable != gi, "ficou com 1 carta e ninguém pode pegar")
	var btn: Button = null
	for x in sc.find_children("*", "Button", true, false):
		if x.mouse_entered.get_connections().size() > 0 and x.tooltip_text == "" and x.icon != null and x.is_visible_in_tree() and x.global_position.y < 60:
			for l in x.mouse_exited.get_connections():
				if "hud.gd" in str(l.callable.get_object()) or l.callable.is_custom():
					btn = x
	ok(btn != null and not sc.info_title.is_visible_in_tree(), "quadro da rodada escondido")
	if btn != null:
		btn.mouse_entered.emit()
		await get_tree().create_timer(0.2).timeout
		ok(sc.info_title.is_visible_in_tree(), "abre com o mouse em cima")
		if a.size() > 0:
			get_viewport().get_texture().get_image().save_png(a[0] + "2.png")
		btn.mouse_exited.emit()
		ok(not sc.info_title.is_visible_in_tree(), "fecha quando o mouse sai")
	print("RESULTADO última carta: %d falhas" % falhas)
	get_tree().quit()
