## Olhos esbugalhados de desenho antigo (os "wild takes" dos anos 40): saltam da cara num estalo, tremem e voltam com um elástico.
## Peças feitas aqui mesmo, já no tamanho certo (o contorno do boneco depende disso). Um nó por susto, filho da cabeça.
extends Node3D

const JEITOS := ["funil", "cone", "fila", "amor", "soltos", "queixo"]
const DURA := 2.2

var t := 0.0
var jeito := ""
var boneco: Node3D
var lingua := 0.0              # quanto a língua vai para fora (o toon lê)
var _r := Vector3.ONE * 0.05   # meio olho do bicho
var _pos: Array = []           # onde fica cada olho
var _pecas: Array = []         # [nó, papel, lado, ordem]


func monta(b: Node3D, qual: String) -> void:
	boneco = b
	jeito = qual
	for e: MeshInstance3D in b.eyes:
		_pos.append(e.get_meta("base"))
	var iris := Color(0.98, 0.85, 0.2)
	if not b._globos.is_empty():
		_r = (b._globos[0].meio as Vector3).min(Vector3(0.062, 0.075, 0.062))   # no sapo a fila ficava do tamanho dele
		for q in b._globos[0].calotas:
			if q[3] < 1.012:   # a camada da íris
				iris = ((q[0] as MeshInstance3D).material_override as BaseMaterial3D).albedo_color
	var branco := Color(0.98, 0.97, 0.94)
	var preto := Color(0.03, 0.02, 0.03)
	var pele: Color = b.look.skin
	match jeito:
		"funil":
			_poe(_torno([Vector2(0.0, 0.05), Vector2(0.12, 0.06), Vector2(0.26, 0.095), Vector2(0.4, 0.15)], Vector2(1.25, 1.0)), pele.lightened(0.12), "tubo", 0, 0)
			for i in 2:
				var olho := _poe(_ovo(Vector3(0.105, 0.17, 0.045)), branco, "ponta", i, 0)
				_filho(olho, _ovo(Vector3(0.022, 0.042, 0.012)), preto, Vector3(0.028 * (1 - 2 * i), 0.0, -0.041))
		"cone":
			for i in 2:
				var g := maxf(_r.x, 0.045)
				_poe(_torno([Vector2(-0.02, g), Vector2(0.06, g * 0.98), Vector2(0.3, g * 0.66), Vector2(0.52, g * 0.36), Vector2(0.58, g * 0.2), Vector2(0.6, 0.0)], Vector2(1.0, 1.15)), branco, "lanca", i, 0)
				_poe(_ovo(Vector3(0.017, 0.02, 0.02)), preto, "bico", i, 0)
		"fila":
			for k in 5:
				for i in 2:
					var c := 1.0 + k * 0.42
					var olho := _poe(_ovo(Vector3(_r.x * 0.72 * c, _r.y * 1.05 * c, 0.012 + 0.003 * k)), branco if iris.get_luminance() < 0.25 else iris, "fila", i, k)
					_filho(olho, _ovo(Vector3(_r.x * 0.26 * c, _r.y * 0.6 * c, 0.008)), preto, Vector3(0.0, 0.0, -0.011 - 0.003 * k))
		"amor":
			for i in 2:
				var olho := _poe(_ovo(Vector3(_r.x * 1.3, _r.y * 1.5, _r.z * 1.15)), Color(1.0, 0.82, 0.16), "amor", i, 0)
				_filho(olho, _coracao(_r.x * 1.0), Color(0.93, 0.08, 0.12), Vector3(0, 0, -_r.z * 1.1)).set_meta("bate", true)
		"soltos":
			for k in 3:
				for i in 2:
					var c := 1.0 + k * 0.4
					var olho := _poe(_ovo(Vector3(_r.x, _r.y * 1.1, _r.x) * c), branco, "solto", i, k)
					_filho(olho, _ovo(Vector3(_r.x * 0.52 * c, _r.y * 0.62 * c, 0.008)), iris, Vector3(0, 0, -_r.x * c * 0.93))
					_filho(olho, _ovo(Vector3(_r.x * 0.22 * c, _r.y * 0.36 * c, 0.008)), preto, Vector3(0, 0, -_r.x * c * 0.93 - 0.007))
		"queixo":   # o queixo despenca até o chão, bate, quica e volta como persiana
			_mede_queixo()
	if not jeito in ["fila", "queixo"]:
		for e in b.eyes:
			(e as Node3D).visible = false
	passo(0.0)


var queixo := 0.0       # quanto o queixo de verdade desce além da boca aberta (o toon lê e estica a forma "abre")
var _cai := 1.0
var _dentro: Array = []     # os materiais de dentro da boca
var _antes := {}       # material de cada parte da cabeça antes do susto


