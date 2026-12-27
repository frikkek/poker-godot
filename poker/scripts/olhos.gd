## Olhos dos bonecos do Blender: troca a pupila do modelo (discos que deslizavam por cima do olho e furavam a
## pálpebra) por "calotas" que rolam em cima do globo, sempre coladas nele e por baixo da pálpebra.
## Conta feita no "espaço do globo": o olho (elipsoide) vira uma bola de raio 1 olhando para -Z.
extends RefCounted

const IRIS := 1.018      # camadas: branco 1,0 < íris < pupila < brilho < pálpebra 1,07
const PRETO := 1.032
const BRILHO := 1.045


## Prepara um olho. Devolve o que "mira" precisa, ou {} se o modelo não tem o que se espera.
static func montar(olho: MeshInstance3D, pupila: MeshInstance3D, material: Callable) -> Dictionary:
	var globo := _caixa(olho.mesh, "olho")
	if globo.size == Vector3.ZERO:
		return {}
	var meio := globo.size / 2.0
	var pecas := []
	for i in pupila.mesh.get_surface_count():
		var sm := pupila.mesh.surface_get_material(i) as BaseMaterial3D
		var cx := _caixa_sup(pupila.mesh, i)
		pecas.append([sm.resource_name if sm != null else "", sm.albedo_color if sm != null else Color.BLACK, cx.get_center(), cx.size / 2.0])
	var preto: Array = []
	for p in pecas:
		if p[0] == "preto":
			preto = p
	if preto.is_empty():
		return {}
	var centro: Vector3 = preto[2]
	var bola := Node3D.new()
	bola.scale = meio
	pupila.get_parent().add_child(bola)
	var gira := Node3D.new()
	bola.add_child(gira)
	var maior := Vector2.ZERO
	for p in pecas:
		var r := Vector2(p[3].x / meio.x, p[3].y / meio.y)
		var off := Vector2.ZERO
		var camada := PRETO
		if p[0] == "olho":     # brilho
			camada = BRILHO
			r *= 0.9
			off = Vector2((p[2].x - centro.x) / meio.x, (p[2].y - centro.y) / meio.y)
		elif p[0] == "preto":
			r *= 0.96
		else:
			camada = IRIS
			r *= 0.93
		r = r.min(Vector2(0.85, 0.85))
		maior = maior.max(r)
		var mi := MeshInstance3D.new()
		mi.mesh = _calota(r, off, camada)
		var m: BaseMaterial3D = material.call(p[1])
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.set_meta("olho", true)
		mi.material_override = m
		gira.add_child(mi)
	pupila.visible = false
	var vao := _abertura(olho.mesh, meio)
	var y0: float = vao.x + maior.y * 0.55     # até onde a pupila desce e sobe sem sumir na pálpebra
	var y1: float = vao.y - maior.y * 0.4
	if y0 > y1:
		y0 = (y0 + y1) / 2.0
		y1 = y0
	return {"olho": olho, "gira": gira, "meio": meio, "u": Vector2.ZERO, "torto": Vector2(centro.x / meio.x, centro.y / meio.y),
		"max_x": clampf(0.98 - maior.x * 0.85, 0.3, 0.68), "y0": maxf(y0, -0.6), "y1": minf(y1, 0.6)}


## Ponto do globo (x, y de -1 a 1) por onde passa a linha do olho até o alvo. "dir" = direção no espaço da cabeça.
static func ponto(o: Dictionary, dir: Vector3) -> Vector2:
	var m: Vector3 = o.meio
	var u := Vector3(dir.x / m.x, dir.y / m.y, dir.z / m.z).normalized()
	return Vector2(u.x, u.y)


## Leva a pupila até lá (k = suavidade), sem passar da borda nem sumir na pálpebra.
static func mira(o: Dictionary, alvo: Vector2, k: float) -> void:
	var dentro: float = o.max_x * 0.72      # para o lado do nariz anda menos: ali a cara tapa o olho
	var lado := signf((o.olho.get_meta("base") as Vector3).x)
	var q := Vector2(clampf(alvo.x, -(dentro if lado > 0.0 else float(o.max_x)), dentro if lado < 0.0 else float(o.max_x)), clampf(alvo.y, o.y0, o.y1))
	o.u = (o.u as Vector2).lerp(q, k)
	var u: Vector2 = o.u
	(o.gira as Node3D).basis = Basis.looking_at(Vector3(u.x, u.y, -sqrt(maxf(0.05, 1.0 - u.length_squared()))), Vector3.UP)


## Pedaço oval de casca de esfera, virado para -Z.
static func _calota(r: Vector2, off: Vector2, camada: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var aneis := 5
	var lados := 28
	for a in aneis + 1:
		for l in lados + 1:
			var g := l * TAU / lados
			var p := off + Vector2(cos(g) * r.x, sin(g) * r.y) * (float(a) / aneis)
			var v := Vector3(p.x, p.y, -sqrt(maxf(0.0, 1.0 - p.length_squared())))
			st.set_normal(v)
			st.add_vertex(v * camada)
	for a in aneis:
		for l in lados:
			var i := a * (lados + 1) + l
			for j in [i, i + 1, i + lados + 1, i + 1, i + lados + 2, i + lados + 1]:
				st.add_index(j)
	return st.commit()


static func _caixa_sup(mesh: Mesh, i: int) -> AABB:
	var vs: PackedVector3Array = mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX]
	if vs.is_empty():
		return AABB()
	var b := AABB(vs[0], Vector3.ZERO)
	for v in vs:
		b = b.expand(v)
	return b


static func _caixa(mesh: Mesh, nome: String) -> AABB:
	for i in mesh.get_surface_count():
		var m := mesh.surface_get_material(i)
		if m != null and m.resource_name == nome:
			return _caixa_sup(mesh, i)
	return AABB()


## Vão entre as pálpebras na frente do olho: [de baixo, de cima], em frações da altura do globo.
static func _abertura(mesh: Mesh, meio: Vector3) -> Vector2:
	var baixo := -1.0
	var cima := 1.0
	for i in mesh.get_surface_count():
		var m := mesh.surface_get_material(i)
		if m == null or m.resource_name in ["olho", "preto"]:
			continue
		for v in (mesh.surface_get_arrays(i)[Mesh.ARRAY_VERTEX] as PackedVector3Array):
			if absf(v.x) > meio.x * 0.3 or v.z > -meio.z * 0.35:
				continue
			var y := v.y / meio.y
			if y < -0.4:     # pálpebra de baixo (nenhuma de cima desce tanto)
				baixo = maxf(baixo, y)
			else:
				cima = minf(cima, y)
	return Vector2(baixo, cima)
