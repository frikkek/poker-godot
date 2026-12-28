## Regras do Donos da Praça. Uso: --headless --path poker -s res://tests/run_donos_tests.gd [-- medir]
## "medir" roda a simulação só com as regras padrão e mostra a duração por número de jogadores.
extends SceneTree

const G := preload("res://scripts/donos/donos_game.gd")
const B := preload("res://scripts/donos/donos_bot.gd")
const D := preload("res://scripts/donos/donos_dados.gd")
const LADO := {"casas": [], "notas": 0, "livres": 0}
## Segundos que cada coisa leva com gente jogando (chute, com animação).
const DEMORA := {"rolar": 9, "comprar": 5, "recusar": 4, "propor": 25, "construir": 3, "vender": 4, "penhorar": 4, "resgatar": 3, "encerrar": 4, "pagar_saida": 3, "usar_carta": 3, "desistir": 5}
var ok := 0
var ruim := 0


func check(c: bool, nome: String) -> void:
	if c:
		ok += 1
	else:
		ruim += 1
		print("FALHOU: ", nome)


func novo(n := 3, rs := {}) -> RefCounted:
	var g := G.new(["Ana", "Beto", "Caio", "Duda", "Eva", "Fred"].slice(0, n), 7, rs)
	g.turn = 0
	g._primeiro = 0
	return g


func da_casas(g: RefCounted, gi: int, casas: Array) -> void:
	for c in casas:
		g.dono[c] = gi


## A próxima fofoca vai ser esta; o jogador da vez cai nela.
func fofoca(g: RefCounted, faz: Array) -> void:
	for i in D.FOFOCAS.size():
		if D.FOFOCAS[i].faz == faz:
			g._monte = [i]
	g.players[g.turn].casa = 15
	g._rola(1, 2)


func tem(g: RefCounted, t: String) -> bool:
	return g.evento.lista.any(func(e): return e.t == t)


func lado(casas := [], notas := 0, livres := 0) -> Dictionary:
	return {"casas": casas, "notas": notas, "livres": livres}


func _init() -> void:
	_dados()
	_andar()
	_xilindro()
	_leilao()
	_obras()
	_trocas()
	_dividas()
	_juros()
	_cartas()
	_fim()
	_rede()
	_lixo()
	_bichos()
	_simula()
	print("Donos da Praça: %d ok, %d falhas" % [ok, ruim])
	quit(1 if ruim > 0 else 0)


func _dados() -> void:
	check(D.TABULEIRO.size() == D.CASAS and D.TABULEIRO[G.XILINDRO].tipo == "cadeia", "tabuleiro com 32 casas")
	check(G.limpa({}) == G.PADRAO and G.limpa({"notas": 7, "vez": "x", "leilao": 3, "rodadas": NAN, "salario": [1]}) == G.PADRAO, "regra que não existe volta ao padrão")
	var r := G.limpa({"notas": 2500.0, "rodadas": 0, "leilao": false, "vez": 30, "salario": 300, "descanso": true})
	check(r == {"notas": 2500, "rodadas": 0, "leilao": false, "vez": 30, "salario": 300, "descanso": true} and r.notas is int, "regras válidas passam")


func _andar() -> void:
	var g := novo()
	check(g.players[0].notas == 1500 and g.acao(1, "rolar") != "" and g.acao(0, "encerrar") != "", "só o da vez joga, e tem que rolar")
	g._rola(1, 2)
	check(g.players[0].casa == 3 and g.phase == "comprar" and g.pode(0).comprar and not g.pode(1).comprar, "casa sem dono: comprar")
	check(g.acao(0, "comprar") == "" and g.dono[3] == 0 and g.players[0].notas == 1420 and g.phase == "acoes", "comprou")
	check(g.acao(0, "rolar") != "" and g.acao(0, "encerrar") == "" and g.turn == 1 and g.phase == "rolar", "passa a vez")
	g._rola(1, 2)
	check(g.players[1].notas == 1495 and g.players[0].notas == 1425 and g.phase == "acoes", "aluguel cobrado sozinho")
	g = novo()
	da_casas(g, 1, [1, 3])
	g._rola(1, 2)
	check(g.players[0].notas == 1500 - D.aluguel_lote(3, 0, true), "grupo completo dobra")
	g = novo()
	da_casas(g, 1, [3])
	g.penhor[3] = true
	g._rola(1, 2)
	check(g.players[0].notas == 1500, "penhorado não cobra")
	g = novo()
	da_casas(g, 1, [4])
	g.players[1].preso = 1
	g._rola(1, 3)
	check(g.players[0].notas == 1475, "dono no xilindró cobra")
	g = novo()
	da_casas(g, 1, [4, 13, 21])
	check(g.aluguel(4) == 100, "três transportes")
	da_casas(g, 2, [10, 26])
	g.dados = [3, 4]
	check(g.aluguel(10) == 70, "dois serviços: 10 vezes os dados")
	g.players[0].casa = 7
	g._rola(1, 2)
	check(g.players[0].notas == 1470, "serviço usa os dados desta jogada")
	g = novo()
	g.players[0].casa = 30
	g._rola(1, 1)
	check(g.players[0].casa == 0 and g.players[0].notas == 1700 and g.phase == "rolar", "parar na largada paga; dupla joga de novo")
	g._rola(2, 2)
	g.acao(0, "recusar")
	for i in 3:
		g.acao(i, "passar_leilao")
	check(g.phase == "rolar" and g.turn == 0, "depois do leilão a dupla continua valendo")
	g._rola(3, 3)
	check(g.players[0].casa == 8 and g.players[0].preso == 1 and g.phase == "acoes" and tem(g, "preso"), "três duplas: xilindró")
	g = novo()
	g.players[0].casa = 20
	g._rola(2, 2)
	check(g.players[0].preso == 1 and g.players[0].notas == 1500 and g.phase == "acoes", "camburão prende, sem salário e sem jogar de novo")
	g = novo(2, {"descanso": true})
	g.players[0].casa = 27
	g._rola(1, 2)
	check(g.players[0].notas == 1380 and g.pote == 120, "taxa vai para o pote")
	g.acao(0, "encerrar")
	g.players[1].casa = 13
	g._rola(1, 2)
	check(g.players[1].notas == 1620 and g.pote == 0, "quem para na rede leva o pote")


