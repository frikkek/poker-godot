## Fotos reais de espera e partida para procurar sobreposições, sem alterar as opções.
## res://tests/interface_teste.tscn --teste -- <pasta> <cena>
extends Node

const Chat := preload("res://scripts/ui/chat.gd")
var prefixo := ""


func _ready() -> void:
	_run.call_deferred()


func _foto(etapa: String) -> void:
	await get_tree().create_timer(0.28).timeout
	await RenderingServer.frame_post_draw
	var im := get_viewport().get_texture().get_image()
	im.save_png(prefixo + "_" + etapa + ".png")
	if Chat.aberto:
		var painel: Rect2 = Chat.eu._painel.get_global_rect()
		for b in get_tree().current_scene.find_children("*", "BaseButton", true, false):
			if b.is_visible_in_tree() and painel.intersects(b.get_global_rect()):
				print("CHAT ", etapa, " cobre ", b.get_path(), " ", b.tooltip_text.left(45))


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	var jogo := args[1]
	prefixo = args[0].path_join(jogo)
	seed(13)
	reparent(get_tree().root)
	get_tree().current_scene = null
	get_tree().change_scene_to_file("res://scenes/%s.tscn" % jogo)
	await get_tree().scene_changed
	var cena := get_tree().current_scene
	await get_tree().create_timer(1.0).timeout
	if cena.has_method("_add_bot"):
		for i in (1 if jogo == "sinuca" else 3):
			cena._add_bot()
	await _foto("espera")
	if jogo == "main":
		cena.new_hand()
	elif jogo == "arena":
		cena._regra("bichos", 3)
		cena.comeca()
	elif cena.has_method("_start_match"):
		cena._start_match()
	await get_tree().create_timer(7.5 if jogo == "pavio" else 1.6).timeout
	await _foto("partida")
	Chat.eu.entra("Ana", "Vamos jogar mais uma rodada?", true)
	Chat.eu.entra("Beto", "Só falta o pessoal entrar na mesa.", true)
	Chat.eu._abre()
	await _foto("chat")
	get_window().size = Vector2i(1280, 960)
	get_window().position = Vector2i(-4000, -4000)
	await _foto("chat43")
	get_tree().quit()
