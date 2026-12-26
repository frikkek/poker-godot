## Carta 3D de todos os jogos: cantos redondos, espessura, beirada clara e uma curvinha de carta usada.
## A malha fica de pé, virada para +Z (igual ao QuadMesh): quem usa deita na mesa.
extends RefCounted

static var _malhas := {}
static var _mats := {}


## Superfícies: 0 frente, 1 verso, 2 beirada.
static func malha(tam: Vector2, espessura := 0.0012, curva := 0.02, canto := 0.075) -> ArrayMesh:
	var key := "%s|%.5f|%.4f|%.3f" % [tam, espessura, curva, canto]
	if _malhas.has(key):
		return _malhas[key]
	var r := tam.x * canto
	var w := tam.x / 2.0
	var h := tam.y / 2.0
	# colunas em x (mais finas nos cantos); em cada uma, meia altura do retângulo de cantos redondos
	var xs: Array[float] = []
	for k in 7:
		xs.append(-w + r * (1.0 - cos(PI / 2 * k / 6.0)))
	for k in range(1, 8):
		xs.append(lerpf(-w + r, w - r, k / 8.0))
	for k in 7:
		xs.append(w - r * (1.0 - cos(PI / 2 * (6 - k) / 6.0)))
	var alt := func(x: float) -> float:
		var d := absf(x) - (w - r)
		return h if d <= 0.0 else h - r + sqrt(maxf(r * r - d * d, 0.0))
	var dobra := func(x: float) -> float: return -curva * tam.x * (x / w) * (x / w)
	var out := ArrayMesh.new()
	for lado in [1.0, -1.0]:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for i in xs.size():
			for s in [1.0, -1.0]:
				var x: float = xs[i]
				var y: float = alt.call(x) * s
				st.set_normal(Vector3(2.0 * curva * x / w * lado, 0, lado).normalized())
				st.set_uv(Vector2(0.5 + x / tam.x * lado, 0.5 - y / tam.y))
				st.add_vertex(Vector3(x, y, dobra.call(x) + espessura / 2.0 * lado))
		for i in xs.size() - 1:
			var a := i * 2
			var tri := [a, a + 2, a + 1, a + 1, a + 2, a + 3] if lado > 0 else [a, a + 1, a + 2, a + 1, a + 3, a + 2]
			for q in tri:
				st.add_index(q)
		st.generate_tangents()
		st.commit(out)
	var sb := SurfaceTool.new()
	sb.begin(Mesh.PRIMITIVE_TRIANGLES)
	var volta: Array[Vector2] = []
	for x in xs:
		volta.append(Vector2(x, alt.call(x)))
	for k in range(xs.size() - 1, -1, -1):
		volta.append(Vector2(xs[k], -alt.call(xs[k])))
	for k in volta.size():
		var a := volta[k]
		var b := volta[(k + 1) % volta.size()]
		var n := Vector3((a.x + b.x) / tam.x, (a.y + b.y) / tam.y, 0).normalized()
		var p := [Vector3(a.x, a.y, dobra.call(a.x) + espessura / 2), Vector3(b.x, b.y, dobra.call(b.x) + espessura / 2), Vector3(b.x, b.y, dobra.call(b.x) - espessura / 2), Vector3(a.x, a.y, dobra.call(a.x) - espessura / 2)]
		for q in [0, 1, 2, 0, 2, 3]:
			sb.set_normal(n)
			sb.add_vertex(p[q])
	sb.commit(out)
	_malhas[key] = out
	return out


static func tinta(tex: Texture2D, cor := Color.WHITE) -> StandardMaterial3D:
	var key := "%s|%s" % [tex.get_rid() if tex != null else RID(), cor]
	if _mats.has(key):
		return _mats[key]
	var m := StandardMaterial3D.new()
	m.albedo_texture = tex
	m.albedo_color = cor
	m.roughness = 0.38   # papel plastificado: pega um brilho da luminária
	m.metallic_specular = 0.35
	m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	m.cull_mode = BaseMaterial3D.CULL_DISABLED if tex == null else BaseMaterial3D.CULL_BACK
	_mats[key] = m
	return m


## Carta pronta. frente/verso = texturas (frente null = cor lisa).
static func nova(tam: Vector2, frente: Texture2D, verso: Texture2D, beirada := Color(0.96, 0.94, 0.9), espessura := 0.0012, curva := 0.02, canto := 0.075) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = malha(tam, espessura, curva, canto)
	mi.set_surface_override_material(0, tinta(frente, Color.WHITE if frente != null else beirada))
	mi.set_surface_override_material(1, tinta(verso))
	mi.set_surface_override_material(2, tinta(null, beirada))
	return mi
