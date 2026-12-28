## Regras das ondas: Godot --headless --path poker -s res://tests/run_ondas_tests.gd
extends SceneTree

const OR := preload("res://scripts/arena/ondas_regras.gd")
const R := preload("res://scripts/arena/arena_regras.gd")
var falhas := 0
var n := 0


func ok(c: bool, t: String) -> void:
	n += 1
	if not c:
		falhas += 1
		print("FALHA ", t)


func _init() -> void:
	for o in range(1, 60):
		for g in range(1, 13):
			ok(OR.quantos(o, g) >= 4 and OR.quantos(o, g) <= 160, "quantidade na onda %d com %d" % [o, g])
			ok(OR.quantos(o + 1, g) >= OR.quantos(o, g) and (g == 12 or OR.quantos(o, g + 1) >= OR.quantos(o, g)), "cresce com a onda e com a turma")
		ok(OR.vida(o + 1) > OR.vida(o), "vida cresce")
		ok(OR.veloc(o) < 4.0, "a normal nunca alcança quem corre")
		for s in 50:
			var t := OR.sorteia(o, s / 50.0)
			ok(OR.TIPOS.has(t) and (int(OR.TIPOS[t].desde) <= o or OR.especial(o)) and t != "rei", "sorteio na onda %d: %s" % [o, t])
		ok(not OR.especial(o) or OR.sorteia(o, 0.3) == "canela", "onda especial é só Canela")
	ok(OR.chefes(5, 1) == 1 and OR.chefes(4, 1) == 0 and OR.chefes(35, 1) == 0, "chefe de 5 em 5, menos na especial")
	ok(OR.quantos(1, 1) <= 8, "começa devagar")
	ok(OR.NOMES.size() == OR.TIPOS.size() and OR.NOMES.all(func(t): return OR.TIPOS.has(t)), "todo tipo tem número")
	ok(OR.preco("escopeta", true) == 400 and OR.preco("escopeta", false) == 800 and OR.preco("forja", true) == 3500, "munição da mesma arma é metade")
	var r := R.new()
	r.regras = R.limpa({"modo": "ondas"})
	ok(r.ondas() and not R.limpa({"modo": "xis"}).modo == "xis", "modo de verdade")
	r.entra(1, "A", "porco")
	r.entra(2, "B", "gata")
	ok(r.pode_comecar() and not r.inimigos(1, 2) and not r.machuca(1, 2) and r.machuca(1, 1), "todo mundo do mesmo lado")
	r.comeca()
	for id in [1, 2]:
		r.nasce(id)
		r.gente[id].protegido = 0.0
	r.gente[1].vida_max = 200.0
	r.gente[1].vida = 200.0
	ok(r.fere(1, 0, 150.0).dano == 150.0 and r.gente[1].vivo, "aguenta mais com o Caldo de Ferro")
	r.gente[1].pente.pistola = 1
	r.gente[1].reserva.pistola = 3
	ok(r.fere(1, 0, 60.0).morreu, "cai")
	r.gente[1].volta = 0.0
	ok(1 in r.passa(0.1).nasce, "volta")
	r.nasce(1)
	ok(int(r.gente[1].pente.pistola) == 1 and int(r.gente[1].reserva.pistola) == 3, "volta com a munição que tinha")
	r.passa(100000.0)
	ok(r.fase == "jogo", "sem relógio")
	r.gente[2].pontos = 99999
	r.fere(2, 0, 1.0)
	ok(r.fase == "jogo", "sem alvo de pontos")
	print("ONDAS: %d ok, %d falhas" % [n - falhas, falhas])
	quit(1 if falhas > 0 else 0)
