## Movimentos das mãos com as cartas, quadro a quadro, em cima da Cartada ou do poker.
## Uso: --path poker res://tests/cartas_teste.tscn -- <cartada|main> <png> [gestos separados por vírgula]
extends Node


func _ready() -> void:
	seed(3)
	var a := OS.get_cmdline_user_args()
	var sc: Node = (load("res://scenes/%s.tscn" % a[0]) as PackedScene).instantiate()
	add_child(sc)
	await get_tree().create_timer(1.0).timeout
	if sc.has_method("_start_match"):
		if sc.has_method("_add_bot") and sc.state.get("lobby", true):
			sc._start_match()
	if a[0] == "main":
		sc.new_hand()
	await get_tree().create_timer(3.4).timeout
	for n in sc.find_children("*", "CanvasLayer", true, false):
		n.visible = false
	if a.has("eu"):   # a minha mão, pelos meus olhos, de perto
		await get_tree().create_timer(2.0).timeout
		await RenderingServer.frame_post_draw
		var im := get_viewport().get_texture().get_image()
		im.get_region(Rect2i(im.get_width() * 3 / 10, im.get_height() / 2, im.get_width() * 4 / 10, im.get_height() / 2)).save_png(a[1])
		return get_tree().quit()
	var c := Camera3D.new()
	sc.camera.get_parent().add_child(c)
	c.top_level = true
	c.fov = 32
	var todos: Array = sc.toons.filter(func(t): return t != null and t.cartas != null and not t.auto_olhos)
	var quais: PackedStringArray = a[2].split(",") if a.size() > 2 else PackedStringArray(["abre", "joga", "recebe"])
	var folha := Image.create(6 * 320, quais.size() * 240, false, Image.FORMAT_RGB8)
	for q in quais.size():
		var t: Node3D = todos[q % todos.size()]
		var m: RefCounted = null
		for v in sc._mexe:
			if sc._mexe[v].t == t:
				m = sc._mexe[v]
		var b := t.global_basis.orthonormalized()
		var alvo: Vector3 = t.global_transform * Vector3(0, 0.92, -0.4)
		c.make_current()
		c.look_at_from_position(alvo + b * (Vector3(0.35, 0.35, -1.1) if q % 2 == 0 else Vector3(0.55, 0.55, 0.55)), alvo)
		if quais[q] == "embaralha":
			sc.world.add_child(Node.new())
			t.cartas = null
			for x in sc.card_nodes.values() if "card_nodes" in sc else []:
				x.visible = false
			sc._mexe.clear()
			sc.set_process(false)
			var e: Node3D = load("res://scripts/embaralha.gd").faz(sc.world, t, t.global_transform * Transform3D(Basis(), Vector3(0, 0.762, -0.6)), Vector2(0.12, 0.18), load("res://assets/cards/cartada/verso.png"), Vector3(0, 0.77, 0))
			for k in 6:
				while is_instance_valid(e) and e._u < [0.1, 0.28, 0.42, 0.6, 0.74, 0.86][k]:
					await get_tree().process_frame
				await _foto(folha, k, q)
			continue
		m.faz(quais[q])
		if quais[q] == "abre":
			m._abre = 0.0
		for k in 6:
			while m.gesto == quais[q] and m.u < 0.1 + k * 0.15:
				await get_tree().process_frame
			await _foto(folha, k, q)
	folha.save_png(a[1])
	get_tree().quit()


func _foto(folha: Image, k: int, q: int) -> void:
	await RenderingServer.frame_post_draw
	var i := get_viewport().get_texture().get_image()
	i.resize(427, 240, Image.INTERPOLATE_BILINEAR)
	i.convert(Image.FORMAT_RGB8)
	folha.blit_rect(i, Rect2i(53, 0, 320, 240), Vector2i(k * 320, q * 240))
