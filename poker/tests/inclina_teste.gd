## Inclinar (Q/E), derrapar e o aviso de dano. Sem janela mede; com janela também fotografa.
## res://tests/inclina_teste.tscn -- [<base.png>]
extends Node

const Main := preload("res://scripts/arena/arena_main.gd")
const Partida := preload("res://tests/arena_partida.gd")
var m: Node3D
var ruim := 0


func _ready() -> void:
	var a := Array(OS.get_cmdline_user_args()).filter(func(x): return x.ends_with(".png"))
	var png: String = a[0] if not a.is_empty() else ""
	if png == "":
		Main.mapa_de_teste = Partida.provisorio
	m = load("res://scenes/arena.tscn").instantiate()
	add_child(m)
	await _q(5)
	m._regra("bichos", 1)
	var bid: int = m.bichos.keys()[0]
	m.bichos[bid].set_physics_process(false)
	m.R.fase = "jogo"
	m.R.tempo = 900.0
	var chao := StaticBody3D.new()   # pista só do teste, longe do mapa
	var cs := CollisionShape3D.new()
	cs.shape = BoxShape3D.new()
	cs.shape.size = Vector3(30, 1, 60)
	chao.add_child(cs)
	var parede := CollisionShape3D.new()
	parede.shape = BoxShape3D.new()
	parede.shape.size = Vector3(4, 3, 0.3)
	parede.position = Vector3(-2.3, 1.5, 3)
	chao.add_child(parede)
	for c in [cs, parede]:
		var mi := MeshInstance3D.new()
		mi.mesh = BoxMesh.new()
		mi.mesh.size = c.shape.size
		mi.position = c.position
		mi.material_override = StandardMaterial3D.new()
		mi.material_override.albedo_color = Color(0.55, 0.42, 0.3) if c == cs else Color(0.4, 0.28, 0.2)
		chao.add_child(mi)
	chao.position = Vector3(0, 11.5, 0)
	add_child(chao)
	var j: Node3D = m.jogador
	var o: Node3D = m.corpos[bid]
	m._nasceu(1, Vector3(0, 12.02, 4), 0.0, "fuzil", 1)
	m._nasceu(bid, Vector3(0, 12.02, 0), PI, "fuzil", 1)
	m.R.gente[bid].vivo = true
	await _q(40)
	for lado in [-1.0, 1.0]:
		j.teste = {"inclina": lado}
		o.quer_pender = lado
		await _q(50)
		var dentro: float = (o._cabeca.global_position - o.global_position).dot(Basis(Vector3.UP, o.olhar.x).x)
		var desenho: float = (o.toon.head.global_position + Vector3(0, 0.12, 0) - o.global_position).dot(Basis(Vector3.UP, o.olhar.x).x)
		_ve(absf(dentro - lado * 0.34) < 0.03, "a cabeça que leva tiro foi para o lado (%.2f)" % dentro)
		_ve(absf(desenho - dentro) < 0.1, "o desenho acompanha (%.2f contra %.2f)" % [desenho, dentro])
		var cx: float = j.camera.global_position.x - j.global_position.x
		_ve(absf(cx - lado * 0.34) < 0.04, "a câmera foi junto (%.2f)" % cx)
		_ve(int(j.estado(1)[6]) & (2 if lado < 0.0 else 4) != 0, "a rede avisa")
		if png != "":
			await _foto(png, "olhos%d" % int(lado))
			await _de_fora(png, "corpo%d" % int(lado), o)
	j.teste = {}
	o.quer_pender = 0.0
	# contra a parede não atravessa
	j.global_position = Vector3(0.05, 12.02, 3 + 0.0)
	j.teste = {"inclina": -1.0}
	await _q(40)
	var gap: float = j.camera.global_position.x + 0.3
	_ve(gap > 0.12, "não enfia a cabeça na parede (sobram %.2f m)" % gap)
	# derrapada
	j.teste = {}
	j.global_position = Vector3(3, 12.02, 13)
	await _q(20)
	j.teste = {"anda": Vector2(0, -1), "corre": true}
	await _q(40)
	var z: float = j.global_position.z
	var v0: float = Vector2(j.velocity.x, j.velocity.z).length()
	j.teste["agacha"] = true
	await _f(6)
	var v1: float = Vector2(j.velocity.x, j.velocity.z).length()
	o.derrapando = true
	o.quer_agachar = true
	await _f(12)
	_ve(int(j.estado(1)[6]) & 8 != 0 and j.derrapada > 0.8, "está derrapando")
	if png != "":
		await _foto(png, "derrapa")
		await _de_fora(png, "corpo_derrapa", o)
	await _f(50)
	_ve(v1 > v0 * 1.2, "ganha velocidade (%.1f para %.1f m/s)" % [v0, v1])
	_ve(j.derrapa <= 0.0 and j.agachado > 0.9 and z - j.global_position.z > 3.5, "acaba agachado, %.1f m depois" % (z - j.global_position.z))
	# de lado vale, para trás não
	for caso in [[Vector2(1, 0), true, "para a direita"], [Vector2(-1, 0), true, "para a esquerda"], [Vector2(0.7, -0.7), true, "na diagonal"], [Vector2(0, 1), false, "para trás"], [Vector2(0.7, 0.7), false, "para trás na diagonal"]]:
		j.teste = {}
		j.global_position = Vector3(3, 12.02, 10)
		await _q(70)
		j.teste = {"anda": caso[0], "corre": true}
		await _q(30)
		j.teste["agacha"] = true
		await _f(6)
		_ve((j.derrapa > 0.0) == caso[1], "derrapa " + caso[2] if caso[1] else "não derrapa " + caso[2])
	j.teste = {}
	o.derrapando = false
	o.quer_agachar = false
	await _q(40)
	_ve(j.agachado < 0.1 and absf(j._cabeca.position.y - 1.12) < 0.02, "levanta de novo")
	if png != "":
		m._doeu(1, bid, 30.0, Vector2(j.global_position.x + 5, j.global_position.z), j.global_position)
		m._doeu(1, bid, 70.0, Vector2(j.global_position.x - 3, j.global_position.z + 3), j.global_position)
		m.R.gente[1].vida = 90.0
		await _q(5)
		await _foto(png, "dano")
	print("INCLINA: ", "OK" if ruim == 0 else "FALHOU %d" % ruim)
	get_tree().quit(ruim)


func _ve(c: bool, t: String) -> void:
	print("ok      " if c else "FALHOU  ", t)
	ruim += 0 if c else 1


func _q(n: int) -> void:
	for _i in n:
		await get_tree().create_timer(1.0 / 60.0).timeout


func _f(n: int) -> void:
	for _i in n:
		await get_tree().physics_frame


func _foto(png: String, nome: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(png.replace(".png", "_%s.png" % nome))


func _de_fora(png: String, nome: String, o: Node3D) -> void:
	var cam := Camera3D.new()
	cam.fov = 32
	add_child(cam)
	cam.global_position = o.global_position + Basis(Vector3.UP, o.olhar.x) * Vector3(1.0, 0.9, -2.9)
	cam.look_at(o.global_position + Vector3(0, 0.65, 0))
	cam.make_current()
	await get_tree().process_frame
	await _foto(png, nome)
	m.jogador.camera.make_current()
	cam.queue_free()
