## Mapas do mata-mata. Sem janela (--headless): `res://tests/arena_mapa_shot.tscn -- teste [mapa]` confere nascer, caminhos, colisões e linhas de tiro
## (sem mapa = os três). Com janela: `-- <mapa> <png>` folha de vistas; `-- <mapa> <png> x,y,z,ax,ay,az ...` de/para; `-- <mapa> fps` mede; `-- <mapa> <png> planta`.
extends Node3D

const Mapa := preload("res://scripts/arena/arena_mapa.gd")
const VISTAS := {
	"ossos": [[0, 32, 32, 0, 0, 2], [0, 1.5, 17.5, 0, 2.2, 4], [0, 1.5, 3, 1, 1.6, -6], [-9, 1.5, 12, -20, 1.4, 9], [-17, 1.5, -2, -18, 1.8, -10], [-18, 1.5, -8, -19, 0.9, -15], [6, 1.6, -7.5, -3, 1, -15], [9.5, 1.6, -7, 20, 1.6, -4], [9.4, 1.5, 12, 19, 2, 10], [24, 4.0, 18, 11, 1, 8], [19, 1.5, -8, 18, 1.4, -14]],
	"sombrio": [[0, 34, 34, 0, 0, 2], [4.5, 1.3, 6.2, -12, 3.5, -12], [-5, 1.2, -9, 9, 2.6, 7], [-18.6, 4.4, -14.6, 0, 0, 3], [11.6, 1.3, -8.0, 17, 1.2, -15], [14.9, 1.4, 8.7, 14.9, 2.4, 17], [-14.6, 1.2, 9.0, -23, 2.0, 15], [-13.2, 1.2, 7.0, -13.2, 1.2, 17], [-27.4, 1.5, -13.6, -23, 1, -20]],
	"oeste": [[0, 36, 36, 0, 0, 2], [-16, 1.3, 1, 6, 2.6, -2], [12, 1.3, 3.0, -12, 2.4, -4], [18, 4.9, 9.6, -6, 0, -2], [-6, 1.3, -6.4, -9, 1.8, -15], [-16.6, 1.2, -9.6, -23, 1.3, -14], [21, 1.4, -1, 27, 1.6, -10], [-13, 1.2, 11, -26, 1, 9], [7, 1.3, -3, 7, 1.2, -13]],
	"vegas": [[0, 34, 34, 0, 0, 4], [0, 1.4, 6.6, 0, 2.2, -10], [-16.4, 4.5, 2, 6, 0.5, -8], [13.5, 1.3, -14, 21, 1.6, -14], [3, 2.2, -17.5, 0, 1, 4], [-19, 1.3, 11.6, 6, 3.5, 19], [16, 1.3, 16.5, -4, 3.5, 8.5], [-14, 1.3, -18.6, -8, 1.2, -8], [25.6, 1.4, -19, 25.6, 1, 6]]}
var mapa: Node3D


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	if a.has("--hora"):   # `--hora 18` no fim: a hora do céu (ceu.gd)
		a = a.slice(0, a.find("--hora"))
	if a.has("teste"):
		var ruins := 0
		for m: String in Mapa.MAPAS:
			if a.size() < 2 or a.has(m):
				_poe(m)
				await get_tree().physics_frame
				await get_tree().physics_frame
				ruins += _teste()
				mapa.queue_free()
				await get_tree().physics_frame
		get_tree().quit(mini(ruins, 1))
		return
	_poe(a[0])
	mapa.luz()
	for c: Vector3 in mapa.caixas:
		var m: Node3D = preload("res://scripts/moveis.gd").model("arma_caixa_municao")
		m.position = c
		add_child(m)
	var cam := Camera3D.new()
	cam.fov = 72
	add_child(cam)
	var vs: Array = VISTAS[a[0]]
	if a.has("fps"):
		await _fps(cam, vs)
	elif a.has("planta"):
		mapa.planta().get_image().save_png(a[1])
	else:
		if a.size() > 2:
			vs = []
			for i in range(2, a.size()):
				vs.append(Array(a[i].split_floats(",")))
		var fotos := []
		for v: Array in vs:
			cam.look_at_from_position(Vector3(v[0], v[1], v[2]), Vector3(v[3], v[4], v[5]))
			await get_tree().create_timer(1.5 if fotos.is_empty() else 0.25).timeout
			await RenderingServer.frame_post_draw
			fotos.append(get_viewport().get_texture().get_image())
		if fotos.size() == 1:
			fotos[0].save_png(a[1])
		else:
			var col := ceili(sqrt(fotos.size()))
			var w := 1920 / col
			var h := w * 9 / 16
			var out := Image.create(w * col, h * ceili(float(fotos.size()) / col), false, fotos[0].get_format())
			for i in fotos.size():
				fotos[i].resize(w, h, Image.INTERPOLATE_LANCZOS)
				out.blit_rect(fotos[i], Rect2i(0, 0, w, h), Vector2i(i % col * w, i / col * h))
			out.save_png(a[1])
	get_tree().quit()


