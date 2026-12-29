## Mede tremedeira: quanto a mão salta de um quadro para o outro (cm) em cada animação. Uso: headless res://tests/treme_teste.tscn [-- parte de] (ex.: 0 6 = primeira de seis partes)
extends Node3D
const Toon := preload("res://scripts/toon.gd")
const Chars := preload("res://scripts/characters.gd")


func _ready() -> void:
	var ruins := {}
	var arg := Array(OS.get_cmdline_user_args()).filter(func(q): return str(q).is_valid_int())
	for k in Chars.LIST.size():
		if arg.size() == 2 and k % int(arg[1]) != int(arg[0]):
			continue
		var c: Dictionary = Chars.LIST[k]
		for em in ["", "andar", "pensar", "chorar"] + Toon.DANCES:
			var t := Toon.new()
			t.standing = true
			t.setup(Chars.by_id(c.id), 1)
			add_child(t)
			t.set_process(false)
			if em == "andar": t.walk_speed = 3.0
			elif em != "": t.play_emote(em)
			var a := [Vector3.ZERO, Vector3.ZERO]
			var va := [Vector3.ZERO, Vector3.ZERO]
			var n := 0
			for f in 240:
				t._process(1.0 / 60.0)
				for i in 2:
					var p: Vector3 = t.braco_pontos(i)[2]
					var v: Vector3 = p - a[i]
					if f > 60 and v.dot(va[i]) < 0.0 and minf(v.length(), va[i].length()) > 0.006:   # vai e volta em 2 quadros
						n += 1
					va[i] = v
					a[i] = p
			if n > 6: ruins["%s/%s" % [c.id, em]] = n
			t.free()
	print("TREME: ", ruins)
	get_tree().quit()
