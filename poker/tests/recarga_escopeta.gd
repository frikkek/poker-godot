## Godot --headless --path poker --script res://tests/recarga_escopeta.gd
extends SceneTree

var falhas := 0

func _initialize() -> void:
	_testa.call_deferred()

func confere(ok: bool, msg: String) -> void:
	if not ok:
		falhas += 1
		push_error(msg)

func _testa() -> void:
	var toon = load("res://scripts/toon.gd").new()
	toon.standing = true
	toon.setup(load("res://scripts/characters.gd").by_id("loba"), 1)
	root.add_child(toon)
	var arma = load("res://scripts/arena/arena_arma.gd").nova(toon, "escopeta")
	var esq: Node3D = arma._pecas.Cart0[0]
	var dir: Node3D = arma._pecas.Cart1[0]
	var lugar := dir.position
	for caso in [[1, 5], [0, 1], [0, 2]]:
		arma.recarrega(1.0, 0, caso[0], caso[1])
		for i in range(1, 100):
			arma.rec = i / 100.0
			arma._recarga()
			if caso[0] == 1:
				confere(dir.visible and dir.position.is_equal_approx(lugar), "Mexeu no cartucho intacto")
			if i == 40:
				confere(not esq.visible and dir.visible == (caso[0] == 1), "Ejeção incorreta")
			if i == 95:
				confere(dir.visible and esq.visible == (caso[0] + caso[1] >= 2), "Carga incorreta")
		arma.cancela()
		confere(is_zero_approx(arma._pecas.Canos[0].rotation.x), "Canos abertos")
	toon.queue_free()
	await process_frame
	print("Recarga visual: ", falhas, " falhas")
	quit(1 if falhas else 0)
