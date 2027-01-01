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
	arma.troca("pistola")
	var tambor: Node3D = arma._pecas.Tambor[0]
	var fechado := tambor.position
	for caso in [[0, 6], [4, 9], [2, 1], [5, 1]]:
		arma.recarrega(2.1, 0, caso[0], caso[1])
		for i in range(1, 100):
			arma.rec = i / 100.0
			arma._recarga()
			if i in [35, 70]:
				var visiveis := 0
				for bala in arma._balas:
					if bala.visible:
						visiveis += 1
				confere(visiveis == (caso[0] if i == 35 else mini(6, caso[0] + caso[1])), "Contagem do tambor")
				confere(tambor.position.x < -0.06, "Tambor não abriu")
			if i == 93:
				confere(tambor.position.is_equal_approx(fechado), "Tambor não fechou")
		arma.cancela()
	arma.recarrega(2.1)
	arma.rec = 0.55
	arma._recarga()
	arma.cancela()
	confere(tambor.position.is_equal_approx(fechado) and not arma._carregador.visible, "Cancelamento da recarga")
	arma.troca("escopeta")
	toon.queue_free()
	await process_frame
	print("Recarga visual: ", falhas, " falhas")
	quit(1 if falhas else 0)
