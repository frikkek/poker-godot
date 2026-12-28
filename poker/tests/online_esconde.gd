## Esconde-esconde online: objetos iguais nos três, disfarce, troca, provocação e o Beto entrando no meio. Abra 3 vezes no mesmo PC.
## Uso: Godot --headless --path poker res://tests/online_esconde.tscn -- host | Ana | Beto
extends "res://tests/online_arena.gd"


func _resumo() -> String:   # os objetos de mentira, em centímetros
	var s := ""
	for f in scene().E.falsos:
		s += "%d:%d,%d;" % [f.k, roundi(f.p.x * 10.0), roundi(f.p.z * 10.0)]
	return "%d/%d" % [scene().E.falsos.size(), hash(s)]


func _host() -> void:
	check(Net.host(PORTA) == "", "abriu a sala")
	_abre()
	check(await until(func(): return here() == "arena" and scene().R != null and de("Ana") != 0, 30.0), "a Ana entrou")
	var a := scene()
	a._regra("modo", "esconde")
	a._regra("mapa", "casa")
	a._regra("bichos", 2)
	a._regra("minutos", 2)
	a._regra("rodadas", 2)
	await pause(3.0)
	for b in a.bichos.values():
		b.parado = true
	a.comeca()
	for id in a.R.gente:   # eu procuro, os outros se escondem
		a.E._ja[id] = 0 if id == 1 else 5
	check(await until(func(): return a.E.rodada == 1 and a.E.falsos.size() > 40, 25.0), "a rodada começou")
	await pause(2.0)
	Net.lobby_event_send("ar_teste", [_resumo()])
	check(a.R.gente[de("Ana")].time == 1, "a Ana se esconde")
	var k: int = a.E.veste.get(de("Ana"), -1)
	check(await until(func(): return a.E.veste.get(de("Ana"), -1) != k, 12.0), "a Ana trocou de objeto")
	a.R.tempo = 0.3
	check(await until(func(): return a.E.fase == "procura", 5.0), "valendo")
	check(await until(func(): return de("Beto") != 0, 30.0), "o Beto entrou no meio")
	await pause(4.0)
	Net.lobby_event_send("ar_teste", [_resumo()])
	await pause(6.0)
	var ana := de("Ana")
	a.R.gente[ana].protegido = 0.0
	a._fere(ana, 1, 900.0, "escopeta", false, Vector3.ZERO, a.corpos[ana].global_position)
	check(await until(func(): return a.R.gente[ana].time == 0, 5.0), "acharam a Ana: agora ela procura")
	await pause(16.0)


func _friend() -> void:
	await pause(4.0 if me == "Ana" else 2.0)
	Net.joined.connect(func(_s): _abre())
	var recado := [""]
	Net.lobby_event.connect(func(k, d, _f):
		if k == "ar_teste":
			recado[0] = d[0])
	if me == "Beto":
		await pause(26.0)
	Net.join("127.0.0.1", PORTA)
	check(await until(func(): return here() == "arena" and de(me) != 0, 25.0), "entrei")
	var a := scene()
	check(await until(func(): return a.E.ativa and a.mapa_nome == "casa" and a.E.falsos.size() > 40, 30.0), "vejo os objetos")
	check(await until(func(): return recado[0] != "", 25.0), "o host mandou a lista")
	check(recado[0] == _resumo(), "os mesmos objetos: %s e %s" % [recado[0], _resumo()])
	if me == "Ana":
		check(await until(func(): return a.jogador.vivo and a.jogador.disfarce != null, 10.0), "virei objeto")
		var k: int = a.E.veste[a.eu]
		a.E.tecla(KEY_Q)
		check(await until(func(): return a.E.veste.get(a.eu, k) != k, 5.0), "troquei")
		check(await until(func(): return a.E.fase == "procura", 15.0), "valendo aqui também")
		a.E.tecla(KEY_T)
		check(await until(func(): return a.R.gente[a.eu].time == 0, 60.0), "me acharam: agora procuro")
		check(await until(func(): return a.jogador.vivo and a.jogador.disfarce == null, 10.0), "voltei como bicho")
		await pause(8.0)
	else:
		var ana := de("Ana")
		check(await until(func(): return a.corpos.has(ana) and a.corpos[ana].disfarce != null, 6.0), "vejo a Ana disfarçada")
		check(await until(func(): return a.R.gente[ana].time == 0 and a.corpos[ana].disfarce == null, 20.0), "vejo que acharam a Ana")
	await pause(1.0)