func _xilindro() -> void:
	var g := novo()
	g.players[0].preso = 1
	g.players[0].casa = 8
	g._rola(2, 2)
	check(g.players[0].preso == 0 and g.players[0].casa == 12 and g.phase == "comprar", "dupla sai do xilindró e anda")
	g.acao(0, "comprar")
	check(g.phase == "acoes", "essa dupla não joga de novo")
	g = novo()
	g.players[0].preso = 1
	g.players[0].casa = 8
	g._rola(1, 2)
	check(g.players[0].preso == 2 and g.players[0].casa == 8 and g.phase == "acoes", "sem dupla fica")
	g.phase = "rolar"
	g.players[0].preso = 3
	g._rola(1, 3)
	check(g.players[0].preso == 0 and g.players[0].casa == 12 and g.players[0].notas == 1450, "na terceira paga e anda")
	g = novo()
	g.players[0].preso = 3
	g.players[0].casa = 8
	g.players[0].notas = 10
	da_casas(g, 0, [4])
	g._rola(1, 3)
	check(g.phase == "divida" and g.divida == {"quem": 0, "valor": 50, "credor": -1} and g.players[0].casa == 8, "terceira sem notas: dívida, ainda preso")
	check(g.acao(0, "penhorar", 4) == "" and g.players[0].casa == 12 and g.players[0].preso == 0 and g.players[0].notas == 60 and g.phase == "comprar", "pagou a dívida e andou")
	g = novo()
	g.players[0].preso = 3
	g.players[0].casa = 8
	g.players[0].notas = 10
	g._rola(1, 3)
	check(g.acao(0, "desistir") == "" and g.players[0].fora and g.turn == 1 and g.phase == "rolar" and g._passos == 0, "terceira sem saída: faliu, a vez passa")
	g = novo()
	check(g.acao(0, "pagar_saida") != "" and g.acao(0, "usar_carta") != "", "solto não paga saída")
	g.players[0].preso = 2
	check(g.acao(0, "usar_carta") != "", "sem carta não sai")
	g.players[0].livres = 1
	check(g.acao(0, "usar_carta") == "" and g.players[0].preso == 0 and g.players[0].livres == 0 and g.phase == "rolar", "carta solta e ainda joga")
	g.players[0].preso = 1
	check(g.acao(0, "pagar_saida") == "" and g.players[0].notas == 1450 and g.phase == "rolar", "pagar solta")


