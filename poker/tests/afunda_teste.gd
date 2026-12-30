## Corpo dentro do móvel, nos assentos DE VERDADE do salão: res://tests/afunda_teste.tscn --teste -- <assento,assento> [bichos,|todos] [<png>]
## Um raio sai do meio do corpo até cada ponto da pele (e da roupa): se cruza o móvel antes, o que passou está enfiado (mm).
## "vao" = distância entre a parte mais baixa do quadril e o estofado (flutuando). Com janela e <png>: foto de frente, 3/4, lado e trás.
extends Node
const Toon := preload("res://scripts/toon.gd")
const Chars := preload("res://scripts/characters.gd")
const L := 330
var _tri: Array = []


static func pontos(m: MeshInstance3D) -> PackedVector3Array:
	var sai := PackedVector3Array()
	var ossos: Array[Transform3D] = []
	var esq := m.get_node_or_null(m.skeleton) as Skeleton3D if m.skin != null else null
	if esq != null:
		for b in m.skin.get_bind_count():
			var i := m.skin.get_bind_bone(b)
			if i < 0:
				i = esq.find_bone(m.skin.get_bind_name(b))
			ossos.append(esq.global_transform * esq.get_bone_global_pose(i) * m.skin.get_bind_pose(b))
	for s in m.mesh.get_surface_count():
		var a := m.mesh.surface_get_arrays(s)
		var vs: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
		var salto := 1 + vs.size() / 1200
		if esq == null or a[Mesh.ARRAY_BONES] == null:
			for i in range(0, vs.size(), salto):
				sai.append(m.global_transform * vs[i])
			continue
		var bo: PackedInt32Array = a[Mesh.ARRAY_BONES]
		var pe: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
		var n := bo.size() / vs.size()
		for i in range(0, vs.size(), salto):
			var p := Vector3.ZERO
			for k in n:
				if pe[i * n + k] > 0.0:
					p += (ossos[bo[i * n + k]] * vs[i]) * pe[i * n + k]
			sai.append(p)
	return sai


func _cruza(de: Vector3, ate: Vector3) -> Vector3:
	var perto := ate
	for t in _tri:
		var r: Dictionary = t[1].intersect_segment(t[0] * de, t[0] * perto)
		if not r.is_empty():
			perto = t[2] * (r.position as Vector3)
	return perto


func _ready() -> void:
	_run.call_deferred()


