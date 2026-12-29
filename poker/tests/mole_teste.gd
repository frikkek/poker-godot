## Corpo mole: derruba cada bicho com um golpe e confere que ele cai, para, não some pelo chão, não estica e levanta em pé.
## Uso: Godot --path poker res://tests/mole_teste.tscn -- [foto.png]   (sem foto pode ser --headless)
extends Node3D
const Toon := preload("res://scripts/toon.gd")
const Chars := preload("res://scripts/characters.gd")
var falhas := 0


func ok(c: bool, n: String) -> void:
	if not c:
		falhas += 1
		print("FALHOU ", n)


func _ready() -> void:
	var foto := Array(OS.get_cmdline_user_args()).filter(func(q): return not str(q).begins_with("--"))
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.45, 0.5, 0.6)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color.WHITE
	add_child(we)
	var piso := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(30, 30)
	piso.mesh = pm
	piso.material_override = StandardMaterial3D.new()
	(piso.material_override as StandardMaterial3D).albedo_color = Color(0.35, 0.3, 0.28)
	add_child(piso)
	var cx := StaticBody3D.new()   # um caixote no caminho
	var cs := CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	(cs.shape as BoxShape3D).size = Vector3(20, 0.5, 0.6)
	cx.add_child(cs)
	cx.position = Vector3(0, 0.25, -1.3)
	add_child(cx)
	var cm := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(20, 0.5, 0.6)
	cm.mesh = bm
	cm.position = cx.position
	add_child(cm)
	var cam := Camera3D.new()
	add_child(cam)
	cam.position = Vector3(0, 3.2, 5.2)
	cam.fov = 50
	cam.look_at(Vector3(0, 0.2, 0.2))
	await get_tree().physics_frame
	await get_tree().physics_frame
	var ts: Array = []
	var ids: Array = Chars.LIST.map(func(c): return c.id)
	for k in ids.size():
		var t := Toon.new()
		t.standing = true
		t.setup(Chars.by_id(ids[k]), 1)
		add_child(t)
		t.position = Vector3((k % 7 - 3) * 1.05, 0, 0.9 - 0.9 * int(k / 7.0)) if foto.size() > 0 else Vector3((k - 10) * 1.0, 0, 0)
		t.rotation.y = PI * 0.9
		t.set_process(false)
		ts.append(t)
	for f in 20:
		for t in ts: t._process(1.0 / 60.0)
	for k in ts.size():
		ts[k].amolece(Vector3(randf_range(-1.5, 1.5), 2.0, -3.0 if k % 2 == 0 else 2.0))
	var img: Image = null
	for f in 210:
		for t in ts: t._process(1.0 / 60.0)
		if foto.size() > 0 and f in [14, 45, 160]:
			for _i in 3: await get_tree().process_frame
			var im := get_viewport().get_texture().get_image()
			if img == null:
				img = Image.create(im.get_width(), im.get_height() * 3, false, im.get_format())
			img.blit_rect(im, Rect2i(Vector2i.ZERO, im.get_size()), Vector2i(0, im.get_height() * [14, 45, 160].find(f)))
	if img != null:
		img.save_png(foto[0])
	for k in ts.size():
		var t = ts[k]
		var m = t.mole
		ok(m.quieto > 0.1, "%s para de mexer (%.2f)" % [ids[k], m.quieto])
		for i in m.p.size():
			ok(m.p[i].is_finite() and m.p[i].y >= m.RAIO[i] - 0.02 and m.p[i].y < 1.6, "%s ponto %d no lugar: %s" % [ids[k], i, m.p[i]])
		for e in m.elos:
			if e[3] == 1.0:
				ok(absf(m.p[e[0]].distance_to(m.p[e[1]]) - e[2]) < 0.05, "%s osso %s esticou" % [ids[k], str(e)])
		ok(m.p[2].y < 0.95, "%s caiu (cabeça a %.2f)" % [ids[k], m.p[2].y])
		var spot: Vector3 = t.onde_caiu()
		var antes: Vector3 = t.body.global_position
		t.global_position = spot
		t.levanta()
		ok(t.body.global_position.distance_to(antes) < 0.02, "%s não pula ao começar a levantar" % ids[k])
	for f in 120:
		for t in ts: t._process(1.0 / 60.0)
	for k in ts.size():
		ok(ts[k].body.global_basis.y.y > 0.9 and absf(ts[k].body.position.y - ts[k].body_y) < 0.1, "%s ficou em pé" % ids[k])
	print("MOLE: ", "tudo certo" if falhas == 0 else "%d falhas" % falhas)
	get_tree().quit(1 if falhas > 0 else 0)
