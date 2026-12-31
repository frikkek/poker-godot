## Olhos dos bonecos do Blender: troca a pupila do modelo (discos que deslizavam por cima do olho e furavam a
## pálpebra) por "calotas" que rolam em cima do globo, sempre coladas nele e por baixo da pálpebra.
## Conta feita no "espaço do globo": o olho (elipsoide) vira uma bola de raio 1 olhando para -Z.
extends RefCounted

const IRIS := 1.009      # camadas bem justas: branco 1,0 < íris < pupila < brilho < pálpebra 1,03 (a de 1,07 passava da borda do olho)
const PRETO := 1.014
const BRILHO := 1.018


## Prepara um olho. Devolve o que "mira" precisa, ou {} se o modelo não tem o que se espera.
static func montar(olho: MeshInstance3D, pupila: MeshInstance3D, material: Callable, pele := Color(0.6, 0.6, 0.6), cilios := false) -> Dictionary:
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
	var calotas := []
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
		calotas.append([mi, r, off, camada])
		var m: BaseMaterial3D = material.call(p[1])
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		m.set_meta("olho", true)
		mi.material_override = m
		gira.add_child(mi)
	pupila.visible = false
	var cor: Color = pele
	var vao := _abertura(olho.mesh, meio)
	var fixa := false
	var sumir := StandardMaterial3D.new()
	sumir.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
	sumir.albedo_color.a = 0.0
	for i in olho.mesh.get_surface_count():   # quem já tem pálpebra pisca com a cor dela
		var sm := olho.mesh.surface_get_material(i) as BaseMaterial3D
		if sm != null and not sm.resource_name in ["olho", "preto"]:
			cor = sm.albedo_color
			if sm.resource_name.begins_with("pele"):
				cor = pele
			fixa = true   # a do modelo não se mexe: some, e a que gira fica no lugar dela (nunca duas pálpebras)
			olho.set_surface_override_material(i, sumir)
	var tampas := []
	for cima in [true, false]:
		var t := Node3D.new()
		var casca := MeshInstance3D.new()
		casca.mesh = _palpebra()
		var mt: BaseMaterial3D = material.call(cor)
		mt.cull_mode = BaseMaterial3D.CULL_DISABLED
		mt.rim_enabled = false   # senão a de baixo brilha feito bolha
		casca.material_override = mt
		t.add_child(casca)
		var risco := MeshInstance3D.new()   # beirada escura: fechado, vira o traço do olho
		risco.mesh = _beirada(cima, signf(olho.position.x) if cima and cilios else 0.0)
		var mr: BaseMaterial3D = material.call(Color(0.05, 0.04, 0.05))
		mr.cull_mode = BaseMaterial3D.CULL_DISABLED
		risco.material_override = mr
		t.add_child(risco)
		t.visible = false
		bola.add_child(t)
		tampas.append(t)
	var y0: float = vao.x + maior.y * 0.55     # até onde a pupila desce e sobe sem sumir na pálpebra
	var y1: float = vao.y - maior.y * 0.4
	if y0 > y1:
		y0 = (y0 + y1) / 2.0
		y1 = y0
	var o := {"fixa": [fixa and vao.y < 0.97, fixa and vao.x > -0.97], "olho": olho, "gira": gira, "meio": meio, "calotas": calotas, "pupila": 1.0, "vao": vao, "lado": signf(pupila.get_parent_node_3d().position.x), "u": Vector2.ZERO, "torto": Vector2(centro.x / meio.x, centro.y / meio.y),
		"tampas": tampas, "max_x": clampf(0.98 - maior.x * 0.85, 0.3, 0.68), "y0": maxf(y0, -0.6), "y1": minf(y1, 0.6)}
	poe_cara(o, cara(0), 0.0)
	return o


const TAMPA := 1.033     # por cima da pupila e do brilho


## Giro da casca que deixa a borda na beira do vão do olho (quem tem pálpebra caída começa mais embaixo).
static func _aberta(o: Dictionary, i: int) -> float:
	return clampf(90.0 - rad_to_deg(asin(clampf(o.vao.y if i == 0 else -o.vao.x, -0.9, 0.95))), 18.0, 88.0 if i == 0 else 50.0)