func _leilao() -> void:
	var g := novo()
	g._rola(1, 2)
	check(g.acao(0, "recusar") == "" and g.phase == "leilao" and g.pode(0).lance_min == 10, "recusou: leilão, e quem recusou também pode")
	check(g.acao(1, "lance", 5) != "" and g.acao(1, "lance", 9999) != "" and g.acao(1, "lance", "20") != "" and g.acao(1, "lance", 20.5) != "" and g.acao(1, "lance", NAN) != "", "lance ruim não entra")
	check(g.acao(1, "lance", 20.0) == "" and g.leilao.lance is int and g.acao(1, "lance", 40) != "", "lance 20.0 vira 20; não cobre a si mesmo")
	check(g.acao(2, "lance", 29) != "" and g.acao(2, "lance", 30) == "", "sobe 10 no mínimo")
	g.acao(0, "passar_leilao")
	check(g.acao(0, "lance", 100) != "" and g.phase == "leilao", "quem saiu não volta")
	g.fecha_leilao()
	check(g.dono[3] == 2 and g.players[2].notas == 1470 and g.phase == "acoes" and g.leilao.is_empty(), "o tempo fecha")
	g = novo()
	g._rola(1, 2)
	g.acao(0, "recusar")
	g.fecha_leilao()
	check(g.dono[3] == -1 and g.phase == "acoes", "sem lance fica sem dono")
	g = novo()
	g._rola(1, 2)
	g.players[1].notas = 15
	g.players[2].fora = true
	g.acao(0, "recusar")
	check(g.acao(1, "lance", 10) == "" and g.phase == "leilao", "quem tem pouco também dá lance")
	check(g.acao(0, "lance", 20) == "" and g.phase == "acoes" and g.dono[3] == 0, "ninguém alcança: fecha na hora")
	g = novo()
	for p in g.players:
		p.notas = 5
	g._rola(1, 2)
	check(not g.pode(0).comprar and g.acao(0, "comprar") != "" and g.acao(0, "recusar") == "" and g.phase == "acoes", "leilão sem ninguém com notas não trava")
	g = novo()
	g._rola(1, 2)
	g.acao(0, "recusar")
	g.acao(1, "lance", 50)
	check(g.acao(1, "desistir") == "" and g.phase == "leilao" and g.leilao.quem == -1 and g.leilao.lance == 0, "o do maior lance saiu: recomeça")
	g.acao(2, "lance", 10)
	check(g.acao(0, "desistir") == "" and g.phase == "fim" and g.winner == 2, "sobrou um no meio do leilão")
	g = novo(4)
	g._rola(1, 2)
	g.acao(0, "recusar")
	g.acao(0, "desistir")
	g.acao(2, "lance", 10)
	g.fecha_leilao()
	check(g.dono[3] == 2 and g.turn == 1 and g.phase == "rolar", "o da vez saiu durante o leilão: vende e passa a vez")
	g = novo(3, {"leilao": false})
	g._rola(1, 2)
	check(g.acao(0, "recusar") == "" and g.phase == "acoes", "sem leilão")


func _obras() -> void:
	var g := novo()
	da_casas(g, 0, [5, 6])
	check(g.acao(0, "construir", 5) != "", "sem grupo não constrói")
	da_casas(g, 0, [7, 4])
	check(g.acao(1, "construir", 5) != "" and g.acao(0, "construir", 4) != "" and g.acao(0, "construir", 99) != "" and g.acao(0, "construir", null) != "" and g.acao(0, "construir", -1) != "", "construir onde não dá")
	check(g.pode(0).construir == [5, 6, 7] and g.acao(0, "construir", 5) == "" and g.players[0].notas == 1450, "constrói")
	check(g.acao(0, "construir", 5) != "" and g.pode(0).construir == [6, 7], "por igual")
	check(g.acao(0, "penhorar", 6) != "" and g.acao(0, "vender", 6) != "", "grupo com obra não penhora")
	for k in 4:
		for c in [6, 7, 5]:
			g.acao(0, "construir", c)
	g.acao(0, "construir", 6)
	g.acao(0, "construir", 7)
	check(g.nivel[5] == 5 and g.nivel[6] == 5 and g.nivel[7] == 5 and g.pode(0).construir.is_empty() and g.players[0].notas == 750, "até o prédio")
	check(g.aluguel(7) == 395 and g.patrimonio(0) == 750 + 320 + 200 + 750, "aluguel do prédio e patrimônio")
	check(g.acao(0, "vender", 5) == "" and g.players[0].notas == 775 and g.acao(0, "vender", 5) != "", "vende por metade, por igual")
	g = novo()
	da_casas(g, 0, [5, 6, 7])
	check(g.acao(0, "penhorar", 7) == "" and g.players[0].notas == 1560 and g.acao(0, "penhorar", 7) != "" and g.acao(0, "construir", 5) != "", "penhora, e trava o grupo")
	check(g.patrimonio(0) == 1560 + 200 + 60, "penhorada vale metade")
	check(g.acao(0, "resgatar", 7) == "" and g.players[0].notas == 1494 and g.acao(0, "resgatar", 7) != "", "resgata com 10%")