func _poe(qual: String) -> void:
	mapa = Mapa.cria(qual)
	add_child(mapa)
	var t := Time.get_ticks_msec()
	mapa.monta()
	print("== %s: montou em %d ms, %d pontos de caminho" % [qual, Time.get_ticks_msec() - t, mapa._astar.get_point_count()])


func _fps(cam: Camera3D, vs: Array) -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var vp := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	print("tela ", get_viewport().get_visible_rect().size)
	for v: Array in vs:
		cam.look_at_from_position(Vector3(v[0], v[1], v[2]), Vector3(v[3], v[4], v[5]))
		await get_tree().create_timer(0.8).timeout
		var t := Time.get_ticks_usec()
		var gpu := 0.0
		for i in 200:
			await get_tree().process_frame
			gpu += RenderingServer.viewport_get_measured_render_time_gpu(vp)
		print("%s  %4d fps  gpu %.2f ms  %d mil tri  %d desenhos" % [str(v.slice(0, 3)), int(200e6 / (Time.get_ticks_usec() - t)), gpu / 200,
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME) / 1000, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])


## Planta em texto, para estudar as linhas de tiro fora do jogo (variável de ambiente ARENA_PLANTA = pasta).
func _anota(pasta: String) -> void:
	var f := FileAccess.open("%s/%s.txt" % [pasta, mapa.nome], FileAccess.WRITE)
	for s: Dictionary in mapa.solidos():
		f.store_line("%f %f %f %f %f %f %f" % [s.c.x, s.c.y, s.c.z, s.s.x, s.s.y, s.s.z, s.giro])
	for r: Dictionary in mapa.rampas():
		f.store_line("R %f %f %f %f %f %f %f" % [r.a.x, r.a.y, r.b.x, r.b.y, r.y0, r.y1, r.l])


