## Chat aberto e microfone em cima de cada jogo. Uso (com janela): res://tests/chat_lugar.tscn --teste -- <png> <cena>
extends Node
func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	add_child((load("res://scenes/%s.tscn" % a[1]) as PackedScene).instantiate())
	var m: CanvasLayer = load("res://scripts/ui/mic_aviso.gd").new()
	add_child(m)
	await get_tree().create_timer(6.0).timeout
	var c: CanvasLayer = load("res://scripts/ui/chat.gd").eu
	c.entra("Ana", "bora um poker?", true)
	c.entra("Vó Cida", "Oi, meu neto! Senta aqui.", false)
	c._abre()
	await get_tree().create_timer(0.4).timeout
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(a[0])
	get_tree().quit()
