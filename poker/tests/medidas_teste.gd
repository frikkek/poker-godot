## Medidas do boneco sentado em cada assento do salão: res://tests/medidas_teste.tscn [-- <png base> [bicho] [numero do assento]]
## Diz, em cm, quanto o pé fica acima do chão e onde estão quadril e joelho. Com PNG fotografa de lado e de frente.
extends Node


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	reparent(get_tree().root)
	get_tree().current_scene = null
	get_tree().change_scene_to_file("res://scenes/lobby.tscn")
	await get_tree().scene_changed
	var L := get_tree().current_scene
	await get_tree().create_timer(1.0).timeout
	for n in L.npcs:
		n._leave_seat()
		n._larga_programa()
		n.set_physics_process(false)
		n.global_position = Vector3(0, 0.05, 60.0)
	var a := OS.get_cmdline_user_args()
	var png := a[0] if not a.is_empty() and a[0].ends_with(".png") else ""
	var Chars := preload("res://scripts/characters.gd")
	var Toon := preload("res://scripts/toon.gd")
	var t: Node3D
	var bichos: Array = [a[1]] if a.size() > 1 and not a[1].begins_with("--") else ["cachorro" if false else L.npcs[0].toon.look.id]
	for id in bichos:
		t = Toon.new()
		t.standing = true
		t.setup(Chars.by_id(id), 1)
		t.scale = Vector3.ONE * 1.25
		L.add_child(t)
		var vistos := {}
		for i in L.seats.size():
			if a.size() > 2 and a[2].is_valid_int() and int(a[2]) != i:
				continue
			var s: Dictionary = L.seats[i]
			if s.has("deita"):
				continue
			var alto: float = s.pos.y + 0.4 - L.Casa.chao(s.out)
			var ch := "%.2f %s" % [alto, s.table]
			if vistos.has(ch) and a.size() <= 2:
				vistos[ch].append(i)
				continue
			vistos[ch] = [i]
			t.global_position = s.pos
			t.rotation.y = s.yaw
			t.sitting = true
			await get_tree().create_timer(0.6 if a.size() > 2 else 0.15).timeout
			var chao: float = L.Casa.chao(s.out)
			var pe := INF
			for k in t.knee_pivots:
				pe = minf(pe, (k as Node3D).to_global(Vector3(0, -t.PERNA, 0)).y)
			print("MEDIDA %s assento %d alto %.2f mesa %s: quadril %.2f joelho %.2f pe %.2f do chao, em %s" % [id, i, alto, s.table, (t.leg_pivots[0] as Node3D).global_position.y - chao, (t.knee_pivots[0] as Node3D).global_position.y - chao, pe - chao, s.pos])
			if png != "":
				var cam := Camera3D.new()
				cam.fov = 45
				L.add_child(cam)
				var f := -t.global_basis.z.normalized()
				var d := t.global_basis.x.normalized()
				for c in L.find_children("*", "CanvasLayer", true, false):
					c.visible = false
				L.player.global_position = s.out + f * 1.5
				L.player.visible = false
				for v in 2:
					cam.look_at_from_position(s.pos + (f * 1.7 + d * 0.9 if v == 0 else d * 1.9 + f * 0.25) + Vector3(0, 0.75, 0), s.pos + Vector3(0, 0.4, 0))
					cam.make_current()
					await get_tree().create_timer(0.3).timeout
					await RenderingServer.frame_post_draw
					get_viewport().get_texture().get_image().save_png(png.replace(".png", "_%s_%d_%d.png" % [id, i, v]))
				cam.queue_free()
		if a.size() <= 2:
			for k in vistos:
				print("ALTURA ", k, " → ", vistos[k])
		t.queue_free()
	get_tree().quit()
