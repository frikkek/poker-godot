## Confere a física da sinuca com muitas tacadas: bola que salta, entra em outra, ganha energia, treme ou para na boca.
## Uso: --headless --path poker -s res://tests/sinuca_fisica.gd
extends SceneTree
const SG := preload("res://scripts/sinuca/sinuca_game.gd")
func _init() -> void:
	seed(5)
	var n := {"salto": 0, "dentro": 0, "energia": 0, "demora": 0, "fora": 0, "na_boca": 0}
	var pior := {"salto": 0.0, "dentro": 0.0, "energia": 0.0, "demora": 0.0}
	var ex := {}
	var t0 := Time.get_ticks_msec()
	var feitas := 0
	while Time.get_ticks_msec() - t0 < 40000 and feitas < 400:
		var g: RefCounted = SG.new(["a", "b"])
		if feitas % 4 != 0:
			for b in 16:
				for _k in 60:
					var p := Vector2(randf_range(-1.06, 1.06), randf_range(-0.5, 0.5))
					var livre := true
					for c in b:
						livre = livre and p.distance_to(g.pos[c]) > SG.R * 2.05
					if livre:
						g.pos[b] = p
						break
		g.replay_shot(randf() * TAU if feitas % 4 != 0 else randf_range(-0.05, 0.05), randf_range(0.2, 1.0), Vector2.from_angle(randf() * TAU) * randf())
		feitas += 1
		var passos := 0
		while true:
			var antes: Array = g.pos.duplicate()
			var va: Array = g.vel.duplicate()
			var e0 := 0.0
			for b in 16:
				e0 += g.vel[b].length_squared() + 0.4 * (g.roll[b].length_squared() + g.side[b] * g.side[b])
			var anda: bool = g.step()
			passos += 1
			var e1 := 0.0
			for b in 16:
				if g.potted[b]: continue
				e1 += g.vel[b].length_squared() + 0.4 * (g.roll[b].length_squared() + g.side[b] * g.side[b])
				var s: float = g.pos[b].distance_to(antes[b]) - maxf(va[b].length(), g.vel[b].length()) * SG.DT
				if s > 0.004:
					n.salto += 1
					if s > pior.salto: ex.salto = [g.pos[b], va[b], g.vel[b]]
				pior.salto = maxf(pior.salto, s)
				if absf(g.pos[b].x) > SG.W / 2 + 0.06 or absf(g.pos[b].y) > SG.H / 2 + 0.06: n.fora += 1
				for c in b:
					if not g.potted[c]:
						var d: float = SG.R * 2 - g.pos[b].distance_to(g.pos[c])
						if d > 0.002: n.dentro += 1
						pior.dentro = maxf(pior.dentro, d)
			if e1 > e0 * 1.001 + 0.0001:
				n.energia += 1
				if e1 - e0 > pior.energia: ex.energia = [e0, e1]
				pior.energia = maxf(pior.energia, e1 - e0)
			if not anda or passos > 240 * 30: break
		pior.demora = maxf(pior.demora, passos / 240.0)
		if passos > 240 * 25: n.demora += 1
		for b in 16:
			if not g.potted[b] and (absf(g.pos[b].x) > SG.W / 2 - SG.R + 0.001 or absf(g.pos[b].y) > SG.H / 2 - SG.R + 0.001): n.na_boca += 1
	print("FISICA %d tacadas %s pior %s ex %s" % [feitas, n, pior, ex])
	quit()
