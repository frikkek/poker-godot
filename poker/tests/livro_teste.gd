## A estante e o livro: todas as obras abrem, viram página, lembram onde parei, vão na mochila e voltam para a estante.
## Uso: res://tests/livro_teste.tscn (sem janela) ou, com janela, -- <base.png> para as fotos.
extends Node

var falhas := 0


func ok(c: bool, n: String) -> void:
	print("  OK  " if c else "FALHOU ", n)
	falhas += int(not c)


func _espera(s: float) -> void:
	await get_tree().create_timer(s).timeout


func _foto(base: String, n: String) -> void:
	if base != "":
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png("%s_%s.png" % [base.get_basename(), n])


func _tecla(k: Key) -> void:
	var e := InputEventKey.new()
	e.keycode = k
	e.physical_keycode = k
	e.pressed = true
	Input.parse_input_event(e)
	await _espera(0.55)


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var base := a[0] if a.size() > 0 and a[0].ends_with(".png") else ""
	var l: Node3D = (load("res://scenes/lobby.tscn") as PackedScene).instantiate()
	add_child(l)
	await _espera(1.2)
	var L: Node = l.livro
	var lei: Control = L.leitor
	var ind: Array = lei.indice()
	Settings.marcadores = {}
	ok(ind.size() > 0, "tem livros na estante (%d)" % ind.size())
	l.player.global_position = Vector3(19.7, 0.05, 3.0)
	await _espera(0.4)
	var nas := 0
	for p in L.prateleiras:
		nas += p.livros.size()
	ok(nas == ind.size(), "todos os livros têm lombada na estante")
	for z in [2.2, 3.75]:
		l.player.global_position = Vector3(19.65, 0.05, z)
		l.yaw = -PI / 2
		l.pitch = -0.32
		await _espera(0.5)
		await _foto(base, "prat%d" % int(z))
	var erros := 0
	for p in L.prateleiras:
		for b: Dictionary in p.livros:   # olhar para cada um: é ele que vem para a mão
			var alvo: Vector3 = p.to_global(Vector3(b.x, 1.29, 0.12))
			l.player.global_position = Vector3(19.65, 0.05, p.global_position.z)
			await get_tree().physics_frame
			await get_tree().process_frame
			var d: Vector3 = (alvo - l.camera.global_position).normalized()
			var q: Variant = p.mira(l.camera.global_position, d, l.player.global_position)
			if q == null or q.is_empty() or q.id != b.id:
				erros += 1
	ok(erros == 0, "cada lombada responde à mira (%d erradas)" % erros)
	l.yaw = -PI / 2
	l.pitch = 0.22
	l.player.global_position = Vector3(19.65, 0.05, 3.75)
	await _espera(0.5)
	var cl := InputEventMouseButton.new()
	cl.button_index = MOUSE_BUTTON_LEFT
	cl.pressed = true
	print("  mira: ", l._option().get("hint", ""), " / item '", l.item, "'")
	await _foto(base, "mira")
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	ok(L.clica() and l.item == "livro" and L.id != "", "o clique pega o livro da mira (%s)" % L.id)
	await _espera(0.4)
	await _foto(base, "vaga")
	ok("Devolver" in str(l._option().get("hint", "")), "na vaga dele, devolve")
	L.clica()
	ok(L.id == "" and l.item == "", "clique de novo põe de volta")
	for f: Dictionary in ind:
		var t0 := Time.get_ticks_usec()
		var deu: bool = lei.le(f.id)
		var ms := (Time.get_ticks_usec() - t0) / 1000.0
		var cheias: int = lei._paginas.size()
		ok(deu and cheias > (1 if f.has("paginas") else 1), "%s abre em %.0f ms (%d páginas)" % [f.id, ms, cheias])
		if f.has("paginas"):
			for k in cheias:
				if lei._imagem(f.id, k) == null:
					ok(false, "%s: página %d não abre" % [f.id, k + 1])
		lei.vira(1)
		await _espera(0.2)
		if f == ind[0]:
			await _foto(base, "virando")
		await _espera(0.35)
		await _foto(base, "le_" + str(f.id))
	var id: String = ""
	for f: Dictionary in ind:
		if not f.has("paginas") and id == "":
			id = f.id
	L.pega_livro(id)
	L.le()
	ok(l.item == "livro" and l.inv_panel.itens.has("livro") and ("livro" in Settings.barra or "livro" in Settings.bolsa), "livro na mão e na mochila")
	await _tecla(KEY_D)
	await _tecla(KEY_RIGHT)
	var onde: int = lei.par
	ok(onde > 0, "as teclas viram a página")
	await _tecla(KEY_ESCAPE)
	ok(not lei.aberto() and not l.pause_panel.visible, "Esc fecha só o livro")
	L.le()
	ok(lei.par == onde, "abriu onde parei")
	lei.fecha()
	ok(str(l._my_state()[9]).begins_with("livro#"), "os amigos sabem a cor da capa")
	l.yaw = PI
	l.pitch = -0.25
	await _espera(1.0)
	await _foto(base, "mao1")
	l.player.global_position = Vector3(15.5, 0.05, 5.0)
	l._toggle_view()
	l.yaw = 0.0
	l.pitch = -0.3
	l.toon.rotation.y = PI * 0.9
	await _espera(1.0)
	await _foto(base, "mao3")
	L.devolve()
	ok(l.item == "" and not "livro" in Settings.barra and not "livro" in Settings.bolsa and L.vista == null, "devolvido")
	print("FIM: %d falhas" % falhas)
	get_tree().quit()
