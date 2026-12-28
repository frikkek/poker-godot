extends Node
## Som pela casa: longe, porta aberta/fechada, parede. res://tests/acustica_teste.tscn
var falhas := 0


func ok(c: bool, t: String) -> void:
	print(("ok    " if c else "FALHA ") + t)
	if not c:
		falhas += 1


func _ready() -> void:
	var l: Node3D = (load("res://scenes/lobby.tscn") as PackedScene).instantiate()
	add_child(l)
	for _i in 20:
		await get_tree().process_frame
	var a: Node = l.som
	for p in l.casa._portas:
		p.a = 0.0
	ok(l.casa._portas.size() == l.casa.PORTAS.filter(func(d): return d[5] != "arco").size(), "toda passagem com porta tem porta (o arco da praça é aberto)")
	ok(l.casa.find_children("*", "Label3D", true, false).filter(func(n): return n.text in ["Quarto", "Cozinha", "Banheiro", "Sala de Música"]).is_empty(), "sem placas de nome")
	var no := Vector3(14.5, 1.4, -1.0)                       # corredor, em frente ao quarto 1
	var perto: Array = a.som(Vector3(15.5, 1.4, -1.0), no)
	var longe: Array = a.som(Vector3(26, 1.4, -1.0), no)
	var q := Vector3(14.5, 1.4, -4.0)
	var fechada: Array = a.som(q, no)
	for p in l.casa._portas:
		if p.i == 4: p.a = 1.75
	var aberta: Array = a.som(q, no)
	var banho: Array = a.som(Vector3(24.5, 1.4, -6.0), q)    # duas portas (uma fechada)
	var cassino: Array = a.som(Vector3(-8, 1.4, 0), q)       # do outro lado da casa
	for x in [["perto", perto], ["longe na mesma sala", longe], ["porta aberta", aberta], ["porta fechada", fechada], ["do banheiro para o quarto", banho], ["cassino para o quarto", cassino]]:
		print("  %-28s %6.1f dB  %6.0f Hz" % [x[0], x[1][0], x[1][1]])
	ok(perto[0] == 0.0 and perto[1] > 18000, "perto = limpo")
	ok(longe[1] < perto[1] and longe[1] > 3000, "longe perde agudo mas dá para entender")
	ok(aberta[0] > fechada[0] + 6 and aberta[1] > fechada[1] * 3, "porta fechada abafa bem mais que aberta")
	ok(fechada[1] < 2000 and fechada[0] < -8, "porta fechada: voz abafada")
	ok(banho[0] < fechada[0] - 3 and cassino[0] <= banho[0] + 3, "dois cômodos: ainda mais baixo")
	# um tocador de verdade ganha canal com filtro, e devolve quando acaba
	l.player.global_position = Vector3(14.5, 0, -1.0)
	for p in l.casa._portas:
		p.a = 0.0
	var p3 := AudioStreamPlayer3D.new()
	p3.stream = load("res://scripts/sfx.gd").get_loop("lareira")
	p3.bus = "SFX"
	p3.add_to_group("abafa")
	l.add_child(p3)
	p3.global_position = Vector3(14.5, 1.4, -6.5)
	p3.play()
	for _i in 3:
		await get_tree().process_frame
	ok(str(p3.bus).begins_with("Abafa"), "som do quarto fechado foi para um canal abafado (%s)" % p3.bus)
	p3.stop()
	for _i in 2:
		await get_tree().process_frame
	ok(p3.bus == "SFX", "e volta ao canal normal")
	print("RESULTADO acustica: %d falhas" % falhas)
	get_tree().quit(falhas)