func _run() -> void:
	reparent(get_tree().root)
	get_tree().current_scene = null
	get_tree().change_scene_to_file("res://scenes/lobby.tscn")
	await get_tree().scene_changed
	var S := get_tree().current_scene
	await get_tree().create_timer(0.8).timeout
	for n in S.npcs:
		n._leave_seat()
		n._larga_programa()
		n.set_physics_process(false)
		n.global_position = Vector3(0, 0.05, 60.0)
	var a := OS.get_cmdline_user_args()
	var ids: Array = []
	if a.size() > 1 and a[1] != "todos":
		ids = Array(a[1].split(",", false))
	else:
		for c in Chars.LIST:
			ids.append(c.id)
	var quais := a[0].split(",", false)
	var foto := a.size() > 2
	var folha: Image
	var cam := Camera3D.new()
	if foto:
		get_window().size = Vector2i(L, L)
		folha = Image.create(L * 4, L * quais.size() * ids.size(), false, Image.FORMAT_RGB8)
		cam.fov = 26
		S.add_child(cam)
		S.set_physics_process(false)
		for q in S.find_children("*", "CanvasLayer", true, false):
			q.visible = false
	var linha := 0
	for qual in quais:
		var s: Dictionary = S.seats[int(qual)]
		if foto:
			S.player.global_position = (s.out as Vector3) + Vector3(0, 0.1, 0)
			S.player.visible = false
		var base := Transform3D(Basis(Vector3.UP, s.yaw), s.pos)
		var caixa := AABB(s.pos + Vector3(0, 0.4, 0), Vector3.ZERO).grow(0.7)
		_tri = []
		var nomes := {}
		for m: MeshInstance3D in S.find_children("*", "MeshInstance3D", true, false):
			if m.mesh == null or not m.visible or S.player.is_ancestor_of(m) or S.npcs.any(func(n): return n.is_ancestor_of(m)):
				continue
			var c: AABB = m.global_transform * m.get_aabb()
			if c.intersects(caixa) and c.size.y > 0.05:
				var t := m.mesh.generate_triangle_mesh()
				if t != null:
					_tri.append([m.global_transform.affine_inverse(), t, m.global_transform])
					nomes[_nome(m)] = 1
		for id in ids:
			var t := Toon.new()
			t.standing = true
			t.setup(Chars.by_id(id), 1)
			t.scale = Vector3.ONE * 1.25
			t.sitting = true
			S.add_child(t)
			t.global_transform = Transform3D(base.basis.scaled(Vector3.ONE * 1.25), base.origin)
			await get_tree().create_timer(1.0).timeout
			var inv := base.affine_inverse()
			var pior := {"baixo": 0.0, "costas": 0.0, "lado": 0.0, "mao": 0.0, "rabo": 0.0}
			var vao := 1.0
			for q: MeshInstance3D in t.find_children("*", "MeshInstance3D", true, false):
				if q.mesh == null or not q.is_visible_in_tree() or t.head.is_ancestor_of(q) or not q.mesh is ArrayMesh:
					continue
				var rabo: bool = t.tail != null and (t.tail == q or t.tail.is_ancestor_of(q))
				for p in pontos(q):
					var l := inv * p
					if (l.z < -0.12 or l.y < 0.27) and not rabo:   # coxa e canela: quem mede é o canela_teste
						continue
					var eixo := base * Vector3(clampf(l.x, -0.05, 0.05), clampf(l.y, 0.53, 0.9), 0.0)
					var bate := _cruza(eixo, p)
					var d := bate.distance_to(p)
					if d < 0.001:
						if not rabo and l.y < 0.5 and absf(l.x) < 0.12:
							var chao := _cruza(p, p - Vector3(0, 0.4, 0))
							vao = minf(vao, p.y - chao.y)
						continue
					var o := "rabo"
					if not rabo:
						var f: Vector3 = inv.basis * (p - eixo)
						var maos: bool = absf(l.x) > 0.2 and l.y < 0.6
						o = "mao" if maos else "baixo" if f.y < -absf(f.z) and f.y < -absf(f.x) else "costas" if f.z > absf(f.x) else "lado"
					pior[o] = maxf(pior[o], d)
			print("AFUNDA %4s %-14s %-11s baixo %3d costas %3d lado %3d mao %3d rabo %3d vao %3d" % [qual, ",".join(nomes.keys()).left(14), id, pior.baixo * 1000, pior.costas * 1000, pior.lado * 1000, pior.mao * 1000, pior.rabo * 1000, vao * 1000 if vao < 1.0 else -1])
			if foto:
				for v in 4:
					var o := base * Vector3(0, 0.72, 0)
					var g: float = [0.3, 0.95, 1.57, 2.7][v]
					cam.look_at_from_position(o + base.basis * Vector3(sin(g) * 2.5, 0.55, -cos(g) * 2.5), o)
					cam.make_current()
					await RenderingServer.frame_post_draw
					await RenderingServer.frame_post_draw
					var im := get_viewport().get_texture().get_image()
					im.convert(Image.FORMAT_RGB8)
					var k := mini(im.get_width(), im.get_height())
					im = im.get_region(Rect2i((im.get_width() - k) / 2, (im.get_height() - k) / 2, k, k))
					im.resize(L, L, Image.INTERPOLATE_LANCZOS)
					folha.blit_rect(im, Rect2i(0, 0, L, L), Vector2i(v * L, linha * L))
			linha += 1
			t.free()
	if foto:
		folha.save_png(a[2])
	get_tree().quit()


func _nome(m: Node) -> String:
	var n := m
	while n != null:
		if n.scene_file_path != "":
			return n.scene_file_path.get_file().get_basename()
		n = n.get_parent()
	return ""
