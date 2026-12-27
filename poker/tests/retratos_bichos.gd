## Gera assets/icons/bicho_<id>.png, o rosto de cada bicho (com janela): res://tests/retratos_bichos.tscn [-- ids]
extends Node


func _ready() -> void:
	var so := OS.get_cmdline_user_args()
	for c in preload("res://scripts/characters.gd").LIST:
		if so.size() == 0 or c.id in so:
			(await preload("res://scripts/ui/retrato.gd").foto(c)).save_png(ProjectSettings.globalize_path("res://assets/icons/bicho_%s.png" % c.id))
	get_tree().quit()
