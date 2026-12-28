## Como cada bicho segura cada coisa, de perto: res://tests/pegada_teste.tscn -- <png> [itens separados por vírgula] [bichos]
## Linhas = bichos (dois ângulos cada), colunas = itens. Também mede quanto os ossos dos dedos entram na forma do item.
extends Node3D
const Coisas := preload("res://scripts/coisas.gd")
const Bebida := preload("res://scripts/bebida.gd")
const Pegada := preload("res://scripts/pegada.gd")


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var itens: Array = Array(a[1].split(",")) if a.size() > 1 else ["maca", "banana", "banana_1", "pao", "rosquinha", "algodao_doce", "pipoca", "copo_uisque", "xicara", "jarra", "casca_banana", "pelucia_urso", "g0", "g8", "g9", "g10"]
	var ids: Array = Array(a[2].split(",")) if a.size() > 2 else ["human", "porco"]
	var q := 190
	get_window().size = Vector2i(q * itens.size(), q * ids.size() * 2)
	var we := WorldEnvironment.new()
	we.environment = Environment.new()
	we.environment.background_mode = Environment.BG_COLOR
	we.environment.background_color = Color(0.45, 0.5, 0.6)
	we.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	we.environment.ambient_light_color = Color(0.6, 0.6, 0.65)
	add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 30, 0)
	add_child(sun)
	for y in ids.size():
		for x in itens.size():
			var t = load("res://scripts/toon.gd").new()
			add_child(t)
			t.position = Vector3(x * 3.0, 0, y * 4.0)
			t.setup(load("res://scripts/characters.gd").by_id(ids[y]), 1)
			var nome: String = itens[x]
			var c: Node3D
			if nome[0] == "g" and nome.length() < 4:
				c = Bebida.garrafa(int(nome.substr(1)))
				t.carry_grip = 0.09
			elif nome.begins_with("bandeja"):   # bandeja0, bandeja6...: com o item do cardápio
				c = load("res://scripts/garcons.gd").bandeja(int(nome.substr(7)))
				t.carry_grip = 0.0
			else:
				var mord := int(nome.right(1)) if nome.right(1).is_valid_int() else 0
				nome = nome.left(-2) if mord > 0 else nome
				c = Coisas.modelo(nome, mord)
				c.set_meta("coisa", nome)
				t.carry_grip = 0.0
			add_child(c)
			c.top_level = true
			t.carry = c
			t.hold[1] = t.global_position + Vector3(0.22, 0.75, -0.42)
			for v in 2:
				var sv := SubViewportContainer.new()
				sv.position = Vector2(x * q, (y * 2 + v) * q)
				sv.size = Vector2(q, q)
				add_child(sv)
				var vp := SubViewport.new()
				vp.size = Vector2i(q, q)
				vp.msaa_3d = Viewport.MSAA_4X
				vp.world_3d = get_world_3d()
				sv.add_child(vp)
				var cam := Camera3D.new()
				cam.fov = 30
				vp.add_child(cam)
				var em: Vector3 = t.hold[1] + Vector3(-0.03, 0.0, -0.05)
				cam.position = em + (Vector3(-0.42, 0.28, 0.42) if v == 0 else Vector3(-0.45, 0.1, -0.5))
				cam.look_at(em)
	await get_tree().create_timer(1.5).timeout
	if a.size() > 0:
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(a[0])
	print("pronto")
	get_tree().quit()
