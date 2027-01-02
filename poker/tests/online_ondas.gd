## Noite dos Ossos online: ondas, dentes, compra, socorro e entrar no meio. Abra 3 vezes no mesmo PC.
## Uso: Godot --headless --path poker res://tests/online_ondas.tscn -- host | Ana | Beto   (o Beto entra com a noite andando)
extends "res://tests/online_arena.gd"


func _host() -> void:
	check(Net.host(PORTA) == "", "abriu a sala")
	_abre()
	check(await until(func(): return here() == "arena" and scene().R != null and de("Ana") != 0, 30.0), "a Ana entrou")
	var a := scene()
	a._regra("bichos", 1)
	a._regra("mapa", "ossos")
	a._regra("modo", "ondas")
	a.pede("classe", ["pistoleiro"])
	await pause(2.0)
	a.comeca()
	check(a.R.fase == "jogo" and a.O.ativa, "começou")
	for b in a.bichos.values():
		b.parado = true
	await until(func(): return a.jogador.vivo and a.corpos[de("Ana")].vivo, 6.0)
	a.O._pausa = 0.2
	check(await until(func(): return a.O.ossos.size() >= 3, 15.0), "os esqueletos vieram")
	a.O._faltam = 0   # parados e longe da hora de bater: a conta fica certa
	for id in a.R.gente:
		a.R.gente[id].protegido = 9999.0
	for o in a.O.ossos.values():
		o.veloc = 0.0
		o.bate = 0.0
	var ana: Dictionary = a.R.gente[de("Ana")]
	ana.dentes = 6000
	a.O._acerta(de("Ana"))
	check(await until(func(): return ana.pocoes.size() > 0 and ana.arma != "pistola", 25.0), "a Ana comprou: %s, %s" % [ana.arma, ana.pocoes])
	for o in a.O.ossos.values():   # um pertinho dela, para ela atirar
		o.global_position = a.O.lugar_perto(a.corpos[de("Ana")].global_position).p
		break
	check(await until(func(): return ana.pontos > 0, 15.0), "e acertou esqueleto (%d pontos)" % ana.pontos)
	# eu caio e ela me levanta
	for o in a.O.ossos.values():
		a.O._quebra(o, 0, "", false, Vector3.UP)
	a.O._faltam = 0
	a.O._chefes = 0
	a.O._pausa = 9999.0
	for id in a.R.gente:
		a.R.gente[id].protegido = 0.0
	a.O._machuca(1, 9999.0, a.jogador.global_position, a.jogador.global_position)
	check(not a.jogador.vivo, "caí")
	check(await until(func(): return a.jogador.vivo, 25.0), "a Ana me levantou")
	for i in range(5, -1, -1):   # janela toda aberta, seja lá como os esqueletos a deixaram
		a._conta("ar_z_tabua", [1, i, false, 0])
	check(await until(func(): return a.mapa.tabuas.tem[1] == 1, 12.0), "a Ana pregou uma tábua")
	check(await until(func(): return de("Beto") != 0 and a.R.gente[de("Beto")].vivo, 35.0), "o Beto entrou no meio e nasceu")
	a.O.onda = 4
	a.O._pausa = 0.1
	await pause(5.0)
	for o in a.O.ossos.values():
		o.veloc = 0.0
	await pause(1.0)
	Net.lobby_event_send("ar_teste", [a.O.onda, a.O.ossos.size(), a.O.estados(), a.mapa.tabuas.tem.duplicate()])
	await pause(3.0)
	for id in a.R.gente:
		a.R.gente[id].protegido = 0.0
	for id in a.R.gente:
		if a.R.gente[id].vivo:
			a.O._machuca(id, 9999.0, Vector3.ZERO, Vector3.ZERO)
	check(a.R.fase == "fim", "todos caíram: acabou")
	await pause(3.0)


