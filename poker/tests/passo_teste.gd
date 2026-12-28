## Andar e sentar sem escorregar nem pular: res://tests/passo_teste.tscn
## 1) o pé que está no chão tem que ficar parado no mundo enquanto o corpo passa por cima (em % da velocidade do corpo);
## 2) sentar, levantar e deitar no salão: nenhum quadro pode mover o corpo mais de 12 cm.
extends Node3D
const Toon := preload("res://scripts/toon.gd")
const Chars := preload("res://scripts/characters.gd")
var falhas := 0


func ok(c: bool, n: String) -> void:
	print("  OK  " if c else "FALHA ", n)
	falhas += 0 if c else 1


func _ready() -> void:
	set_process(false)
	for caso in [["passeio", 1.2, Vector3.FORWARD], ["andando", 2.6, Vector3.FORWARD], ["correndo", 5.0, Vector3.FORWARD], ["de lado", 2.6, Vector3.RIGHT], ["de costas", 2.6, Vector3.BACK]]:
		var pior := 0.0
		var soma := 0.0
		var alto := 0.0
		for id in ["porco", "coelho", "jacare", "maca"]:
			var t := Toon.new()
			t.standing = true
			add_child(t)
			t.setup(Chars.by_id(id), 1)
			t.scale = Vector3.ONE * 1.25
			t.set_process(false)
			var dt := 1.0 / 60.0
			var antes := [Vector3.INF, Vector3.INF]
			var escorre := 0.0
			var n := 0
			for f in 240:
				t.position += (caso[2] as Vector3) * float(caso[1]) * dt
				t.walk_speed = caso[1]
				t._process(dt)
				if f < 60:
					continue
				var chao := INF
				var pes: Array = []
				for q in ["pe_E", "pe_D"]:
					pes.append(t.esq.global_transform * t.esq.get_bone_global_pose(t.esq.find_bone(q)).origin)
				chao = minf(pes[0].y, pes[1].y)
				alto = maxf(alto, chao)
				for i in 2:
					if antes[i] != Vector3.INF and pes[i].y < 0.075 * 1.25 and absf(pes[i].y - antes[i].y) < 0.003:   # apoiado (sem contar o calcanhar subindo)
						escorre += Vector2(pes[i].x - antes[i].x, pes[i].z - antes[i].z).length() / dt
						n += 1
					antes[i] = pes[i]
			var m := escorre / maxi(n, 1) / float(caso[1]) * 100.0
			soma += m / 4.0
			pior = maxf(pior, m)
			t.free()
		ok(soma < (35.0 if caso[0] == "de lado" else 10.0),   # de lado as pernas não se cruzam: sobra um pouco
			 "%s (%.1f m/s): pé apoiado escorrega %.0f%% (pior %.0f%%)" % [caso[0], caso[1], soma, pior])
	await _senta()
	print("PASSO: %d falhas" % falhas)
	get_tree().quit()


func _senta() -> void:
	var L: Node3D = (load("res://scenes/lobby.tscn") as PackedScene).instantiate()
	add_child(L)
	await get_tree().create_timer(1.0).timeout
	for n in L.npcs:
		n.set_physics_process(false)
	var n: Node3D = L.npcs[0]
	n._leave_seat()
	n._larga_programa()
	for deita in [false, true]:
		var s: Dictionary = L.seats.filter(func(q): return q.has("deita") == deita and not q.has("piano") and q.who == null)[0]
		n.global_position = s.out
		n.toon.sitting = false
		await get_tree().create_timer(0.8).timeout
		n.toon.set_meta("ult", n.toon.head.global_position)
		n.seat = s
		s.who = n
		n._sit_down()
		var a := await _pulo(n.toon, 50)
		await get_tree().create_timer(0.5).timeout
		n._leave_seat()
		var b := await _pulo(n.toon, 50)
		ok(a < 0.12 and b < 0.12, "%s: maior pulo num quadro %.0f cm, saindo %.0f cm" % ["deitar" if deita else "sentar", a * 100.0, b * 100.0])
	L.queue_free()


func _pulo(t: Node3D, quadros: int) -> float:
	var pior := 0.0
	var p: Vector3 = t.head.global_position if t.has_meta("ult") == false else t.get_meta("ult")
	for _i in quadros:
		await get_tree().process_frame
		await RenderingServer.frame_pre_draw if DisplayServer.get_name() != "headless" else get_tree().process_frame
		var q: Vector3 = t.head.global_position
		pior = maxf(pior, q.distance_to(p) / maxf(1.0, get_process_delta_time() * 60.0))
		p = q
	t.set_meta("ult", p)
	return pior
