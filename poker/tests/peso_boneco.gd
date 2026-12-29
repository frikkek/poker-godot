## Quanto custa cada pedaço de cada bicho, em microssegundos por quadro. Uso: --headless --path poker res://tests/peso_boneco.tscn --teste -- [bichos,]
extends Node3D
const Toon := preload("res://scripts/toon.gd")
const Chars := preload("res://scripts/characters.gd")


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var ids: Array = Array(a[0].split(",")) if a.size() > 0 else Chars.LIST.map(func(c: Dictionary) -> String: return c.id)
	var cam := Camera3D.new()
	add_child(cam)
	cam.position = Vector3(0, 1, 3)
	cam.current = true
	print("%-11s %7s %7s %7s %7s %7s" % ["", "total", "panos", "moles", "rabo", "resto"])
	var soma := 0.0
	for id: String in ids:
		var t := Toon.new()
		t.standing = true
		t.setup(Chars.by_id(id), 1)
		add_child(t)
		t.set_process(false)
		t.walk_speed = 1.3
		_roda(t, 30)
		var tudo := _roda(t, 90)
		var p: Array = t.panos.duplicate()
		t.panos.clear()
		var sp := _roda(t, 90)
		var mo: Array = t.moles.duplicate()
		t.moles.clear()
		var sm := _roda(t, 90)
		t.rabo = null
		var sr := _roda(t, 90)
		soma += tudo
		print("%-11s %7.0f %7.0f %7.0f %7.0f %7.0f" % [id, tudo, tudo - sp, sp - sm, sm - sr, sr])
		t.free()
	print("media %.0f us" % (soma / ids.size()))
	get_tree().quit()


func _roda(t: Node3D, n: int) -> float:
	var t0 := Time.get_ticks_usec()
	for i in n:
		t.position.z -= 1.04 / 60.0
		t._process(1.0 / 60.0)
	return float(Time.get_ticks_usec() - t0) / n
