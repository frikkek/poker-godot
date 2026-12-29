extends Node3D
## Caras dos olhos (roda B, aba Olhos). Sem janela confere a conta, a rede e a roda; com "-- <png> bicho ..." fotografa cada cara e três misturas.
const Toon := preload("res://scripts/toon.gd")
const Chars := preload("res://scripts/characters.gd")
const Olhos := preload("res://scripts/olhos.gd")
const Roda := preload("res://scripts/roda_emotes.gd")
const Rede := preload("res://scripts/rede_salao.gd")
const L := 240
var ruins := 0


func ok(c: bool, o: String) -> void:
	print(("  OK  " if c else "FALHOU ") + o)
	if not c:
		ruins += 1


func _ready() -> void:
	var a: Array = Array(OS.get_cmdline_user_args()).filter(func(q): return not str(q).begins_with("--"))
	if a.is_empty():
		await _conta()
	else:
		await _fotos(a)
	get_tree().quit(ruins)


func _conta() -> void:
	Roda.cara = 0
	for id in ["olho:0", "olho:4", "olho:5"]:
		Roda.troca_cara(id)
	ok(Roda.cara == 49, "três caras juntas")
	Roda.troca_cara("olho:1")
	ok(Roda.cara == 49, "a quarta não entra")
	Roda.troca_cara("olho:4")
	ok(Roda.cara == 33, "clicar de novo desliga")
	Roda.troca_cara("olho:x")
	ok(Roda.cara == 0, "normal desliga todas")
	for m in 64:
		var s := [1.0, 0.0, 2.0, 0.5, 0.0, 0, 0, "samba", m % 2 == 1, "", 0.0, null, null, m]
		var r: Array = Rede.unpack_player(Rede.pack_player(s))
		if r.size() != 14 or r[13] != m or r[8] != (m % 2 == 1):
			ok(false, "rede leva a cara %d" % m)
	ok(true, "rede conferida nas 64 misturas")
	for c in Chars.LIST:
		var t := Toon.new()
		t.standing = true
		t.setup(Chars.by_id(c.id), 1)
		add_child(t)
		await get_tree().process_frame
		t.expressao = 8
		for f in 60:
			t._anda_cara(1.0 / 30)
		var com: bool = t._globos.size() == 2 and t._globos.all(func(o): return o.tampas[0].visible)
		t.expressao = 0
		t._humor = ""
		for f in 80:
			t._anda_cara(1.0 / 30)
		if not com or not t._globos.all(func(o): return (o.fixa[0] or not o.tampas[0].visible) and o.pupila == 1.0):
			print("   globos ", t._globos.size(), " fechou ", com, " pisca ", t._pisca_t, " ", t._pisca_k, " cara ", t._cara_agora, " ", t._globos.map(func(o): return [o.tampas[0].visible, o.pupila]))
		ok(com and t._globos.all(func(o): return (o.fixa[0] or not o.tampas[0].visible) and o.pupila == 1.0), "%s liga e volta ao normal" % c.id)
		t.queue_free()
	var roda := Roda.new()
	add_child(roda)
	for k in roda.abas.size():
		for e in roda.abas[k][1]:
			if not ResourceLoader.exists(Roda.figura(e[0])):
				ok(false, "sem figura: " + e[0])
	ok(roda.abas.size() == 8, "olhos, mãos e corpo na mesma roda")
	print("CARAS FALHAS %d" % ruins)


func _fotos(a: Array) -> void:
	get_window().size = Vector2i(L, L)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.45, 0.5, 0.6)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.7, 0.7, 0.75)
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 160, 0)
	add_child(sun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 0.45
	add_child(cam)
	var caras := [0, 1, 2, 4, 8, 16, 32, 49, 14]
	var folha := Image.create(L * caras.size(), L * (a.size() - 1), false, Image.FORMAT_RGB8)
	for r in a.size() - 1:
		var t := Toon.new()
		t.standing = true
		t.setup(Chars.by_id(a[r + 1]), 1)
		add_child(t)
		for f in 12:
			await get_tree().process_frame
		t.set_process(false)
		for c in caras.size():
			t.expressao = caras[c]
			t._pisca_t = -1.0
			t._pisca_k = 0.0
			t._cara_agora = Olhos.cara(caras[c])
			t._fecha_olhos(0.0)
			for f in 40:
				t._animate_extras(0.1)
			var g: Transform3D = (t.head_fx.get_parent() as Node3D).global_transform * Transform3D(Basis.IDENTITY, t.head_fx.position)
			var o := g * Vector3(0, 0.22, -0.05)
			cam.look_at_from_position(o + g.basis.orthonormalized() * Vector3(0.3, 0.1, -2), o)
			await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			im.resize(L, L, Image.INTERPOLATE_LANCZOS)
			folha.blit_rect(im, Rect2i(0, 0, L, L), Vector2i(c * L, r * L))
		t.queue_free()
	folha.save_png(a[0])
