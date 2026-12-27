## Ligação ouvida por quem está do lado. 3 cópias juntas: res://tests/telefone_teste.tscn -- host | Ana | Beto --fake-voice
## Ana liga para o Beto; o host, colado na Ana, escuta o Beto pelo aparelho dela; longe, não escuta. Depois ela liga para um bicho.
extends "res://tests/online.gd"



func _host() -> void:
	Settings.bot_voice = 1
	check(Net.start_group("lobby") == "", "abriu o mundo")
	await until(func(): return scene() != null and here() == "lobby" and scene().remotes.size() == 2, 25.0)
	var l := scene()
	var ana := 0
	for i in l.remotes:
		if l.remotes[i].name == "Ana":
			ana = i
	check(ana != 0, "Ana está no salão")
	l.player.global_position = Vector3(4.0, 0.05, 3.2)
	check(await until(func(): return l.cel._linha.has(ana), 15.0), "sei que a Ana está na linha: " + str(l.cel._linha))
	check(await until(func(): return l.cel._fora.has(ana) and l.cel._fora[ana].last_heard > 0.0, 5.0), "escuto o Beto pelo telefone da Ana")
	if l.cel._fora.has(ana):
		var d: float = l.cel._fora[ana].global_position.distance_to(l.remotes[ana].toon.head.global_position)
		check(d < 0.3, "o som sai do aparelho dela (%.2f m da cabeça)" % d)
	l.player.global_position = Vector3(-6.0, 0.05, 3.2)
	await pause(1.0)
	var antes: float = l.cel._fora[ana].last_heard
	await pause(1.0)
	check(l.cel._fora[ana].last_heard == antes, "de longe não escuto")
	l.player.global_position = Vector3(4.0, 0.05, 3.2)
	check(await until(func(): return l.cel._linha.get(ana, [""])[0] == "tartaruga", 15.0), "agora ela fala com um bicho")
	check(await until(func(): return l.cel._fora[ana].get_children().any(func(n): return n is AudioStreamPlayer3D and n != l.cel._fora[ana].player and n.playing), 14.0), "escuto o bicho pelo telefone dela")
	check(await until(func(): return not l.cel._linha.has(ana), 14.0), "desligou: silêncio")
	await pause(1.0)


func _friend() -> void:
	await pause(2.0)
	Net.joined.connect(func(s):
		Net.my_seat = s
		get_tree().change_scene_to_file(Net.SCENES[Net.game]))
	Net.join("127.0.0.1")
	await until(func(): return here() == "lobby" and scene().remotes.size() >= 2, 20.0)
	var l := scene()
	l.player.global_position = Vector3(4.0, 0.05, 4.2) if me == "Ana" else Vector3(-26.0, 0.05, -4.0)
	await pause(2.0)
	if me == "Beto":
		check(await until(func(): return l.cel.opcao().has("act"), 15.0), "tocou")
		l.cel.atende()
		await until(func(): return Net.mode == Net.Mode.SOLO, 40.0)
		return
	var beto := 0
	for i in l.remotes:
		if l.remotes[i].name == "Beto":
			beto = i
	l._equip("celular")
	l.cel.liga("p%d" % beto)
	check(await until(func(): return l.cel.em_ligacao(), 10.0), "Beto atendeu")
	await pause(7.0)
	l.cel.desliga()
	await pause(2.2)
	l.cel.liga("tartaruga")
	check(await until(func(): return l.cel.em_ligacao(), 10.0), "o bicho atendeu")
	await pause(6.0)
	l.cel.desliga()
	await until(func(): return Net.mode == Net.Mode.SOLO, 15.0)