func _trocas() -> void:
	var g := novo()
	da_casas(g, 0, [1, 4])
	da_casas(g, 1, [3])
	g.players[1].livres = 1
	var boa := {"para": 1, "da": lado([4], 100), "quer": lado([3], 0, 1)}
	for ruim_ in [null, 5, [], {}, {"para": 0, "da": LADO, "quer": lado([], 5)}, {"para": 1, "da": LADO, "quer": LADO}, {"para": 9, "da": LADO, "quer": lado([3])},
			{"para": 1, "da": lado([4, 4]), "quer": lado()}, {"para": 1, "da": lado([3]), "quer": lado()}, {"para": 1, "da": lado([], -5), "quer": lado([3])}, {"para": 1, "da": lado([], 5000), "quer": lado([3])},
			{"para": 1, "da": lado(["a"]), "quer": lado()}, {"para": 1, "da": lado([], 0, 1), "quer": lado()}, {"para": 1, "da": lado([1.5]), "quer": lado()}, {"para": 1, "da": 3, "quer": lado([3])}, {"para": 1, "da": {"casas": 7}, "quer": lado([3])}]:
		check(g.acao(0, "propor", ruim_) != "" and g.phase == "rolar", "proposta ruim: %s" % str(ruim_))
	check(g.acao(1, "propor", {"para": 0, "da": lado([3]), "quer": lado()}) != "", "só na sua vez")
	check(g.acao(0, "propor", boa) == "" and g.phase == "proposta" and g.pode(1).aceitar and g.pode(0).cancelar and g.acao(0, "rolar") != "" and g.acao(0, "aceitar") != "", "propõe e espera")
	check(g.acao(1, "aceitar") == "" and g.phase == "rolar" and g.dono[3] == 0 and g.dono[4] == 1 and g.players[0].notas == 1400 and g.players[1].notas == 1600 and g.players[0].livres == 1 and tem(g, "troca"), "trocou tudo")
	check(g.acao(0, "propor", {"para": 2.0, "da": lado([1.0]), "quer": lado([], 50.0)}) == "" and g.acao(2, "negar") == "" and tem(g, "recusa") and g.dono[1] == 0, "negou")
	check(g.acao(0, "propor", boa) != "" and not g.pode(0).propor, "só duas por vez")
	g = novo(4)
	da_casas(g, 1, [3])
	g.acao(0, "propor", {"para": 1, "da": lado([], 100), "quer": lado([3])})
	g.dono[3] = 2
	check(not g.pode(1).aceitar and g.acao(1, "aceitar") == "" and g.players[0].notas == 1500 and g.dono[3] == 2 and g.phase == "rolar" and tem(g, "recusa"), "a casa mudou de dono: não vale")
	g.dono[3] = 1
	g.acao(0, "propor", {"para": 1, "da": lado([], 100), "quer": lado([3])})
	check(g.acao(1, "desistir") == "" and g.phase == "rolar" and g.proposta.is_empty() and g.dono[3] == -1 and g.turn == 0, "quem ia responder saiu")
	g.acao(0, "encerrar")
	g = novo()
	da_casas(g, 0, [1, 3])
	g.nivel[1] = 1
	check(g.acao(0, "propor", {"para": 1, "da": lado([3]), "quer": lado([], 10)}) != "", "grupo com obra não troca")
	check(g.acao(0, "propor", {"para": 1, "da": lado([], 10), "quer": lado([], 0, 0)}) != "" and g.acao(0, "propor", {"para": 1, "da": lado([], 10), "quer": lado([], 90)}) != "", "só notas por notas é empréstimo: não vale")
	da_casas(g, 0, [4])
	check(g.acao(0, "propor", {"para": 1, "da": lado([4]), "quer": lado([], 10)}) == "", "propõe de verdade")
	check(g.acao(0, "desistir") == "" and g.turn == 1 and g.phase == "rolar", "quem propôs saiu: a vez passa")


## Penhorada que muda de dono: 10% na hora, para o banco.
func _juros() -> void:
	var g := novo(3, {"descanso": true})
	da_casas(g, 0, [4, 1])
	da_casas(g, 1, [31])
	g.penhor[4] = true
	g.penhor[31] = true
	check(g.acao(0, "propor", {"para": 1, "da": lado([4, 1]), "quer": lado([31], 50)}) == "" and g.acao(1, "aceitar") == "", "troca penhoradas")
	check(g.players[0].notas == 1530 and g.players[1].notas == 1440 and g.penhor[4] and g.penhor[31] and g.pote == 0, "cada lado paga os 10% do que recebeu, e isso não vai para o pote")
	check(g.custo_resgate(31) == 220 and g.acao(0, "resgatar", 31) == "" and g.players[0].notas == 1310, "os 10% do resgate continuam valendo")
	g = novo()
	da_casas(g, 0, [4])
	g.penhor[4] = true
	g.players[1].notas = 9
	check(g.acao(0, "propor", {"para": 1, "da": lado([4]), "quer": lado()}) != "" and g.phase == "rolar", "sem notas para os juros não recebe")
	check(g.acao(0, "propor", {"para": 1, "da": lado([4], 1), "quer": lado()}) == "" and g.acao(1, "aceitar") == "" and g.players[1].notas == 0 and g.dono[4] == 1, "as notas da própria troca pagam os juros")
	g = novo()   # quem herda a penhorada e não tem os juros fica devendo ao banco, fora da sua vez
	da_casas(g, 0, [31, 12])
	g.penhor[31] = true
	g.penhor[12] = true
	da_casas(g, 1, [4])
	g.players[0].notas = 5
	g.players[1].notas = 0
	g._rola(1, 3)
	check(g.phase == "divida" and g.divida.credor == 1 and g.acao(0, "desistir") == "" and g.phase == "divida" and g.divida == {"quem": 1, "valor": 28, "credor": -1} and g.dono[31] == 1, "herdou penhoradas: deve 10%")
	check(g.acao(1, "penhorar", 4) == "" and g.players[1].notas == 77 and g.turn == 1 and g.phase == "rolar", "pagou os juros e o jogo anda")


