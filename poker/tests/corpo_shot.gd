## Folha dos bonecos. Uso: Godot --path poker res://tests/corpo_shot.tscn -- <arquivo.png> [cara|roupa|classico|foco <bicho>]
extends Node3D
const Toon := preload("res://scripts/toon.gd")
const Chars := preload("res://scripts/characters.gd")
const Roupas := preload("res://scripts/roupas.gd")


func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var mode := args[1] if args.size() > 1 else ""
	Settings.bonecos_classicos = mode == "classico"
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.45, 0.5, 0.6)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.55, 0.55, 0.6)
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 30, 0)
	add_child(sun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	add_child(cam)
	var ids: Array = Chars.LIST.map(func(c): return c.id)
	var keys: Array = []
	if mode == "roupa":   # uma peça de cada, trocando de bicho
		for campo in Roupas.CAMPOS.slice(0, 6):
			for v in Roupas.opcoes(campo):
				if v != "":
					var d := {"id": ids[keys.size() % ids.size()], campo: v}
					if campo in ["roupa", "estampa"]:
						d["camisa"] = Roupas.CORES.keys()[keys.size() % 12]
					keys.append(Chars.key_of(d))
	elif mode == "cara":
		keys = ids + ids
	elif mode in ["terno", "farda"]:   # todo mundo com a mesma roupa
		for id in ids + ids + ids:
			keys.append(Chars.key_of({"id": id, "roupa": mode}))
	elif mode == "foco":   # um bicho só, girando
		keys = [args[2], args[2], args[2], args[2], args[2]]
	else:
		keys = ids + ids + ids
	var cols := {"cara": 9, "roupa": 13, "foco": 5}.get(mode, Chars.LIST.size()) as int
	var dx := 0.72 if mode != "cara" else 0.66
	var dy := {"cara": 0.72, "roupa": 1.42}.get(mode, 1.36) as float
	for i in keys.size():
		var r := i / cols
		var t := Toon.new()
		t.standing = mode not in ["", "terno", "farda"] or i / ids.size() < 2
		if mode == "classico": t.standing = i / ids.size() < 2
		t.setup(Chars.by_id(keys[i]), 1)
		add_child(t)
		if args.has("boca"):   # todo mundo gritando
			t.mic_level = 1.0
		t.position = Vector3((i % cols - (cols - 1) / 2.0) * dx, -r * dy, 0)
		t.rotation.y = PI
		if mode == "cara":
			t.rotation.y = PI if i < ids.size() else PI - 0.9
		elif mode == "foco":
			t.standing = true
			t.rotation.y = PI - i * 0.7
		elif mode == "roupa":
			t.rotation.y = PI - 0.45 if not "costas" in keys[i] else 0.6
			if Chars.by_id(keys[i]).has("costas"): t.rotation.y = 0.6
		else:
			t.rotation.y = [PI, PI - 1.0, PI - 0.35][i / ids.size()]
	var rows := ceili(keys.size() / float(cols))
	var head := 0.95 if mode == "cara" else 0.6
	cam.position = Vector3(0, -(rows - 1) * dy / 2.0 + head, 6)
	cam.size = maxf(rows * dy + 0.1, cols * dx * 9.0 / 16.0)
	if mode == "cara":   # só as cabeças: cada fileira tapa o corpo da de cima
		for t in get_children():
			if t is Toon: t.position.z = -t.position.y * 0.8
	for _f in 60:
		await get_tree().process_frame
	get_viewport().get_texture().get_image().save_png(args[0])
	get_tree().quit()
