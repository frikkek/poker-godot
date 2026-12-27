## Passeio de fotos pela casa toda, para conferir a luz: res://tests/luz_shot.tscn -- <base.png> [sala,sala...]
## Diz quanto de cada foto ficou estourado (quase branco) e escuro demais.
extends Node


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var l: Node3D = (load("res://scenes/lobby.tscn") as PackedScene).instantiate()
	add_child(l)
	await get_tree().create_timer(1.0).timeout
	var c := Camera3D.new()
	c.fov = 75
	add_child(c)
	c.make_current()
	for ui in l.find_children("*", "CanvasLayer", true, false):
		ui.visible = false
	var so: PackedStringArray = a[1].split(",") if a.size() > 1 else PackedStringArray()
	var salas: Dictionary = preload("res://scripts/casa.gd").SALAS
	for s: String in salas:
		if s == "pavio" or (not so.is_empty() and not s in so):
			continue
		var r: Rect2 = salas[s][0]
		var m := r.get_center()
		var p := Vector3(r.position.x + 0.7, 1.9, r.end.y - 0.7)
		if s == "corredor":
			p = Vector3(r.position.x + 0.5, 1.6, m.y)
		elif s == "jogos":
			p = Vector3(-10, 1.6, m.y)
		elif s == "quintal":
			p = Vector3(r.end.x - 2, 2.2, r.end.y - 2)
		var alvo := Vector3(m.x, 0.7, m.y)
		if s == "jogos":
			alvo = Vector3(0, 0.9, m.y)
		elif s == "corredor":
			alvo = Vector3(r.end.x, 1.0, m.y)
		l.player.global_position = Vector3(p.x, 0.05, p.z)
		l.player.visible = false
		c.look_at_from_position(p, alvo)
		await get_tree().create_timer(0.9).timeout
		var im := get_viewport().get_texture().get_image()
		im.save_png("%s_%s.png" % [a[0].get_basename(), s])
		im.resize(320, 180, Image.INTERPOLATE_BILINEAR)
		var est := 0
		var esc := 0
		for y in 180:
			for x in 320:
				var q := im.get_pixel(x, y)
				if minf(q.r, q.g) > 0.93:
					est += 1
				elif q.get_luminance() < 0.03:
					esc += 1
		print("%-10s estourado %4.1f%%  breu %4.1f%%" % [s, est / 576.0, esc / 576.0])
	get_tree().quit()
