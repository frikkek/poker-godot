## Escolher o bicho da mesa, nos 7 jogos: sorteio não repete sempre o mesmo e o escolhido senta. Uso: res://tests/escolhe_teste.tscn [-- <base.png>]
extends Node
const Chars := preload("res://scripts/characters.gd")
const Escolhe := preload("res://scripts/ui/escolhe_bicho.gd")
var falhas := 0


func ok(c: bool, s: String) -> void:
	print(("  OK  " if c else "FALHOU ") + s)
	falhas += 0 if c else 1


func _ready() -> void:
	var foto := OS.get_cmdline_user_args()[0] if OS.get_cmdline_user_args().size() > 0 else ""
	var vistos := {}
	for _i in 60:
		vistos[Chars.sorteia(["vo", "maca#x"], ["maca"]).id] = true
	ok(vistos.size() > 12 and not vistos.has("maca"), "sorteio variado (%d bichos em 60 vezes)" % vistos.size())
	ok(Chars.sorteia(Chars.LIST.map(func(c): return c.id)).is_empty(), "sem ninguém sobrando não inventa")
	if foto != "":   # eu enfeitado: o retrato da sala de espera tem que mostrar
		const Roupas := preload("res://scripts/roupas.gd")
		Settings.character = "jubisco"
		for campo in ["hat", "rosto", "camisa"]:
			var o: Array = Roupas.opcoes(campo).keys().filter(func(x): return x != "")
			if campo == "hat":
				Settings.hat = o[3]
			else:
				Settings.visual[campo] = o[2]
		print("visual: ", Settings.look_key())
	for j in ["domino", "blackjack", "cartada", "roulette", "sinuca", "pavio", "main"]:
		var sc: Node = (load("res://scenes/%s.tscn" % j) as PackedScene).instantiate()
		if foto != "" and j == "cartada":
			Settings.character = "human"
		add_child(sc)
		await get_tree().create_timer(1.2).timeout
		var fora: Array = {"blackjack": ["maca"], "roulette": [sc.get("DEALER_ID")]}.get(j, [])
		var livre: Array = Chars.LIST.filter(func(c): return not c.id in Chars.ids_de(sc.looks) and not c.id in fora)
		var quero: Dictionary = livre[-1]
		for b in sc.find_children("*", "Button", true, false):
			if (b as Button).text == "Escolher" or (j == "main" and b == sc.btn_add_bot):
				b.pressed.emit()
				break
		await get_tree().process_frame
		var q: Node = sc.find_child("EscolheBicho", true, false)
		ok(q != null, j + ": o quadro abre")
		if q != null:
			if foto != "":
				await get_tree().create_timer(0.4).timeout
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(foto.get_basename() + "_%s.png" % j)
			for b in q.find_children("*", "Button", true, false):
				if (b as Button).text == quero.name:
					ok(not b.disabled, j + ": %s está livre" % quero.name)
					b.pressed.emit()
					break
			await get_tree().create_timer(1.0).timeout
			ok(quero.id in sc.looks, j + ": %s sentou" % quero.name)
			ok(sc.find_child("EscolheBicho", true, false) == null, j + ": o quadro fechou")
			if foto != "":
				await RenderingServer.frame_post_draw
				get_viewport().get_texture().get_image().save_png(foto.get_basename() + "_%s2.png" % j)
		sc.queue_free()
		await get_tree().create_timer(0.3).timeout
	print("ESCOLHE: %d falhas" % falhas)
	get_tree().quit()