## Caras que ficam ligadas (dá para misturar): [pálpebra de cima, inclinação dela (+ = brava), pálpebra de baixo, tamanho da pupila, sobrancelha sobe, sobrancelha inclina]
const CARAS := [["Bravo", 0.44, 0.42, 0.1, 0.95, -0.016, 0.5], ["Triste", 0.36, -0.42, 0.12, 1.15, 0.014, -0.5], ["Desconfiado", 0.52, 0.0, 0.62, 0.9, -0.006, 0.15],
	["Com sono", 0.68, -0.08, 0.1, 1.0, 0.012, -0.12], ["Maluco", 0.0, 0.0, 0.0, 0.5, 0.05, -0.1], ["Feliz", 0.0, 0.0, 0.72, 1.25, 0.03, 0.0]]


## Mistura as caras ligadas (um bit cada). Os extremos somam um pouco: duas que fecham fecham mais que uma.
static func cara(mascara: int) -> Array:
	var r := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	var n := 0
	for i in CARAS.size():
		if mascara & (1 << i):
			n += 1
			for k in 6:
				r[k] += float(CARAS[i][k + 1])
	if n == 0:
		return [0.0, 0.0, 0.0, 1.0, 0.0, 0.0]
	for k in 6:
		r[k] /= n
	var forca := 1.0 + 0.22 * (n - 1)
	for k in [0, 1, 2]:
		r[k] = clampf(r[k] * forca, -0.5, 0.85)
	return r


## Põe a cara no olho; pisca = quanto a piscada está fechada agora.
static func poe_cara(o: Dictionary, c: Array, pisca: float) -> void:
	var cima := maxf(c[0], pisca)
	var baixo := maxf(c[2], pisca)
	for i in 2:
		var t: Node3D = o.tampas[i]
		var k: float = cima if i == 0 else baixo
		t.visible = k > 0.02 or o.fixa[i]
		if t.visible:
			var x := -deg_to_rad(lerpf(_aberta(o, 0), 118.0, k)) if i == 0 else deg_to_rad(lerpf(_aberta(o, 1), 64.0, k))
			var z: float = c[1] * o.lado * (1.0 - pisca) * (1.0 if i == 0 else 0.25)
			t.basis = Basis(Vector3.BACK, z) * Basis(Vector3.RIGHT, x)
	if absf(o.pupila - c[3]) > 0.03 or (c[3] == 1.0 and o.pupila != 1.0):
		o.pupila = c[3]
		for q in o.calotas:
			var r: Vector2 = q[1] * o.pupila
			(q[0] as MeshInstance3D).mesh = _calota(r.min(Vector2(0.9, 0.9)), q[2] * o.pupila, q[3])


## Metade de casca de esfera com a borda no equador: parada, tampa o fundo do olho (+Z); girando no eixo X, cobre a frente.
static func _palpebra() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for a in 9:
		for l in 33:
			var p := a * PI / 16.0
			var g := l * TAU / 32.0
			var v := Vector3(cos(g) * sin(p), sin(g) * sin(p), cos(p))
			st.set_normal(v)
			st.add_vertex(v * TAMPA)
	for a in 8:
		for l in 32:
			var i := a * 33 + l
			for j in [i, i + 1, i + 33, i + 1, i + 34, i + 33]:
				st.add_index(j)
	return st.commit()


## Só a metade da frente, afinando até sumir nos cantos: a volta inteira aparecia do lado da cabeça, atravessando a pele.
static func _beirada(cima: bool, lado := 0.0) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for l in 33:
		var g := lerpf(0.3, PI - 0.3, l / 32.0) * (1.0 if cima else -1.0)
		var fina := sqrt(maxf(0.0, sin(PI * l / 32.0)))
		for z in [0.045 * fina, -0.035 * fina]:
			var v := Vector3(cos(g), sin(g), z).normalized()
			st.set_normal(v)
			st.add_vertex(v * (TAMPA + 0.003))
	for l in 32:
		var i := l * 2
		for j in [i, i + 1, i + 2, i + 2, i + 1, i + 3]:
			st.add_index(j)
	if lado != 0.0:
		for k in 3:
			var g := 0.42 + k * 0.17
			var raiz := Vector3(lado * cos(g), sin(g), 0) * (TAMPA + 0.003)
			var primeiro := 66 + 14 * k
			for m in 7:
				var u := m / 6.0
				var ponta := raiz + Vector3(lado * (0.52 - k * 0.077) * u, -0.08 * u, (0.43 - k * 0.045) * u * u)
				var esp := 0.065 * (1.0 - u) + 0.003
				for dir in [-1.0, 1.0]:
					st.set_normal(raiz.normalized())
					st.add_vertex(ponta + Vector3(-lado * u, 0, 1) * esp * float(dir))
				if m > 0:
					var i := primeiro + 2 * (m - 1)
					for j in [i, i+1, i+2, i+2, i+1, i+3]:
						st.add_index(j)
	return st.commit()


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
