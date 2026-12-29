extends Node3D
## Mede perna e pé de cada bicho no modelo e grava scripts/pernas.gd (a colisão dos panos usa). Rodar depois de mexer nos corpos:
## --headless --path poker res://tests/mede_pernas.tscn
const Toon := preload("res://scripts/toon.gd")
const Chars := preload("res://scripts/characters.gd")
const FAIXAS := 4

func _ready() -> void:
	var linhas: Array[String] = []
	var ja := {}
	for c: Dictionary in Chars.LIST:
		var sp := str(c.species)
		if ja.has(sp):
			continue
		ja[sp] = true
		var t: Node3D = Toon.new()
		t.standing = true
		add_child(t)
		t.setup(Chars.by_id(c.id), 1)
		if t.esq == null:
			t.queue_free()
			continue
		var esq: Skeleton3D = t.esq
		var r := {"coxa_E": [], "canela_E": []}
		for k: String in r:
			for i in FAIXAS:
				(r[k] as Array).append([])
		var pe := AABB()
		var tem := false
		for mi: MeshInstance3D in esq.find_children("*", "MeshInstance3D", true, false):
			if mi.skin == null:
				continue
			var nomes: Array = []
			for i in mi.skin.get_bind_count():
				var nm := str(mi.skin.get_bind_name(i))
				nomes.append(nm if nm != "" else esq.get_bone_name(mi.skin.get_bind_bone(i)))
			for s in mi.mesh.get_surface_count():
				var a := mi.mesh.surface_get_arrays(s)
				var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
				var o: PackedInt32Array = a[Mesh.ARRAY_BONES]
				var w: PackedFloat32Array = a[Mesh.ARRAY_WEIGHTS]
				var n := o.size() / v.size()
				for k in v.size():
					var m := 0
					for j in n:
						if w[k * n + j] > w[k * n + m]:
							m = j
					var nome := str(nomes[o[k * n + m]])
					if r.has(nome):
						var q := v[k] - esq.get_bone_global_rest(esq.find_bone(nome)).origin
						var f := int(-q.y / 0.118 * FAIXAS)
						if f >= 0 and f < FAIXAS:
							r[nome][f].append(Vector2(q.x, q.z).length())
					elif nome == "pe_E" or nome == "ponta_E":
						var q := v[k] - esq.get_bone_global_rest(esq.find_bone("pe_E")).origin
						pe = pe.expand(q) if tem else AABB(q, Vector3.ZERO)
						tem = true
		var nums: Array[String] = []
		for k: String in r:
			for f: Array in r[k]:
				f.sort()
				nums.append("%.3f" % (f[int(f.size() * 0.85)] if f.size() > 0 else 0.045))
		var ct := pe.get_center()
		linhas.append('\t"%s": [[%s], Vector3(%.3f, %.3f, %.3f), Vector3(%.3f, %.3f, %.3f)],' % [sp, ", ".join(nums), ct.x, ct.y, ct.z, pe.size.x / 2, pe.size.y / 2, pe.size.z / 2])
		print(linhas[-1])
		t.queue_free()
	var txt := "## Perna e pé de cada espécie (gerado por tests/mede_pernas.tscn: não editar à mão).\n## [grossura da coxa em 4 alturas e da canela em 4 alturas, centro do pé esquerdo a partir do tornozelo, meio tamanho do pé]\nextends RefCounted\n\nconst T := {\n%s\n}\n" % "\n".join(linhas)
	for i in 30:
		var arq := FileAccess.open("res://scripts/pernas.gd", FileAccess.WRITE)
		if arq != null:
			arq.store_string(txt)
			break
		OS.delay_msec(300)
	print("PERNAS: ", linhas.size())
	get_tree().quit()
