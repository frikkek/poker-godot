## Levantar da cadeira online: a Ana levanta com bebida, o Beto e o host veem; ela senta, põe no porta-copo e bebe.
## Uso (3 cópias): --headless --path poker res://tests/online_levanta.tscn -- host|Ana|Beto
extends "res://tests/online.gd"


func _lev() -> Node:
	return preload("res://scripts/levanta.gd")._atual


func _host() -> void:
	check(Net.start_group("cartada") == "", "abriu a cartada")
	check(await until(func(): return here() == "cartada" and Net.members.size() == 2, 20.0), "dois amigos entraram")
	await pause(1.5)
	scene()._add_bot()
	scene()._start_match()
	await _olha()


func _olha() -> void:
	var c := scene()
	await pause(1.0)
	var ana: int = c.names.find("Ana")
	var L := _lev()
	check(await until(func(): return L.outros.has(ana), 8.0), "vejo a Ana de pé")
	check(not L._sentado(ana).visible, "a cadeira dela ficou vazia")
	check(await until(func(): return L.outros.has(ana) and int(L.outros[ana].tipo) == 3, 8.0), "vejo a garrafa na mão dela")
	check(L.outros.has(ana) and L.outros[ana].boneco.position.distance_to(Vector3(3.2, 0, 2.3)) < 0.5, "ela está perto do carrinho")
	check(await until(func(): return not L.outros.has(ana) and L.copos.has(ana), 8.0), "ela sentou e a garrafa foi para o porta-copo")
	check(await until(func(): return not L.copos[ana].no.visible, 6.0), "vejo o gole dela sentada")
	await pause(3.0)


func _friend() -> void:
	await pause(2.0 if me == "Ana" else 3.0)
	Net.joined.connect(func(s):
		Net.my_seat = s
		get_tree().change_scene_to_file(Net.SCENES[Net.game]))
	Net.join_failed.connect(func(r): say("não entrou: " + r))
	Net.join("127.0.0.1")
	check(await until(func(): return here() == "cartada" and scene().game != null and not scene().state.get("lobby", true) or here() == "cartada" and not scene().state.is_empty() and not scene().state.get("lobby", true), 20.0), "partida começou")
	if me != "Ana":
		await _olha()
		return
	await pause(2.0)
	var L := _lev()
	L.levanta()
	await pause(1.0)
	L.pos = Vector3(3.2, 0, 2.3)
	L.yaw = -PI / 2
	await pause(1.0)
	L.na_mao = 3
	L.goles = 5
	L._na_mao(L.boneco, 3)
	await pause(2.0)
	check(L.de_pe, "andando com a garrafa")
	L.senta()
	await pause(2.0)
	check(L.copos.has(scene().my_seat), "sentei com ela")
	L.gole()
	await pause(3.5)
