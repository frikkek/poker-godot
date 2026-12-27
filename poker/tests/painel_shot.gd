## Foto do quadro do botão "i" aberto em cada jogo: res://tests/painel_shot.tscn -- <main|domino|cartada|roulette|blackjack> <png>
extends Node


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var p := "res://scenes/main.tscn" if a[0] == "main" else "res://scenes/%s.tscn" % a[0]
	var c: Node = load(p).instantiate()
	add_child(c)
	await get_tree().create_timer(3.0).timeout
	for b: Button in c.find_children("*", "Button", true, false):
		if b.text == "Começar" and b.is_visible_in_tree():
			b.pressed.emit()
			break
	await get_tree().create_timer(5.0).timeout
	for b: Button in c.find_children("*", "Button", true, false):
		if b.icon != null and b.icon.resource_path.contains("/info"):
			b.pressed.emit()
	await get_tree().create_timer(0.6).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(a[1])
	get_tree().quit()
