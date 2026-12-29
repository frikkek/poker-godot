## Rabo e pano depois de um tranco: 3 s parado e a ponta tem que ter sossegado. Mede a velocidade (m/s) no espaço do corpo.
## Uso: --headless --path poker res://tests/rabo_gira.tscn -- [bichos,] --teste
extends Node3D
const Toon := preload("res://scripts/toon.gd")
const Chars := preload("res://scripts/characters.gd")


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var ids: Array = []
	if a.size() > 0 and not a[0].begins_with("--"):
		ids = Array(a[0].split(","))
	else:
		for c in Chars.LIST:
			ids.append(c.id)
	var ruim := 0
	for id in ids:
		var linha := "%-11s" % id
		for fps: int in [20, 60, 144]:
			var t := Toon.new()
			t.standing = true
			t.setup(Chars.by_id(id), 1)
			t.scale = Vector3.ONE * 1.25
			add_child(t)
			t.set_process(false)
			var dt := 1.0 / fps
			for f in int(fps * 2.0):   # vira de um lado para o outro e anda aos trancos
				t.rotation.y = sin(f * dt * 9.0) * 2.0
				t.position = Vector3(sin(f * dt * 5.0), absf(sin(f * dt * 7.0)) * 0.4, 0)
				t._process(dt)
			for f in fps * 3:
				t._process(dt)
			var soma := {}
			var ant := {}
			for f in fps * 3:
				t._process(dt)
				var l: Array = []
				if t.rabo != null:
					l.append(["rabo", t.rabo._p[t.rabo.ult]])
				for i in t.panos.size():
					for k: int in [t.panos[i]._p.size() - 1, t.panos[i]._p.size() - t.panos[i]._nu / 2, t.panos[i]._p.size() - t.panos[i]._nu]:
						l.append(["pano%d.%d" % [i, k], t.panos[i]._p[k]])
				for e: Array in l:
					if ant.has(e[0]):
						soma[e[0]] = float(soma.get(e[0], 0.0)) + (e[1] as Vector3).distance_to(ant[e[0]])
					ant[e[0]] = e[1]
			for k: String in soma:
				var v: float = soma[k] / 3.0
				var mau: bool = v > (1.3 if k == "rabo" else 0.2)
				ruim += int(mau)
				linha += "  %s%s@%d %.2f" % ["!" if mau else "", k, fps, v]
			t.free()
		print(linha)
	print("RABO GIRA: %d ruins" % ruim)
	get_tree().quit()
