## Quanto custa cada pedaço, ligando e desligando sem parar na MESMA rodada (o PC oscila; comparar rodadas engana).
## Com janela, sozinho: res://tests/peso_alterna.tscn --teste -- lobby|main
extends Node
const Toon := preload("res://scripts/toon.gd")
var sc: Node


func _ready() -> void:
	seed(7)
	var a := OS.get_cmdline_user_args()
	sc = (load("res://scenes/%s.tscn" % (a[0] if a.size() > 0 else "lobby")) as PackedScene).instantiate()
	add_child(sc)
	await get_tree().create_timer(2.0).timeout
	if "yaw" in sc and "player" in sc:
		sc.player.global_position = Vector3(0, 0.05, 6)
		sc.yaw = 0.0
	elif sc.has_method("_fill_bots"):
		sc._fill_bots()
	await get_tree().create_timer(2.5).timeout
	Engine.max_fps = 0
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var toons := get_tree().get_nodes_in_group("boneco").filter(func(t: Node) -> bool: return t.is_visible_in_tree())
	var mal: Array = []
	for t in toons:
		mal += t.find_children("*", "GeometryInstance3D", true, false).filter(func(m: Node) -> bool: return m.cast_shadow == 1)
	print("bonecos %d, malhas com sombra %d" % [toons.size(), mal.size()])
	if a.has("cada"):   # µs de script de cada boneco, e do desenho que ele provoca
		for t in toons:
			t.set_process(false)
		for t in toons:
			var us := 0
			var pre := 0
			for i in 60:
				await get_tree().process_frame
				var t0 := Time.get_ticks_usec()
				t._process(get_process_delta_time())
				var t1 := Time.get_ticks_usec()
				t._volta_panos()
				us += t1 - t0
				pre += Time.get_ticks_usec() - t1
			print("%-12s script %4d us  espera pano %4d us  %s" % [t.look.get("id"), us / 60, pre / 60, t.emote if t.standing else "sentado"])
			for m in t.find_children("*", "Skeleton3D", true, false):
				pass
			var base := 0.0
			for l in 2:
				var x0 := Time.get_ticks_usec()
				for i in 60:
					if l == 1:
						t._process(0.01)
						t._volta_panos()
					await get_tree().process_frame
				var q := (Time.get_ticks_usec() - x0) / 60.0
				if l == 1:
					print("     quadro %+.0f us" % (q - base))
				base = q
		get_tree().quit()
		return
	await _compara("pular quadros longe", func(l: bool) -> void: Toon.pula_longe = l, true)
	await _compara("sombra dos bonecos", func(l: bool) -> void:
		for m in mal:
			if is_instance_valid(m):
				m.cast_shadow = 1 if l else 0, false)
	await _compara("contorno", func(l: bool) -> void:
		for t in toons:
			_camada(t, l), false)
	await _compara("mexer bonecos", func(l: bool) -> void:
		for t in toons:
			t.set_process(l), false)
	await _compara("desenhar bonecos", func(l: bool) -> void:
		for t in toons:
			t.visible = l, false)
	get_tree().quit()


var _guardou := {}
func _camada(t: Node, l: bool) -> void:
	if not _guardou.has(t):
		var ms: Array = []
		for m in t.find_children("*", "MeshInstance3D", true, false):
			for i in m.get_surface_override_material_count():
				var mt: Material = m.get_active_material(i)
				if mt != null and mt.next_pass != null and not ms.any(func(p: Array) -> bool: return p[0] == mt):
					ms.append([mt, mt.next_pass])
		_guardou[t] = ms
	for p in _guardou[t]:
		p[0].next_pass = p[1] if l else null


func _compara(nome: String, muda: Callable, _bom: bool) -> void:
	var soma := [[], []]
	for volta in 14:
		for l in 2:
			muda.call(l == 1)
			for i in 3:
				await get_tree().process_frame
			var t0 := Time.get_ticks_usec()
			var n := 0
			while Time.get_ticks_usec() - t0 < 260000:
				await get_tree().process_frame
				n += 1
			soma[l].append((Time.get_ticks_usec() - t0) / 1000.0 / n)
	muda.call(true)
	for l in 2:
		soma[l].sort()
	print("%-22s com %.2f ms  sem %.2f ms  custa %+.2f" % [nome, soma[1][7], soma[0][7], soma[1][7] - soma[0][7]])
