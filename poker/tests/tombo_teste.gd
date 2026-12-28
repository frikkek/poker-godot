## Pavio Curto: quem leva o tiro cai da cadeira para trás, levanta e senta de novo. res://tests/tombo_teste.tscn -- --teste [<folha.png>] [bicho]
extends Node

const PG := preload("res://scripts/pavio/pavio_game.gd")
var erros := 0


func ok(c: bool, t: String) -> void:
	print(("  ok " if c else "  ERRO ") + t)
	erros += 0 if c else 1


func _ready() -> void:
	var a := Array(OS.get_cmdline_user_args()).filter(func(x): return x != "--teste")
	var png: String = a[0] if not a.is_empty() and a[0].ends_with(".png") else ""
	var c: Control = load("res://scenes/pavio.tscn").instantiate()
	add_child(c)
	await get_tree().create_timer(0.3).timeout
	for k in 3:
		c._add_bot()
	if a.size() > 1:
		c.looks[1] = a[1]
	c._bots_running = true
	c._start_match()
	while c._mostrando:
		await get_tree().process_frame
	var cam := Camera3D.new()
	cam.fov = 58
	c.world.add_child(cam)
	var luz := OmniLight3D.new()
	luz.light_energy = 2.0
	luz.omni_range = 9.0
	luz.position = Vector3(0, 2.6, 0)
	if png != "":
		c.world.add_child(luz)
	var folha: Array = []
	for vez in [[2, 1], [1, 1]]:   # um atira no outro; o outro atira em si mesmo
		var de: int = vez[0]
		var em: int = vez[1]
		c.game.turn = de
		c.game.fila = [true, false, true, false]
		for p in c.game.players:
			p.preso = false
		c.aponta(de, em)
		await get_tree().create_timer(0.9).timeout
		var s: int = c.order[em]
		ok(c._mira.get("de", -1) == c.order[de] and c._mira.em == s, "todos veem a arma apontada")
		if de != em:
			var cano: Vector3 = -c.arma.global_basis.z
			ok(cano.normalized().dot((c.toons[s].olhos_mundo() - c.arma.global_position).normalized()) > 0.97, "o cano aponta para a cara dele")
		var casa: Vector3 = c.toons[s].global_position
		c._do(de, "atira", "", em)
		c._after_change()
		var t: Node3D = c.toons[s]
		var q := 0.0
		while t.duble == null and q < 4.0:
			await get_tree().process_frame
			q += get_process_delta_time()
		ok(t.duble != null and not t.body.visible, "caiu da cadeira")
		var fora: Vector3 = c.seat_nodes[s].global_position
		cam.global_position = fora * 1.0 + fora.normalized().rotated(Vector3.UP, 1.15) * 2.6 + Vector3(0, 1.5, 0)
		cam.look_at(fora * 1.35 + Vector3(0, 0.5, 0))
		cam.make_current()
		var longe := 0.0
		var deitou := 0.0
		var assento: Transform3D = c.cadeiras[s].get_meta("casa", c.cadeiras[s].transform)
		var baixo := 9.0
		var na_mesa := 0
		var t0 := Time.get_ticks_msec()
		var marcas := [80, 250, 450, 900, 1500, 1900, 2300, 2650, 3100]
		while Time.get_ticks_msec() - t0 < 3300:
			await get_tree().process_frame
			deitou = maxf(deitou, c.cadeiras[s].transform.basis.y.normalized().angle_to(assento.basis.y.normalized()))
			if t.duble != null and t.duble.mole != null:
				var p: PackedVector3Array = t.duble.mole.p
				longe = maxf(longe, Vector2(p[2].x, p[2].z).length())
				baixo = minf(baixo, p[2].y)
				for v in p:
					if absf(v.x) < c.TABLE_R and absf(v.z) < c.TABLE_R and v.y < c.TABLE_Y:
						na_mesa += 1
			if png != "" and not marcas.is_empty() and Time.get_ticks_msec() - t0 >= marcas[0]:
				marcas.pop_front()
				await RenderingServer.frame_post_draw
				var im := get_viewport().get_texture().get_image()
				im.resize(560, 315, Image.INTERPOLATE_LANCZOS)
				folha.append(im)
		ok(longe > 1.75 and longe < 3.4 and baixo < 0.45, "a cabeça foi para trás e bateu no chão (%.2f m do meio, %.2f de altura)" % [longe, baixo])
		ok(deitou > 1.4 and c.cadeiras[s].transform.is_equal_approx(assento), "a cadeira caiu junto e voltou (%.2f)" % deitou)
		ok(na_mesa == 0, "não entrou na mesa (%d)" % na_mesa)
		ok(t.duble == null and t.body.visible and t.global_position.distance_to(casa) < 0.01, "levantou e sentou de novo")
		while c._mostrando:
			await get_tree().process_frame
	if png != "":
		var im := Image.create(560 * 6, 315 * 3, false, folha[0].get_format())
		for k in folha.size():
			im.blit_rect(folha[k], Rect2i(0, 0, 560, 315), Vector2i(k % 3 * 560 + (k / 9) * 1680, (k % 9) / 3 * 315))
		im.save_png(png)
	print("TOMBO: ", "OK" if erros == 0 else "FALHOU %d" % erros)
	get_tree().quit(erros)
