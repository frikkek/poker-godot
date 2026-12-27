## Gestos com a mão na mesa: abre a roda, manda cada gesto e fotografa. Confere que o gesto começa, acaba e solta a mão, e que o bicho responde.
## Uso: res://tests/gestos_teste.tscn -- <main|domino|blackjack|roulette|cartada> <png>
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
	var falhas := 0
	if g == null or g._boneco(sc.my_seat) == null:
		print("FALHA: sem roda de gestos ou sem boneco")
		get_tree().quit(1)
		return
	var bots: Array = range(sc.kinds.size()).filter(func(s): return sc.kinds[s] == "bot" and g._boneco(s) != null)
	if bots.is_empty():
		sc._fill_bots() if sc.has_method("_fill_bots") else null
	g.abre(true)
	g.alvo = g._na_mira(get_viewport().get_visible_rect().size / 2)
	print("na mira do meio da tela: ", g.alvo)
	g._vec = Vector2(0, -80)
	g._pinta()
	var folha := Image.create(4 * 480, 3 * 270, false, Image.FORMAT_RGB8)
	await _foto(folha, 0)
	if g.escolha != 0:
		falhas += 1
		print("FALHA: a roda não escolheu a joinha")
	g.fecha(false)
	for n in sc.find_children("*", "CanvasLayer", true, false):
		n.visible = false
	var minha: Camera3D = sc.camera if sc.get("camera") != null else get_viewport().get_camera_3d()
	var c := Camera3D.new()
	minha.get_parent().add_child(c)
	c.top_level = true
	c.fov = 34
	var k := 1
	for l in g.LISTA:   # eu, na minha câmera
		g._quando.clear()
		minha.make_current()
		g.mostra(sc.my_seat, l[0], bots[0] if not bots.is_empty() else -1)
		await get_tree().create_timer(0.75).timeout
		if g._boneco(sc.my_seat).gesture != l[0]:
			falhas += 1
			print("FALHA: ", l[0], " não começou")
		await _foto(folha, k)
		k += 1
		await get_tree().create_timer(1.6).timeout
		var t: Node3D = g._boneco(sc.my_seat)
		if t.gesture == l[0] or t._solta_gesto != -1:
			falhas += 1
			print("FALHA: ", l[0], " não acabou")
	for i in g.LISTA.size():   # cada bicho faz um
		if bots.is_empty():
			break
		var s: int = bots[i % bots.size()]
		var t: Node3D = g._boneco(s)
		g.mostra(s, g.LISTA[i][0], sc.my_seat)
		await get_tree().create_timer(0.75).timeout
		var alvo: Vector3 = t.global_transform * Vector3(0, 1.05, -0.1)
		c.make_current()
		c.look_at_from_position(alvo + t.global_basis.orthonormalized() * Vector3(0.5, 0.15, -1.75), alvo)
		await _foto(folha, k)
		k += 1
	if not bots.is_empty():   # aponta para um bicho: ele responde
		g._quando.clear()
		var disse := [false]
		var antes: int = Time.get_ticks_msec()
		g._faz(sc.my_seat, "apontar", bots[0])
		while Time.get_ticks_msec() - antes < 2900:
			await get_tree().process_frame
			disse[0] = disse[0] or g._boneco(bots[0])._falando()
		if not disse[0]:
			falhas += 1
			print("FALHA: o bicho não respondeu")
	folha.save_png(a[1])
	print("RESULTADO gestos em ", a[0], ": ", falhas, " falhas")
	get_tree().quit()


func _foto(folha: Image, k: int) -> void:
	await RenderingServer.frame_post_draw
	var i := get_viewport().get_texture().get_image()
	i.resize(480, 270, Image.INTERPOLATE_BILINEAR)
	i.convert(Image.FORMAT_RGB8)
	folha.blit_rect(i, Rect2i(0, 0, 480, 270), Vector2i(k % 4 * 480, k / 4 * 270))