func _friend() -> void:
	await pause(3.0)
	Net.joined.connect(func(_s): _abre())
	var recado := []
	Net.lobby_event.connect(func(k, d, _f):
		if k == "ar_teste":
			recado.append_array(d))
	if me == "Beto":
		await pause(40.0)
	Net.join("127.0.0.1", PORTA)
	check(await until(func(): return here() == "arena" and de(me) != 0, 25.0), "entrei")
	var a := scene()
	check(await until(func(): return a.O.ativa and a.O.postos.size() == 12 and a.jogador.vivo, 25.0), "a noite está andando aqui também, com as barracas")
	check(await until(func(): return a.corpos.has(1) and a.corpos[1].arma._par != null, 3.0), "vi os dois revólveres do host")
	if me == "Ana":
		check(await until(func(): return a.O.saldo > 5000, 20.0), "vi os meus dentes: %d" % a.O.saldo)
		check(a.mapa.portas_abertas().is_empty(), "as portas estão trancadas aqui também")
		for k: int in [1, 2]:
			var d: Array = a.mapa.portas[k]
			await _vai(a, Vector3(d[0], 0, d[1]) + (a.mapa.partida - Vector3(d[0], 0, d[1])).normalized() * 1.4)
			a.pede("z_porta", [k])
			a.pede("z_porta", [-1])
			a.pede("z_porta", [99])
			await pause(0.6)
		check(a.mapa.portas_abertas() == [1, 2], "abri duas portas: %s" % [a.mapa.portas_abertas()])
		for t in ["ferro", "fuzil"]:
			var k := -1
			for i in a.O.postos.size():
				if a.O.postos[i].tipo == t:
					k = i
			await _vai(a, a.O.postos[k].p + Basis(Vector3.UP, a.O.postos[k].giro) * Vector3(0, 0, 1.0))
			a.pede("z_compra", [k])
			a.pede("z_compra", [999])
			a.pede("z_compra", [NAN])
			await pause(0.6)
		check(a.jogador.principal == "fuzil" and int(a.jogador.pente.fuzil) > 0 and a.O.pocoes == ["ferro"], "arma e bebida na mão: %s %s, sobraram %d" % [a.jogador.principal, a.O.pocoes, a.O.saldo])
		var t0 := 0.0
		while t0 < 14.0 and a.corpos[1].vivo:
			var alvo: Node3D = null
			for o in a.O.ossos.values():
				if o.sai <= 0.0 and a.livre(a.jogador.olho(), o.global_position + Vector3(0, 0.6, 0)) and (alvo == null or o.global_position.distance_to(a.jogador.global_position) < alvo.global_position.distance_to(a.jogador.global_position)):
					alvo = o
			a.jogador.teste = {}
			if alvo != null:
				var d: Vector3 = alvo.global_position + Vector3(0, 0.6, 0) - a.jogador.olho()
				a.jogador.yaw = atan2(-d.x, -d.z)
				a.jogador.pitch = atan2(d.y, Vector2(d.x, d.z).length())
				a.jogador.teste = {"atira": true}
			await pause(0.15)
			t0 += 0.15
		a.jogador.teste = {}
		check(a.R.gente[1].vivo == false, "vi o host cair")
		await _vai(a, a.O.onde_caiu(1))
		check(a.O.perto.has("amigo"), "o aviso de levantar apareceu")
		for n in 16:
			a.pede("z_ajuda", [1])
			await pause(0.25)
		check(await until(func(): return a.corpos[1].vivo, 3.0), "levantei o host")
		check(await until(func(): return a.mapa.tabuas.tem[1] == 0, 5.0), "vi a janela aberta")
		await _vai(a, a.mapa.tabuas.onde(1, Vector3(0, 0, 1.0)))
		check(a.O.perto.has("janela"), "o aviso de pregar apareceu")
		a.pede("z_prega", [1])
		a.pede("z_prega", [1])
		a.pede("z_prega", [55])
		check(await until(func(): return a.mapa.tabuas.tem[1] == 1, 3.0), "preguei uma")
		await _vai(a, a.mapa.tabuas.onde(1, Vector3(0, 0, 3.4)))   # longe da unhada
	else:
		check(a.mapa.portas_abertas() == [1, 2], "cheguei com as mesmas portas abertas")
	check(await until(func(): return not recado.is_empty(), 60.0), "recado do host")
	if recado.is_empty():
		return
	check(a.O.onda == recado[0] and absi(a.O.ossos.size() - int(recado[1])) <= 1, "mesma onda (%d) e mesmos esqueletos (%d, lá %d)" % [a.O.onda, a.O.ossos.size(), recado[1]])
	check(a.mapa.tabuas.tem == Array(recado[3], TYPE_INT, "", null), "as mesmas tábuas: %s" % [recado[3]])
	var longe := 0.0
	var z: PackedFloat32Array = recado[2]
	for k in range(0, z.size() - 4, 5):
		if a.O.ossos.has(int(z[k])):
			longe = maxf(longe, a.O.ossos[int(z[k])].global_position.distance_to(Vector3(z[k + 1], z[k + 2], z[k + 3])))
	check(longe < 0.5, "cada um no mesmo lugar (diferença de até %.2f m)" % longe)
	check(absf(float(a.R.gente[a.eu].vida) - 200.0) < 2.0 if me == "Ana" else true, "vida certa na tela: %d" % a.R.gente[a.eu].vida)
	check(await until(func(): return a.R.fase == "fim", 8.0), "vi o fim da noite")
	await until(func(): return here() == "menu" or Net.mode == Net.Mode.SOLO, 20.0)


## A pé, na velocidade que o host aceita.
func _vai(a: Node, para: Vector3) -> void:
	var rota: PackedVector3Array = a.mapa.caminho(a.jogador.global_position, para)
	rota.append(para)
	var t := 0.0
	for q in rota:
		while t < 12.0 and Vector2(a.jogador.global_position.x - q.x, a.jogador.global_position.z - q.z).length() > 0.15:
			var alvo := Vector3(q.x, a.jogador.global_position.y, q.z)
			a.jogador.global_position = a.jogador.global_position.move_toward(alvo, 0.085) + Vector3(0, 0.01, 0)
			await get_tree().physics_frame
			t += 1.0 / 60.0
