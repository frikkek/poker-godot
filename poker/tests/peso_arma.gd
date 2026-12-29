## Quanto custa, no processador, segurar cada arma (µs por bicho e por quadro). headless res://tests/peso_arma.tscn --teste -- [bichos,] [armas,]
extends Node3D
const Outro := preload("res://scripts/arena/arena_outro.gd")
const Arma := preload("res://scripts/arena/arena_arma.gd")
const Chars := preload("res://scripts/characters.gd")


func _ready() -> void:
	var a := Array(OS.get_cmdline_user_args()).filter(func(x): return x != "--teste")
	for b: String in (a[0].split(",") if a.size() > 0 else ["caramelo", "jonento", "coaxo", "jacare"]):
		for q: String in (a[1].split(",") if a.size() > 1 else ["pistola", "costureira", "olheiro"]):
			var t := Outro.Boneco.new()
			t.standing = true
			t.setup(Chars.by_id(b), 1)
			t.pose_idle = false
			add_child(t)
			var arma: Node3D = Arma.nova(t, q)
			arma.set_process(false)
			t.set_process(false)
			var gasto := 0
			for f in 240:
				if f == 60:
					gasto = Time.get_ticks_usec()
				t.walk_speed = 3.7
				arma.mira = Vector3(0, sin(f * 0.03) * 0.5, -1).normalized()
				arma.passo(1.0 / 60.0)
				t._process(1.0 / 60.0)
			print("%s com %s: %d µs por quadro" % [b, q, (Time.get_ticks_usec() - gasto) / 180])
			t.queue_free()
			await get_tree().process_frame
	get_tree().quit()
