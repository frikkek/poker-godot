## O braço virou borracha? Joga cada jogo com bichos e mede, por gesto, o comprimento do braço (1.00 = o do boneco em pé)
## e a distância entre a mão e o que ela segura. Uso: --headless res://tests/bracos_teste.tscn -- <main|blackjack|domino|roulette|cartada|donos|pavio|sinuca> [segundos] --teste
extends Node

const PADRAO := 0.39   # braço em pé, na escala padrão (metros)


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	reparent(get_tree().root)
	get_tree().current_scene = null
	Net.leave()
	get_tree().change_scene_to_file("res://scenes/%s.tscn" % a[0])
	await get_tree().scene_changed
	var sc := get_tree().current_scene
	for k in 3:
		sc._add_bot()
	if sc.has_method("_start_match"):
		sc._start_match()
	elif sc.has_method("_deal"):
		sc._deal()
	var seg := float(a[1]) if a.size() > 1 and a[1].is_valid_float() else 25.0
	var fim := Time.get_ticks_msec() + int(seg * 1000)
	var pior := {}      # gesto → [comprimento, vão, vezes, quem]
	await get_tree().create_timer(2.0).timeout
	while Time.get_ticks_msec() < fim:   # (com --fixed-fps 60 o tempo do jogo não depende do PC)
		await get_tree().process_frame
		for t in get_tree().get_nodes_in_group("boneco"):
			if not t.is_visible_in_tree() or not t.body.visible or t.duble != null or t.esq == null or t._arms.size() < 2 or t.mole != null:
				continue
			for i in 2:
				var p: Array = t.braco_pontos(i)
				var e: float = t.body.global_basis.get_scale().x
				var c: float = ((p[1] - p[0]).length() + (p[2] - p[1]).length()) / PADRAO * 1.06   # sem a escala do jogo (a sinuca usa bonecos maiores)
				var vao := 0.0
				if t.hold[i] != null and float(t._firme[i]) > 0.99:
					vao = ((t.body.global_transform * (p[2] as Vector3)) as Vector3).distance_to(t.hold[i])
				if vao > 0.06 and a.size() > 2 and a[2] == "ver" and Engine.get_process_frames() % 40 == 0:
					var inv: Transform3D = t.body.global_transform.affine_inverse()
					print("VAO %s mao %d %3.0f mm alvo %s ombro %s dobra %.2f cena %s" % [t.look.get("id"), i, vao * 1000, (inv * (t.hold[i] as Vector3)).snapped(Vector3.ONE * 0.01), (p[0] as Vector3).snapped(Vector3.ONE * 0.01), t._debruca, [sc.get("_cena"), sc.get("usos").qual if sc.get("usos") != null and "qual" in sc.get("usos") else ""]])
				var g := "%s%s%s" % ["olhos " if t.nos_olhos else "", "em pe " if t.standing else "sentado ", t.gesture if t.gesture != "" else ("segura" if t.hold[i] != null else "solto")]
				var q: Array = pior.get(g, [0.0, 0.0, 0, ""])
				if c > q[0]:
					q[0] = c
					q[3] = str(t.look.get("id", "?"))
					if q.size() < 5: q.append(e)
					q[4] = e
				q[1] = maxf(q[1], vao)
				q[2] += 1 if c > 1.2 or vao > 0.03 else 0
				pior[g] = q
	for g in pior:
		var q: Array = pior[g]
		print("BRACO %-9s %-28s %s comprimento %.2f  vao %3.0f mm  quadros ruins %d  (%s) escala %.2f" % [a[0], g, "RUIM" if q[0] > 1.2 or q[1] > 0.03 else "ok  ", q[0], q[1] * 1000.0, q[2], q[3], q[4] if q.size() > 4 else 0.0])
	get_tree().quit()
