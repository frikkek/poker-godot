## Quanto custa (ms) atualizar cada mesa e as primeiras vezes de cada som/voz. Uso: Godot --headless --path poker res://tests/custo_teste.tscn
extends Node


func _ready() -> void:
	_run.call_deferred()


func mede(nome: String, f: Callable) -> float:
	var t := Time.get_ticks_usec()
	f.call()
	var ms := (Time.get_ticks_usec() - t) / 1000.0
	print("   %-34s %7.1f ms" % [nome, ms])
	return ms


func _run() -> void:
	reparent(get_tree().root)
	get_tree().current_scene = null
	Net.leave()
	var F := load("res://scripts/fala.gd")
	mede("vozes do sistema", func(): F._load_voices())
	mede("bichês de uma frase", func(): F.biches("Rapaz, eu vou apostar tudo nessa rodada!", 1.0, "gata"))
	mede("rosto do jogador", func(): Settings.load_face())
	for c in ["main", "roulette", "blackjack", "cartada", "domino", "sinuca", "lobby"]:
		var t0 := Time.get_ticks_usec()
		var p: PackedScene = load("res://scenes/%s.tscn" % c)
		var t1 := Time.get_ticks_usec()
		var n := p.instantiate()
		var t2 := Time.get_ticks_usec()
		get_tree().root.add_child(n)
		get_tree().current_scene = n
		var t3 := Time.get_ticks_usec()
		print("== %s: carregar %d, montar %d, _ready %d ms" % [c, (t1 - t0) / 1000, (t2 - t1) / 1000, (t3 - t2) / 1000])
		await get_tree().create_timer(3.0).timeout
		for f in ["refresh", "_refresh", "_apply_faces", "_draw_chips", "_update_hud", "_render", "_redraw"]:
			if n.has_method(f) and n.get_method_argument_count(f) == 0:
				mede(f + " 1ª", func(): n.call(f))
				mede(f + " 2ª", func(): n.call(f))
		n.queue_free()
		get_tree().current_scene = null
		await get_tree().process_frame
		await get_tree().process_frame
	get_tree().quit()