func _dividas() -> void:
	var g := novo()
	da_casas(g, 1, [29, 31])
	g.nivel[31] = 5
	g.nivel[29] = 5
	da_casas(g, 0, [1, 4])
	g.penhor[1] = true
	g.players[0].casa = 28
	g.players[0].notas = 90
	g.players[0].livres = 1
	g._rola(1, 2)
	check(g.phase == "divida" and g.divida.credor == 1 and g.divida.valor == g.aluguel(31) and g.acao(0, "encerrar") != "" and g.acao(1, "penhorar", 29) != "" and g.acao(0, "resgatar", 1) != "", "sem notas: dívida")
	check(g.acao(0, "propor", {"para": 2, "da": lado([4]), "quer": lado([], 150)}) == "" and g.acao(2, "aceitar") == "" and g.phase == "divida" and g.players[0].notas == 240, "troca durante a dívida")
	check(g.acao(0, "desistir") == "" and g.dono[1] == 1 and g.penhor[1] and g.players[1].notas == 1737 and g.players[1].livres == 1 and g.players[0].notas == 0 and g.turn == 1 and g.phase == "rolar", "faliu: tudo vai ao credor")
	check(g.acao(0, "rolar") != "" and g.pode(0).trocar.is_empty(), "falido não joga")
	g = novo()
	da_casas(g, 0, [1, 3, 4])
	g.nivel[1] = 2
	g.nivel[3] = 1
	g.penhor[4] = true
	g.players[0].casa = 27
	g.players[0].notas = 20
	g._rola(1, 2)
	check(g.phase == "divida" and g.pode(0).vender == [1] and g.pode(0).construir.is_empty(), "dívida com o banco: vender obra")
	g.acao(0, "vender", 1)
	g.acao(0, "vender", 3)
	g.acao(0, "vender", 1)
	check(g.players[0].notas == 95 and g.acao(0, "penhorar", 3) == "" and g.phase == "acoes" and g.players[0].notas == 15, "juntou e pagou sozinho")
	g = novo()
	da_casas(g, 0, [4])
	g.penhor[4] = true
	g.players[0].casa = 27
	g.players[0].notas = 20
	g._rola(1, 2)
	g.acao(0, "desistir")
	check(g.dono[4] == -1 and not g.penhor[4] and g.turn == 1, "faliu com o banco: casas voltam")

	g = novo(4)   # aniversário: dois não têm
	g.players[1].notas = 5
	g.players[3].notas = 10
	da_casas(g, 1, [4])
	fofoca(g, ["cada", 25])
	check(g.phase == "divida" and g.divida.quem == 1 and g.turn == 0 and g.players[2].notas == 1500, "cada um paga: trava no primeiro que não tem")
	check(g.acao(1, "penhorar", 4) == "" and g.phase == "divida" and g.divida.quem == 3 and g.players[2].notas == 1475, "depois o seguinte")
	check(g.acao(3, "desistir") == "" and g.players[3].fora and g.phase == "acoes" and g.turn == 0 and g.players[0].notas == 1560, "faliu na vez de outro: a vez continua")
	g = novo(4)
	g.players[1].notas = 5
	fofoca(g, ["cada", 25])
	check(g.acao(0, "desistir") == "" and g.players[1].notas == 5 and g.turn == 1 and g.phase == "rolar" and g._fila.is_empty(), "o credor saiu: a dívida some")
	g = novo(4)
	g.players[0].notas = 30
	fofoca(g, ["cada", -20])
	check(g.phase == "divida" and g.divida.credor == 2 and g.players[1].notas == 1520, "vários credores, um por vez")
	check(g.acao(2, "desistir") == "" and g.divida.credor == 3, "um credor saiu: segue o próximo")
	g.acao(0, "desistir")
	check(g.players[3].notas == 1510 and g.players[1].notas == 1520 and g.turn == 1, "o resto fica com quem estava cobrando")
	g = novo(4)
	g.players[3].notas = 5
	g.players[2].notas = 5
	fofoca(g, ["cada", 25])
	g.acao(3, "desistir")
	check(g.phase == "divida" and g.divida.quem == 2 and g.players[0].notas == 1530, "quem devia mais atrás na fila também paga ao credor")


