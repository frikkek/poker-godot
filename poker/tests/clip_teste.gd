## Mede quanto os braços entram no corpo (e um no outro) em todas as animações de todos os bichos.
## Uso: Godot --headless --path poker res://tests/clip_teste.tscn [--teste -- so parte de]
extends Node3D
const Toon := preload("res://scripts/toon.gd")
const Chars := preload("res://scripts/characters.gd")
const EMOTES := ["", "andar", "acenar", "comemorar", "palmas", "pensar", "facepalm", "chorar", "flexao", "joinha", "bravo"]
const GESTOS := ["palmas", "comemorar", "susto", "rosto", "facepalm", "pensar", "roer", "ombros", "beber"]


func _ready() -> void:
	for sem in ([true, false] if OS.get_cmdline_user_args().is_empty() else [false]):
		var ruim := 0
		var n := 0
		var pior := 0.0
		var onde := ""
		var por := {}
		var ex := {}
		var pa := OS.get_cmdline_user_args()   # "-- so parte de": divide os bichos para rodar ao mesmo tempo
		var lista: Array = Chars.LIST if pa.size() < 3 else range(Chars.LIST.size()).filter(func(i): return i % int(pa[2]) == int(pa[1])).map(func(i): return Chars.LIST[i])
		for c in lista:
			for em in EMOTES + Toon.DANCES + GESTOS.map(func(g): return "g:" + g):
				var t := Toon.new()
				t.standing = not str(em).begins_with("g:")
				t.setup(Chars.by_id(c.id), 1)
				add_child(t)
				t.set_process(false)
				t.sem_colisao = sem
				t.pose_idle = true
				if em == "andar": t.walk_speed = 3.0
				elif str(em).begins_with("g:"): t.gesto(str(em).substr(2), 9.0)
				elif em != "": t.play_emote(em)
				for f in 80:
					t._process(1.0 / 30.0)
					if f < 15 or f % 5: continue
					var a: Array = t.braco_pontos(0)
					var b: Array = t.braco_pontos(1)
					var d := 0.0
					var qual := ""
					for q in [a, b]:
						var ps := [q[1], (q[1] + q[2]) / 2.0, q[2], q[3]]
						for k in 4:
							var dd: float = (t.fora_do_corpo(ps[k], 0.028) as Vector3).distance_to(ps[k])
							if dd > d:
								d = dd
								qual = "%s %s %s y%.2f z%.2f x%.2f" % [em, ["cotovelo", "meio", "pulso", "ponta"][k], "E" if q == a else "D", ps[k].y, ps[k].z, ps[k].x]
					if d > 0.012: por[qual.get_slice(" y", 0)] = por.get(qual.get_slice(" y", 0), 0) + 1; ex[qual.get_slice(" y", 0)] = c.id + " " + qual
					var s := Geometry3D.get_closest_points_between_segments(a[1], a[3], b[1], b[3])
					d = maxf(d, 0.062 - s[0].distance_to(s[1]))
					n += 1
					if d > 0.012:
						ruim += 1
						por[em] = por.get(em, 0) + 1
						por[c.id] = por.get(c.id, 0) + 1
					if d > pior:
						pior = d
						onde = "%s/%s" % [c.id, em]
				t.free()
		print("%s: %d de %d quadros com clipping acima de 1,2 cm (%.1f%%), pior %.1f cm em %s" % ["ANTES" if sem else "DEPOIS", ruim, n, 100.0 * ruim / n, pior * 100, onde])
		if not sem: print(por, ex)
	get_tree().quit()
