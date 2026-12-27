## Tiro no pianista: o 1º enlouquece (e continua no piano), o 2º derruba. res://tests/pianista_teste.tscn [-- foto.png]
extends Node


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var l: Node3D = (load("res://scenes/lobby.tscn") as PackedScene).instantiate()
	add_child(l)
	await get_tree().create_timer(1.0).timeout
	var i := 0
	for g in l.casa.programas:
		if g.tipo == "piano":
			l.npcs[0].prog = g
			g["quem"] = l.npcs[0]
			l.npcs[0].intent = "casa"
			l.npcs[0]._arrived = true
			l.npcs[0]._usa_programa()
	l.player.global_position = Vector3(l.npcs[0].global_position) + Vector3(1.2, 0, 1.0)
	print("tocando: ", l.instr.musica.get("titulo", "nada"))
	await get_tree().create_timer(0.5).timeout
	var falhas := 0
	var t0: float = l.instr.musica.t
	await get_tree().create_timer(1.0).timeout
	var normal: float = l.instr.musica.t - t0
	l._gun_hit(1, i, Vector3.FORWARD, l.npcs[i].global_position + Vector3(0, 0.8, 0), 1.0)
	await get_tree().create_timer(0.3).timeout
	t0 = l.instr.musica.t
	var s0 := Time.get_ticks_msec()
	await get_tree().create_timer(2.0).timeout
	var louco: float = (l.instr.musica.t - t0) / ((Time.get_ticks_msec() - s0) / 1000.0)
	print("ritmo normal %.0f, louco %.0f" % [normal, louco])
	if louco < normal * 1.2 or l.npcs[i].down:
		falhas += 1
		print("FALHA: não enlouqueceu")
	if l.npcs[i].toon.olhos_loucos <= 0.0:
		falhas += 1
		print("FALHA: olhos normais")
	if a.size() > 0:
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(a[0])
	l._gun_hit(1, i, Vector3.FORWARD, l.npcs[i].global_position + Vector3(0, 0.8, 0), 1.0)
	await get_tree().create_timer(0.3).timeout
	if not l.npcs[i].down:
		falhas += 1
		print("FALHA: o segundo tiro não derrubou")
	print("RESULTADO pianista: %d falhas" % falhas)
	get_tree().quit(falhas)
