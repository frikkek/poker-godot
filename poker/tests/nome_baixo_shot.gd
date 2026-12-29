## Opção "Nomes e falas": em cima da cabeça e no chat: res://tests/nome_baixo_shot.tscn --teste -- <base.png>  (com janela: _cima, _chat e _menu)
extends Node


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var l: Node3D = (load("res://scenes/lobby.tscn") as PackedScene).instantiate()
	get_tree().root.add_child.call_deferred(l)
	await get_tree().create_timer(3.0).timeout
	get_tree().current_scene = l
	var ruins := 0
	for modo in 2:
		Settings.onde_fala(modo == 1)
		var n: Node3D = l.npcs[0]
		n.set_physics_process(false)
		n.set_process(false)
		n.global_position = Vector3(0, 0.05, 5.0)
		l.player.global_position = Vector3(0, 0.05, 6.6)
		l.yaw = 0.0
		l.pitch = -0.05
		n.toon.rotation.y = PI
		n.rotation.y = 0.0
		await get_tree().create_timer(0.6).timeout
		n.say("Rapaz, hoje eu vim só pra olhar. Mentira, vou apostar tudo.", 3.0)
		if modo == 1:
			l.npcs[1].global_position = l.player.global_position + Vector3(2, 0, 2)
			l.npcs[1].say("Aposta tudo que eu te empresto a cadeira.", 3.0)
		await get_tree().create_timer(0.5).timeout
		get_viewport().get_texture().get_image().save_png(a[0].replace(".png", ["_cima.png", "_chat.png"][modo]))
		var certo: bool = (n._say.visible and n._tag.layers == 1 and l.nome_baixo.text == "") if modo == 0 else (n._say.text == "" or not n._say.visible or modo == 0) and n._tag.layers == 0 and l.nome_baixo.text != "" and l.get_node_or_null("Papo") != null
		print("modo ", modo, "  balao ", n._say.visible, "  etiqueta ", n._tag.layers, "  embaixo '", l.nome_baixo.text, "'  dica '", l.hint.text, "'")
		ruins += int(not certo)
		n._say.visible = false
	l.ordens.abre(l.npcs[0])
	await get_tree().create_timer(0.3).timeout
	get_viewport().get_texture().get_image().save_png(a[0].replace(".png", "_menu.png"))
	print("RESULTADO: ", "OK" if ruins == 0 else "%d FALHAS" % ruins)
	get_tree().quit(ruins)
