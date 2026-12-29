## Salão de verdade, ninguém mexe: rabo e pano têm que ficar quase quietos em qualquer FPS.
## Uso: --headless --path poker res://tests/vento_teste.tscn -- --teste
extends Node3D
var ant := {}
var soma := {}
var tempo := {}


func _ready() -> void:
	process_priority = 1000
	set_process(false)
	var L: Node3D = (load("res://scenes/lobby.tscn") as PackedScene).instantiate()
	add_child(L)
	await get_tree().create_timer(1.5).timeout
	var meus: Array = []
	var x := 0.0
	for id in ["loba", "raposa", "jacare", "leao", "jubisco", "gata", "guaxinim", "burro"]:
		var c: Dictionary = preload("res://scripts/characters.gd").by_id(id)
		if c.id != id:
			continue
		var t: Node3D = preload("res://scripts/toon.gd").new()
		t.standing = true
		t.setup(c, 1)
		L.add_child(t)
		t.scale = Vector3.ONE * 1.25
		t.global_position = L.player.global_position + Vector3(x - 3, 0, -2)
		t.set_meta("quem", id)
		x += 0.8
		meus.append(t)
	L.toon.set_meta("quem", "EU")
	meus.append(L.toon)
	for fps in [0, 30, 60, 144]:
		Engine.max_fps = fps
		await get_tree().create_timer(1.0).timeout
		ant.clear(); soma.clear(); tempo.clear()
		var q0 := Engine.get_process_frames()
		set_process(true)
		await get_tree().create_timer(4.0).timeout
		set_process(false)
		print("--- limite %d: %.0f fps" % [fps, (Engine.get_process_frames() - q0) / 4.0])
		for k in soma:
			print("  %-28s %.2f m/s" % [k, soma[k] / maxf(tempo[k], 0.001)])
	get_tree().quit()


func _process(delta: float) -> void:
	for t in find_children("*", "Node3D", true, false):
		if not t.has_meta("quem"):
			continue
		var l: Array = []
		if t.rabo != null:
			l.append(["rabo", t.rabo._p[t.rabo.ult]])
		for i in t.panos.size():
			l.append(["pano%d" % i, t.panos[i]._p[-3]])
		l.append(["corpo", (t.body as Node3D).global_position])
		for e in l:
			var k: String = "%s %s" % [t.get_meta("quem"), e[0]]
			if ant.has(k):
				soma[k] = soma.get(k, 0.0) + (e[1] as Vector3).distance_to(ant[k])
				tempo[k] = tempo.get(k, 0.0) + delta
			ant[k] = e[1]
