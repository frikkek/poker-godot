## Gera assets/icons/bicho_<id>.png (rosto e ombros) e cabeca_<id>.png (só a cabeça, de frente, para o mapa), com janela: res://tests/retratos_bichos.tscn [-- ids]
extends Node


func _ready() -> void:
	var so := OS.get_cmdline_user_args()
	var so_mapa := so.has("--mapa")   # só as cabecinhas
	if so_mapa:
		so.remove_at(so.find("--mapa"))
	var Chars := preload("res://scripts/characters.gd")
	for c in Chars.LIST + [Chars.HUMAN]:
		if so.size() == 0 or c.id in so:
			(await preload("res://scripts/ui/retrato.gd").foto(c, PackedByteArray(), true)).save_png(ProjectSettings.globalize_path("res://assets/icons/cabeca_%s.png" % c.id))
	for c in Chars.LIST if not so_mapa else []:
		if so.size() == 0 or c.id in so:
			(await preload("res://scripts/ui/retrato.gd").foto(c)).save_png(ProjectSettings.globalize_path("res://assets/icons/bicho_%s.png" % c.id))
	get_tree().quit()
