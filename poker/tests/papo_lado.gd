## Chatzinho das falas: res://tests/papo_lado.tscn -- <base.png> [en]  (com janela: fotos fechado, com falas e aberto)
extends Node

const En := preload("res://scripts/idioma.gd")


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	En.usa("en" if "en" in a else "pt")
	var c: Node = (load("res://scenes/%s.tscn" % ("main" if "main" in a else "domino")) as PackedScene).instantiate()
	add_child(c)
	await get_tree().create_timer(4.0).timeout
	var P := preload("res://scripts/ui/papo.gd")
	for f in [["tartaruga", "lose"], ["guaxinim", "win"], ["coruja", "raise"], ["tartaruga", "greet"]]:
		P.diz(c, f[0], preload("res://scripts/characters.gd").line(f[0], f[1]))
	await get_tree().create_timer(0.5).timeout
	_foto(a[0].replace(".png", "_1.png"))
	c.get_node("Papo")._prende()
	await get_tree().create_timer(0.4).timeout
	_foto(a[0].replace(".png", "_2.png"))
	print("espia: ", c.get_node("Papo")._espia.visible, "  linhas: ", c.get_node("Papo").linhas)
	get_tree().quit()


func _foto(p: String) -> void:
	get_viewport().get_texture().get_image().save_png(p)
