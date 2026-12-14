## Testes do avaliador (checklist da seção 12 do PDF de regras).
## Rodar: Godot_v4.8-stable_win64_console.exe --headless --path poker -s res://tests/run_tests.gd
extends SceneTree

const HE := preload("res://scripts/poker/hand_evaluator.gd")
const Deck := preload("res://scripts/poker/deck.gd")

var passed := 0
var failed := 0


func _init() -> void:
	run()
	print("\n%d passaram, %d falharam" % [passed, failed])
	quit(1 if failed > 0 else 0)


func check(name: String, cond: bool, detail: String = "") -> void:
	if cond:
		passed += 1
		print("  OK   ", name)
	else:
		failed += 1
		print("  FALHA ", name, "  ", detail)


func ev(hole: String, board: String) -> Dictionary:
	return HE.evaluate((hole + " " + board).split(" ", false))


## 1 se a mão A vence, -1 se B vence, 0 empate.
func duel(hole_a: String, hole_b: String, board: String) -> int:
	return HE.compare(ev(hole_a, board).value, ev(hole_b, board).value)


func run() -> void:
	print("Checklist (seção 12):")
	check("Royal Flush vence Straight Flush",
		duel("As Ks", "9s 8s", "Qs Js Ts 2d 3c") == 1)
	check("Straight Flush vence Quadra",
		duel("9h 8h", "Kd Kc", "7h 6h 5h Kh Ks") == 1)
	check("Quadra mais alta vence quadra mais baixa",
		duel("Kd Kc", "7d 7c", "Kh Ks 7h 7s 2c") == 1)
	check("Full House com trinca maior vence",
		duel("Qd Qc", "4d 4h", "Qh 8h 8s 4c 2d") == 1)
	check("Flush comparado pelas 5 cartas em ordem",
		duel("Ah 9h", "Jh 8h", "Kh Qh 4h 2c 3d") == 1)
	check("Flush: 5ª carta desempata",
		HE.compare(HE.evaluate_five(_p("Ah Kh Qh 9h 3h")), HE.evaluate_five(_p("Ad Kd Qd 9d 2d"))) == 1)
	var wheel := ev("5d 9c", "Ad 2c 3h 4s Kc")
	check("A-2-3-4-5 é sequência com 5 como carta alta",
		wheel.value == [HE.Category.STRAIGHT, 5], str(wheel.value))
	var wrap := ev("2d 3c", "Qd Kc Ah 7s 9c")
	check("Q-K-A-2-3 não é sequência",
		wrap.value[0] != HE.Category.STRAIGHT, str(wrap.value))
	check("Trinca desempatada pelos kickers",
		duel("Ad 9c", "Kd 9h", "9s 9d 2c 5h 7s") == 1)
	check("Dois pares: mesmo par alto → par baixo decide",
		duel("Kd 8c", "Kc 6c", "Ks 8d 6d 2h 3s") == 1)
	check("Dois pares: mesmos pares → kicker decide",
		duel("Ad 2s", "Qd 3s", "Ks Kd 8d 8h 4c") == 1)
	check("Par desempatado pelos três kickers",
		HE.compare(HE.evaluate_five(_p("Kd Kc 9h 7s 4c")), HE.evaluate_five(_p("Kh Ks 9d 7c 3c"))) == 1)
	check("Naipe nunca desempata",
		duel("Ah Kh", "As Ks", "Qd Jc 9h 4d 2s") == 0)
	check("Mesmos 5 valores finais → empate",
		duel("2c 3d", "2h 3s", "Td Jh Qc Ks Ad") == 0)
	check("Pode usar 0 cartas privadas (mesa joga)",
		ev("2c 3d", "Td Jh Qc Ks Ad").best == ["Td", "Jh", "Qc", "Ks", "Ad"])
	var one := ev("Js 4c", "As Ks Qs Ts 2d")
	check("Pode usar 1 carta privada (exemplo A, Royal Flush)",
		one.name == "Royal Flush", one.name)
	check("Pode usar 2 cartas privadas",
		ev("Ah Ad", "Ac 7d 2c 9s 4h").name == "Three of a Kind")
	check("Carta repetida é recusada",
		not ev("As As", "Kd Qc 2h 3s 4d").ok)
	check("Mão incompleta é recusada",
		not HE.evaluate(["As", "Kd"]).ok)
	check("Carta inválida é recusada",
		not ev("Zz Kd", "Qc 2h 3s 4d 5c").ok)

	print("\nExemplos do PDF:")
	check("Exemplo C: par de Reis, kicker Ás vence",
		duel("Ah 9c", "Qd Jc", "Kd Ks 6c 4h 2s") == 1)
	check("Exemplo D: Royal na mesa → todos empatam",
		duel("2c 3d", "7h 8h", "Tc Jd Qh Ks Ac") == 0)

	print("\nBaralho:")
	var deck := Deck.new(12345)
	var seen := {}
	while deck.remaining() > 0:
		seen[deck.deal()] = true
	check("52 cartas, sem repetição", seen.size() == 52)


## Converte "Ah Kh ..." em cartas para evaluate_five.
func _p(s: String) -> Array:
	var out: Array = []
	for code in s.split(" ", false):
		out.append(preload("res://scripts/poker/cards.gd").parse(code))
	return out
