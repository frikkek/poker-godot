## Quanto custa na placa cada pedaço da iluminação do salão, ligando e desligando em alternância (com janela, sozinho):
## res://tests/peso_luz.tscn --teste -- [--hora 13]
extends Node


func _ready() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Engine.max_fps = 0
	var l: Node3D = (load("res://scenes/lobby.tscn") as PackedScene).instantiate()
	add_child(l)
	await get_tree().create_timer(3.0).timeout
	for n in get_tree().get_nodes_in_group("npc"):
		n.set_process(false)
	var vp := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(vp, true)
	var c := Camera3D.new()
	c.fov = 75
	add_child(c)
	c.make_current()
	var e: Environment = l.ambiente
	var sol: Light3D = l.casa.ceu.sol
	var halos: Array = l.find_children("*", "MeshInstance3D", true, false).filter(func(m): return m.mesh is QuadMesh and m.mesh.material is ShaderMaterial and m.mesh.material.shader.resource_path.contains("halo"))
	var sondas: Array = l.find_children("*", "ReflectionProbe", true, false)
	var casos := {"ssil": func(on): e.ssil_enabled = on, "ssao": func(on): e.ssao_enabled = on, "sol": func(on): l.casa.ceu.liga = func(): return 1.0 if on else 0.0; l.casa.ceu.passo(),
		"sombra do sol": func(on): sol.shadow_enabled = on, "halos": func(on): for h in halos: h.visible = on, "sondas": func(on): for s in sondas: s.visible = on,
		"nevoa": func(on): e.volumetric_fog_enabled = on, "brilho": func(on): e.glow_enabled = on}
	for v in [["salao", Vector3(-9, 1.6, 6), Vector3(3, 1, -4)], ["praca", Vector3(-9, 1.6, -14), Vector3(2, 1, -28)]]:
		l.player.global_position = v[1] - Vector3(0, 1.5, 0)
		c.look_at_from_position(v[1], v[2])
		l.process_mode = Node.PROCESS_MODE_INHERIT
		await get_tree().create_timer(1.5).timeout
		l.process_mode = Node.PROCESS_MODE_DISABLED   # todo mundo parado: a conta não balança
		print(v[0], "  tudo: %.2f ms" % await _mede(vp))
		for k: String in casos:
			var com := 0.0
			var sem := 0.0
			for r in 3:
				casos[k].call(true)
				com += await _mede(vp)
				casos[k].call(false)
				sem += await _mede(vp)
			casos[k].call(true)
			print("   %-14s %+.2f ms" % [k, (com - sem) / 3.0])
	get_tree().quit()


func _mede(vp: RID) -> float:
	for i in 12:
		await get_tree().process_frame
	var g: Array = []
	for i in 40:
		await get_tree().process_frame
		g.append(RenderingServer.viewport_get_measured_render_time_gpu(vp))
	g.sort()
	return g[20]
