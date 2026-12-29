## Canais da televisão: troca pelo controle, ciclo igual para quem chega depois, rádio abaixa. Com janela e <base png>, fotografa cada canal.
## Uso: res://tests/tv_teste.tscn [-- <base>]
extends Node
var falhas := 0


func ve(ok: bool, t: String) -> void:
	print(("OK   " if ok else "FALHA ") + t)
	falhas += int(not ok)


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var l: Node3D = (load("res://scenes/lobby.tscn") as PackedScene).instantiate()
	add_child(l)
	await get_tree().create_timer(1.0).timeout
	var tv = l.casa.tv_canais
	l.player.global_position = Vector3(15.6, 0.05, 4.4)
	var c := Camera3D.new()
	c.fov = 52
	add_child(c)
	c.make_current()
	l.camera.global_position = Vector3(15.6, 1.3, 3.6)
	l.camera.look_at(Vector3(15.4, 1.0, 0.75))
	var ct = l.casa.controle
	ve(ct.dica_mesa() == "[F] Pegar o controle", "o controle está no criado-mudo")
	ct.usa_mesa()
	ve(l.item == "controle" and ct.vista != null, "peguei o controle")
	for _i in 3:
		await get_tree().process_frame
	ve(not ct.na_mesa.visible, "sumiu da mesinha")
	l.camera.look_at_from_position(Vector3(15.6, 1.3, 3.6), Vector3(15.4, 1.0, 0.75))
	var ap: bool = ct.apontando()
	ve(ap, "apontando para a TV")
	ct.aperta(MOUSE_BUTTON_WHEEL_DOWN)
	ve(int(l.casa.estado.get("tv_v", 7)) == 6 and tv.som.volume_db < -7.0, "rodinha abaixa o volume")
	ct.aperta(MOUSE_BUTTON_WHEEL_UP)
	for canal in [5, 6, 7]:
		l.casa.controle.aperta(MOUSE_BUTTON_LEFT)
		ve(int(l.casa.estado.tv) == canal and tv.canal == canal, "controle vai para o canal %d" % canal)
		var filmes: Array = tv.CANAIS[canal][3]
		for f in filmes:
			ve(ResourceLoader.exists("res://assets/tv/%s.ogv" % f[0]) and tv.dura(f[0]) > 5.0, "filme %s (%.0f s)" % [f[0], tv.dura(f[0])])
		for q in [1.0, 14.0]:
			tv._zero = Time.get_ticks_msec() - int(q * 1000)
			tv._qual = -1
			tv.video.stop()
			await get_tree().create_timer(1.5).timeout
			ve(tv.letreiro.visible == (q < 3.0), "letreiro no começo, filme depois")
			if q > 3.0:
				ve(tv.video.is_playing() and absf(tv.video.stream_position - tv.agora()[1]) < 1.5, "filme no ponto certo: %.1f / %.1f" % [tv.video.stream_position, tv.agora()[1]])
			if a.size() > 0:
				c.look_at_from_position(Vector3(15.45, 1.25, 2.6), Vector3(15.4, 1.0, 0.4))
				for _i in 4:
					await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png("%s%d_%d.png" % [a[0], canal, int(q)])
	var p: Dictionary = l.casa.pacote()
	p["tv_t"] = float(p.tv_t) + 9.0
	l.casa.recebe(p)
	ve(absf(tv.segundos() - float(p.tv_t)) < 0.5, "quem chega depois entra no mesmo ponto")
	ve(preload("res://scripts/musica.gd").pega().tv, "rádio abaixa com o filme")
	if a.size() > 0:
		c.look_at_from_position(Vector3(16.3, 1.25, 1.9), Vector3(16.95, 0.45, 3.1))
		for _i in 4:
			await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(a[0] + "controle.png")
	l.casa.controle.aperta(MOUSE_BUTTON_RIGHT)
	ve(int(l.casa.estado.tv) == 0 and tv.canal == 0 and not tv.som.playing, "chiado e desliga")
	print("tv: %d falhas" % falhas)
	get_tree().quit(falhas)