func _cartas() -> void:
	var g := novo()
	fofoca(g, ["ganha", 100])
	check(g.players[0].notas == 1600 and D.FOFOCAS[g.carta].faz == ["ganha", 100] and tem(g, "carta"), "ganha")
	g = novo()
	fofoca(g, ["paga", 80])
	check(g.players[0].notas == 1420, "paga")
	g = novo()
	fofoca(g, ["anda", -3])
	check(g.players[0].casa == 15 and g.players[0].notas == 1500 and g.phase == "comprar", "volta 3")
	g = novo()
	g._monte = [7]
	g.players[0].casa = 31
	g._rola(1, 2)
	check(g.players[0].casa == 31 and g.players[0].notas == 1700, "voltar pela largada não paga de novo")
	g = novo()
	fofoca(g, ["vai", 0])
	check(g.players[0].casa == 0 and g.players[0].notas == 1700, "vai à largada")
	g = novo()
	da_casas(g, 1, [21])
	fofoca(g, ["perto", "transporte"])
	check(g.players[0].casa == 21 and g.players[0].notas == 1450, "próximo transporte paga o dobro")
	g = novo()
	fofoca(g, ["preso"])
	check(g.players[0].preso == 1 and g.players[0].casa == 8 and g.players[0].notas == 1500, "preso pela fofoca")
	g = novo()
	fofoca(g, ["livre"])
	check(g.players[0].livres == 1, "guarda a carta")
	g._fofoca()
	check(not g._monte.is_empty() and not g._monte.any(func(i): return D.FOFOCAS[i].faz[0] == "livre"), "a carta guardada não volta ao monte")
	g.players[0].livres = 0
	g._monte = []
	g._fofoca()
	check(g._monte.size() == D.FOFOCAS.size() - 1, "usada, volta quando embaralha")
	g = novo()
	da_casas(g, 0, [1, 3])
	g.nivel[1] = 5
	g.nivel[3] = 4
	fofoca(g, ["obras", [25, 100]])
	check(g.players[0].notas == 1300, "infiltração")
	g = novo()
	fofoca(g, ["metade"])
	da_casas(g, 1, [21])
	g._rola(1, 2)
	check(g.players[0].notas == 1488 and not g.players[0].metade, "metade do próximo aluguel")


func _fim() -> void:
	var g := novo(2, {"rodadas": 10})
	da_casas(g, 1, [31])
	for k in 20:
		check(g.phase != "fim", "não acaba antes")
		g.phase = "acoes"
		g.acao(g.turn, "encerrar")
	check(g.phase == "fim" and g.winner == 1 and g.rodada == 10 and tem(g, "fim") and g.acao(0, "rolar") != "", "acabaram as rodadas: maior patrimônio")
	g = novo(3, {"rodadas": 10})
	g.acao(0, "desistir")
	g.phase = "acoes"
	g.acao(1, "encerrar")
	g.phase = "acoes"
	g.acao(2, "encerrar")
	check(g.rodada == 2 and g.turn == 1, "a rodada vira mesmo sem quem começou")
	g.players[2].notas += 1
	g.acaba()
	check(g.phase == "fim" and g.winner == 2, "acabou o tempo")
	g = novo(2)   # acabou o tempo no meio de uma dívida
	da_casas(g, 0, [31])
	da_casas(g, 1, [29])
	g.nivel[29] = 1
	g.players[0].casa = 26
	g.players[0].notas = 100
	g.players[1].notas = 0
	g._rola(1, 2)
	g.acaba()
	check(g.players[0].notas == 0 and g.players[1].notas == 100 and g.winner == 1, "o tempo acabou: a dívida é paga com o que há antes de contar")
	g = novo(2)
	g.acao(1, "desistir")
	check(g.phase == "fim" and g.winner == 0, "sobrou um")


func simples(v: Variant) -> bool:
	if v is Array:
		return v.all(simples)
	if v is Dictionary:
		return v.keys().all(simples) and v.values().all(simples)
	return v is int or v is float or v is bool or v is String


func _rede() -> void:
	var g := novo(3)
	da_casas(g, 0, [1, 3])
	g._rola(3, 4)
	g.acao(0, "recusar")
	var s: Dictionary = g.snapshot()
	check(simples(s) and s.patrimonio == [1640, 1500, 1500], "snapshot só com tipos simples")
	var c := G.de_snapshot(bytes_to_var(var_to_bytes(s)))
	check(range(3).all(func(i): return c.pode(i) == g.pode(i)) and c.snapshot() == s, "o cliente refaz o jogo")
	s.players[0].notas = 0
	s.evento.lista.clear()
	check(g.players[0].notas == 1500 and not g.evento.lista.is_empty(), "snapshot é cópia")
	var n: int = g.evento.n
	check(g.acao(0, "voar") != "" and g.evento.n == n and g.acao(-1, "lance", 10) != "" and g.acao(77, "lance", 10) != "", "ação errada não mexe em nada")
	check(g.acao(0, "lance", 10) == "" and g.evento.n == n + 1, "evento só cresce")


