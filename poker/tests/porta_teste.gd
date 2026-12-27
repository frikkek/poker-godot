## Física das portas: não abre para quem passa longe, abre para quem encosta, ninguém atravessa a folha, fecha sozinha.
## Uso: res://tests/porta_teste.tscn   (com janela: -- <base.png> fotografa uma travessia no salão)
extends Node

const Fis := preload("res://scripts/porta_fisica.gd")
var falhas := 0


func ok(c: bool, s: String) -> void:
	print(("  OK  " if c else "FALHOU ") + s)
	falhas += 0 if c else 1


func _nova(tipo: String, w: float) -> RefCounted:
	var g := Node3D.new()
	add_child(g)
	var fs: Array = []
	for s in ([1.0] if tipo == "porta" else [1.0, -1.0]):
		var n := Node3D.new()
		n.position.x = -s * w / 2.0
		g.add_child(n)
		fs.append([n, s])
	var f: RefCounted = Fis.new()
	f.setup(g, fs, tipo, w)
	return f


## Anda de a até b na velocidade v; devolve {abriu, perto (menor distância do corpo à folha), sons, sobra (s até parar)}.
func _anda(f: RefCounted, a: Vector3, b: Vector3, v: float, fps := 60.0) -> Dictionary:
	var r := {"abriu": 0.0, "perto": 9.0, "sons": [], "sobra": 0.0}
	var p := a
	while p.distance_to(b) > 0.001:
		p = p.move_toward(b, v / fps)
		f.passo([p], 1.0 / fps)
		r.abriu = maxf(r.abriu, absf(f.abertura()))
		for s in f.sons:
			r.sons.append(s[0])
		for q in f.folhas:
			var dir := Vector2(cos(q.a) * q.s, -sin(q.a))
			var o := Vector2(q.x, 0)
			r.perto = minf(r.perto, Vector2(p.x, p.z).distance_to(Geometry2D.get_closest_point_to_segment(Vector2(p.x, p.z), o, o + dir * q.c)))
	while f.abertura() != 0.0 and r.sobra < 15.0:
		f.passo([p], 1.0 / fps)
		r.sobra += 1.0 / fps
		for s in f.sons:
			r.sons.append(s[0])
	return r


func _ready() -> void:
	for t in [["porta", 0.94], ["dupla", 1.2], ["dupla", 1.5], ["saloon", 1.5]]:
		var n := "%s %.2f" % t
		var longe := _anda(_nova(t[0], t[1]), Vector3(-3, 0, 0.5), Vector3(3, 0, 0.5), 2.0)
		ok(longe.abriu == 0.0 and longe.sons.is_empty(), n + ": passar rente à parede não abre")
		var chega := _anda(_nova(t[0], t[1]), Vector3(0, 0, 2.5), Vector3(0, 0, 0.95), 2.0)
		ok(chega.abriu == 0.0, n + ": parar em frente não abre")
		var cruza := _anda(_nova(t[0], t[1]), Vector3(-1.5, 0, 0.7), Vector3(1.5, 0, 0.55), 3.0)
		ok(cruza.abriu == 0.0, n + ": correr ao lado não abre")
		for v in [1.2, 2.4, 4.6]:
			for lado in [1.0, -1.0]:
				for x in [-0.12, 0.0, 0.12]:
					for fps in [60.0, 30.0]:
						var r := _anda(_nova(t[0], t[1]), Vector3(x, 0, 2.5 * lado), Vector3(x, 0, -2.5 * lado), v, fps)
						var bom: bool = r.abriu > 0.7 and r.perto > 0.2 and r.sobra < 9.0
						if t[0] != "saloon":
							bom = bom and r.sons.count("porta") == 1 and r.sons.count("porta_fecha") in [1, 2]
						if not bom or (x == 0.0 and lado > 0 and fps == 60.0):
							ok(bom, ("%s a %.1f m/s, x %.2f, lado %d, %d qps: abre %.2f, folga %.2f m, para em %.1f s, %s" % [n, v, x, lado, fps, r.abriu, r.perto, r.sobra, r.sons]).left(190))
		var f := _nova(t[0], t[1])
		_anda_ate(f, Vector3(0, 0, 2.0), Vector3(0, 0, 0.05))
		var a0: float = f.abertura()
		for k in 240:
			f.passo([Vector3(0, 0, 0.05)], 1.0 / 60.0)
		ok(absf(f.abertura()) > 0.3, n + ": parado no meio, a porta fica apoiada nele (%.2f → %.2f)" % [a0, f.abertura()])
	var args := OS.get_cmdline_user_args()
	if args.size() > 0:
		await _fotos(args[0].get_basename())
	print("PORTAS: %d falhas" % falhas)
	get_tree().quit()


func _anda_ate(f: RefCounted, a: Vector3, b: Vector3) -> void:
	while a.distance_to(b) > 0.001:
		a = a.move_toward(b, 0.03)
		f.passo([a], 1.0 / 60.0)


func _fotos(base: String) -> void:
	var l: Node3D = (load("res://scenes/lobby.tscn") as PackedScene).instantiate()
	add_child(l)
	await get_tree().create_timer(1.0).timeout
	var p: Dictionary = l.casa._portas.filter(func(q): return q.i == 4)[0]
	l.yaw = 0.0
	l.pitch = -0.1
	for k in 6:
		var z: float = [-0.7, -1.2, -1.45, -1.7, -2.1, -2.9][k]
		var de: float = l.player.global_position.z if k > 0 else -0.4
		for q in 12:
			l.player.global_position = Vector3(14.5, 0.05, lerpf(de, z, (q + 1) / 12.0))
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s_%d.png" % [base, k])
		print("  z %.2f: ângulo %.2f" % [z, p.a])
