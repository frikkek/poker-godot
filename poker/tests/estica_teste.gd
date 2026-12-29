## Quanto a pele e o pano esticam no ombro e no cotovelo, em cada posição do braço (1.0 = como foi desenhado).
## res://tests/estica_teste.tscn --teste -- bichos, [<png>]      Mostra o pior 1% e o 10% de cima, no ombro e no cotovelo.
extends Node3D

const Toon := preload("res://scripts/toon.gd")
const Chars := preload("res://scripts/characters.gd")
# ponto da mão a partir do ombro (x = para fora)
const POSES := {"baixo": Vector3(0.1, -0.27, -0.03), "frente": Vector3(0.0, -0.02, -0.27), "lado": Vector3(0.28, 0.0, -0.02),
	"ele": Vector3(0.25, 0.13, -0.08), "alto": Vector3(0.08, 0.28, -0.03), "dobra": Vector3(0.0, -0.08, -0.13)}


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var ids := a[0].split(",", false)
	var fotos := a.size() > 1
	var e := Environment.new()
	e.background_mode = Environment.BG_COLOR
	e.background_color = Color(0.45, 0.5, 0.6)
	e.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	e.ambient_light_color = Color.WHITE
	e.ambient_light_energy = 0.7
	var we := WorldEnvironment.new()
	we.environment = e
	add_child(we)
	var sol := DirectionalLight3D.new()
	sol.rotation = Vector3(-0.7, 0.5, 0)
	add_child(sol)
	var cam := Camera3D.new()
	cam.fov = 24
	add_child(cam)
	if fotos:
		get_window().size = Vector2i(420, 420)
	var folha := Image.create(420 * POSES.size(), 420 * ids.size(), false, Image.FORMAT_RGB8)
	var soma := {}
	for r in ids.size():
		var t: Node3D = Toon.new()
		t.standing = true
		t.setup(Chars.by_id(ids[r]), 1)
		add_child(t)
		await get_tree().process_frame
		var c := 0
		for p: String in POSES:
			for q in 50:
				for i in 2:
					var l := -1.0 if i == 0 else 1.0
					var v: Vector3 = POSES[p] * Vector3(l, 1, 1)
					var g: Vector3 = t.body.global_transform * ((t.arm_pivots[i].position as Vector3) + v)
					t.agarra(i, g, Vector3.UP if v.y > -0.05 and p != "frente" and p != "dobra" else (Vector3.DOWN if p == "baixo" else Vector3.FORWARD), Vector3.FORWARD if v.y > -0.05 and p != "frente" and p != "dobra" else (Vector3(-l, 0, 0)), "aberta")
				await get_tree().process_frame
			var m := _mede(t)
			print("%-10s %-7s ombro p90 %.2f p99 %.2f | cotovelo p90 %.2f p99 %.2f" % [ids[r], p, m[0], m[1], m[2], m[3]])
			if not soma.has(p):
				soma[p] = [0.0, 0.0, 0.0, 0.0]
			for k in 4:
				soma[p][k] += m[k] / ids.size()
			if fotos:
				var alvo := Vector3(0, 0.3 * t.body.global_basis.get_scale().y + t.body.global_position.y, 0)
				cam.look_at_from_position(alvo + Vector3(0.5, 0.1, -2.2), alvo)
				await RenderingServer.frame_post_draw
				var im := get_viewport().get_texture().get_image()
				im.convert(Image.FORMAT_RGB8)
				im.resize(420, 420)
				folha.blit_rect(im, Rect2i(0, 0, 420, 420), Vector2i(c * 420, r * 420))
			c += 1
		t.queue_free()
		await get_tree().process_frame
	for p in soma:
		print("MEDIA %-7s ombro %.2f %.2f | cotovelo %.2f %.2f" % ([p] + soma[p]))
	if fotos:
		folha.save_png(a[1])
	get_tree().quit()


func _mede(t: Node3D) -> Array:
	var esq: Skeleton3D = t.esq
	var om: Array[float] = []
	var co: Array[float] = []
	for mi: MeshInstance3D in t.find_children("*", "MeshInstance3D", true, false):
		if mi.skin == null or not mi.name.begins_with("Corpo") or not mi.mesh is ArrayMesh:
			continue
		var ossos := {}   # índice no "skin" → matriz agora
		var nomes := {}
		for b in mi.skin.get_bind_count():
			var o := mi.skin.get_bind_bone(b)
			if mi.skin.get_bind_name(b) != "":
				o = esq.find_bone(mi.skin.get_bind_name(b))
			ossos[b] = esq.get_bone_global_pose(o) * mi.skin.get_bind_pose(b)
			nomes[b] = esq.get_bone_name(o)
		for s in mi.mesh.get_surface_count():
			var ar := mi.mesh.surface_get_arrays(s)
			var vs: PackedVector3Array = ar[Mesh.ARRAY_VERTEX]
			var bo: Variant = ar[Mesh.ARRAY_BONES]
			var we: Variant = ar[Mesh.ARRAY_WEIGHTS]
			var ix: PackedInt32Array = ar[Mesh.ARRAY_INDEX]
			if bo == null or vs.is_empty():
				continue
			var n: int = bo.size() / vs.size()
			var novo := PackedVector3Array()
			novo.resize(vs.size())
			var tipo := PackedByteArray()
			tipo.resize(vs.size())
			for v in vs.size():
				var p := Vector3.ZERO
				var w := {}
				for k in n:
					var x: float = we[v * n + k]
					if x > 0.0:
						p += (ossos[bo[v * n + k]] as Transform3D) * vs[v] * x
						w[str(nomes[bo[v * n + k]]).get_slice("_", 0)] = x
				novo[v] = p
				# a região é medida no desenho, não nos pesos: assim dá para comparar duas versões do corpo
				var lado := "E" if vs[v].x < 0.0 else "D"
				if w.has("ombro") or w.has("braco") or w.has("cotov") or w.has("ante"):
					var o: Vector3 = esq.get_bone_global_rest(esq.find_bone("braco_" + lado)).origin
					var c: Vector3 = esq.get_bone_global_rest(esq.find_bone("ante_" + lado)).origin
					tipo[v] = 1 if vs[v].distance_to(o) < 0.075 else (2 if vs[v].distance_to(c) < 0.085 else 0)
			for k in range(0, ix.size(), 3):
				for q in 3:
					var i := ix[k + q]
					var j := ix[k + (q + 1) % 3]
					var l := vs[i].distance_to(vs[j])
					if tipo[i] == 0 or l < 0.0015:
						continue
					var f := novo[i].distance_to(novo[j]) / l
					(om if tipo[i] == 1 else co).append(f)
	om.sort()
	co.sort()
	return [om[int(om.size() * 0.9)], om[int(om.size() * 0.99)], co[int(co.size() * 0.9)], co[int(co.size() * 0.99)]] if om.size() > 100 and co.size() > 100 else [0.0, 0.0, 0.0, 0.0]
