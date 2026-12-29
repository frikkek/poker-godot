## Personagem de jogador não se repete: no salão (bichos, crupiê e DJ) e nas mesas. res://tests/repete_teste.tscn --teste (headless)
extends Node
const Chars := preload("res://scripts/characters.gd")
const Viva := preload("res://scripts/mesa_viva.gd")
var falhas := 0


func _ready() -> void:
	_run.call_deferred()


func _ok(certo: bool, o_que: String) -> void:
	if not certo:
		falhas += 1
	print("ok    " if certo else "FALHA ", o_que)


func _run() -> void:
	reparent(get_tree().root)
	get_tree().current_scene = null
	Settings.character = "tartaruga"
	get_tree().change_scene_to_file("res://scenes/lobby.tscn")
	await get_tree().scene_changed
	var L := get_tree().current_scene
	await get_tree().create_timer(1.0).timeout
	_ok(not "tartaruga" in Chars.ids_de(L.npc_ids), "eu não nasço com um bicho igual a mim")
	for id in [str(L.npc_ids[0]), "gata", "coaxo", str(L.npc_ids[3])]:
		Settings.character = id
		L._me_mudei(true)
		for n in L.npcs:   # em pé e de mãos vazias, para a troca poder acontecer já
			n.toon.stop_emote()
			n.toon.sitting = false
			if n.toon.carry != null:
				n.toon.carry.queue_free()
				n.toon.carry = null
			n.levando = 0
		await get_tree().create_timer(0.6).timeout
		var vistos: Array = L.npcs.map(func(n): return n.look)
		var todos: Array = vistos + [L._dealer_id, L.casa.discoteca.dj_id]
		_ok(not id in vistos, "virei %s: nenhum bicho igual (%s)" % [id, ",".join(vistos)])
		_ok(not id in todos, "virei %s: crupiê %s, DJ %s" % [id, L._dealer_id, L.casa.discoteca.dj_id])
		var unicos := {}
		for v in todos:
			unicos[v] = true
		_ok(unicos.size() == todos.size(), "virei %s: ninguém repetido na casa" % id)
	for c in ["main", "domino", "cartada", "blackjack", "roulette", "pavio", "sinuca", "donos"]:
		Settings.character = "tartaruga"
		get_tree().change_scene_to_file("res://scenes/%s.tscn" % c)
		await get_tree().scene_changed
		var M := get_tree().current_scene
		await get_tree().create_timer(0.8).timeout
		if "bot" not in M.kinds:
			M._add_bot()
		var s: int = M.kinds.find("bot")
		if s == -1:
			_ok(false, c + ": sem bicho para testar")
			continue
		M.looks[M.my_seat] = str(M.looks[s]).get_slice("#", 0) + "##algo"
		M._after_change()
		await get_tree().create_timer(0.3).timeout
		var ids := Chars.ids_de(M.looks.filter(func(v): return str(v) != "human"))
		var u := {}
		for v in ids:
			u[v] = true
		_ok(u.size() == ids.size(), "%s: ninguém repetido na mesa (%s)" % [c, ",".join(ids)])
	print("REPETE: ", falhas, " falhas")
	get_tree().quit(1 if falhas else 0)
