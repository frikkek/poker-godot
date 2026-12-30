## Arena online: times, tiro que acerta, morte, volta, placar igual nos três, mapa trocado e entrar no meio. Abra 3 vezes no mesmo PC.
## Uso: Godot --headless --path poker res://tests/online_arena.tscn -- host | Ana | Beto
## (o Beto só entra com a partida andando)
extends "res://tests/online.gd"

const PORTA := 7791
const CENA := "res://scenes/arena.tscn"


func _abre() -> void:
	Net.game = "arena"
	get_tree().change_scene_to_file(CENA)


func placar() -> String:
	var l: Array = []
	for id in scene().R.gente:
		var f: Dictionary = scene().R.gente[id]
		l.append("%s/%d/%d/%d" % [f.nome, f.time, f.abates, f.quedas])
	l.sort()
	return " ".join(l)


func de(nome: String) -> int:
	for id in scene().R.gente:
		if scene().R.gente[id].nome == nome:
			return id
	return 0


func _host() -> void:
	check(Net.host(PORTA) == "", "abriu a sala")
	_abre()
	check(await until(func(): return here() == "arena" and scene().R != null and de("Ana") != 0, 30.0), "a Ana entrou")
	var a := scene()
	a._regra("bichos", 2)
	a._regra("mapa", "vegas")
	a._regra("alvo", 50)
	a._regra("mapa", "lua")
	check(a.R.regras.mapa in ["vegas", "oeste"], "mapa inventado não vale")
	a._regra("mapa", "vegas")
	a.pede("time", [0])
	check(await until(func(): return a.R.gente[de("Ana")].time == 1, 15.0), "a Ana escolheu o time")
	await pause(1.0)
	a.comeca()
	check(a.R.fase == "jogo", "começou")
	for b in a.bichos.values():   # bichos quietos: a conta fica certa
		b.parado = true
	await until(func(): return a.jogador.vivo and a.corpos[de("Ana")].vivo, 6.0)
	a.jogador.teste = {}
	check(await until(func(): return a.R.gente[1].quedas == 1, 25.0), "a Ana me derrubou")
	check(await until(func(): return a.jogador.vivo, 6.0), "voltei")
	check(a.R.gente[de("Ana")].abates == 1, "o ponto foi dela")
	check(await until(func(): return de("Beto") != 0 and a.R.gente[de("Beto")].vivo, 35.0), "o Beto entrou no meio e nasceu")
	check(a.R.gente[de("Beto")].time in [0, 1], "e já com time")
	await pause(3.0)
	var certo := placar()
	Net.lobby_event_send("ar_teste", [certo])
	await pause(4.0)
	var antes: int = a.R.gente.size()
	var id_beto := de("Beto")
	a.R.gente[id_beto].pontos = 7
	Net.multiplayer.multiplayer_peer.disconnect_peer(id_beto)
	check(await until(func(): return not a.R.gente.has(id_beto), 5.0) and a.R.fase == "jogo" and a.R.gente.size() <= antes, "o Beto caiu e a partida seguiu")
	check(await until(func(): return de("Beto") != 0, 15.0), "e ele voltou sozinho")
	if de("Beto") != 0:
		check(a.R.gente[de("Beto")].pontos == 7, "voltou com a pontuação")
	await pause(1.0)


func _friend() -> void:
	await pause(4.0 if me == "Ana" else 2.0)
	Net.joined.connect(func(_s): _abre())
	Net.join_failed.connect(func(r): say("não entrou: " + r))
	var recado := [""]
	Net.lobby_event.connect(func(k, d, _f):
		if k == "ar_teste":
			recado[0] = d[0])
	if me == "Beto":
		await pause(24.0)
	Net.join("127.0.0.1", PORTA)
	check(await until(func(): return here() == "arena" and de(me) != 0, 25.0), "entrei")
	var a := scene()
	if me == "Ana":
		a.pede("time", [1])
		a.pede("time", [NAN])
		a.pede("tiro", [0, NAN, 0, 0, 0, 0, 1, []])
		a.pede("arma", ["fuzil"])
		check(await until(func(): return a.mapa_nome == "vegas", 15.0), "o mapa trocou aqui também")
		check(await until(func(): return a.jogador.vivo and a.corpos[1].vivo, 20.0), "nasci")
		await pause(2.8)   # passa a proteção
		var bala: int = a.jogador.pente.fuzil
		var alvo: Node3D = a.corpos[1]
		# chega na frente do host (o host anda parado): mais rápido que o passo permitido é recusado, então vai a pé pelo caminho
		var rota: PackedVector3Array = a.mapa.caminho(a.jogador.global_position, alvo.alvo_pos)
		var k := 0
		var t := 0.0
		while t < 14.0 and a.jogador.vivo and k < rota.size() and not (a.jogador.global_position.distance_to(alvo.global_position) < 14.0 and a.livre(a.jogador.olho(), alvo.global_position + Vector3(0, 0.9, 0))):
			a.jogador.global_position = a.jogador.global_position.move_toward(rota[k] + Vector3(0, 0.03, 0), 0.13)
			if a.jogador.global_position.distance_to(rota[k]) < 0.2:
				k += 1
			await get_tree().physics_frame
			t += 1.0 / 60.0
		say("a %.1f m do host" % a.jogador.global_position.distance_to(alvo.global_position))
		for n in 36:
			if not alvo.vivo:
				break
			var d: Vector3 = alvo.global_position + Vector3(0, 0.75, 0) - a.jogador.olho()
			a.jogador.yaw = atan2(-d.x, -d.z)
			a.jogador.pitch = atan2(d.y, Vector2(d.x, d.z).length())
			a.jogador.teste = {"mira": true, "atira": n % 3 == 1}
			await pause(0.18)
		a.jogador.teste = {}
		check(not alvo.vivo, "derrubei o host")
		check(a.jogador.pente.fuzil < bala, "gastei bala (%d de %d)" % [a.jogador.pente.fuzil, bala])
		check(await until(func(): return alvo.vivo, 7.0), "e ele voltou")
	else:
		check(await until(func(): return a.R.fase == "jogo" and a.mapa_nome == "vegas", 5.0), "partida andando, no mapa certo")
		check(await until(func(): return a.jogador.vivo, 6.0), "nasci no meio da partida")
		await pause(1.0)
		check(a.corpos.values().filter(func(c): return c != a.jogador and c.vivo and c.global_position.y > -5.0).size() >= 2, "vejo os outros")
	check(await until(func(): return recado[0] != "", 40.0), "recado do host")
	var eu := placar()
	check(eu == recado[0], "placar igual: " + eu)
	if eu != recado[0]:
		say("host: " + recado[0])
	await until(func(): return here() == "menu" or Net.mode == Net.Mode.SOLO, 30.0)
	check(Net.mode == Net.Mode.SOLO, "saí limpo quando o host fechou")
