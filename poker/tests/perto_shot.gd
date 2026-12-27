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
	for i in range(1, a.size()):
		var v := a[i].split_floats(",")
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