## Quanto da forma "chao" (meio metro de cabeça) leva o queixo deste bicho até o chão.
func _mede_queixo() -> void:
	# esticada, a textura virava riscos: enquanto o queixo cai ela é projetada no lugar em vez de colada na malha
	var q := boneco.queixo as MeshInstance3D
	for i in q.mesh.get_surface_count():
		var m := q.get_active_material(i) as StandardMaterial3D
		if m != null and m.albedo_texture != null:
			_antes[i] = q.get_surface_override_material(i)
			var novo := m.duplicate() as StandardMaterial3D
			novo.uv1_triplanar = true
			novo.uv1_scale = m.uv1_scale / 0.06
			var nome := q.mesh.surface_get_material(i).resource_name if q.mesh.surface_get_material(i) != null else ""
			if nome in ["boca", "boca_ceu", "goela", "lingua"]:
				var d := ShaderMaterial.new()
				d.shader = preload("res://shaders/queixo.gdshader")
				d.set_shader_parameter("cor", {"boca": Color(0.46, 0.06, 0.1), "goela": Color(0.46, 0.06, 0.1), "boca_ceu": Color(0.26, 0.02, 0.05), "lingua": Color(0.9, 0.33, 0.4)}[nome])
				d.set_shader_parameter("lingua", 1.0 if nome == "lingua" else 0.0)
				d.set_shader_parameter("pano", m.albedo_texture)
				d.set_shader_parameter("topo", q.to_local((boneco._boca_no as Node3D).global_position).y)
				_dentro.append(d)
				q.set_surface_override_material(i, d)
				continue
			q.set_surface_override_material(i, novo)
	var boca := (boneco._boca_no as Node3D).global_position
	var alto: float = (boca.y - boneco.global_position.y) / (boneco.queixo as Node3D).global_basis.get_scale().y
	_cai = clampf((alto - 0.05) / 0.5, 0.3, 1.8) if boneco.standing and not boneco.sitting else 0.45


## Um passo. Devolve false quando acabou.
func passo(dt: float) -> bool:
	t += dt
	if t >= DURA:
		acaba()
		return false
	# estalo: encolhe um tico antes, passa do ponto, treme, segura e volta rápido
	var s := clampf((t - 0.08) / 0.5, 0.0, 1.0)
	var sai := 0.0 if t < 0.08 else 1.0 - pow(2.0, -9.0 * s) * cos(s * 15.0)
	var volta := smoothstep(DURA - 0.22, DURA - 0.02, t)
	var k := maxf(0.02, sai * (1.0 - volta))
	var treme := sin(t * 46.0) * 0.006 * (1.0 - volta)
	if jeito == "queixo":
		for i in 2:
			(boneco.eyes[i] as Node3D).scale = Vector3.ONE * lerpf(1.0, 1.4, k)
		var b := clampf((t - 0.1) / 0.32, 0.0, 1.0)   # despenca acelerando, bate e quica
		var d := b * b if b < 1.0 else 1.0 - 0.14 * absf(sin((t - 0.42) * 12.0)) * exp(-(t - 0.42) * 6.0)
		queixo = d * (1.0 - pow(smoothstep(DURA - 0.3, DURA - 0.04, t), 2.0)) * _cai
		for m: ShaderMaterial in _dentro:
			m.set_shader_parameter("desce", queixo * 0.5)
	lingua = k if jeito in ["soltos", "funil", "cone"] else 0.0
	var meio: Vector3 = (_pos[0] + _pos[1]) / 2.0
	for p in _pecas:
		var n: Node3D = p[0]
		var lado: int = p[2]
		var x := signf((_pos[lado] as Vector3).x)
		var o: int = p[3]
		match str(p[1]):
			"tubo":
				n.position = meio + Vector3(0, 0, 0.02)
				n.scale = Vector3(lerpf(0.6, 1.0, k), lerpf(0.6, 1.0, k), k)
			"ponta":
				n.position = meio + Vector3(x * 0.1 * minf(k, 1.2), treme, 0.02 - 0.41 * k)
				n.scale = Vector3.ONE * lerpf(0.35, 1.0, minf(k, 1.15))
				n.rotation.y = x * 0.1
			"lanca", "bico":
				n.position = _pos[lado]
				n.rotation = Vector3(0.05 + treme * 2.0, -x * 0.02, 0)
				if p[1] == "lanca":
					n.scale = Vector3(1, 1, k)
				else:
					n.position += n.basis.orthonormalized() * Vector3(0, 0, -0.585 * k)
			"fila":
				var q := clampf(k * 5.0 - o * 0.8, 0.0, 1.0)   # sai um par depois do outro
				n.visible = q > 0.02
				var c := 1.0 + o * 0.42
				n.position = Vector3(x * maxf(absf(_pos[lado].x) * (0.8 + 0.2 * c), _r.x * 0.78 * c), meio.y + 0.012 * o + treme * o * 0.6, meio.z - _r.z - 0.03 - 0.105 * o * minf(k, 1.2) - 0.012 * o * o)
				n.scale = Vector3.ONE * maxf(0.02, q)
			"amor":
				var b := 1.0 + 0.16 * pow(maxf(0.0, sin(t * 11.0)), 3.0) * minf(k, 1.0)
				n.position = _pos[lado] + Vector3(x * _r.x * 0.32, _r.y * 0.25, -_r.z * 0.45) * k
				n.scale = Vector3.ONE * lerpf(0.7, 1.0, k) * b
				for f in n.get_children():
					if f.has_meta("bate"):
						(f as Node3D).scale = Vector3.ONE * (0.82 + 0.3 * pow(maxf(0.0, sin(t * 11.0 + 0.5)), 3.0))
			"solto":
				var q := clampf(k * 1.6 - (2 - o) * 0.3, 0.0, 1.3)
				var longe := (0.13 + o * 0.2) * q
				n.position = _pos[lado] + Vector3(x * 0.022 * o * q + sin(t * 9.0 - o * 0.9) * 0.02 * o, 0.03 * o * q + cos(t * 7.0 - o * 0.8 + lado) * 0.018 * o, -longe)
				n.scale = Vector3.ONE * lerpf(0.75, 1.0, minf(q, 1.0))
	return true


