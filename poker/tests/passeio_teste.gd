## Sinuca: andar e atirar enquanto espera a vez. Confere que o passeio não entra na mesa, que o tiro derruba o
## boneco e que bolas, vez e mira ficam iguais. Uso: --headless --path poker res://tests/passeio_teste.tscn [-- <png>]
extends Node

var falhas := 0


func _ready() -> void:
	_run.call_deferred()


func ok(cond: bool, nome: String) -> void:
	print("  OK  " if cond else "FALHOU ", nome)
	if not cond:
		falhas += 1


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	reparent(get_tree().root)
	get_tree().current_scene = null
	Net.leave()
	get_tree().change_scene_to_file("res://scenes/sinuca.tscn")
	await get_tree().scene_changed
	var sc := get_tree().current_scene
	sc._bot_busy = true   # o bicho não joga sozinho: o teste é só do passeio
	if sc.order.is_empty() and sc.kinds.count("bot") == 0:
		sc._add_bot()
	sc._start_match()
	var P: Node3D = sc.passeio
	sc.game.turn = 1 - sc.order.find(sc.my_seat)
	sc._after_change()
	await _quadros(20)
	ok(P.ativo, "passeio liga quando a vez é do outro")
	ok(sc.get_viewport().get_camera_3d() == P.cam, "câmera é a dos olhos do boneco")
	var bolas: Array = sc.game.pos.duplicate()
	var mira0: float = sc.aim
	# anda para todo lado, inclusive contra a mesa e as paredes
	var pior := 0.0
	for k in 400:
		P.yaw = k * 0.05
		P.move(Vector2(sin(k * 0.021), -1).normalized(), true, 1.0 / 30.0)
		var dentro: float = minf(P.MESA.x - absf(P.pos.x), P.MESA.y - absf(P.pos.z))
		pior = maxf(pior, dentro)
		if absf(P.pos.x) > P.SALA.x + 0.001 or absf(P.pos.z) > P.SALA.y + 0.001:
			pior = 9.0
	ok(pior < 0.001, "nunca entra na mesa nem na parede")
	# mira no bicho e atira
	var alvo: int = sc.order[sc.game.turn]
	P.pos = P.livre(Vector3(0.4, 0, 2.2))
	await _quadros(5)
	_mira(P, sc.holders[alvo].position + Vector3(0, 1.1, 0))
	await _quadros(12)
	_mira(P, sc.holders[alvo].position + Vector3(0, 1.1, 0))
	await _quadros(3)
	ok(P.mirado()[0] == alvo, "a mira acerta o boneco")
	if not args.is_empty():
		get_viewport().get_texture().get_image().save_png(args[0] + "_1.png")
	P._cd = 0.0
	P.atira()
	ok(P.caido(alvo), "o tiro derruba")
	await get_tree().create_timer(0.9).timeout
	ok(sc.toons[alvo].quaternion.get_angle() > 1.0, "o boneco está no chão")
	if not args.is_empty():
		get_viewport().get_texture().get_image().save_png(args[0] + "_2.png")
		P.terceira = true
		await _quadros(3)
		get_viewport().get_texture().get_image().save_png(args[0] + "_3.png")
		P.terceira = false
	ok(sc.game.phase == "aim" and sc.game.pos == bolas and is_equal_approx(sc.aim, mira0) and sc.cue.visible, "bolas, vez, mira e taco iguais")
	await get_tree().create_timer(2.6).timeout
	ok(not P.caido(alvo) and sc.toons[alvo].position.length() < 0.01 and absf(sc.toons[alvo].rotation.x) < 0.01, "levantou direitinho")
	P._cd = 0.0
	_mira(P, Vector3(0, 0.7, 0))
	await _quadros(3)
	var r: Array = P.mirado()
	ok(r[0] == -1 and r[1].y < 0.9, "tiro na mesa não acerta ninguém")
	P.atira()
	# eu levo um tiro (como se viesse de um amigo)
	P.derruba(sc.my_seat, Vector3(1, 0, 0))
	var antes: Vector3 = P.pos
	await get_tree().create_timer(3.4).timeout
	ok(P.pos.distance_to(antes) < 0.7 and P.ativo, "levei tiro e voltei a andar")
	ok(sc.game.pos == bolas, "bolas no mesmo lugar no fim")
	# a vez chega: volta para o taco dando a volta na mesa
	P.pos = P.livre(Vector3(2.5, 0, 0))
	await _quadros(4)
	sc.game.turn = sc.order.find(sc.my_seat)
	sc.aim = 0.0
	sc._after_change()
	var h: Node3D = sc.holders[sc.my_seat]
	var cortou := false
	for k in 240:
		await get_tree().process_frame
		if P._na_mesa(h.position, 0.05):
			cortou = true
	ok(not P.ativo and sc.get_viewport().get_camera_3d() == sc.aim_cam, "na minha vez a câmera volta para o taco")
	ok(not cortou, "o boneco não atravessou a mesa")
	ok(sc.toons[sc.my_seat].hold[0] != null, "pegou o taco de novo")
	print("PASSEIO: %s" % ("tudo certo" if falhas == 0 else "%d falhas" % falhas))
	get_tree().quit(1 if falhas > 0 else 0)


func _mira(P: Node3D, p: Vector3) -> void:
	var d: Vector3 = p - P.pos - Vector3(0, 1.52, 0)
	P.yaw = atan2(-d.x, -d.z)
	P.pitch = atan2(d.y, Vector2(d.x, d.z).length())


func _quadros(n: int) -> void:
	for k in n:
		await get_tree().process_frame
