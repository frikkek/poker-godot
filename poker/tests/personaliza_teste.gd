## Entrar, trocar tudo e sair do Personalizar muitas vezes (menu e armário do salão), com janela: res://tests/personaliza_teste.tscn --teste [-- voltas [menu|mouse|esc [primeiro item]]]
extends Node


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	reparent(get_tree().root)
	get_tree().current_scene = null
	var a := OS.get_cmdline_user_args()
	var voltas := int(a[0]) if not a.is_empty() else 3
	var menu := a.has("menu")   # no menu inicial, com a gata e a qualidade do jogador
	if menu:
		Settings.character = "gata"
		Settings.quality = 2
	get_tree().change_scene_to_file("res://scenes/menu.tscn" if menu else "res://scenes/lobby.tscn")
	await get_tree().scene_changed
	var L := get_tree().current_scene
	await get_tree().create_timer(1.0).timeout
	if a.has("mouse"):
		await _mouse(L)
		return
	for v in voltas:
		var ed: Control
		if menu:
			L._open_customize()
			ed = L.get_child(L.get_child_count() - 1)
		elif a.has("esc"):   # Esc > Opções > Bichos > Personalizar, com cada coisa na mão
			var it: String = ["pistola", "escopeta", "celular", "filmadora", "violao", "keytar", "livro", "fita", "sax", "flauta"][(v + int(a[2]) if a.size() > 2 else v) % 10]
			L.third = v % 2 == 1
			L._equip(it)
			await get_tree().create_timer(0.8).timeout
			print("na mao: ", it, " item ", L.item)
			ed = preload("res://scripts/ui/customize.gd").new()
			L.options.get_parent().add_child(ed)
		else:
			L.abre_armario()
			ed = L.armario
		await get_tree().create_timer(0.3).timeout
		var bs := ed.find_children("*", "Button", true, false)
		print("volta ", v, " botoes ", bs.size(), " mouse ", Input.mouse_mode)
		for k in 30:
			var vivos := ed.find_children("*", "Button", true, false).filter(func(b): return b.is_visible_in_tree() and not b.disabled and not str(b.text).to_lower() in ["voltar", "pronto", "fechar", "salvar", "ok", "x"])
			if vivos.is_empty():
				break
			var b: Button = vivos[randi() % vivos.size()]
			if not is_instance_valid(ed) or ed.is_queued_for_deletion():
				break
			b.pressed.emit()
			for q in randi() % 4 + 1:
				await get_tree().process_frame
		if is_instance_valid(ed) and not ed.is_queued_for_deletion():
			ed.closed.emit()
			ed.queue_free()
		await get_tree().create_timer(0.2).timeout
	print("PERSONALIZA: chegou ao fim, ", voltas, " voltas")
	get_tree().quit(0)


func _clica(p: Vector2) -> void:
	for on in [true, false]:
		var e := InputEventMouseButton.new()
		e.button_index = MOUSE_BUTTON_LEFT
		e.pressed = on
		e.position = p
		e.global_position = p
		Input.parse_input_event(e)
		await get_tree().create_timer(0.08).timeout


func _esc() -> void:
	for on in [true, false]:
		var e := InputEventKey.new()
		e.keycode = KEY_ESCAPE
		e.physical_keycode = KEY_ESCAPE
		e.pressed = on
		Input.parse_input_event(e)
		await get_tree().create_timer(0.08).timeout


## Esc > Opções > Personalizar com cliques de verdade: o mouse tem que ficar solto até voltar ao jogo.
func _mouse(L: Node) -> void:
	var ruins := 0
	L.pause_panel.visible = false
	L.options.visible = true
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	L.options.abre(5)
	await get_tree().process_frame
	for b: Button in L.options.find_children("*", "Button", true, false):
		if b.text == "Personalizar" and b.is_visible_in_tree():
			b.pressed.emit()
			break
	await get_tree().create_timer(0.4).timeout
	var ed: Control
	for c in L.options.get_parent().get_children():
		if c.has_method("_page_chars"):
			ed = c
	var tam := get_viewport().get_visible_rect().size
	for p in [Vector2(8, 8), Vector2(tam.x - 8, 8), tam / 2, Vector2(8, tam.y - 8), tam - Vector2(8, 8)]:
		await _clica(p)
		var bom: bool = Input.mouse_mode == Input.MOUSE_MODE_VISIBLE and is_instance_valid(ed)
		ruins += 0 if bom else 1
		print("OK   " if bom else "FALHA ", "mouse solto depois de clicar em ", p)
	await _esc()
	await get_tree().create_timer(0.2).timeout
	var bom2: bool = not is_instance_valid(ed) and L.options.visible and L.options.modulate.a == 1.0 and Input.mouse_mode == Input.MOUSE_MODE_VISIBLE
	print("OK   " if bom2 else "FALHA ", "Esc volta para as opções")
	print("RESULTADO mouse: ", ruins + (0 if bom2 else 1), " falhas")
	get_tree().quit(0)