func acaba() -> void:
	if is_instance_valid(boneco):
		for e in boneco.eyes:
			(e as Node3D).visible = true
			if jeito == "queixo":
				(e as Node3D).scale = Vector3.ONE
		for i in _antes:
			(boneco.queixo as MeshInstance3D).set_surface_override_material(i, _antes[i])
		_antes = {}
	queue_free()


func _poe(m: Mesh, cor: Color, papel: String, lado: int, ordem: int) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = boneco._mat(cor, true)
	(mi.material_override as BaseMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.layers = (boneco.eyes[0] as MeshInstance3D).layers
	add_child(mi)
	_pecas.append([mi, papel, lado, ordem])
	return mi


func _filho(pai: Node3D, m: Mesh, cor: Color, onde: Vector3) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = boneco._mat(cor, false)
	mi.layers = (boneco.eyes[0] as MeshInstance3D).layers
	mi.position = onde
	pai.add_child(mi)
	return mi


## Peça torneada para -Z: perfil = [(quanto para a frente, raio)], ov = achatamento (x, y).
static func _torno(perfil: Array, ov: Vector2) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 28
	for a in perfil.size():
		var p: Vector2 = perfil[a]
		var d: Vector2 = (perfil[mini(a + 1, perfil.size() - 1)] as Vector2) - (perfil[maxi(a - 1, 0)] as Vector2)
		for l in n + 1:
			var g := l * TAU / n
			var v := Vector2(cos(g), sin(g))
			st.set_normal(Vector3(v.x * d.x, v.y * d.x, d.y).normalized())
			st.add_vertex(Vector3(v.x * p.y * ov.x, v.y * p.y * ov.y, -p.x))
	_costura(st, perfil.size() - 1, n)
	return st.commit()


static func _ovo(r: Vector3) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 28
	for a in 13:
		var f := PI * a / 12.0
		for l in n + 1:
			var g := l * TAU / n
			var v := Vector3(sin(f) * cos(g), sin(f) * sin(g), cos(f))
			st.set_normal((v / r).normalized())
			st.add_vertex(v * r)
	_costura(st, 12, n)
	return st.commit()


static func _costura(st: SurfaceTool, aneis: int, n: int) -> void:
	for a in aneis:
		for l in n:
			var i := a * (n + 1) + l
			for j in [i, i + 1, i + n + 1, i + 1, i + n + 2, i + n + 1]:
				st.add_index(j)


## Coração gordinho, virado para -Z. s = meia largura.
static func _coracao(s: float) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := 36
	for a in 6:   # do meio para a beirada, em cúpula
		var q := a / 5.0
		for l in n + 1:
			var g := l * TAU / n
			var v := Vector2(16.0 * pow(sin(g), 3.0), 13.0 * cos(g) - 5.0 * cos(2.0 * g) - 2.0 * cos(3.0 * g) - cos(4.0 * g) + 2.0) / 16.0
			st.set_normal(Vector3(v.x * q, v.y * q, -1.1).normalized())
			st.add_vertex(Vector3(v.x * q * s, v.y * q * s, -0.28 * s * sqrt(1.0 - q * q * 0.98)))
	_costura(st, 5, n)
	return st.commit()
