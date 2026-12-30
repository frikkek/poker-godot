## Tela e sons do celular do amigo vistos de perto. 2 cópias: res://tests/cel_perto_teste.tscn --teste -- host|Ana [png base]
extends "res://tests/online.gd"


func _host() -> void:
	check(Net.start_group("lobby") == "", "abriu o mundo")
	await until(func(): return scene() != null and here() == "lobby" and scene().remotes.size() == 1, 25.0)
	var l := scene()
	var ana: int = l.remotes.keys()[0]
	var v: Node = l.cel.vizinho
	l.player.global_position = Vector3(4.0, 0.05, 2.6)
	var a := OS.get_cmdline_user_args()
	var cam := Camera3D.new()
	cam.fov = 28
	l.add_child(cam)
	for p in ["inicio", "blocos", "cobrinha", "privada"]:
		check(await until(func(): return v.fora.has(ana) and v.fora[ana].st.p == p, 15.0), "vejo a tela da Ana: " + p)
		await pause(1.2)
		if a.size() > 1 and v.fora.has(ana):
			var no: Node3D = v.fora[ana].no
			var t := no.find_child("Tela", true, false) as Node3D
			var o: Vector3 = t.global_transform * (t as MeshInstance3D).get_aabb().get_center()
			var r: Node3D = l.remotes[ana].toon
			cam.look_at_from_position(o + r.global_basis.orthonormalized() * Vector3(0.62, 0.5, -0.12), o)
			for q in l.find_children("*", "CanvasLayer", true, false):
				q.visible = false
			cam.make_current()
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png("%s_%s.png" % [a[1], p])
	check(v.fora.has(ana) and v.fora[ana].som.stream != null, "ouvi os sons do aparelho")
	l.player.global_position = Vector3(-8.0, 0.05, 0.0)
	check(await until(func(): return not v.fora.has(ana), 6.0), "longe, a tela apaga aqui")
	Net.leave()


func _friend() -> void:
	await pause(3.0)
	Net.joined.connect(func(s):
		Net.my_seat = s
		get_tree().change_scene_to_file(Net.SCENES[Net.game]))
	Net.join("127.0.0.1")
	await until(func(): return here() == "lobby" and scene().remotes.size() >= 1, 20.0)
	var l := scene()
	l.player.position = Vector3(4.0, 0.05, 1.4)
	l._equip("celular")
	await pause(5.0)
	l.cel._novo_blocos()
	for k in 6:
		l.cel._tecla(["dir", "espaco", "esq"][k % 3])
		await pause(0.8)
	l.cel._nova_cobra()
	await pause(1.0)
	l.cel._tecla("baixo")
	await pause(3.5)
	l.cel._vai("sms")
	await pause(10.0)
