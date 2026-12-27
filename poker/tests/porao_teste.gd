## Porão do Pavio Curto no salão: res://tests/porao_teste.tscn [-- <base.png>]
## Anda de verdade pela porta, abre o alçapão, desce a escada, sobe de volta; um bicho faz o mesmo caminho. Com <base> tira fotos.
extends Node

var l: Node3D
var falhas := 0


func ok(c: bool, t: String) -> void:
	print("%s %s" % ["ok    " if c else "FALHOU", t])
	falhas += int(not c)


func s(t: float) -> void:
	await get_tree().create_timer(t).timeout


func anda(giro: float, t: float) -> void:
	l.yaw = giro
	Input.action_press("ui_up")
	await s(t)
	Input.action_release("ui_up")
	await s(0.15)


func foto(c: Camera3D, base: String, nome: String, de: Vector3, para: Vector3) -> void:
	c.look_at_from_position(de, para)
	await s(0.7)
	get_viewport().get_texture().get_image().save_png(base.replace(".png", "_%s.png" % nome))


func _ready() -> void:
	l = (load("res://scenes/lobby.tscn") as PackedScene).instantiate()
	add_child(l)
	await s(1.0)
	var a := OS.get_cmdline_user_args()
	if not a.is_empty():
		var c := Camera3D.new()
		c.fov = 72
		add_child(c)
		l.player.global_position = Vector3(19.2, 0.05, -13.4)
		l.camera.current = false
		c.make_current()
		l.camera = c
		await foto(c, a[0], "fechado", Vector3(22.6, 1.5, -11.7), Vector3(20.6, 0.1, -16.0))
		l.casa.muda("alcapao", 1)
		await s(1.0)
		await foto(c, a[0], "aberto", Vector3(21.3, 1.55, -12.3), Vector3(20.95, -0.7, -15.4))
		await foto(c, a[0], "escada", Vector3(21.0, -0.3, -15.2), Vector3(21.0, -2.6, -19.5))
		await s(1.5)
		l.player.global_position = Vector3(19.0, -3.15, -19.0)
		await foto(c, a[0], "porao", Vector3(23.6, -1.4, -18.6), Vector3(20.2, -2.6, -22.8))
		await foto(c, a[0], "volta", Vector3(21.0, -1.7, -24.6), Vector3(21.0, -2.0, -17.6))
		await foto(c, a[0], "cadeira", Vector3(22.75, -2.15, -22.3), Vector3(22.3, -2.65, -21.6))
		get_tree().quit()
		return
	for n in l.npcs:   # tira os bichos do caminho
		n.global_position = l.casa.solto(Vector3(-28, 0, -8))
	l.player.global_position = Vector3(21, 0.05, -12.6)
	while l.casa._grade == null:
		await s(0.2)
	await s(0.4)
	await anda(0.0, 1.3)
	ok(l.player.global_position.y > -0.1, "alçapão fechado: dá para pisar em cima (y %.2f, z %.2f)" % [l.player.global_position.y, l.player.global_position.z])
	l.player.global_position = Vector3(21, 0.05, -13.3)
	await s(0.2)
	var op: Dictionary = l.casa.opcao(l.player.position)
	ok("alçapão" in str(op.get("hint", "")), "dica: " + str(op.get("hint", "")))
	op.act.call()
	await s(1.0)
	await anda(0.0, 3.2)
	var p: Vector3 = l.player.global_position
	ok(absf(p.y + 3.2) < 0.12 and p.z < -17.7, "desceu a escada até o porão (%s)" % p)
	ok(l.casa.sala_de(p) == "pavio", "está na sala do Pavio Curto")
	ok(str(l._near_table().get("game", "")) == "pavio" or p.z > -19.6, "mesa por perto: " + str(l._near_table().get("name", "")))
	Input.action_press("ui_up")
	l.yaw = PI
	await s(4.0)
	var pl: CharacterBody3D = l.player
	print("vel ", pl.velocity, " chão ", pl.is_on_floor(), " parede ", pl.is_on_wall(), " normal parede ", pl.get_wall_normal(), " yaw ", l.yaw, " sentado ", l.my_seat, " atordoado ", l.stunned)
	var col := KinematicCollision3D.new()
	print("move z: ", pl.test_move(pl.global_transform, Vector3(0, 0, 0.05), col), " ", col.get_normal(), " ", col.get_position(), " ", col.get_collider(), " ", col.get_collider().global_position if col.get_collider() else "")
	print("move sobe: ", pl.test_move(pl.global_transform, Vector3(0, 0.05, 0.05), col), " ", col.get_normal(), " ", col.get_position(), " ", col.get_collider().global_position if col.get_collider() else "")
	for k in l.player.get_slide_collision_count():
		var c: KinematicCollision3D = l.player.get_slide_collision(k)
		print("bate: ", c.get_collider(), " em ", c.get_position(), " normal ", c.get_normal(), " forma ", c.get_collider_shape().shape.size, " pai ", c.get_collider().get_parent().name, c.get_collider().global_position)
	Input.action_release("ui_up")
	p = l.player.global_position
	ok(p.y > -0.1 and p.z > -13.95, "subiu de volta (%s)" % p)
	l.casa.muda("alcapao", 0)
	l.player.global_position = Vector3(0, 0.05, 2.8)
	await s(0.7)
	# um bicho sozinho, com o alçapão fechado
	var n: Node3D = l.npcs[0]
	n.global_position = Vector3(21, 0.05, -11.9)
	n._larga_tudo("parado", 60.0)
	n._mandado = true
	n.target = l.casa.solto(Vector3(21, -3.2, -18.9))
	n._arrived = false
	var t := 0.0
	while t < 14.0 and not n._arrived:
		await s(0.25)
		t += 0.25
	ok(absf(n.global_position.y + 3.2) < 0.15, "bicho abriu, desceu e chegou em %.1f s (%s)" % [t, n.global_position])
	await s(1.2)
	n._larga_tudo("parado", 60.0)
	n._mandado = true
	n.target = l.casa.solto(Vector3(21, 0, -12.2))
	n._arrived = false
	print("rota: ", l.casa.rota(n.global_position, n.target))
	t = 0.0
	while t < 14.0 and not n._arrived:
		await s(0.25)
		t += 0.25
	ok(absf(n.global_position.y) < 0.15, "bicho subiu em %.1f s (%s) %s" % [t, n.global_position, n.intent])
	print("RESULTADO porão: %d falhas" % falhas)
	get_tree().quit()
