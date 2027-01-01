## Regras puras da arena. Uso: --headless --path poker -s res://tests/run_arena_tests.gd
extends SceneTree

const R := preload("res://scripts/arena/arena_regras.gd")
var ok := 0
var ruim := 0


func check(c: bool, nome: String) -> void:
	if c:
		ok += 1
	else:
		ruim += 1
		print("FALHOU: ", nome)


func novo(n: int) -> RefCounted:
	var r := R.new()
	for i in n:
		r.entra(i + 1, "P%d" % i, "human", i >= 2)
	return r


func vai(r: RefCounted) -> void:
	r.comeca()
	for id in r.gente:
		r.nasce(id)
		r.gente[id].protegido = 0.0


func _init() -> void:
	var dados = preload("res://scripts/arena/arena_armas.gd")
	for dir in [Vector3.FORWARD, Vector3.UP, Vector3.DOWN]:
		var raios: Array = dados.cone_escopeta(dir, 0.1, 0.7)
		check(raios.size() == 9 and raios[0] == dir, "nove projéteis e centro")
		check(raios == dados.cone_escopeta(dir, 0.1, 0.7), "cone reproduzível")
		var soma := Vector3.ZERO
		for raio: Vector3 in raios:
			soma += raio
		check(soma.normalized().is_equal_approx(dir), "cone equilibrado")
	var d := R.limpa({"alvo": 7, "minutos": NAN, "bichos": 99, "nivel": -3, "fogo_amigo": "x", "mapa": "lua", "lixo": 1})
	check(d.alvo == 20 and d.minutos == 5 and d.bichos == 10 and d.nivel == 0 and d.fogo_amigo == false and d.mapa == "oeste" and not d.has("lixo"), "regras tortas viram as de fábrica")
	check(R.limpa({"mapa": "sorteio", "alvo": 50}).mapa == "sorteio" and R.limpa(null).alvo == 20 and R.limpa({"mapa": 3}).mapa == "oeste", "mapa escolhido vale")
	var r := novo(4)
	check(r.inimigos(1, 2) and not r.inimigos(1, 1), "sem time é inimigo de todos")
	r.equilibra()
	check(r.gente[1].time != r.gente[2].time and r.gente.values().filter(func(f): return f.time == 0).size() == 2, "4 pessoas: duas duplas")
	r = novo(6)
	r.equilibra()
	check(r.gente.values().filter(func(f): return f.time == 0).size() == 3, "6 pessoas: dois trios")
	r.equilibra()
	check(r.gente.values().filter(func(f): return f.time == 2).size() == 2, "de novo: três duplas")
	r = novo(6)
	r.escolhe_time(1, 0)
	r.escolhe_time(2, 0)
	r.completa_times()
	check(r.gente[3].time == 1 and r.pode_comecar(), "bichos vão para o outro lado")
	r = novo(2)
	r.escolhe_time(1, 2)
	r.escolhe_time(2, 2)
	check(not r.pode_comecar(), "todo mundo no mesmo time não começa")
	check(not novo(0).pode_comecar() and not novo(1).pode_comecar() and novo(0).placar().is_empty() and novo(0).vencedor().is_empty(), "vazio não quebra")
	# dano
	check(R.dano_de("pistola", 5.0, false) == 34.0 and R.dano_de("pistola", 5.0, true) == 68.0, "cabeça vale o dobro")
	check(is_equal_approx(R.dano_de("escopeta", 18.0, false), 6.5) and is_equal_approx(R.dano_de("escopeta", 90.0, false), 6.5), "longe cai até a metade")
	check(R.dano_abacaxi(0.0) == 95.0 and R.dano_abacaxi(5.0) == 0.0 and R.dano_abacaxi(3.0) > 25.0, "abacaxi")
	r = novo(3)
	vai(r)
	r.gente[1].protegido = 1.0
	check(r.fere(1, 2, 50.0).dano == 0.0, "protegido não leva")
	r.gente[1].protegido = 0.0
	check(r.fere(1, 2, NAN).dano == 0.0 and r.fere(9, 2, 5.0).dano == 0.0 and r.fere(1, 2, -5.0).dano == 0.0, "dano inválido")
	r.fere(1, 3, 40.0)
	var x: Dictionary = r.fere(1, 2, 200.0)
	check(x.morreu and x.dano == 180.0 and r.gente[2].pontos == 1 and r.gente[3].ajudas == 1 and r.gente[1].quedas == 1, "derrubou, ajudou")
	check(r.fere(1, 2, 200.0).dano == 0.0, "caído não leva de novo")
	r.passa(3.9)
	check(r.passa(0.2).nasce == [1], "volta em 4 s")
	r.nasce(1)
	check(r.gente[1].vidas == 2 and r.gente[1].protegido == 2.0, "volta protegido")
	r.fere(2, 2, 400.0)
	check(r.gente[2].pontos == 0 and r.gente[2].quedas == 1, "o próprio abacaxi tira ponto")
	# times e fogo amigo
	r = novo(3)
	r.escolhe_time(1, 1)
	r.escolhe_time(2, 1)
	vai(r)
	check(r.fere(1, 2, 50.0).dano == 0.0, "fogo amigo desligado")
	r.regras.fogo_amigo = true
	r.fere(1, 2, 400.0)
	check(r.gente[2].pontos == -1, "derrubar amigo tira ponto")
	# cura
	r = novo(2)
	vai(r)
	r.fere(1, 2, 60.0)
	r.passa(3.0)
	check(r.gente[1].vida == 160.0, "não cura logo")
	r.passa(0.6)
	r.passa(0.2)
	check(r.gente[1].vida > 160.0 and r.gente[1].vida <= 220.0, "depois cura")
	check(r.vale("olheiro", true) * R.dano_de("olheiro", 5.0, true) > 220.0 and r.vale("fuzil", true) == 1.0, "olheiro na cabeça derruba")
	# Escopeta: pente inicial, reserva, duração e total após fechar os canos.
	for caso in [[0, 5, 1.5, 2], [1, 5, 1.0, 2], [0, 1, 1.0, 1]]:
		r = novo(2)
		vai(r)
		var ficha: Dictionary = r.gente[1]
		ficha.arma = "escopeta"
		ficha.pente.escopeta = caso[0]
		ficha.reserva.escopeta = caso[1]
		check(r.recarrega(1, "escopeta") and is_equal_approx(ficha.rec, caso[2]), "tempo da escopeta")
		r.passa(caso[2] - 0.01)
		check(ficha.pente.escopeta == caso[0], "sem munição antecipada")
		r.passa(0.02)
		check(ficha.pente.escopeta == caso[3] and ficha.reserva.escopeta == caso[0] + caso[1] - caso[3], "cartuchos conferem")
	# munição e cadência
	r = novo(2)
	vai(r)
	r.passa(1.0)
	check(r.gasta(1, "fuzil") == "" and r.gente[1].pente.fuzil == 23, "gasta bala")
	r.gasta(1, "fuzil")
	r.gasta(1, "fuzil")
	check(r.gasta(1, "fuzil") == "rápido demais", "cadência")
	check(r.gasta(1, "olheiro") == "sem a arma", "arma que não tem")
	var deu := 0
	for k in 600:
		r.passa(0.05)
		deu += 1 if r.gasta(1, "fuzil") == "" else 0
	r.passa(0.5)
	check(r.gente[1].pente.fuzil == 0 and r.gasta(1, "fuzil") == "sem bala", "acaba a bala (%d)" % deu)
	check(r.recarrega(1, "fuzil") and not r.recarrega(1, "fuzil"), "recarrega uma vez")
	r.passa(1.0)
	r.passa(1.8)
	check(r.gente[1].pente.fuzil == 24 and r.gente[1].reserva.fuzil == 72, "pente cheio")
	check(r.joga_abacaxi(1) and not r.joga_abacaxi(1), "um abacaxi só")
	check(r.pega_caixa(1) and r.gente[1].reserva.fuzil == 96 and r.gente[1].abacaxis == 1, "caixa")
	r.escolhe_arma(1, "olheiro")
	r.nasce(1)
	r.passa(1.0)
	r.passa(1.0)
	check(r.gasta(1, "olheiro") == "" and r.gasta(1, "olheiro") != "", "olheiro não atira duas de uma vez")
	r.passa(1.3)
	check(r.gasta(1, "olheiro") == "", "no ritmo certo atira")
	check(not r.escolhe_arma(1, "bazuca"), "arma inventada")
	# fim
	r = novo(2)
	r.regras.alvo = 10
	vai(r)
	for k in 10:
		r.nasce(1)
		r.gente[1].protegido = 0.0
		r.fere(1, 2, 400.0)
	check(r.fase == "fim" and r.vencedor().id == 2, "chegou no alvo")
	r = novo(2)
	vai(r)
	r.passa(299.0)
	r.passa(2.0)
	check(r.fase == "fim" and r.vencedor().is_empty(), "tempo acabou empatado")
	r.sai(1)
	r.sai(2)
	check(r.placar().is_empty(), "todos saíram")
	# esconde-esconde
	r = novo(4)
	r.regras.modo = "esconde"
	check(r.esconde() and not r.ondas(), "modo esconde-esconde")
	vai(r)
	r.passa(9999.0)
	check(r.fase == "jogo", "no esconde-esconde o relógio é do arena_esconde.gd")
	var v: Dictionary = r.limpa({"modo": "esconde", "mapa": "casa"})
	check(v.mapa == "casa" and r.limpa({"modo": "mata", "mapa": "casa"}).mapa != "casa", "a casa vale no esconde-esconde")
	print("arena: %d certos, %d errados" % [ok, ruim])
	quit(1 if ruim > 0 else 0)
