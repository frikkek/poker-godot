## Conversas escritas entre os bichos e a câmera livre das mesas: Godot --headless --path poker res://tests/dialogo_teste.tscn
extends Node
const D := preload("res://scripts/dialogos.gd")
const Chars := preload("res://scripts/characters.gd")
var falhas := 0


func _ok(c: bool, que: String) -> void:
	print("ok   " if c else "FALHA ", que)
	falhas += 0 if c else 1


func _ready() -> void:
	Settings.teste()
	var sem_voz := 0
	var ids: Array = Chars.LIST.map(func(c): return c.id)
	for d in D.LISTA:
		_ok(d[0] in ids and d[1] in ids and d[0] != d[1], "dupla %s e %s" % [d[0], d[1]])
		for k in d[2].size():
			if preload("res://scripts/fala.gd").recorded(d[k % 2], d[2][k].replace("\"", "")) == null:
				sem_voz += 1
				print("  sem voz: ", d[k % 2], " ", d[2][k])
	_ok(sem_voz == 0, "todas as falas têm voz (%d sem)" % sem_voz)
	# câmera livre
	var pai := Node3D.new()
	add_child(pai)
	var o: Node3D = preload("res://scripts/orbit_cam.gd").new()
	o.position = Vector3(0, 0.8, 0)
	pai.add_child(o)
	o.camera.current = true
	var antes: Vector3 = o.camera.global_position
	_ok(o.passa() and o.camera.global_position.distance_to(antes) < 0.01, "a câmera se solta sem pular")
	var ev := InputEventKey.new()
	ev.physical_keycode = KEY_W
	ev.pressed = true
	Input.parse_input_event(ev)
	await get_tree().create_timer(0.6).timeout
	_ok(o.camera.global_position.distance_to(antes) > 0.2, "W anda (%.2f m)" % o.camera.global_position.distance_to(antes))
	ev = ev.duplicate()
	ev.pressed = false
	Input.parse_input_event(ev)
	_ok(not o.passa() and o.position.is_equal_approx(Vector3(0, 0.8, 0)), "V de novo volta para a mesa")
	pai.queue_free()
	# dois bichos no salão conversam do começo ao fim
	var lb: Node = load("res://scenes/lobby.tscn").instantiate()
	add_child(lb)
	for i in 600:
		await get_tree().process_frame
		if lb.npcs.size() >= 2 and lb.casa != null:
			break
	Engine.time_scale = 4.0
	var a: Node3D = null
	var b: Node3D = null
	for x in lb.npcs:
		for y in lb.npcs:
			if x != y and a == null and not D.deles(x.look, y.look).is_empty():
				a = x
				b = y
	_ok(a != null, "há uma dupla com conversa entre os 8 bichos")
	if a != null:
		for n in lb.npcs:
			n._end_intent()
			n.intent = "parado" if n != a and n != b else "passear"
			n._stay = 999.0
		a.global_position = Vector3(-1.5, 0.05, 1.5)
		b.global_position = Vector3(1.0, 0.05, 1.5)
		a.others = [a, b]
		b.others = [a, b]
		var foi: bool = a._start_chat()
		for _k in 60:   # ele pode estar no meio de uma frase
			if not foi:
				await get_tree().create_timer(0.2).timeout
				foi = a._start_chat()
		_ok(foi, "a conversa começa")
		var i: int = a._dlg[0]
		var ultimo := 0
		for q in 6000:
			await get_tree().process_frame
			if a._dlg.is_empty():
				break
			ultimo = a._dlg[1]
		_ok(ultimo == D.LISTA[i][2].size() and D._ja.has(i), "%s e %s falaram %d de %d" % [a.look, b.look, ultimo, D.LISTA[i][2].size()])
	Engine.time_scale = 1.0
	print("== %d falhas" % falhas)
	get_tree().quit(1 if falhas > 0 else 0)
