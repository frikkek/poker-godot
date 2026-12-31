## Escopeta e pistola no salão: dois tiros, recarga sozinha, bicho cai, cada um cai uma vez. res://tests/arma_teste.tscn [-- <png base>]
extends Node
var falhas := 0
func ok(c: bool, n: String) -> void:
	print("  OK  " if c else "FALHA ", n)
	falhas += 0 if c else 1
func _ready() -> void:
	_run.call_deferred()
func foto(base: String, n: String) -> void:
	if base != "":
		get_viewport().get_texture().get_image().save_png(base + n + ".png")
func _run() -> void:
	var a := OS.get_cmdline_user_args()
	var base := a[0] if not a.is_empty() else ""
	reparent(get_tree().root)
	get_tree().current_scene = null
	get_tree().change_scene_to_file("res://scenes/lobby.tscn")
	await get_tree().scene_changed
	var L := get_tree().current_scene
	await get_tree().create_timer(1.2).timeout
	for n in L.npcs:
		n.set_physics_process(false)
		n.global_position = Vector3(n.global_position.x, 0.05, 40.0)
	L.player.global_position = Vector3(3.0, 0.1, 1.5)
	L.yaw = 0.0
	L.pitch = -0.05
	for k in 2:
		L.npcs[k].global_position = Vector3(2.75 + k * 0.6, 0.05, -0.6)
	L._equip("escopeta")
	await get_tree().create_timer(0.8).timeout
	if OS.get_cmdline_user_args().has("pulso"):
		var pior := 0.0
		var antes := Transform3D.IDENTITY
		for i in 90:
			L.pitch = 0.52 * sin(i * 0.12)
			L.yaw = 0.45 * cos(i * 0.15)
			await get_tree().create_timer(0.0).timeout
			var relativo: Transform3D = L.arma.global_transform.affine_inverse() * L.toon.body.global_transform * L.toon._mao_x[1]
			if i > 0:
				var mm := relativo.origin.distance_to(antes.origin)
				if mm > pior and mm > 0.002:
					print("PULSO quadro ",i," alvo ",L.toon.hold[1]," firme ",L.toon._firme[1]," olhos ",L.toon.nos_olhos," local ",relativo.origin)
				pior = maxf(pior, mm)
			antes = relativo
		print("PULSO SALAO mm ", pior * 1000.0)
		get_tree().quit(1 if pior > 0.003 else 0)
		return
	foto(base, "1")
	ok(L.arma != null and L.arma.tiros == 2, "escopeta na mão com dois tiros")
	ok(L.toon.agarrando(0) and L.toon.agarrando(1), "as duas mãos seguram")
	L._fire()
	await get_tree().create_timer(0.06).timeout
	foto(base, "2")
	ok(L.arma.tiros == 1, "gastou um")
	ok(L.npcs[0].down or L.npcs[1].down, "alguém caiu")
	await get_tree().create_timer(0.45).timeout
	L._fire()
	ok(L.arma.tiros == 0 and not L.arma.pronta(), "gastou o segundo")
	await get_tree().create_timer(0.7).timeout
	foto(base, "3")
	ok(absf(L.arma._canos.rotation.x) > 0.5, "abriu para recarregar")
	await get_tree().create_timer(0.2).timeout
	foto(base, "3b")
	await get_tree().create_timer(0.2).timeout
	foto(base, "3c")
	for n in L.npcs.slice(0, 2):
		n._texto_na_cabeca()
		print("voou %.1f m, nome a %.2f m da cabeça" % [n.toon.onde_caiu().distance_to(n.global_position), n._tag.global_position.distance_to(n.toon.head.global_position)])
	await get_tree().create_timer(1.0).timeout
	ok(L.arma.tiros == 2 and L.arma.pronta() and L.arma._canos.rotation.x == 0.0, "recarregou e fechou")
	L._toggle_view()
	L.cam_pivot.rotation.y = PI
	L.yaw = 0.0
	await get_tree().create_timer(0.5).timeout
	if base != "":   # de frente
		var c := Camera3D.new()
		L.add_child(c)
		c.fov = 45
		for it in ["escopeta", "pistola"]:
			L._equip(it)
			await get_tree().create_timer(0.7).timeout
			c.global_position = L.player.global_position + Vector3(1.5, 1.0, -1.9)
			c.look_at(L.player.global_position + Vector3(0, 0.75, 0))
			c.make_current()
			L.toon.rotation.y = 0.0
			await get_tree().create_timer(0.3).timeout
			foto(base, "4" if it == "escopeta" else "5")
	L._equip("pistola")
	await get_tree().create_timer(0.4).timeout
	L._gun_cd = 0.0
	L._fire()
	ok(L.arma.tipo == "pistola" and L._gun_cd > 0.5, "pistola atira")
	L._equip("")
	await get_tree().process_frame
	ok(L.arma == null, "guardou")
	print("RESULTADO arma: %d falhas" % falhas)
	get_tree().quit()
