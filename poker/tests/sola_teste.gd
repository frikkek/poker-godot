## A sola entra no chão? Ponto mais baixo do boneco (mm: negativo = afundado) parado, andando e correndo, com cada calçado.
## Uso: --headless res://tests/sola_teste.tscn --teste -- <bichos,|todos>
extends Node3D
const Toon := preload("res://scripts/toon.gd")
const Chars := preload("res://scripts/characters.gd")
const Roupas := preload("res://scripts/roupas.gd")


func baixo(t: Node3D) -> Array:
	var m := [INF, ""]
	for mi: MeshInstance3D in t.find_children("*", "MeshInstance3D", true, false):
		if mi.mesh == null or not mi.is_visible_in_tree():
			continue
		var sk := mi.get_node_or_null(mi.skeleton) as Skeleton3D
		var ossos := []
		if mi.skin != null and sk != null:
			for b in mi.skin.get_bind_count():
				var k := mi.skin.get_bind_bone(b)
				if k < 0:
					k = sk.find_bone(mi.skin.get_bind_name(b))
				ossos.append(sk.global_transform * sk.get_bone_global_pose(k) * mi.skin.get_bind_pose(b))
		for s in mi.mesh.get_surface_count():
			var a := mi.mesh.surface_get_arrays(s)
			var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
			var n: int = 0 if ossos.is_empty() or a[Mesh.ARRAY_BONES] == null else a[Mesh.ARRAY_BONES].size() / v.size()
			for i in range(0, v.size(), maxi(1, v.size() / 900)):
				var y := 0.0
				if n == 0:
					y = (mi.global_transform * v[i]).y
				else:
					for q in n:
						var w: float = a[Mesh.ARRAY_WEIGHTS][i * n + q]
						if w > 0.0:
							y += w * ((ossos[a[Mesh.ARRAY_BONES][i * n + q]] as Transform3D) * v[i]).y
				if y < m[0]:
					m = [y, str(mi.name)]
	return m


func _ready() -> void:
	var a := OS.get_cmdline_user_args()
	var ids: Array = Array(a[0].split(",", false)) if a[0] != "todos" else Chars.LIST.map(func(c): return c.id)
	for id in ids:
		for cal in Roupas.opcoes("calcado"):
			var linha := ""
			for vel in [0.0, 1.2, 2.5, 5.5]:
				var t := Toon.new()
				t.standing = true
				t.setup(Chars.by_id(Chars.key_of({"id": id, "calcado": cal})), 1)
				add_child(t)
				t.set_process(false)
				t.walk_speed = vel
				var pior := [INF, ""]
				for f in 90:
					t._process(1.0 / 60.0)
					if f > 55 and f % 5 == 0:
						var b := baixo(t)
						if b[0] < pior[0]:
							pior = b
				linha += "  %.1f m/s: %4d (%s)" % [vel, pior[0] * 1000.0, pior[1]]
				t.free()
			print("%-10s %-9s%s" % [id, cal if cal != "" else "padrao", linha])
	get_tree().quit()
