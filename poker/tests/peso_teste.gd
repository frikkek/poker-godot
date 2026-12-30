## Quem pesa na CPU: desliga uma parte por vez e mede o quadro. Uso (com janela, sozinho): res://tests/peso_teste.tscn --teste -- lobby|main|arena... [curto]
extends Node
var sc: Node
var telas: Array = []


func _ready() -> void:
	seed(7)   # sempre os mesmos bichos: dá para comparar
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var a := OS.get_cmdline_user_args()
	var tela: String = a[0] if a.size() > 0 else "lobby"
	sc = (load("res://scenes/%s.tscn" % tela) as PackedScene).instantiate()
	add_child(sc)
	await get_tree().create_timer(2.0).timeout
	if tela == "lobby":
		sc.player.global_position = Vector3(0, 0.05, 6)
		sc.yaw = 0.0
	elif sc.has_method("_fill_bots"):
		sc._fill_bots()
	await get_tree().create_timer(2.5).timeout
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var toons := _de("toon.gd")
	for v in _todos(get_tree().root):
		if v is SubViewport and v.render_target_update_mode != SubViewport.UPDATE_DISABLED:
			print("tela interna %s %s modo %d so2d %s ms" % [str(v.get_path()).right(60), v.size, v.render_target_update_mode, v.disable_3d])
			RenderingServer.viewport_set_measure_render_time(v.get_viewport_rid(), true)
			telas.append(v)
	print("bichos ", toons.map(func(t: Node) -> String: return str(t.look.get("id", ""))))
	print("bonecos %d, na tela %d" % [toons.size(), toons.filter(func(t: Node) -> bool: return t.is_visible_in_tree()).size()])
	await _mede("tudo")
	var por := {}
	for n in _todos(sc):
		if n.get_script() != null and (n.is_processing() or n.is_physics_processing()):
			var k: String = (n.get_script() as Script).resource_path.get_file()
			if not por.has(k):
				por[k] = []
			por[k].append(n)
	var base := await _mede("tudo de novo")
	for k: String in (por if not "curto" in OS.get_cmdline_user_args() else {}):
		var era: Array = por[k].map(func(n: Node) -> Array: return [n, n.is_processing(), n.is_physics_processing()])
		for n in por[k]:
			n.set_process(false)
			n.set_physics_process(false)
		var ms := await _quadro(0.45)
		for e in era:
			if is_instance_valid(e[0]):
				e[0].set_process(e[1])
				e[0].set_physics_process(e[2])
		if base - ms > 0.25:
			print("  %-24s x%-3d custa %5.2f ms" % [k, por[k].size(), base - ms])
	var luzes := _todos(sc).filter(func(n: Node) -> bool: return n is Light3D and n.shadow_enabled and n.is_visible_in_tree())
	for l in luzes:
		l.shadow_enabled = false
	await _mede("sem sombras (%d luzes)" % luzes.size())
	for l in luzes:
		l.shadow_enabled = true
	for t in toons:
		if is_instance_valid(t):
			t.visible = false
	await _mede("sem desenhar bonecos")
	get_tree().paused = true
	await _mede("bonecos fora e tudo parado")
	get_tree().quit()


func _todos(n: Node) -> Array:
	return n.find_children("*", "", true, false) + [n]


func _de(nome: String) -> Array:
	return _todos(sc).filter(func(n: Node) -> bool: return n.get_script() != null and (n.get_script() as Script).resource_path.ends_with(nome))


func _quadro(seg: float) -> float:
	for i in 4:
		await get_tree().process_frame
	var t0 := Time.get_ticks_usec()
	var n := 0
	while Time.get_ticks_usec() - t0 < seg * 1000000:
		await get_tree().process_frame
		n += 1
	return (Time.get_ticks_usec() - t0) / 1000.0 / n


func _mede(nome: String) -> float:
	var v := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(v, true)
	var ms := await _quadro(1.0)
	print("%-28s %5.2f ms  placa %5.2f  desenho-cpu %5.2f  desenhos %d" % [nome, ms, RenderingServer.viewport_get_measured_render_time_gpu(v), RenderingServer.viewport_get_measured_render_time_cpu(v), Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)])
	for t in telas:
		if is_instance_valid(t):
			var r: RID = t.get_viewport_rid()
			var g := RenderingServer.viewport_get_measured_render_time_gpu(r)
			if g > 0.2:
				print("      + tela %s placa %.2f ms cpu %.2f" % [t.size, g, RenderingServer.viewport_get_measured_render_time_cpu(r)])
	return ms
