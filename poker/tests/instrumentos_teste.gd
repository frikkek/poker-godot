## Rodinha de instrumentos e teclas de quem toca: número não troca o que está na mão. res://tests/instrumentos_teste.tscn
extends Node
var falhas := 0


func ok(c: bool, n: String) -> void:
	print("  OK  " if c else "FALHA ", n)
	falhas += 0 if c else 1


func tecla(k: int, solta := true, so_solta := false) -> void:
	for p in ([false] if so_solta else ([true, false] if solta else [true])):
		var e := InputEventKey.new()
		e.keycode = k as Key
		e.physical_keycode = k as Key
		e.pressed = p
		Input.parse_input_event(e)
		await get_tree().process_frame
		await get_tree().process_frame


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	var lb: Node = load("res://scenes/lobby.tscn").instantiate()
	get_tree().root.add_child(lb)
	for _i in 40:
		await get_tree().process_frame
	await tecla(KEY_5, false)
	ok(lb.roda_i.visible, "5 abre a rodinha")
	lb.roda_i._vec = Vector2(0, -90)
	lb.roda_i._pinta()
	await tecla(KEY_5, true, true)
	ok(not lb.roda_i.visible and lb.item == "violao", "soltou o 5 em cima do violão: pegou (%s)" % lb.item)
	for k in [KEY_1, KEY_2, KEY_3, KEY_4, KEY_5, KEY_6, KEY_7, KEY_8, KEY_9, KEY_0, KEY_I, KEY_M, KEY_B]:
		await tecla(k)
	ok(lb.item == "violao" and not lb.inv_panel.visible and not lb.mapa.visible and not lb.wheel.visible, "tocando, nenhum número ou letra abre outra coisa")
	await tecla(KEY_Z, false)
	ok(lb.instr._apertadas.get(0, {}).has(36), "Z toca a primeira nota")
	await tecla(KEY_F)
	ok(lb.item == "", "F guarda")
	lb._equip("bateria")
	var notas := []
	for q in 4:
		await tecla(KEY_1 + q)
		for k in lb.instr.KITS[q]:
			await tecla(k, false)
			if lb.instr._apertadas.get(0, {}).has(lb.instr.KITS[q][k]) and lb.instr._acha("bateria", lb.instr.KITS[q][k])[1] == 1.0:
				notas.append(k)
			await tecla(k, true, true)
	ok(notas.size() == 36 and lb.item == "bateria", "as almofadas e o pedal tocam nos quatro timbres (%d) e nada mais acontece" % notas.size())
	await tecla(KEY_F)
	ok(lb.item == "", "F guarda a bateria")
	lb._equip("keytar")
	await tecla(KEY_C, false)
	await get_tree().create_timer(3.6).timeout
	ok(lb.instr._vozes.any(func(v): return v.dono == 0 and v.nota == 52 and v.p.playing and v.solta == 0.0), "a keytar segura a nota além do fim da gravação")
	await tecla(KEY_C, true, true)
	await get_tree().create_timer(0.8).timeout
	ok(not lb.instr._vozes.any(func(v): return v.dono == 0 and v.nota == 52 and v.p.playing), "soltou: a nota some")
	await tecla(KEY_F)
	await tecla(KEY_2)
	ok(lb.item == "pistola", "mãos livres: os números voltam a trocar de item")
	print("FALHAS: ", falhas)
	get_tree().quit(falhas)