## O que tem que valer sempre.
func inteiro(g: RefCounted) -> String:
	var soma: int = g.pote
	for p in g.players:
		if p.notas < 0 or p.casa < 0 or p.casa >= 32 or p.preso < 0 or p.preso > 3 or p.livres < 0:
			return "jogador fora da faixa %s" % str(p)
		soma += p.notas
	if soma != int(g.regras.notas) * g.players.size() + g.banco_saiu - g.banco_entrou:
		return "o dinheiro não fecha"
	for c in 32:
		if g.dono[c] >= 0 and g.players[g.dono[c]].fora:
			return "casa de falido"
		if g.nivel[c] > 0:
			for q in D.do_grupo(D.TABULEIRO[c].grupo):
				if absi(g.nivel[q] - g.nivel[c]) > 1 or g.penhor[q] or g.dono[q] != g.dono[c]:
					return "obra torta"
	if g.phase != "fim" and not range(g.players.size()).any(func(i): return not B.no_tempo(g, i).is_empty()):
		return "ninguém pode agir em " + g.phase
	return ""


## Clientes mal-educados: qualquer ação com qualquer coisa.
func _lixo() -> void:
	var r := RandomNumberGenerator.new()
	r.seed = 5
	var nomes := ["rolar", "rolar", "comprar", "recusar", "lance", "lance", "passar_leilao", "construir", "vender", "penhorar", "penhorar", "resgatar", "propor", "propor", "aceitar", "negar", "cancelar", "pagar_saida", "usar_carta", "encerrar", "encerrar", "", "x"]
	var coisas := [null, "", "3", -1, 0, 10, 31, 32, 4.0, 4.5, NAN, INF, 1 << 62, [], [1], {}, {"para": 1}, Vector2.ONE, true]
	var erro := ""
	var deram := 0
	var partidas := 0
	for s in 12:
		var g := G.new(["a", "b", "c", "d"].slice(0, 2 + s % 3), s + 1, {"notas": 1000, "descanso": s % 2 == 0})
		for k in 1500:
			if g.phase == "fim":
				partidas += 1
				g = G.new(["a", "b", "c", "d"], s * 1500 + k + 100, {"rodadas": 0})
			if r.randf() < 0.25:   # de vez em quando alguém joga direito, senão a partida não anda
				var quem: int = r.randi() % g.players.size()
				var certo: Array = B.decide(g, quem) if r.randf() < 0.5 else B.no_tempo(g, quem)
				if not certo.is_empty() and g.acao(quem, certo[0], certo[1]) != "":
					erro = "jogada boa recusada: %s" % str(certo)
					break
			var gi: int = g.turn if r.randf() < 0.6 else r.randi_range(-1, 4)
			var arg = coisas[r.randi() % coisas.size()] if r.randf() < 0.4 else r.randi_range(0, 31)
			var nome: String = nomes[r.randi() % nomes.size()]
			if nome == "lance" and r.randf() < 0.7:
				arg = r.randi_range(0, 60) * 10
			if nome == "propor" and r.randf() < 0.8:
				var lados := []
				for x in 2:
					lados.append({"casas": [r.randi_range(0, 31)] if r.randf() < 0.6 else coisas[r.randi() % coisas.size()], "notas": r.randi_range(0, 200), "livres": 0})
				arg = {"para": r.randi_range(0, 4), "da": lados[0], "quer": lados[1]}
			if r.randf() < 0.002:
				nome = "desistir"
			deram += 1 if g.acao(gi, nome, arg) == "" else 0
			if r.randf() < 0.02:
				g.fecha_leilao()
			erro = inteiro(g)
			if erro != "":
				break
		check(erro == "", "lixo %d: %s" % [s, erro])
	check(deram > 500, "o lixo também faz jogadas de verdade (%d em %d partidas)" % [deram, partidas])


func _bichos() -> void:
	var g := novo()
	g._rola(1, 2)
	check(B.decide(g, 0) == ["comprar", null] and B.decide(g, 1) == [], "bicho compra com folga")
	g = novo()
	da_casas(g, 0, [1, 3])
	check(B.decide(g, 0)[0] == "construir", "bicho constrói")
	g = novo()
	g.phase = "acoes"
	da_casas(g, 0, [5, 6])
	da_casas(g, 1, [7])
	var m: Array = B.decide(g, 0)
	check(m[0] == "propor" and m[1].quer.casas == [7] and m[1].da.notas >= 120, "bicho propõe o que completa o grupo")
	check(g.acao(0, m[0], m[1]) == "" and B.decide(g, 1) == ["aceitar", null], "e a proposta é justa para o outro")
	g.acao(1, "negar")
	check(B.decide(g, 0)[0] != "propor", "recusado, não insiste")
	g = novo()
	da_casas(g, 1, [29, 31, 7])
	g.acao(0, "propor", {"para": 1, "da": lado([], 420), "quer": lado([31])})
	check(B.decide(g, 1) == ["negar", null], "bicho não desmancha o grupo por pouco")


## Refaz o dinheiro só pelos eventos: o que a cena mostra tem que bater com o jogo.
func refaz(notas: Array, lista: Array) -> void:
	for e in lista:
		match e.t:
			"paga":
				if e.de >= 0:
					notas[e.de] -= e.valor
				if e.para >= 0:
					notas[e.para] += e.valor
			"compra": notas[e.quem] -= e.valor
			"obra", "penhor": notas[e.quem] += e.valor
			"troca":
				notas[e.de] += e.quer.notas - e.da.notas
				notas[e.para] += e.da.notas - e.quer.notas
			"faliu":
				notas[e.quem] = 0
				if e.credor >= 0:
					notas[e.credor] += e.valor


