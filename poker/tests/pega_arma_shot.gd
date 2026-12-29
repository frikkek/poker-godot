## Prova de pegadas: a mesma arma com vários dedos, vista pelos olhos (em cima) e pela esquerda de perto (embaixo).
## res://tests/pega_arma_shot.tscn --teste -- <png> <arma> <direita|esquerda> n,n,n,n,n,n,n,n,n n,... (cada grupo = nove ângulos; "-" = como está no jogo)
extends Node
const Main := preload("res://scripts/arena/arena_main.gd")
const Partida := preload("res://tests/arena_partida.gd")


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	Main.mapa_de_teste = Partida.provisorio
	if OS.has_environment("BICHO"):   # quem segura (o do jogador é o padrão)
		Settings.character = OS.get_environment("BICHO")
	var m: Node3D = load("res://scenes/arena.tscn").instantiate()
	add_child(m)
	for _i in 5:
		await get_tree().process_frame
	m.tela.visible = false
	m._regra("bichos", 0)
	m.R.fase = "jogo"
	m.R.tempo = 900.0
	var tipo := a[1]
	m._nasceu(1, Vector3(0, 0.02, 0), 0.0, tipo if tipo in Main.Dados.PRINCIPAIS + Main.Dados.DA_SORTE else "fuzil", 1)
	m.R.gente[1].protegido = 999.0
	var j: Node3D = m.jogador
	j.pega(tipo)
	for _i in 60:
		await get_tree().process_frame
	var cam := Camera3D.new()
	cam.fov = 38
	cam.near = 0.02
	add_child(cam)
	var olho := get_viewport().get_camera_3d()
	var n := a.size() - 3
	var folha := Image.create(n * 560, 1260, false, Image.FORMAT_RGB8)
	for k in n:
		var g := a[3 + k]
		var aj := {}
		if g != "-":
			var p := g.split("/")   # dedos[/x,y,z da mão esquerda]
			aj["dedos" if a[2] == "direita" else "telha"] = Array(p[0].split_floats(","))
			if p.size() > 1:
				var v := p[1].split_floats(",")
				aj["dmao"] = Vector3(v[0], v[1], v[2])
		j.arma.ajuste = aj
		for _i in 20:
			await get_tree().process_frame
		var t: Node3D = j.toon
		print("grupo %d:" % k)
		for i in 2:
			if t.hold[i] != null:
				var onde: Vector3 = t.body.global_transform * (t._mao_x[i] as Transform3D).origin
				print("  mão %d erra %.0f mm, estica %.2f, firme %.2f" % [i, onde.distance_to(t.hold[i]) * 1000, t._arms[i].f, t._firme[i]])
				print("  mão %d ombro " % i, t.arm_pivots[i].position, " de descanso ", t._shoulder[i], " alvo ", t.body.global_transform.affine_inverse() * t.hold[i], " L ", (t._arms[i].elbow.length() + t._arms[i].hand.length()), " olho ", t.olho, t.nos_olhos, t.armado)
		for vista in 3:
			(olho if vista == 0 else cam).make_current()
			for _i in 12:
				await get_tree().process_frame
				var x: Transform3D = j.arma.global_transform
				var b := x.basis.orthonormalized()
				var alvo := x * Vector3(0, 0.0, -0.08 if a[2] == "direita" else -0.2)
				cam.look_at_from_position(alvo + b * (Vector3(-0.75, 0.28, 0.1) if vista == 1 else Vector3(0.75, 0.2, -0.2)), alvo)
			await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image()
			var s := Vector2(im.get_size())
			im = im.get_region(Rect2i(Vector2(0.34, 0.4) * s, Vector2(0.42, 0.56) * s) if vista == 0 else Rect2i(Vector2(0.21, 0.0) * s, Vector2(0.58, 0.78) * s))
			im.resize(560, 420)
			im.convert(Image.FORMAT_RGB8)
			folha.blit_rect(im, Rect2i(0, 0, 560, 420), Vector2i(k * 560, vista * 420))
	folha.save_png(a[0])
	get_tree().quit()
