## Rabo: parado, andando em círculo, virando e pulando, mede quanto cada um entra no próprio corpo (mm) e quanto a ponta saiu do repouso.
## Uso: --headless --path poker res://tests/rabo_teste.tscn -- [bichos,] [ver] --teste
extends Node3D
const Toon := preload("res://scripts/toon.gd")
const Chars := preload("res://scripts/characters.gd")
const Rabo := preload("res://scripts/rabo.gd")


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var ids: Array = []
	if a.size() > 0 and not a[0].begins_with("--") and a[0] != "ver":
		ids = Array(a[0].split(","))
	else:
		for c in Chars.LIST:
			ids.append(c.id)
	var ruim := 0
	for id in ids:
		var t := Toon.new()
		t.standing = true
		t.setup(Chars.by_id(id), 1)
		add_child(t)
		t.set_process(false)
		if t.rabo == null:
			t.queue_free()
			continue
		var r: Rabo = t.rabo
		var linha := "%-10s" % id
		for fase in ["parado", "anda", "vira", "pula"]:
			var pior := 0.0
			var lugar := ""
			for f in 240:
				match fase:
					"anda": t.position = Vector3(sin(f * 0.03), 0, cos(f * 0.03)) * 1.4; t.rotation.y = f * 0.03 - PI / 2
					"vira": t.rotation.y += 0.12 * signf(sin(f * 0.08))
					"pula": t.position.y = absf(sin(f * 0.09)) * 0.8
				t._process(1.0 / 60.0)
				if f > 60:
					var e: float = r.dentro()
					if e > pior:
						pior = e
						lugar = r.onde
			if fase == "parado" and "ver" in a:
				for i in r.ult + 1:
					print("   v%d base %s agora %s" % [i, r._base[i].snapped(Vector3.ONE * 0.01), r._p[i].snapped(Vector3.ONE * 0.01)])
			linha += "  %s %4.1f (%s)" % [fase, pior * 1000.0, lugar]
			ruim += int(pior > 0.012)
		print(linha)
		t.free()
	print("RABO: %s (%d ruins)" % ["ok" if ruim == 0 else "FALHOU", ruim])
	get_tree().quit()
