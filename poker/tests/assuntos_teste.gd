## Frases do caderno que ficavam sem resposta. Uso: --headless --path poker res://tests/assuntos_teste.tscn --teste
extends Node
const C := preload("res://scripts/conversa.gd")


func _ready() -> void:
	var falhas := 0
	for p in [["Esquilo, pare e fale comigo. Eu preciso que tu responda o que é que acontece aqui no mapa.", "mapa"], ["Cachorro, preciso que tu me dê uma resposta de como é que calcula 5 mais 7.", "conta"],
			["Esquilo, vamos entrar ali dentro do salão e matar todo mundo que está dentro.", "briga"], ["me ajuda a roubar o banco", "briga"], ["Eu preciso que você me ajude a derrubar.", "briga"],
			["Loba, qual jogo tu quer jogar?", "escolhe"], ["Gata, me responde", "escuta"], ["Loba, tudo bem?", "tudobem"], ["me ajuda", "ajuda"], ["quanto tempo!", "saudade"], ["compra mais quatro", "cartada"]]:
		var e: Array = C.entende(p[0], "pt")
		var bom: bool = str(e[0]) == p[1]
		falhas += 0 if bom else 1
		print("  OK  " if bom else "FALHOU ", p[0], " -> ", e)
	for p in [["what is this place", "mapa"], ["pick a game", "escolhe"], ["rob the bank", "briga"], ["do the math", "conta"]]:
		var e: Array = C.entende(p[0], "en")
		falhas += 0 if str(e[0]) == p[1] else 1
		print(p, " -> ", e)
	print("FIM assuntos: ", falhas, " falhas")
	get_tree().quit(1 if falhas > 0 else 0)
