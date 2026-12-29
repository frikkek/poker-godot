## Recarga: a vista leva tranquinhos e volta para o lugar exato (a mira não pode andar). --headless res://tests/soco_teste.tscn -- --teste
extends Node3D


func _ready() -> void:
	var m: Node3D = load("res://scenes/arena.tscn").instantiate()
	add_child(m)
	await get_tree().process_frame
	m._regra("bichos", 0)
	m.comeca()
	await get_tree().create_timer(1.0).timeout
	var j: Node3D = m.jogador
	m.R.fase = "jogo"
	if not j.vivo:
		m._nasceu(1, Vector3(0, 0.02, 0), 0.0, "fuzil", 1)
	await get_tree().create_timer(0.5).timeout
	print("vivo ", j.vivo)
	var ruins := 0
	for q in ["pistola", j.principal]:
		j.pega(q)
		await get_tree().create_timer(0.6).timeout
		var antes: Vector3 = j._pivo.rotation
		j.pente[q] = 0
		j.recarrega()
		var pior := 0.0
		while j._rec >= 0.0:
			await get_tree().process_frame
			pior = maxf(pior, (j._pivo.rotation - antes).length())
		await get_tree().create_timer(0.35).timeout
		var sobra: float = (j._pivo.rotation - antes).length()
		var ok: bool = pior > 0.008 and pior < 0.09 and sobra < 0.002
		ruins += 0 if ok else 1
		print("%s %-11s balança até %.2f graus, sobra %.3f" % ["ok  " if ok else "RUIM", q, rad_to_deg(pior), rad_to_deg(sobra)])
	print("SOCO: %d ruins" % ruins)
	get_tree().quit()
