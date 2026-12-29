## Canela e pé dentro do móvel, em TODOS os assentos do salão: res://tests/canela_teste.tscn --teste [-- bicho]   (com janela)
## Cruza as pernas com os triângulos dos móveis e diz quanto o assento precisa ir para a frente. "nunca" = tem coisa na frente também.
extends Node

const RAIO := 0.055


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	reparent(get_tree().root)
	get_tree().current_scene = null
	get_tree().change_scene_to_file("res://scenes/lobby.tscn")
	await get_tree().scene_changed
	var L := get_tree().current_scene
	await get_tree().create_timer(1.0).timeout
	for n in L.npcs:
		n._leave_seat()
		n._larga_programa()
		n.set_physics_process(false)
		n.global_position = Vector3(0, 0.05, 60.0)
	var a := OS.get_cmdline_user_args()
	var t: Node3D = preload("res://scripts/toon.gd").new()
	t.standing = true
	t.setup(preload("res://scripts/characters.gd").by_id(a[0] if not a.is_empty() else "cachorro"), 1)
	t.scale = Vector3.ONE * 1.25
	L.add_child(t)
	t.global_position = Vector3(0, 0, 70)
	t.sitting = true
	await get_tree().create_timer(1.2).timeout
	var inv := t.global_transform.affine_inverse()
	var pernas: Array = []
	for k: Node3D in t.knee_pivots:
		pernas.append([inv * k.global_position, inv * k.to_global(Vector3(0, -t.PERNA, 0))])
	print("joelho ", pernas[0][0] * 1.25, " tornozelo ", pernas[0][1] * 1.25)
	var pecas: Array = []
	for m: MeshInstance3D in L.find_children("*", "MeshInstance3D", true, false):
		if m.mesh == null or not m.is_visible_in_tree() or L.player.is_ancestor_of(m) or t.is_ancestor_of(m):
			continue
		if L.npcs.any(func(n): return n.is_ancestor_of(m)):
			continue
		pecas.append([m, m.global_transform * m.get_aabb()])
	var malhas := {}
	var ruins := 0
	var resumo := {}
	for i in L.seats.size():
		var s: Dictionary = L.seats[i]
		if s.has("deita"):
			continue
		var base := Transform3D(Basis(Vector3.UP, s.yaw), s.pos)
		var caixa := AABB(s.pos + Vector3(0, 0.3, 0), Vector3.ZERO).grow(0.9)
		var perto: Array = []
		for p in pecas:
			if (p[1] as AABB).intersects(caixa) and (p[1] as AABB).size.y > 0.03:
				var malha: Mesh = p[0].mesh
				if not malhas.has(malha):
					malhas[malha] = malha.generate_triangle_mesh()
				if malhas[malha] != null:
					perto.append([p[0], malhas[malha], p[0].global_transform.affine_inverse()])
		var achou := ""
		var falta := -1.0
		var frente := ""
		for passo in 16:
			var d := passo * 0.02
			var quem := _toca(perto, base, pernas, d)
			if passo == 0:
				achou = quem
			if quem == "":
				falta = d
				break
			frente = quem
		if achou != "":
			ruins += 1
			var ch := "%s | falta %s" % [achou, "%.2f" % falta if falta >= 0 else "nunca (" + frente + ")"]
			if not resumo.has(ch):
				resumo[ch] = []
			resumo[ch].append(i)
	for ch in resumo:
		print("PERNA ", ch, " → assentos ", resumo[ch], " ex.: ", L.seats[resumo[ch][0]].pos)
	print("CANELA: %d de %d assentos com a perna dentro do móvel" % [ruins, L.seats.size()])
	get_tree().quit(0)


## Nome da primeira peça que a canela atravessa (raios curtos em volta do osso, de cima a baixo).
func _toca(perto: Array, base: Transform3D, pernas: Array, d: float) -> String:
	for p in pernas:
		for k in 6:
			var c: Vector3 = base * ((p[0] as Vector3).lerp(p[1], k / 5.0) * 1.25 + Vector3(0, 0, -d))
			for q in perto:
				for r: Vector3 in [base.basis.z, -base.basis.z]:
					if not (q[1] as TriangleMesh).intersect_segment(q[2] * c, q[2] * (c + r * RAIO)).is_empty():
						return _nome(q[0])
			if k < 5:
				var c2: Vector3 = base * ((p[0] as Vector3).lerp(p[1], (k + 1) / 5.0) * 1.25 + Vector3(0, 0, -d))
				for q in perto:
					if not (q[1] as TriangleMesh).intersect_segment(q[2] * c, q[2] * c2).is_empty():
						return _nome(q[0])
	return ""


func _nome(m: Node) -> String:
	var n := m
	while n != null:
		if n.scene_file_path != "":
			return n.scene_file_path.get_file().get_basename()
		n = n.get_parent()
	return str(m.name) if not str(m.name).begins_with("@") else "caixa"
