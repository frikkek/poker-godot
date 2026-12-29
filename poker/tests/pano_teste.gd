extends Node3D
## Pano (capa, manto, sobretudo, jaleco): quanto entra no corpo parado, andando, virando e pulando. "-- [bichos,]"
const Toon := preload("res://scripts/toon.gd")
const Chars := preload("res://scripts/characters.gd")

func _ready() -> void:
	var args := OS.get_cmdline_user_args()
	var nomes: Array = Array(args[0].split(",")) if args.size() > 0 and not args[0].begins_with("--") else ["ziriguidum", "jubisco", "burro", "porco"]
	var ruins := 0
	for n: String in nomes:
		var t: Node3D = Toon.new()
		t.standing = true
		add_child(t)
		t.setup(Chars.by_id(n.replace("+", "####")), 1)
		await get_tree().process_frame
		print(n, " panos ", t.panos.size(), " casaco ", t.Roupas.peca(t.look, "casaco"), " costas ", t.Roupas.peca(t.look, "costas"))
		for q in t.panos:
			for modo in ["parado", "anda", "vira", "pula"]:
				var pior := 0.0
				for k in 150:
					match modo:
						"anda": t.position.z -= 0.035
						"vira": t.rotation.y += 0.09
						"pula": t.position.y = absf(sin(k * 0.08)) * 0.6
					await get_tree().process_frame
					if k > 30:
						pior = maxf(pior, q.dentro())
				t.position.y = 0.0
				var y := 9.0
				for p in q._p:
					y = minf(y, p.y)
				print("  %-7s %5.1f mm  barra em %.2f" % [modo, pior * 1000.0, y])
				ruins += 1 if pior > 0.012 else 0
		t.queue_free()
	print("PANO: ", "ok" if ruins == 0 else "%d ruins" % ruins)
	get_tree().quit()
