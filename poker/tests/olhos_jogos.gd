## Vista em 1ª pessoa de cada jogo, reta e olhando para baixo: res://tests/olhos_jogos.tscn -- <cena> <png base> [bicho]
extends Node
func _ready() -> void:
	_run.call_deferred()
func _run() -> void:
	var a := OS.get_cmdline_user_args()
	reparent(get_tree().root)
	get_tree().current_scene = null
	Net.leave()
	if a.size() > 2:
		Settings.character = a[2]
	get_tree().change_scene_to_file("res://scenes/%s.tscn" % a[0])
	await get_tree().scene_changed
	var sc := get_tree().current_scene
	for k in 3:
		sc._add_bot()
	if sc.has_method("_start_match"):
		sc._start_match()
	elif sc.has_method("_deal"):
		sc._deal()
	await get_tree().create_timer(6.0).timeout
	get_viewport().get_texture().get_image().save_png(a[1] + "1.png")
	var o: Node = sc.get("olhar")
	if o != null:
		o._incl = -1.05
		await get_tree().create_timer(0.8).timeout
	get_viewport().get_texture().get_image().save_png(a[1] + "2.png")
	var ruins := 0   # nenhuma mão nem antebraço pode entrar no tampo
	for t in sc.toons:
		if t == null or t.mesa.is_empty() or not t.is_visible_in_tree():
			continue
		var pior := INF
		var onde := ""
		for i in 2:
			var mao: Transform3D = t.body.global_transform * (t._mao_x[i] as Transform3D)
			var cot: Vector3 = t.elbow_pivots[i].global_position
			for q in [["cotovelo", cot], ["antebraço", cot.lerp(mao.origin, 0.5)], ["punho", mao.origin], ["palma", mao * Vector3(0, -0.05, 0)], ["dedos", mao * Vector3(0, -0.1, 0)]]:
				var alto: float = (q[1] as Vector3).y - t.altura_mesa(t.mesa, q[1])
				if alto < pior:
					pior = alto
					onde = "%s %d" % [q[0], i]
		var om: Vector3 = t.arm_pivots[0].global_position - t.global_position
		print("braço ", str(t.get_meta("key", "?")).left(10), " estica ", snappedf(t._arms[0].f, 0.01), " ", snappedf(t._arms[1].f, 0.01), " ombro ", om.snappedf(0.01), " escala ", snappedf(t.body.global_basis.get_scale().x, 0.01))
		if pior < 0.012:
			ruins += 1
		print("mesa ", t.get_meta("key", t.look.get("id", "?")), " folga ", snappedf(pior, 0.001), " ", onde)
	print("RESULTADO mãos na mesa: %d falhas" % ruins)
	var bons: Array = (sc.toons as Array).filter(func(t): return t != null and (t.cartas != null or a[0] == "domino") and not t.auto_olhos)
	var c := Camera3D.new()
	sc.camera.get_parent().add_child(c)
	c.top_level = true
	c.fov = 34
	c.make_current()
	for k in mini(3, bons.size()):   # de perto: de frente e de lado
		var t: Node3D = bons[k]
		var f: Transform3D = t.cartas if t.cartas != null else t.global_transform * Transform3D(Basis(), Vector3(0, 0.8, -0.36))
		var b := t.global_basis.orthonormalized()
		c.look_at_from_position(f.origin + b * Vector3(0.5 if k != 1 else -0.55, 0.3, -0.85 if k != 2 else 0.35), f.origin + Vector3(0, 0.08, 0))
		await get_tree().create_timer(0.3).timeout
		get_viewport().get_texture().get_image().save_png(a[1] + "p%d.png" % k)
	c.fov = 60   # a mesa inteira, sem interface
	for n in sc.find_children("*", "CanvasLayer", true, false):
		n.visible = false
	c.look_at_from_position(Vector3(1.3, 2.3, 2.5), Vector3(0, 0.6, 0))
	await get_tree().create_timer(0.3).timeout
	get_viewport().get_texture().get_image().save_png(a[1] + "m.png")
	c.look_at_from_position(Vector3(1.6, 1.25, 1.5), Vector3(1.0, 0.72, 0.6))
	await get_tree().create_timer(0.3).timeout
	get_viewport().get_texture().get_image().save_png(a[1] + "b.png")
	get_tree().quit()
