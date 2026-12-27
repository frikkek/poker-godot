## A música não pode parar nem trocar ao entrar e sair dos jogos. Uso: Godot --headless --path poker res://tests/musica_teste.tscn
extends Node
var falhas := 0


func ok(c: bool, n: String) -> void:
	print("  OK  " if c else "FALHOU ", n)
	if not c:
		falhas += 1


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	reparent(get_tree().root)
	get_tree().current_scene = null
	Net.leave()
	var M := load("res://scripts/musica.gd")
	var m: AudioStreamPlayer = M.pega()
	var pos := -1.0
	var nome := ""
	for c in ["lobby", "sinuca", "lobby", "main", "cartada", "lobby", "roulette", "lobby"]:
		get_tree().change_scene_to_file("res://scenes/%s.tscn" % c)
		await get_tree().scene_changed
		for _i in 40:
			await get_tree().process_frame
		await get_tree().create_timer(0.8).timeout
		var a := m.get_playback_position()
		ok(m == M.pega() and is_instance_valid(m), c + ": é o mesmo tocador")
		ok(m.playing and a > 0.0, "%s: tocando “%s” em %.1f s" % [c, m.titulo, a])
		if nome != "":
			ok(m.titulo == nome and a > pos, c + ": continuou de onde estava")
		pos = a
		nome = m.titulo
	# acabou bem na troca de cena: a próxima começa sozinha
	get_tree().change_scene_to_file("res://scenes/domino.tscn")
	m.finished.emit()
	await get_tree().scene_changed
	await get_tree().create_timer(1.0).timeout
	ok(m.playing, "acabou no meio da troca de tela e a próxima começou")
	# trocar de tela enquanto carrega não trava nem perde a música
	m.proxima()
	var t0 := Time.get_ticks_msec()
	get_tree().change_scene_to_file("res://scenes/lobby.tscn")
	await get_tree().scene_changed
	await get_tree().create_timer(3.0).timeout
	ok(m.playing, "trocou de tela com a música carregando (%d ms) e ela tocou" % (Time.get_ticks_msec() - t0))
	print("MUSICA: ", "tudo certo" if falhas == 0 else "%d falhas" % falhas)
	get_tree().quit(1 if falhas > 0 else 0)
