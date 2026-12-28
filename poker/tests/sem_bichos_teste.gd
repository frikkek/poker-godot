## Mundo sem bichos: ninguém andando, o DJ fica, e o pedido aparece na mesa. res://tests/sem_bichos_teste.tscn [-- <base.png>]
extends Node

var erros := 0


func ok(c: bool, t: String) -> void:
	print(("  ok " if c else "  ERRO ") + t)
	erros += 0 if c else 1


func espera(f: Callable, s: float) -> void:
	var t := 0.0
	while not f.call() and t < s:
		await get_tree().create_timer(0.1).timeout
		t += 0.1


func _ready() -> void:
	var a := Array(OS.get_cmdline_user_args()).filter(func(x): return x.ends_with(".png"))
	Net.sem_bichos = true
	var l: Node3D = (load("res://scenes/lobby.tscn") as PackedScene).instantiate()
	add_child(l)
	await espera(func(): return l.casa != null and l.casa._grade != null, 30.0)
	ok(l.npcs.is_empty(), "nenhum bicho andando (%d)" % l.npcs.size())
	ok(l.garcons.garcons.is_empty(), "nenhum garçom")
	ok(l.casa.find_children("*", "Node3D", true, false).size() > 100, "a casa está inteira")
	for k in [6, 0, 10]:
		var s: Dictionary = l.seats.filter(func(x): return x.who == null and not l.garcons.mesa_de(x.pos).is_empty() and x.pos.y > -1.0).pick_random()
		l._toggle_sit(s)
		ok(not l.garcons.opcao().is_empty(), "sentado, o F abre o cardápio")
		l.garcons.pede(k)
		var tipo: String = l.garcons.MENU[k]
		var achou := func() -> bool:
			return l.coisas.lista.values().any(func(c): return c.tipo == tipo and c.corpo.global_position.distance_to(s.pos) < 1.4)
		await espera(achou, 5.0)
		ok(achou.call(), "%s apareceu na mesa" % tipo)
		if k == 6 and not a.is_empty():
			l.pitch = -0.5
			await get_tree().create_timer(0.6).timeout
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_png(a[0])
		l._stand_up() if l.has_method("_stand_up") else l._toggle_sit(s)
		await get_tree().create_timer(1.0).timeout
	await get_tree().create_timer(6.0).timeout   # conversas e eventos sem ninguém não podem dar erro
	print("SEM BICHOS: ", "OK" if erros == 0 else "FALHOU %d" % erros)
	get_tree().quit(erros)
