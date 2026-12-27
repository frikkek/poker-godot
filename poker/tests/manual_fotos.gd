## Fotos do Manual da Casa (tools/manual): res://tests/manual_fotos.tscn -- <pasta de saída>  (com janela)
extends Node


func _foto(p: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(p)


func _ready() -> void:
	var pasta := OS.get_cmdline_user_args()[0]
	Settings.player_name = "Você"
	Settings.character = "jubisco"
	Settings.visual = {}
	Settings.hat = ""
	Settings.bot_voice = 0
	for j in ["main", "blackjack", "roulette", "domino", "cartada", "sinuca", "pavio", "lobby"]:
		var sc: Node = (load("res://scenes/%s.tscn" % j) as PackedScene).instantiate()
		add_child(sc)
		await get_tree().create_timer(1.5).timeout
		if j == "main":
			await get_tree().create_timer(3.0).timeout
			await _foto(pasta + "/poker.png")
			sc._toggle_cheat()
			await get_tree().create_timer(0.4).timeout
			await _foto(pasta + "/maos.png")
		elif j == "lobby":
			sc.player.global_position = Vector3(0, 0.05, 6)
			await get_tree().create_timer(1.0).timeout
			await _foto(pasta + "/salao.png")
		else:
			if j in ["domino", "cartada"]:
				sc._add_bot()
				sc._add_bot()
			if j == "sinuca":
				sc._add_bot()
			sc._after_change()
			sc._start_match()
			await get_tree().create_timer(5.0 if j != "pavio" else 9.0).timeout
			await _foto(pasta + "/%s.png" % j)
		sc.queue_free()
		await get_tree().create_timer(0.2).timeout
	get_tree().quit()
