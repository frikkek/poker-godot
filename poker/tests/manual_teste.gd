## Manual da Casa em cada mesa: abre no capítulo certo, sumário clicável, a mão leva a folha. Uso: res://tests/manual_teste.tscn [-- <base.png>]
extends Node
var falhas := 0


func ok(c: bool, s: String) -> void:
	print(("  OK  " if c else "FALHOU ") + s)
	falhas += 0 if c else 1


func _ready() -> void:
	var foto := OS.get_cmdline_user_args()[0].get_basename() if OS.get_cmdline_user_args().size() > 0 else ""
	for j in [["domino", "domino"], ["blackjack", "blackjack"], ["cartada", "cartada"], ["roulette", "roleta"], ["sinuca", "sinuca"], ["pavio", "pavio"], ["donos", "donos"], ["main", "poker"]]:
		var sc: Node = (load("res://scenes/%s.tscn" % j[0]) as PackedScene).instantiate()
		add_child(sc)
		await get_tree().create_timer(0.8).timeout
		for b in sc.find_children("*", "Button", true, false):
			if (b as Button).tooltip_text == "Regras do jogo (manual)":
				b.pressed.emit()
		var cam: Node = sc.get_node_or_null("Manual")
		ok(cam != null and cam.get_child(0).lendo, j[0] + ": o manual abre")
		if cam != null:
			var L: Control = cam.get_child(0)
			var c: Array = L._caps.filter(func(x): return x[2] == j[1])
			ok(c.size() == 1 and L.par == int(c[0][1]) / 2 and L._caps.size() == 11, j[0] + ": no capítulo certo (página %d de %d)" % [int(c[0][1]) if c.size() else -1, L._paginas.size()])
			await get_tree().create_timer(0.9).timeout
			if foto != "":
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(foto + "_%s.png" % j[0])
			if j[0] == "domino":
				L.vira(-L.par)
				for k in 3:
					await get_tree().create_timer(0.13).timeout
					if foto != "":
						await RenderingServer.frame_post_draw
						get_viewport().get_texture().get_image().save_png(foto + "_vira%d.png" % k)
				await get_tree().create_timer(0.5).timeout
				if foto != "":
					await RenderingServer.frame_post_draw
					get_viewport().get_texture().get_image().save_png(foto + "_sumario.png")
				var e := InputEventMouseButton.new()
				e.button_index = MOUSE_BUTTON_LEFT
				e.pressed = true
				e.position = (L._sumario[3][0] as Rect2).get_center() + Vector2(L.size.x / 2, (L.size.y - L._tam.y) / 2 - 6)
				L._gui_input(e)
				ok(L.par == int(L._caps[3][1]) / 2, "clicar no sumário vai ao capítulo")
			L.fecha()
		sc.queue_free()
		await get_tree().create_timer(0.2).timeout
	print("MANUAL: %d falhas" % falhas)
	get_tree().quit()
