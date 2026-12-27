## Andando e virando: quanto cada mão escorrega em relação ao item que segura (cm). res://tests/gruda_teste.tscn [-- itens]
extends Node
var L: Node
var falhas := 0


func _ready() -> void:
	_run.call_deferred()


func _tecla(k: Key, on: bool) -> void:
	var e := InputEventKey.new()
	e.keycode = k
	e.physical_keycode = k
	e.pressed = on
	Input.parse_input_event(e)


func _item(id: String) -> Node3D:
	if L.arma != null:
		return L.arma.modelo
	if id == "celular":
		var c: Node3D = L.cel._na_mao[0].no if L.third else L.cel.vista
		return c
	var d: Dictionary = L.instr._na_mao[0]
	return d.tela if d.tela != null and d.tela.visible else d.no


func _run() -> void:
	reparent(get_tree().root)
	get_tree().current_scene = null
	get_tree().change_scene_to_file("res://scenes/lobby.tscn")
	await get_tree().scene_changed
	L = get_tree().current_scene
	await get_tree().create_timer(1.0).timeout
	for n in L.npcs:
		n.set_physics_process(false)
		n.global_position = Vector3(n.global_position.x, 0.05, 40.0)
	var a := OS.get_cmdline_user_args()
	var lista: PackedStringArray = a[0].split(",") if not a.is_empty() else PackedStringArray(["pistola", "escopeta", "celular", "sax", "flauta", "ocarina", "escaleta", "keytar"])
	for visao in 2:
		for id in lista:
			L.player.global_position = Vector3(0.0, 0.1, 2.0)
			L.yaw = 0.0
			L._equip(id)
			await get_tree().create_timer(0.9).timeout
			_tecla(KEY_W, true)
			await get_tree().create_timer(0.25).timeout
			var mn := [Vector3.INF, Vector3.INF]
			var mx := [-Vector3.INF, -Vector3.INF]
			for f in 70:
				L.yaw += sin(f * 0.17) * 0.05
				await RenderingServer.frame_pre_draw
				var it := _item(id)
				for i in 2:
					if L.toon.agarrando(i):
						var p: Vector3 = it.global_transform.orthonormalized().affine_inverse() * L.toon.centro_mao(i)
						mn[i] = (mn[i] as Vector3).min(p)
						mx[i] = (mx[i] as Vector3).max(p)
			_tecla(KEY_W, false)
			var t := "%s %s:" % ["1a" if visao == 0 else "3a", id]
			for i in 2:
				if (mn[i] as Vector3).is_finite():
					var e: float = (mx[i] - mn[i]).length() * 100.0
					t += "  mão %s %.1f cm" % ["E" if i == 0 else "D", e]
					falhas += 1 if e > 2.5 else 0
			print(t)
			L._equip("")
		L._toggle_view()
	print("GRUDA: ", "tudo certo" if falhas == 0 else "%d mãos escorregando" % falhas)
	get_tree().quit()