func _simula() -> void:
	var por := {}
	var cedo := 0
	var com_fim := 0
	var sem_fim := {"n": 0, "acabou": 0, "rodadas": 0}
	var medir := "medir" in OS.get_cmdline_user_args()
	for s in 200:
		var n := 2 + s % 5
		var sem: bool = s % 10 == 9 and not medir
		var rs := {"rodadas": 0 if sem else [20, 20, 30, 10][s / 5 % 4], "notas": [1500, 1500, 1000, 2500][s / 20 % 4], "leilao": s % 7 != 0, "salario": [200, 200, 100, 300][s / 11 % 4], "descanso": s % 3 == 0}
		if medir:
			rs = G.PADRAO
		var g := G.new(["a", "b", "c", "d", "e", "f"].slice(0, n), s + 1, rs)
		var notas: Array = g.players.map(func(p): return p.notas)
		var acoes := 0
		var turnos := 0
		var seg := 0
		var erro := ""
		var falencia := 0      # rodada da primeira
		var trocas := 0
		var obras := 0
		var leiloes := 0
		while g.phase != "fim" and acoes < 20000 and not (sem and g.rodada > 150):
			var fez := false
			for i in n:
				var gi: int = (g.turn + i) % n
				var m: Array = B.decide(g, gi)
				if m.is_empty():
					continue
				fez = true
				acoes += 1
				var fase: String = g.phase
				var ev: int = g.evento.n
				var e: String = g.acao(gi, m[0], m[1])
				if e != "":
					erro = "bicho errou %s em %s: %s" % [str(m), fase, e]
					break
				if g.evento.n != ev + 1:
					erro = "evento pulou"
				refaz(notas, g.evento.lista)
				seg += int(DEMORA.get(m[0], 0))
				for x in g.evento.lista:
					trocas += 1 if x.t == "troca" else 0
					obras += 1 if x.t == "obra" and x.valor < 0 else 0
					if x.t == "leilao":
						leiloes += 1
						seg += 15
					if x.t == "faliu" and falencia == 0:
						falencia = g.rodada
				turnos += 1 if m[0] == "encerrar" else 0
				break
			if not fez and g.phase == "leilao":   # todos esperando o maior lance: o tempo fecha
				g.fecha_leilao()
				refaz(notas, g.evento.lista)
				fez = true
			if erro == "" and not fez:
				erro = "travou em " + g.phase
			if erro == "":
				erro = inteiro(g)
			if erro == "" and range(n).any(func(i): return notas[i] != g.players[i].notas):
				erro = "os eventos não contam o dinheiro certo"
			if erro != "":
				break
		if sem:
			sem_fim.n += 1
			sem_fim.acabou += 1 if g.phase == "fim" else 0
			sem_fim.rodadas += g.rodada
		else:
			check(erro == "" and g.phase == "fim", "partida %d (%d jogadores): %s" % [s, n, erro])
			com_fim += 1
			cedo += 1 if falencia > 0 and falencia * 2 <= int(rs.rodadas) else 0
		if sem:
			check(erro == "", "partida sem limite %d: %s" % [s, erro])
		elif rs.rodadas == 20:
			var q: Dictionary = por.get_or_add(n, {"n": 0, "turnos": 0, "min": 0.0, "trocas": 0, "obras": 0, "leiloes": 0, "faliu": 0, "um": 0, "quando": 0, "vivos": 0})
			q.n += 1
			q.turnos += turnos
			q.min += seg / 60.0
			q.trocas += trocas
			q.obras += obras
			q.leiloes += leiloes
			q.faliu += 1 if falencia > 0 else 0
			q.quando += falencia
			q.vivos += g.vivos().size()
			q.um += 1 if g.vivos().size() == 1 else 0
	print("alguém falido antes da metade: %d de %d; sem limite: %d de %d acabaram, %d rodadas em média" % [cedo, com_fim, sem_fim.acabou, sem_fim.n, sem_fim.rodadas / maxi(1, sem_fim.n)])
	check(cedo * 4 < com_fim, "quase ninguém falido antes da metade")
	if medir:
		for n in por:
			var q: Dictionary = por[n]
			print("%d jogadores, 20 rodadas: %d turnos, %.0f min, %.1f trocas, %.0f obras, %.1f leilões, faliu alguém em %d%%, sobrou um em %d%%, primeira falência na rodada %.1f, terminam %.1f vivos" % [n, q.turnos / q.n, q.min / q.n, q.trocas / float(q.n), q.obras / float(q.n), q.leiloes / float(q.n), 100 * q.faliu / q.n, 100 * q.um / q.n, q.quando / maxf(1.0, q.faliu), q.vivos / float(q.n)])
