## Chat de digitar no salão: abrir com "/", escrever, mandar, abas, andar travado e bicho escutando.
## Uso: res://tests/chat_teste.tscn --teste -- <png> (com janela) ou headless sem png.
extends Node
const Chat := preload("res://scripts/ui/chat.gd")
var falhas := 0


func ok(c: bool, n: String) -> void:
	print("  OK  " if c else "FALHOU ", n)
	falhas += 0 if c else 1


func tecla(k: int, u := 0) -> void:
	for p in [true, false]:
		var e := InputEventKey.new()
		e.keycode = k as Key
		e.unicode = u if p else 0
		e.pressed = p
		Input.parse_input_event(e)
	await get_tree().process_frame
	await get_tree().process_frame


func _ready() -> void:
	Settings.idioma = "pt"
	var sc: Node = (load("res://scenes/lobby.tscn") as PackedScene).instantiate()
	add_child(sc)
	await get_tree().create_timer(2.0).timeout
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	await tecla(KEY_SLASH, 47)
	ok(Chat.aberto, "abre com /")
	for c in "oi gente, wasd":
		await tecla(KEY_W if c == "w" else KEY_A, c.unicode_at(0))
	ok(Chat.eu.texto == "oi gente, wasd", "escreve: " + Chat.eu.texto)
	Input.action_press("ui_up")
	var p0: Vector3 = sc.player.position
	await get_tree().create_timer(0.4).timeout
	ok(Vector2(sc.player.position.x - p0.x, sc.player.position.z - p0.z).length() < 0.05, "não anda escrevendo")
	Input.action_release("ui_up")
	var ouviu := [""]
	if Settings.ouvido != null:
		Settings.ouvido.ouvi.connect(func(t): ouviu[0] = t)
	await tecla(KEY_ENTER)
	ok(not Chat.aberto and Chat.linhas[-1][1] == "oi gente, wasd", "mandou e fechou")
	ok(ouviu[0] != "" or Settings.ouvido == null, "bichos escutam o Mundo")
	Chat.bicho("Vó Cida", "Oi, meu neto! Senta aqui.")
	Net.lobby_event.emit("chat", ["bora um poker? [b]oi[/b]", "Ana"], 5)
	await tecla(KEY_SLASH, 47)
	await tecla(KEY_B, 98)
	ok(Chat.eu._corpo.get_parsed_text().contains("Vó Cida"), "Mundo mostra os bichos")
	if not OS.get_cmdline_user_args().is_empty():
		await RenderingServer.frame_post_draw
		get_viewport().get_texture().get_image().save_png(OS.get_cmdline_user_args()[0])
	await tecla(KEY_TAB)
	ok(not Chat.eu._corpo.get_parsed_text().contains("Vó Cida") and Chat.eu._corpo.get_parsed_text().contains("[b]oi"), "Players só tem gente")
	await tecla(KEY_ESCAPE)
	ok(not Chat.aberto and not sc.options.visible and not (sc.pause_panel != null and sc.pause_panel.visible), "Esc só fecha o chat")
	print("CHAT: ", falhas, " falhas")
	get_tree().quit(1 if falhas > 0 else 0)
