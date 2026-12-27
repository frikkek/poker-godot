## Jogo em inglês: abre uma tela, deixa correr e lista os textos que ninguém traduziu.
## Uso: --headless --path poker res://tests/idioma_teste.tscn -- <menu|lobby|main|domino|...> [segundos]
extends Node
const Idioma := preload("res://scripts/idioma.gd")


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var a := OS.get_cmdline_user_args()
	reparent(get_tree().root)
	get_tree().current_scene = null
	Settings.muda_idioma("en")
	assert(Idioma.t("Vez de Vó Cida...") == "Granny Cida's turn...")
	assert(Idioma.t("bichos de teste sem tradução") == "bichos de teste sem tradução")
	get_tree().change_scene_to_file("res://scenes/%s.tscn" % a[0])
	await get_tree().scene_changed
	var sc := get_tree().current_scene
	await get_tree().create_timer(1.0).timeout
	Engine.time_scale = 4.0
	if sc.has_method("_add_bot"):
		for k in 3:
			if sc._free_seat() != -1:
				sc._add_bot()
		if sc.has_method("new_hand"):
			sc.new_hand()
		else:
			sc._start_match()
		preload("res://scripts/mesa_viva.gd").troca(sc, sc.my_seat)   # um bicho joga por mim
	for n in sc.find_children("*", "PanelContainer", true, false):   # opções: passa por todas as abas
		if is_instance_valid(n) and n.get_script() == preload("res://scripts/ui/options_menu.gd"):
			for k in 8:
				n.abre(k)
				await get_tree().process_frame
				_varre(n)
			break
	await get_tree().create_timer(float(a[1]) if a.size() > 1 else 60.0).timeout
	_varre(get_tree().root)
	var l: Array = Idioma.faltam.keys()
	l.sort()
	for s: String in l:
		print("FALTA ", s.c_escape())
	print("FIM ", l.size())
	Settings.muda_idioma("pt")
	get_tree().quit()


## Também o que está escondido (dicas, listas, placas).
func _varre(n: Node) -> void:
	for p in ["text", "tooltip_text", "placeholder_text"]:
		if p in n and n.get(p) is String and n.get("auto_translate_mode") != Node.AUTO_TRANSLATE_MODE_DISABLED:
			Idioma.t(n.get(p))
	if n is OptionButton:
		for i in n.item_count:
			Idioma.t(n.get_item_text(i))
	for c in n.get_children():
		_varre(c)
