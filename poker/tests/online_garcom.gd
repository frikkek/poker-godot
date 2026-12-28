## Restaurante e discoteca online: a Ana senta e pede, o host manda o garçom, todos veem a bandeja, o prato e a música trocada.
## Uso (3 cópias): --headless --path poker res://tests/online_garcom.tscn -- host|Ana|Beto
extends "res://tests/online.gd"
const Musica := preload("res://scripts/musica.gd")


func _prato(l: Node3D) -> bool:
	return l.coisas.lista.values().any(func(d): return d.tipo == "pizza")


func _host() -> void:
	check(Net.start_group("lobby") == "", "abriu o mundo")
	await until(func(): return scene() != null and here() == "lobby" and scene().remotes.size() == 2, 25.0)
	var l := scene()
	check(await until(func(): return l.garcons.garcons.any(func(g): return g.n.levando == 11), 70.0), "o garçom leva a pizza da Ana")
	check(await until(func(): return _prato(l), 40.0), "servida")
	await pause(1.0)
	l.casa.muda("disco_m", 3)
	l.casa.muda("disco_l", 2)
	await until(func(): return l.casa.estado.get("disco_f", 0) == 1 or l.remotes.is_empty(), 15.0)
	await pause(2.0)


func _friend() -> void:
	await pause(2.0)
	Net.joined.connect(func(s):
		Net.my_seat = s
		get_tree().change_scene_to_file(Net.SCENES[Net.game]))
	Net.join("127.0.0.1")
	await until(func(): return here() == "lobby" and scene().remotes.size() >= 2 and scene().npcs.size() == 9, 20.0)
	var l := scene()
	check(l.npcs.size() == 9, "nove bichos no salão")
	await pause(1.0)
	if me == "Ana":
		var s: Dictionary = l.seats.filter(func(x): return not l.garcons.mesa_de(x.pos).is_empty() and x.who == null and absf(x.pos.z) > 2.0)[0]
		l._toggle_sit(s)
		await pause(0.5)
		l.garcons.pede(8)
	check(await until(func(): return l.npcs.any(func(n): return n.levando == 11), 70.0), "vejo o garçom com a pizza na bandeja")
	check(await until(func(): return _prato(l), 40.0), "vejo a pizza na mesa")
	check(await until(func(): return int(l.casa.estado.get("disco_m", 0)) == 3 and int(l.casa.estado.get("disco_l", 0)) == 2 and Musica.pega().pulos == 3, 10.0), "a música e as luzes mudaram aqui também")
	await pause(1.0)
