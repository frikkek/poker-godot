## Confirmação de sair e botões do canto livres dos nomes, em todas as mesas. Com janela fotografa.
## res://tests/sair_teste.tscn -- <jogo> [<png>] --teste
extends Node

func _botao(n: Node, dica: String) -> Button:
	for b in n.find_children("*", "Button", true, false):
		if b.tooltip_text == dica and b.is_visible_in_tree():
			return b
	return null

func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var c: Control = load("res://scenes/%s.tscn" % a[0]).instantiate()
	add_child(c)
	await get_tree().create_timer(0.4).timeout
	if c.has_method("_start_match") or c.has_method("_start_solo"):   # o poker já começa sozinho
		for k in 5:
			c._add_bot()
		(c._start_match if c.has_method("_start_match") else c._start_solo).call()
	await get_tree().create_timer(2.0).timeout
	var ruim := 0
	var b := _botao(c, "Sair da mesa")
	var fx: Control = c.get("faixa") if c.get("faixa") != null else c.get("player_bar")
	if fx != null and b != null:
		var m: Rect2 = b.get_parent().get_global_rect()
		for q in fx.get_children():
			if q.get_global_rect().intersects(m):
				print("  ERRO botões em cima de ", q.get_global_rect(), " ", m)
				ruim += 1
	b.pressed.emit()
	await get_tree().process_frame
	var p := c.find_child("PedeSair", true, false)
	if p == null or not c.is_inside_tree():
		print("  ERRO não perguntou")
		ruim += 1
	elif a.size() > 1 and a[1].ends_with(".png"):
		await get_tree().create_timer(0.3).timeout
		get_viewport().get_texture().get_image().save_png(a[1])
	if p != null:
		p._fecha()
		await get_tree().process_frame
		ruim += int(c.find_child("PedeSair", true, false) != null)
	print("SAIR ", a[0], ": ", "OK" if ruim == 0 else "FALHOU")
	get_tree().quit(ruim)
