## Eventos do nada no salão: força um de cada e confere que acontece e que o bicho volta ao normal.
## Uso: --headless --path poker res://tests/eventos_teste.tscn   |  com janela: -- <png> (bunda pegando fogo)
extends Node
var falhas := 0


func ok(c: bool, n: String) -> void:
	print("  OK  " if c else "FALHOU ", n)
	falhas += 0 if c else 1


func ate(f: Callable, max_s: float) -> bool:
	var t := 0.0
	while not f.call() and t < max_s:
		await get_tree().process_frame
		t += get_process_delta_time()
	return f.call()


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	Settings.bot_voice = 0
	reparent(get_tree().root)
	get_tree().current_scene = null
	get_tree().change_scene_to_file("res://scenes/lobby.tscn")
	await get_tree().scene_changed
	var l := get_tree().current_scene
	var ev: Node = l.eventos
	ev.set_process(false)
	await get_tree().create_timer(1.0).timeout
	var a := OS.get_cmdline_user_args()
	if a.size() > 0:
		var n: Node3D = l.npcs[0]
		n._larga_tudo("parado", 60.0)
		n.global_position = Vector3(3, 0.05, 2.5)
		n.toon.rotation.y = 0.4
		n.target = n.global_position
		n._arrived = true
		ev._mostra(n.toon, 6.0, true, true)
		n.toon.walk_speed = 3.5
		n.set_physics_process(false)
		var c := Camera3D.new()
		l.add_child(c)
		c.fov = 40
		var folha := Image.create(1920, 540, false, Image.FORMAT_RGB8)
		c.make_current()
		for k in 3:
			var b: Basis = n.toon.global_basis.orthonormalized()
			c.look_at_from_position(n.global_position + b * [Vector3(1.6, 1.2, 1.7), Vector3(-2.2, 1.1, 0.2), Vector3(0.7, 1.1, -2.2)][k], n.global_position + Vector3(0, 0.75, 0))
			await get_tree().create_timer(0.5).timeout
			c.make_current()
			await RenderingServer.frame_post_draw
			var im := get_viewport().get_texture().get_image()
			im.convert(Image.FORMAT_RGB8)
			im.resize(960, 540)
			folha.blit_rect(im, Rect2i(160, 0, 640, 540), Vector2i(k * 640, 0))
		folha.save_png(a[0])
		get_tree().quit()
		return
	Engine.time_scale = 4.0
	for tipo in ev.TIPOS:
		for n in l.npcs:   # todo mundo de pé e livre, perto do meio
			n._larga_tudo("passear", 30.0)
			n.target = n.global_position
			n._arrived = true
			n.toon.stop_emote()
			n.down = false
		await get_tree().create_timer(0.3).timeout
		var q := {"v": ""}
		await ate(func():
			q.v = ev.sorteia(tipo)
			return q.v != "", 8.0)
		var viu: Callable = func(): return l.npcs.any(func(n): return n.toon.emote != "")
		match tipo:
			"surto", "ladrao": viu = func(): return l.npcs.any(func(n): return n.intent == "panico" and n.toon.walk_speed > 3.0)
			"desmaio": viu = func(): return l.npcs.any(func(n): return n.down)
			"fogueira":
				ev.set_process(true)
				ev.espera = 999.0
				viu = func(): return l.npcs.any(func(n): return n.intent == "panico" and n.toon._panico > 0.0)
		ok(q.v == tipo and await ate(viu, 60.0), "acontece: " + tipo)
		ok(await ate(func(): return not l.npcs.any(func(n): return n.intent == "panico" or n.down), 40.0), "volta ao normal: " + tipo)
	l.player.global_position = l.casa.fogueira + Vector3(0, 0.1, 0)
	ok(await ate(func(): return ev.queimando(), 2.0), "eu também queimo")
	print("FALHAS ", falhas)
	get_tree().quit(1 if falhas else 0)
