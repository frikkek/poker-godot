## Roupa e nick trocados no guarda-roupa do salão: o meu boneco muda na hora e os amigos veem.
## Uso (3 cópias): --headless --path poker res://tests/online_roupa.tscn -- host|Ana|Beto
extends "res://tests/online.gd"


func _achei(l: Node3D, nome: String, bicho: String) -> bool:
	return l.remotes.values().any(func(r): return r.name == nome and r.tag.text == nome and r.toon.look.id == bicho)


func _troca(l: Node3D, bicho: String, nome: String) -> void:
	l._equip("escopeta")
	l.abre_armario()
	var velho: Node3D = l.toon
	Settings.character = bicho
	l.armario._changed()
	check(l.toon != velho and l.toon.look.id == bicho and l.item == "", "meu boneco trocou na hora")
	var nick: LineEdit = l.armario.find_children("*", "LineEdit", true, false)[0]
	nick.text = nome
	nick.text_changed.emit(nome)
	check(Settings.player_name == nome, "nick novo: " + nome)
	await pause(1.0)
	l._equip("escopeta")
	check(l.arma != null and l.arma.is_inside_tree(), "a arma volta para a mão nova")


func _host() -> void:
	check(Net.start_group("lobby") == "", "abriu o mundo")
	await until(func(): return scene() != null and here() == "lobby" and scene().remotes.size() == 2, 25.0)
	var l := scene()
	check(await until(func(): return _achei(l, "Aninha", "porco"), 20.0), "vejo a Ana de porco com o nick novo")
	say(str(l.roster.values().map(func(r): return [r[0], str(r[1]).left(20)])))
	await _troca(l, "gata", "Chefe")
	await pause(6.0)


func _friend() -> void:
	await pause(2.0)
	Net.joined.connect(func(s):
		Net.my_seat = s
		get_tree().change_scene_to_file(Net.SCENES[Net.game]))
	Net.join("127.0.0.1")
	await until(func(): return here() == "lobby" and scene().remotes.size() >= 2, 20.0)
	var l := scene()
	await pause(1.5)
	if me == "Ana":
		await _troca(l, "porco", "Aninha")
	else:
		check(await until(func(): return _achei(l, "Aninha", "porco"), 15.0), "vejo a Ana de porco com o nick novo")
	check(await until(func(): return _achei(l, "Chefe", "gata"), 15.0), "vejo o dono do mundo de gata com o nick novo")
	await pause(1.0)
