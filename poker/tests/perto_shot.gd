## Com "senta" no fim, põe bonecos sentados em todos os lugares perto do alvo.
## Olhar de perto no cenário de verdade: res://tests/perto_shot.tscn -- <base.png> x,y,z,x,y,z (câmera e alvo) ... uma foto por sexteto
extends Node


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var l: Node3D = (load("res://scenes/lobby.tscn") as PackedScene).instantiate()
	add_child(l)
	await get_tree().create_timer(1.0).timeout
	for c in l.find_children("*", "CanvasLayer", true, false):
		c.visible = false
	var cam := Camera3D.new()
	cam.fov = 50
	l.add_child(cam)
	var bonecos: Array = []
	for i in range(1, a.size()):
		if a[i].begins_with("--") or a[i] == "senta":
			continue
		var v := a[i].split_floats(",")
		if "senta" in a:
			for n in l.npcs:
				n._leave_seat()
				n._larga_programa()
				n.set_physics_process(false)
				n.global_position = Vector3(0, 0.05, 60.0)
			for b in bonecos:
				b.queue_free()
			bonecos = []
			for s in l.seats:
				if s.has("deita") or Vector3(s.pos.x - v[3], s.pos.y - v[4], s.pos.z - v[5]).length() > 2.6 or bonecos.size() > 7:
					continue
				var t: Node3D = preload("res://scripts/toon.gd").new()
				t.standing = true
				t.setup(preload("res://scripts/characters.gd").by_id((["guaxinim", "gata", "coruja", "jonento", "coaxo", "burro", "bruna", "leopardo"] if not "--rabos" in a else ["loba", "jubisco", "esquilo", "jacare", "macaco", "pantera", "guaxinim", "cavalo"])[bonecos.size()]), 1)
				t.scale = Vector3.ONE * 1.25
				l.add_child(t)
				t.global_position = s.pos
				t.rotation.y = s.yaw
				t.sitting = true
				bonecos.append(t)
		var de := Vector3(v[0], v[1], v[2])
		l.player.global_position = Vector3(de.x, 0.05, de.z)
		l.player.visible = false
		await get_tree().create_timer(0.6).timeout
		cam.look_at_from_position(de, Vector3(v[3], v[4], v[5]))
		cam.make_current()
		await get_tree().create_timer(0.3).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(a[0].replace(".png", "_%d.png" % (i - 1)))
	get_tree().quit()
