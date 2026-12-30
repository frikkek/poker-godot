## O pano ao sentar e levantar: treme parado? dá pulo? entra no corpo? res://tests/pano_senta_teste.tscn --fixed-fps 60 --teste -- [bicho+casaco=x+costas=y,...]
extends Node3D
const Toon := preload("res://scripts/toon.gd")
const Chars := preload("res://scripts/characters.gd")
const PADRAO := "loba,ziriguidum,jubisco,burro,gata,pantera+casaco=vestido,buldogue+casaco=vestido+costas=manto,coelho+casaco=vidente,jonento+casaco=vestido+costas=capa,porco+casaco=tunica,esquilo+casaco=sobretudo+costas=capa,jacare+casaco=paleto+costas=manto"


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var ts: Array = []
	for nome in (a[0] if a.size() > 0 else PADRAO).split(",", false):
		var p := nome.split("+")
		var look: Dictionary = Chars.by_id(p[0]).duplicate(true)
		for q in p.slice(1):
			look[q.get_slice("=", 0)] = q.get_slice("=", 1)
		var t := Toon.new()
		t.standing = true
		t.setup(look, 1)
		t.scale = Vector3.ONE * 1.25
		t.position = Vector3(ts.size() * 2.0, 0, 0)
		add_child(t)
		ts.append({"t": t, "nome": nome, "pulo": 0.0, "treme": 0.0, "dentro": 0.0, "de": {}})
	for quadro in 420:
		await get_tree().process_frame
		for d in ts:
			var t: Node3D = d.t
			if quadro == 90:
				t.sitting = true
				t.position.y = -0.1
			elif quadro == 330:
				t.sitting = false
				t.position.y = 0.0
			for w in t.panos:
				var de: Array = d.de.get(w, [])
				if not de.is_empty() and absi(quadro - 98) > 14 and absi(quadro - 338) > 14 and quadro > 40:
					var m := 0.0
					for k in de.size():
						m = maxf(m, (w._p[k] as Vector3).distance_to(de[k]))
					if m > d.pulo:
						d.pulo = m
						d.qp = quadro
					if quadro > 210 and quadro < 320:
						if m > d.treme:
							d.treme = m
							for k in de.size():
								if (w._p[k] as Vector3).distance_to(de[k]) == m:
									d.onde = "%s linha %d coluna %d  %v → %v" % ["capa" if w._no_peito else "saia", k / w._nu, k % w._nu, de[k], w._p[k]]
				d.de[w] = w._p.duplicate()
				if quadro in [200, 260, 310]:
					d.dentro = maxf(d.dentro, w.dentro())
	var ruim := 0
	for d in ts:
		var mal: bool = d.treme > 0.004 or d.pulo > 0.07 or d.dentro > 0.035
		ruim += int(mal)
		print("SENTA %-42s pulo %3d q%3d  treme %4.1f  dentro %3d mm %s" % [d.nome, d.pulo * 1000, d.get("qp", 0), d.treme * 1000, d.dentro * 1000, ("RUIM " + str(d.get("onde", ""))) if mal else "ok"])
	print("PANO SENTADO: %d ruins" % ruim)
	get_tree().quit(ruim)
