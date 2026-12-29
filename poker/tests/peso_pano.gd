## Onde vai o tempo de cada pano: retrato (linha principal), conta (outro núcleo), aplica (linha principal). µs por quadro. -- [bichos,]
extends Node3D
const Toon := preload("res://scripts/toon.gd")
const Chars := preload("res://scripts/characters.gd")


func _ready() -> void:
	add_child(Camera3D.new())
	var a := Array(OS.get_cmdline_user_args()).filter(func(x): return x != "--teste")
	for id: String in (a[0].split(",", false) if a.size() > 0 else ["ziriguidum", "loba", "jubisco", "coruja", "porco"]):
		var t := Toon.new()
		t.standing = true
		t.setup(Chars.by_id(id), 1)
		add_child(t)
		t.set_process(false)
		t.walk_speed = 3.0
		var s := [0, 0, 0]
		for f in 180:
			t._process(1.0 / 60.0)
			t._volta_panos()
			for p in t.panos:
				var q := [Time.get_ticks_usec()]
				p._pula = 5
				p._antes = t.body.global_transform
				p.tira_retrato()
				p._passos = 1
				q.append(Time.get_ticks_usec())
				p.conta()
				q.append(Time.get_ticks_usec())
				p.aplica()
				q.append(Time.get_ticks_usec())
				if f >= 60:
					for k in 3:
						s[k] += q[k + 1] - q[k]
		print("%-11s %d panos (%s pontos)  retrato %4d  conta %4d  aplica %4d" % [id, t.panos.size(), "+".join(t.panos.map(func(p): return str(p._p.size()))), s[0] / 120, s[1] / 120, s[2] / 120])
		t.queue_free()
		await get_tree().process_frame
	get_tree().quit()
