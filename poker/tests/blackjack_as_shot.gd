## Blackjack com Ás: tela antes e depois da carta que faz o Ás valer 1. res://tests/blackjack_as_shot.tscn -- <base png>
extends Node


func _ready() -> void:
	var sc: Node = (load("res://scenes/blackjack.tscn") as PackedScene).instantiate()
	add_child(sc)
	await get_tree().create_timer(0.8).timeout
	sc._start_match()
	var g: RefCounted = sc.game
	var eu: int = sc.order.find(sc.my_seat)
	for i in g.players.size():
		g.players[i].hand = ["As", "5d"] if i == eu else ["9c", "8h"]
		g.players[i].bet = 50
		g.players[i].state = "turn" if i == eu else "stood"
	g.dealer = ["Kd", "7c"]
	g.phase = "play"
	g.to_act = eu
	sc.set_process(false)
	sc.state = g.snapshot()
	sc.state["lobby"] = false
	for k in 2:
		if k == 1:
			g.players[eu].hand.append("8c")
			sc.state = g.snapshot()
			sc.state["lobby"] = false
		sc._draw_cards()
		await get_tree().create_timer(1.6).timeout
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[0] + str(k) + ".png")
	get_tree().quit()