func _teste() -> int:
	if OS.get_environment("ARENA_PLANTA") != "":
		_anota(OS.get_environment("ARENA_PLANTA"))
	var ruins := 0
	var esp := get_world_3d().direct_space_state
	var cap := CapsuleShape3D.new()
	cap.radius = 0.25
	cap.height = 1.3
	var q := PhysicsShapeQueryParameters3D.new()
	q.shape = cap
	var livre := func(p: Vector3) -> bool:
		q.transform = Transform3D(Basis.IDENTITY, p + Vector3(0, 0.72, 0))
		return esp.intersect_shape(q, 1).is_empty()
	for i in mapa.nascer.size():
		var p: Vector3 = mapa.nascer[i].p
		if not livre.call(p) or Vector2(p.x, p.z).distance_to(Vector2(mapa.nasce_em[i].x, mapa.nasce_em[i][2 if mapa.nasce_em[i] is Vector3 else 1])) > 1.0:
			ruins += 1
			print("RUIM: nascer %d fora do lugar ou preso em %s" % [i, p])
	var alvos: Array = mapa.nascer.map(func(n: Dictionary) -> Vector3: return n.p) + mapa.caixas + mapa.pontos_de_ronda()
	var t := Time.get_ticks_usec()
	var n := 0
	for n0: Dictionary in mapa.nascer:
		for b: Vector3 in alvos:
			var c: PackedVector3Array = mapa.caminho(n0.p, b)
			n += 1
			if c.is_empty() or c[-1].distance_to(b) > 1.0:
				ruins += 1
				if n < alvos.size() + 1:
					print("RUIM: sem caminho de %s até %s (parou em %s)" % [n0.p, b, c[-1] if c.size() else "nada"])
	print("caminhos: %d, %.2f ms cada" % [n, (Time.get_ticks_usec() - t) / 1000.0 / n])
	# anda pelos caminhos com o corpo de verdade: o bicho cabe em todo lugar por onde o caminho passa?
	var presos := {}
	for k in mapa.nascer.size():
		for b: Vector3 in mapa.pontos_de_ronda():
			var c: PackedVector3Array = mapa.caminho(mapa.nascer[k].p, b)
			for i in c.size() - 1:
				var passos := ceili(c[i].distance_to(c[i + 1]) / 0.4)
				for s in passos:
					var p := c[i].lerp(c[i + 1], float(s) / passos)
					var h := esp.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.6, 0), p - Vector3(0, 0.6, 0)))
					if h.is_empty() or not livre.call(h.position + Vector3(0, 0.2, 0)):
						presos[p.snapped(Vector3.ONE * 0.5)] = true
	if presos.size() > 0:
		ruins += 1
		print("RUIM: %d lugares apertados no caminho: %s" % [presos.size(), str(presos.keys().slice(0, 25))])
	# maior linha de tiro na altura dos olhos
	var maior := 0.0
	var linhas := 0
	var onde := []
	var r: Rect2 = mapa.tam()
	for i in range(int(r.position.x) + 1, int(r.end.x)):
		for j in range(int(r.position.y) + 1, int(r.end.y)):
			var p := Vector3(i, 1.1, j)
			q.transform = Transform3D(Basis.IDENTITY, p)
			if not esp.intersect_shape(q, 1).is_empty():
				continue
			for k in 72:
				var d := Vector3(cos(TAU * k / 72), 0, sin(TAU * k / 72))
				var h := esp.intersect_ray(PhysicsRayQueryParameters3D.create(p, p + d * 80))
				if not h.is_empty():
					var l := p.distance_to(h.position)
					linhas += 1
					if l > 40.0:
						onde.append([snappedf(l, 0.1), i, j, k * 5])
					maior = maxf(maior, l)
	onde.sort_custom(func(x: Array, y: Array) -> bool: return x[0] > y[0])
	print("linhas de tiro acima de 40 m: %.2f%% (a maior tem %.1f m)  %s" % [100.0 * onde.size() / linhas, maior, str(onde.slice(0, 6))])
	if onde.size() > linhas * 0.004:
		ruins += 1
		print("RUIM: linhas de tiro compridas demais")
	# lugares altos com dois acessos: fecha cada escada e vê se ainda chega
	for alto: Array in mapa.altos:
		for e: Vector3 in alto[2]:
			var tirados := []
			for id in mapa._astar.get_point_ids():
				var d: Vector3 = mapa._astar.get_point_position(id) - e
				if absf(d.y) < 0.9 and Vector2(d.x, d.z).length() < minf(1.8, e.distance_to(alto[1]) * 0.6):
					mapa._astar.set_point_disabled(id, true)
					tirados.append(id)
			var c: PackedVector3Array = mapa.caminho(mapa.nascer[0].p, alto[1])
			if tirados.is_empty() or c.is_empty() or c[-1].distance_to(alto[1]) > 1.0:
				ruins += 1
				print("RUIM: %s só tem um acesso (sem %s)" % [alto[0], e])
			for id in tirados:
				mapa._astar.set_point_disabled(id, false)
	print("%s: %s" % [mapa.nome, "TUDO CERTO" if ruins == 0 else "%d problemas" % ruins])
	return ruins
