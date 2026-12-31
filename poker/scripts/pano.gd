## Pano com física para roupa solta: manto do rei, capa, saia do sobretudo, do jaleco e do paletó.
## Uma grade de ossos presa só na linha de cima; cada ponto cai, atrasa e bate no corpo, e a malha fina segue os ossos (a placa de vídeo faz o resto).
## SÓ VISUAL: não leva tiro nem esbarra no mundo.
extends Node3D

const Silhueta := preload("res://scripts/silhueta.gd")
## tecido: [peso, firmeza da dobra em cima, embaixo, freio do ar, quantas ondas, fundura da onda]. Pano pesado faz poucas dobras largas e para logo;
## pano leve faz muitas dobras finas e demora a assentar.
const TECIDO := {
	"veludo": [1.0, 0.16, 0.035, 0.9, 5.0, 0.016], "sarja": [0.85, 0.2, 0.05, 0.9, 4.0, 0.01], "algodao": [0.5, 0.17, 0.045, 0.93, 6.0, 0.009],
	"la": [0.8, 0.26, 0.1, 0.88, 3.0, 0.005], "cetim": [0.45, 0.1, 0.02, 0.95, 7.0, 0.014]}
## corte: até onde dá a volta (rad, 0 = costas), altura de cima e da barra, colunas, linhas, quanto abre embaixo, linha em que começa a fenda (99 = não tem)
const CORTE := {
	"manto": [1.5, 0.35, -0.3, 9, 9, 0.13, 99], "capa": [1.35, 0.35, -0.2, 9, 8, 0.09, 99],
	"vestido": [3.1416, 0.092, -0.3, 17, 8, 0.075, 99], "vidente": [3.1416, 0.092, -0.3, 17, 8, 0.07, 99], "vidente_cima": [3.1416, 0.098, -0.1, 17, 6, 0.082, 99], "xale": [1.5, 0.35, 0.1, 11, 6, 0.06, 99], "tunica": [3.1416, 0.092, -0.12, 14, 5, 0.05, 1], "roupao": [3.06, 0.092, -0.175, 14, 6, 0.045, 2], "sobretudo": [2.98, 0.092, -0.185, 14, 6, 0.055, 2], "jaleco": [2.9, 0.092, -0.14, 14, 5, 0.04, 1], "paleto": [2.75, 0.092, -0.035, 12, 4, 0.02, 1]}
const Roupas := preload("res://scripts/roupas.gd")
const Rabo := preload("res://scripts/rabo.gd")
const Pernas := preload("res://scripts/pernas.gd")
const FINO := 3
const PASSO := 1.0 / 60.0

var dono: Node3D
var _c: Array
var _t: Array
var _especie := ""
var _escala := Vector3.ONE
var _nu := 0                      # colunas de ossos (a fenda repete a do meio)
var _nv := 0
var _meio := -1                   # coluna da esquerda da fenda
var _sk: Skeleton3D
var _base: Array[Vector3] = []
var _bb: Array[Basis] = []        # orientação parada de cada ponto
var _p: Array[Vector3] = []
var _ant: Array[Vector3] = []
var _peito0 := Transform3D.IDENTITY
var _no_peito := false
var _fecha := false
var _antes: Variant = null
var _sobra := 0.0
var _rel := 0.0
var _pula := 0
# retrato do corpo tirado antes da conta: ela roda em outro núcleo e não pode tocar nos nós
var _f_peito := Transform3D.IDENTITY
var _f_corpo := Transform3D.IDENTITY
var _f_sentado := false
var _b: Array[Vector3] = []           # a forma que o pano procura agora: _base em pé, no colo quando sentado
var no_colo := -1.0                   # altura do pano no colo, para a mão pousar em cima dele (-1 = não há)
var _senta := 0.0                     # 0 em pé, 1 sentado (segue a coxa levantando)
var _colo := []                       # coxas juntas: [altura de cima, z da frente do joelho, meia largura, altura do joelho]
var _f_costas := INF                 # sentado: até onde a capa vai para trás (o encosto)
var _f_pecas: Array = []
var _f_rabo: Array = []               # [pontos, grossuras] do rabo
var _f_giro: Array[Quaternion] = []
var _passos := 0
var _guarda := 0.0
var _saia: Array = []              # corte do casaco que está por baixo da capa
var _pe := [-1, -1]
var _desenho: Texture2D = null
var _solto_do_rabo := false
var _por_cima := false
var _rumo := PackedVector2Array()     # saia: para que lado cada coluna olha
var _alca := PackedFloat32Array()     # saia: em cada altura e lado, até onde as duas pernas juntas chegam
var _de_baixo: Node3D = null          # o pano que está por baixo deste (vestido da capa, saia da sobressaia)
const FAIXAS := 14
const FAIXA := 0.034                  # altura de cada faixa da alça
const CHAO := -0.36


func monta(boneco: Node3D, corte: String, tecido: String, especie: String, escala: Vector3, cor: Color, forro: Color, barra: Variant = null, desenho: Texture2D = null) -> void:
	_desenho = desenho
	_por_cima = corte == "vidente_cima"
	_solto_do_rabo = corte == "xale"
	dono = boneco
	_c = CORTE[corte].duplicate()
	_t = TECIDO[tecido]
	_especie = especie
	_escala = escala
	_no_peito = float(_c[1]) > 0.2
	_fecha = corte in ["vestido", "vidente", "vidente_cima"]
	if _no_peito and CORTE.has(Roupas.peca(dono.look, "casaco")):
		_saia = CORTE[Roupas.peca(dono.look, "casaco")]
	if _no_peito and not dono.standing:   # sentado na mesa: a capa fica entre as costas e o encosto
		_c[2] = 0.03
	_nu = _c[3]
	_nv = _c[4]
	_meio = _nu / 2 - 1 if int(_c[6]) < 90 else -1
	_sk = Skeleton3D.new()
	add_child(_sk)
	for j in _nv:
		for i in _nu:
			_base.append(_forma(_u(i), float(j) / (_nv - 1)))
	for k in _base.size():
		_sk.add_bone("p%d" % k)
		_sk.set_bone_rest(k, Transform3D(Basis.IDENTITY, _base[k]))
		_sk.set_bone_pose_position(k, _base[k])
	_p = _base.duplicate()
	_ant = _base.duplicate()
	for k in _base.size():
		_bb.append(_vira(k, _base))
	if not _no_peito:
		for i in _nu:
			var a := lerpf(-float(_c[0]), float(_c[0]), _u(i))
			_rumo.append(Vector2(sin(a), cos(a)))
		_alca.resize(FAIXAS * _nu)
	if _no_peito or _por_cima:
		for q in dono.panos:
			if is_instance_valid(q) and not q._no_peito:
				_de_baixo = q
				break
	_malha(cor, forro, barra)
	_rel = randf() * 10.0
	if _no_peito:
		_peito0 = (dono.chest as Node3D).transform


## Posição do osso i na volta (0 a 1). Com fenda, as duas colunas do meio ficam no mesmo lugar.
func _u(i: int) -> float:
	if _meio < 0:
		return float(i) / (_nu - 1)
	return 0.5 * i / _meio if i <= _meio else 0.5 + 0.5 * (i - _meio - 1) / (_nu - _meio - 2)


## O desenho do pano parado. u: um lado ao outro, passando pelas costas; v: de cima até a barra.
func _forma(u: float, v: float) -> Vector3:
	var a := lerpf(-float(_c[0]), float(_c[0]), u)
	var y := lerpf(float(_c[1]), float(_c[2]), v)
	var onda := cos(a * float(_t[4])) * float(_t[5]) * smoothstep(0.1, 0.9, v)
	var s := sin(a)
	var c := cos(a)
	var rx: float
	var rz: float
	if _no_peito:   # nasce no pescoço, deita nos ombros e cai pelas costas
		var m := Silhueta.em(_especie, clampf(y, 0.06, 0.24))
		var k := smoothstep(0.0, 0.2, v)
		rx = lerpf(0.085, maxf(m.x + 0.045, 0.17), k) + float(_c[5]) * v + onda
		rz = lerpf(0.082, m.z + (0.058 if _especie == "wolf" else 0.024), k) + float(_c[5]) * v * 0.9 + onda
		return Vector3(s * rx * _escala.x, (y + 0.02 * k * absf(s)) * _escala.y, c * rz * _escala.z)
	var m := Silhueta.em(_especie, maxf(y, 0.05))
	var abre := float(_c[5]) * v + onda
	rx = maxf(m.x + 0.004, 0.125 * v) + abre
	rz = (m.z if c > 0.0 else m.y) + 0.004 + abre * (1.0 if c > 0.0 else 0.6)
	return Vector3(s * rx * _escala.x, y * _escala.y, c * rz * _escala.z)


func _malha(cor: Color, forro: Color, barra: Variant) -> void:
	var us: Array[float] = []      # colunas finas, em índice de osso
	for i in _nu - 1:
		if i == _meio:
			us.append(float(i))
			continue
		for k in FINO:
			us.append(i + float(k) / FINO)
	us.append(_nu - 1.0)
	var fu := us.size()
	var fv := (_nv - 1) * FINO + 1
	var pos: Array = []
	for b in fv:
		var linha: Array = []
		for a in fu:
			linha.append(_forma(_uf(us[a]), float(b) / (fv - 1)))
		pos.append(linha)
	var malha := ArrayMesh.new()
	var mats: Array = [dono._mat(cor), dono._mat(forro)]
	if _desenho != null:
		mats[0].albedo_texture = _desenho
		mats[0].texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	if barra != null:
		var mb: StandardMaterial3D = dono._mat(barra)
		if _no_peito and _desenho == null:
			mb.albedo_texture = _arminho()
		mats.append(mb)
	var liso: StandardMaterial3D = mats[0].duplicate()   # primeiras fileiras sem contorno: emenda com o casaco
	liso.next_pass = null
	if not _no_peito:
		mats.append(liso)
	var sts: Array = []
	for m in mats:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		sts.append(st)
	for b in fv - 1:
		for a in fu - 1:
			if _meio >= 0 and int(us[a]) == _meio and us[a + 1] - us[a] > 0.9:   # é a fenda: sem pano no meio
				continue
			var borda: bool = barra != null and (b >= fv - (4 if _no_peito else 3) or not _fecha and (a < 2 or a >= fu - 3))
			for lado: float in [1.0, -1.0]:
				var st: SurfaceTool = sts[2] if borda and (b > 1 or _no_peito) else sts[-1 if b < 2 and not _no_peito else (0 if lado > 0.0 else 1)]
				var ord: Array = [[a, b], [a + 1, b], [a + 1, b + 1], [a, b], [a + 1, b + 1], [a, b + 1]]
				if lado < 0.0:
					ord.reverse()
				for q: Array in ord:
					_ponto(st, pos, us, q[0], q[1], lado)
	for k in sts.size():
		sts[k].commit(malha)
		malha.surface_set_material(k, mats[k])
	var mi := MeshInstance3D.new()
	mi.mesh = malha
	_sk.add_child(mi)
	mi.skin = _sk.create_skin_from_rest_transforms()
	mi.skeleton = NodePath("..")
	mi.custom_aabb = AABB(Vector3(-0.7, -0.7, -0.7), Vector3(1.4, 1.4, 1.4))


func _uf(q: float) -> float:
	var i := int(q)
	return _u(i) if q == i else lerpf(_u(i), _u(i + 1), q - i)


func _ponto(st: SurfaceTool, pos: Array, us: Array[float], a: int, b: int, lado: float) -> void:
	var p: Vector3 = pos[b][a]
	var du: Vector3 = pos[b][mini(a + 1, us.size() - 1)] - pos[b][maxi(a - 1, 0)]
	if _fecha and (a == 0 or a == us.size() - 1):   # costura fechada: as duas pontas olham para o mesmo lado
		du = pos[b][1] - pos[b][us.size() - 2]
	var dv: Vector3 = pos[mini(b + 1, pos.size() - 1)][a] - pos[maxi(b - 1, 0)][a]
	var n := dv.cross(du).normalized()
	if n.dot(Vector3(p.x, 0, p.z)) < 0.0:   # para fora
		n = -n
	var i := mini(int(us[a]), _nu - 2)
	var f := us[a] - i
	var y := float(b) / FINO
	var j := mini(int(y), _nv - 2)
	var g := y - j
	st.set_normal(n * lado)
	st.set_uv(Vector2(us[a] * 0.55, y * 0.55))
	st.set_bones(PackedInt32Array([j * _nu + i, j * _nu + i + 1, (j + 1) * _nu + i, (j + 1) * _nu + i + 1]))
	st.set_weights(PackedFloat32Array([(1 - f) * (1 - g), f * (1 - g), (1 - f) * g, f * g]))
	st.add_vertex(p + n * lado * 0.004)


static var _ceu := {}

## Noite estrelada bordada a ouro: estrelas de quatro pontas, pontinhos e uma lua, espalhados sem parecer grade.
static func estrelas(fundo: Color) -> ImageTexture:
	if not _ceu.has(fundo):
		var im := Image.create(256, 256, true, Image.FORMAT_RGB8)
		im.fill(fundo)
		var ouro := Color(1.0, 0.8, 0.3)
		var pinta := func(c: Vector2, r: float, forma: int) -> void:
			for y in range(int(c.y - r), int(c.y + r) + 1):
				for x in range(int(c.x - r), int(c.x + r) + 1):
					var d := (Vector2(x, y) - c) / r
					var dentro := d.length() < 1.0
					if forma == 1:
						dentro = pow(absf(d.x), 0.55) + pow(absf(d.y), 0.55) < 1.0
					elif forma == 2:
						dentro = dentro and (d - Vector2(0.42, -0.1)).length() > 0.82
					if dentro:
						im.set_pixel(posmod(x, 256), posmod(y, 256), ouro)
		for e in [[40, 46, 22, 1], [150, 30, 14, 1], [214, 92, 20, 1], [96, 112, 24, 2], [30, 160, 15, 1], [168, 160, 22, 1], [110, 214, 18, 1], [226, 218, 20, 2]]:
			pinta.call(Vector2(e[0], e[1]), float(e[2]), e[3])
		for e in [[92, 30], [196, 40], [12, 100], [150, 96], [66, 196], [206, 150], [160, 236], [20, 226], [128, 150], [246, 20], [70, 80]]:
			pinta.call(Vector2(e[0], e[1]), 3.6, 0)
		im.generate_mipmaps()
		_ceu[fundo] = ImageTexture.create_from_image(im)
	return _ceu[fundo]


static var _pelo: ImageTexture

## Arminho: pelo branco com as pontinhas pretas dos mantos de rei.
static func _arminho() -> ImageTexture:
	if _pelo == null:
		var im := Image.create(64, 64, true, Image.FORMAT_RGB8)
		im.fill(Color.WHITE)
		for y in 64:
			for x in 64:
				for c: Vector2 in [Vector2(16, 16), Vector2(48, 48)]:
					var d := Vector2(x, y) - c
					if absf(d.x) < 4.5 * (1.0 - (d.y + 8.0) / 18.0) and d.y > -8.0 and d.y < 9.0:
						im.set_pixel(x, y, Color(0.12, 0.1, 0.12))
		im.generate_mipmaps()
		_pelo = ImageTexture.create_from_image(im)
	return _pelo


func _vira(k: int, q: Array[Vector3]) -> Basis:
	var i := k % _nu
	var j := k / _nu
	var a := i - 1 if i > 0 and i - 1 != _meio else i
	var b := i + 1 if i < _nu - 1 and i != _meio else i
	var du := q[j * _nu + b] - q[j * _nu + a]
	var dv := q[mini(j + 1, _nv - 1) * _nu + i] - q[maxi(j - 1, 0) * _nu + i]
	if du.length_squared() < 1e-9 or dv.length_squared() < 1e-9:
		return Basis.IDENTITY
	var x := du.normalized()
	var z := x.cross(dv)
	if z.length_squared() < 1e-12:
		return Basis.IDENTITY
	z = z.normalized()
	return Basis(x, z.cross(x), z)


func passo(delta: float) -> void:
	if prepara(delta):
		conta()
		aplica()


## Quantos quadros esperar entre uma conta e outra: longe, metade; atrás da câmera, um terço (só a sombra e o espelho veem).
func _folga() -> int:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return 1
	var v := global_position - cam.global_position
	if v.length_squared() > 4.0 and v.length_squared() < 9.0 and v.dot(-cam.global_basis.z) < -0.5:
		return 3
	return 1   # de longe o corpo inteiro já pula quadros (_descansa em toon.gd)


func _exit_tree() -> void:   # saindo no meio da conta: espera ela acabar
	if is_instance_valid(dono):
		dono._volta_panos()


## Na linha principal: guarda onde o corpo está. Falso = nada a fazer neste quadro.
func prepara(delta: float) -> bool:
	if delta <= 0.0 or not is_visible_in_tree():
		_antes = null
		return false
	var de := _folga()
	_guarda += delta
	_pula += 1
	if _pula % de != 0:
		return false
	delta = _guarda
	_guarda = 0.0
	tira_retrato()
	var g: Transform3D = (dono.body as Node3D).global_transform
	if _antes == null or g.origin.distance_to((_antes as Transform3D).origin) > 0.9:
		_ve_colo()
		_p = _b.duplicate()
		_ant = _b.duplicate()
	else:   # o corpo andou: o pano queria ficar onde estava no mundo
		var m := g.affine_inverse() * (_antes as Transform3D)
		for k in range(_nu, _p.size()):
			var d := ((m * _p[k] - _p[k]) * 0.55).limit_length(0.05)
			_p[k] += d
			_ant[k] += d
	_antes = g
	_sobra = minf(_sobra + delta, PASSO * 3.0)
	_passos = 0
	while _sobra >= PASSO:
		_sobra -= PASSO
		_passos += 1
	return true


func tira_retrato(folga := 0.008) -> void:
	_f_peito = (dono.chest as Node3D).transform
	_f_corpo = (dono.body as Node3D).transform
	_f_sentado = dono.sitting
	_f_pecas = _corpo(folga)
	_f_rabo = []
	var onde: String = dono.rabo._onde if dono.rabo != null else "vao" if _f_sentado else ""
	_f_costas = 0.14 if _f_sentado and _no_peito and onde in ["vao", "cheio"] else INF
	if dono.rabo != null and _no_peito and not _solto_do_rabo and onde != "vao":   # na cadeira o rabo sai pelo vão; a capa fica na frente do encosto
		_f_rabo = [dono.rabo._p.duplicate(), dono.rabo._r]


## Em qualquer núcleo: só números, nenhum nó.
func conta() -> void:
	_ve_colo()
	for _n in _passos:
		_rel += PASSO
		_simula()
	_f_giro.resize(_p.size())
	for k in _p.size():
		_f_giro[k] = (_vira(k, _p) * _bb[k].inverse()).orthonormalized().get_rotation_quaternion()


## De volta na linha principal: põe o resultado no desenho.
func aplica() -> void:
	no_colo = float(_colo[0]) if _senta > 0.5 and not _no_peito else -1.0
	for k in _p.size():
		_sk.set_bone_pose_position(k, _p[k])
		_sk.set_bone_pose_rotation(k, _f_giro[k])


## Sentado o pano muda de forma: a frente deita no colo e cai pelos joelhos, os lados e as costas acabam na almofada, e a capa
## encurta até ela. Sem isto sobrava pano embolado no assento e o vestido virava um barril.
func _ve_colo() -> void:
	_senta = 0.0
	if _f_sentado:
		var alto := -1.0
		var frente := 0.0
		var largo := 0.0
		var joelho := -1.0
		var deita := 1.0
		var pe_z := 0.0
		var pe_y := 0.0
		for n in range(0, _f_pecas.size(), 4 if _f_pecas.size() > 3 and _f_pecas[3][0] is Transform3D else 3):
			var c: Array = _f_pecas[n]
			if c.size() > 4 or n > 4:
				break
			var a: Vector3 = c[0]
			var j: Vector3 = c[1]
			alto = maxf(alto, maxf(a.y, j.y) + maxf(c[2], c[3]) * 0.68)
			frente = minf(frente, j.z - float(c[3]))
			largo = maxf(largo, maxf(absf(a.x), absf(j.x)) + float(c[3]))
			joelho = maxf(joelho, j.y)
			var t: Array = _f_pecas[n + 2]
			pe_z = minf(pe_z, (t[1] as Vector3).z - float(t[3]))
			pe_y = minf(pe_y, (t[1] as Vector3).y)
			deita = minf(deita, -(j - a).normalized().z)
		_colo = [alto + 0.008, frente - 0.008, largo + 0.006, joelho, pe_z - 0.008, pe_y]
		_senta = smoothstep(0.45, 0.95, deita)
	if _senta <= 0.0:
		_b = _base
		return
	_b = _base.duplicate()
	for i in _nu:
		var topo := _base[i]
		var barra := _base[(_nv - 1) * _nu + i]
		if _no_peito:
			var k := minf(1.0, (topo.y - 0.004) / maxf(topo.y - barra.y, 0.01))
			for j in range(1, _nv):
				var n := j * _nu + i
				var p := _base[n]
				p.y = topo.y + (p.y - topo.y) * k
				p.z = minf(p.z, _f_costas)
				_b[n] = _base[n].lerp(p, _senta)
			continue
		var r := _rumo[i]
		var w := smoothstep(0.05, -0.45, r.y)   # 1 = coluna da frente
		var tras := minf(1.0, (topo.y + 0.01) / maxf(topo.y - barra.y, 0.01))
		var x := clampf(r.x * 1.16, -1.0, 1.0) * float(_colo[2])
		var linha := [topo, Vector3(lerpf(topo.x, x, 0.7), maxf(_colo[0], topo.y - 0.05), topo.z - 0.02), Vector3(x, _colo[0], float(_colo[1]) + 0.03), Vector3(x, float(_colo[0]) - 0.035, _colo[1]), Vector3(x, _colo[5], _frente_em(_colo[5]))]
		var anda := 0.0
		for j in range(1, _nv):
			var n := j * _nu + i
			anda += _base[n].distance_to(_base[n - _nu])
			var atras := Vector3(_base[n].x, topo.y + (_base[n].y - topo.y) * tras, _base[n].z)
			var p := atras
			if w > 0.0:
				var falta := anda
				var frente := Vector3(x, _colo[5], _frente_em(_colo[5]))
				for q in 4:
					var d: float = (linha[q] as Vector3).distance_to(linha[q + 1])
					if falta <= d:
						frente = (linha[q] as Vector3).lerp(linha[q + 1], falta / d)
						break
					falta -= d
				p = atras.lerp(frente, w)
			_b[n] = _base[n].lerp(p, _senta)


## No colo: por cima das coxas (as fileiras de cima) ou pela frente das canelas (as de baixo). Cada fileira tem o seu lado fixo: com
## a escolha feita pela posição, o pano ficava trocando de lado na quina do joelho a cada quadro.
func _no_colo(p: Vector3, k: int) -> Vector3:
	var w := smoothstep(0.05, -0.45, _rumo[k % _nu].y) * _senta
	var sobra := absf(p.x) - float(_colo[2])
	if w <= 0.0 or sobra > 0.03:
		return p
	w *= 1.0 - smoothstep(0.0, 0.03, sobra)
	var alto: float = _colo[0]
	if _b[k].y > alto - 0.02:
		var q := smoothstep(-0.02, -0.07, p.z) * smoothstep(float(_colo[1]) - 0.03, float(_colo[1]) + 0.02, p.z)
		p.y = maxf(p.y, lerpf(p.y, alto, w * q))
	else:
		p.z = minf(p.z, lerpf(p.z, _frente_em(p.y), w))
	return p


## Até onde as canelas chegam para a frente nesta altura.
func _frente_em(y: float) -> float:
	return lerpf(_colo[1], minf(_colo[1], _colo[4]), clampf((float(_colo[3]) - y) / maxf(float(_colo[3]) - float(_colo[5]), 0.05), 0.0, 1.0))


func _simula() -> void:
	var m := _f_peito * _peito0.affine_inverse() if _no_peito else Transform3D.IDENTITY
	for i in _nu:
		_p[i] = m * _b[i]
		_ant[i] = _p[i]
	var cai := Vector3(0, -0.0026 * float(_t[0]), 0)
	for j in range(1, _nv):
		var firme := lerpf(float(_t[1]), float(_t[2]), float(j - 1) / maxf(1.0, _nv - 2.0))
		for i in _nu:
			var k := j * _nu + i
			var v := (_p[k] - _ant[k]) * float(_t[3]) * 0.94
			v *= smoothstep(0.0, 0.0012, v.length())   # atrito do tecido: quase parado, para de vez
			_ant[k] = _p[k]
			var brisa := sin(_rel * 1.3 + i * 0.7 - j * 0.8) * 0.00003 * j
			_p[k] += v + cai + (m * _b[k] - _p[k]) * maxf(firme, 0.16 * _senta) + Vector3(brisa, 0, brisa)
			if _p[k].z > _f_costas:
				_p[k].z = _f_costas
				_ant[k].z = minf(_ant[k].z, _f_costas)
	var pecas := _f_pecas
	if not _no_peito:
		_mede_alca(pecas)
	var era := _ant.duplicate()
	for _vez in 2:
		for j in range(1, _nv):
			for i in _nu:
				var k := j * _nu + i
				var c := k - _nu   # o fio de cima segura o de baixo
				_p[k] = _p[c] + (_p[k] - _p[c]).limit_length(_b[k].distance_to(_b[c]) * 1.02)
				if i == 0:
					continue
				var e := k - 1
				if e % _nu == _meio:
					if j < int(_c[6]) or _fecha:   # costurado até onde começa a fenda
						_p[k] = (_p[k] + _p[e]) * 0.5
						_p[e] = _p[k]
					continue
				var h := _b[k].distance_to(_b[e])
				var d := _p[k] - _p[e]
				var q := d.length()
				if q > 0.0001:
					d *= (q - clampf(q, h * 0.75, h * 1.08)) / q * 0.5
					_p[k] -= d
					_p[e] += d
		if float(_c[0]) > 3.1:   # frente costurada: o vestido inteiro, a túnica só no alto
			for j in range(1, _nv if _fecha else 4):
				var a := j * _nu
				_p[a] = (_p[a] + _p[a + _nu - 1]) * 0.5
				_p[a + _nu - 1] = _p[a]
		for k in range(_nu, _p.size()):
			var f := _do_rabo(_fora(_p[k], pecas, k))
			_ant[k] += (f - _p[k]) * 0.8
			_p[k] = f
	for k in range(_nu, _p.size()):   # tremidinha presa entre duas peças do corpo: anda só uma parte e assenta
		var d: Vector3 = _p[k] - era[k]
		var q := smoothstep(0.0, 0.008, d.length())
		_p[k] = era[k] + d * lerpf(0.35, 1.0, q)
		if _p[k].z > _f_costas:
			_p[k].z = _f_costas


## Pernas, braços (só para a capa) e rabo: [a, b, raio]. O pano passa por cima de tudo.
func _corpo(folga := 0.008) -> Array:
	if _por_cima:   # sobressaia: folga para a saia de baixo caber entre ela e a perna
		folga += 0.02
	var o: Array = []
	var g := 0.05 if _no_peito and Roupas.peca(dono.look, "casaco") != "" else 0.0   # capa por cima do casaco
	var m: Array = Pernas.T.get(_especie, Pernas.T["raccoon"])
	var r: Array = (m[0] as Array).map(func(q: float) -> float: return q + folga)
	var fi: float = dono._fino
	for i in dono.leg_pivots.size():
		var l: Node3D = dono.leg_pivots[i]
		var w: Node3D = dono.knee_pivots[i]
		var j: Vector3 = l.transform * w.position
		var t: Vector3 = l.transform * (w.transform * Vector3(0, -float(dono.PERNA), 0))   # tornozelo
		var meio := j.lerp(t, 0.5)
		o.append([l.position, j, float(r[1]) * fi + g, float(r[3]) * fi + g])
		o.append([j, meio, maxf(r[3], r[4]) * fi + g * 0.6, float(r[6]) * fi + g * 0.6])
		o.append([meio, t, float(r[6]) * fi + g * 0.4, float(r[7]) * fi + g * 0.3])
		if dono.esq != null:
			if _pe[i] < 0:
				_pe[i] = dono.esq.find_bone("pe_" + ("E" if i == 0 else "D"))
			var ct: Vector3 = m[1]
			o.append([dono.esq.get_bone_pose(_pe[i]) * Transform3D(Basis.IDENTITY, Vector3(ct.x * (1.0 if i == 0 else -1.0), ct.y, ct.z)), (m[2] as Vector3) + Vector3.ONE * folga])
	if _no_peito and dono.arm_pivots.size() == 2 and dono.elbow_pivots.size() == 2:
		for i in 2:
			var b: Array = dono.braco_pontos(i)
			o.append([(b[0] as Vector3).lerp(b[1], 0.45), b[1], 0.05, 0.05, true])
			o.append([b[1], b[2], 0.044, 0.044, true])
			o.append([b[2], b[3], 0.05, 0.05, true])
	return o


## Visto por trás, o ponto está em cima da peça: vai para trás dela.
func _por_tras(p: Vector3, a: Vector3, b: Vector3, raio: float) -> Vector3:
	var ab := Vector2(b.x - a.x, b.y - a.y)
	var f := clampf(Vector2(p.x - a.x, p.y - a.y).dot(ab) / maxf(ab.length_squared(), 1e-6), 0.0, 1.0)
	var n := a.lerp(b, f)
	var d := Vector2(p.x - n.x, p.y - n.y).length()
	p.z += maxf(0.0, n.z + raio - p.z) * (1.0 - smoothstep(raio, raio + 0.045, d))   # some aos poucos: sem degrau para o pano ficar pulando
	return p


## Rabo: a capa passa por trás dele. No casaco o pano fica no lugar e o rabo sai por um furo justo (é ele mesmo que tapa o furo).
func _do_rabo(p: Vector3) -> Vector3:
	if _f_rabo.is_empty():
		return p
	var q: Array = _f_rabo[0]
	var r: Array = _f_rabo[1]
	for k in q.size() - 1:
		p = _por_tras(p, q[k], q[k + 1], maxf(r[k], r[k + 1]) + 0.026)
	return p


## Perna afinando do quadril ao tornozelo, pé e braço.
func _das_pernas(p: Vector3, pecas: Array) -> Vector3:
	for c: Array in pecas:
		if not _no_peito and not c[0] is Transform3D:   # saia: a perna já foi resolvida pela alça
			continue
		if c[0] is Transform3D:   # pé: bloco arredondado
			var x: Transform3D = c[0]
			var h: Vector3 = c[1]
			var q := x.affine_inverse() * p
			var e := q / h
			var m := pow(pow(absf(e.x), 4.0) + pow(absf(e.y), 4.0) + pow(absf(e.z), 4.0), 0.25)
			if m < 1.0:
				if _no_peito:   # a capa passa por trás do calcanhar
					q.z = h.z
				else:   # sai pelo caminho mais curto, com preferência para cima: sem dois caminhos para ficar pulando entre eles
					e.y += (1.0 - m) * 0.9
					m = pow(pow(absf(e.x), 4.0) + pow(absf(e.y), 4.0) + pow(absf(e.z), 4.0), 0.25)
					q = e * h / maxf(m, 0.05)
				p = x * q
			continue
		if c.size() > 4:   # braço: a capa só passa por trás dele
			p = _por_tras(p, c[0], c[1], c[2])
			continue
		var a: Vector3 = c[0]
		var ab: Vector3 = (c[1] as Vector3) - a
		var f := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 1e-6), 0.0, 1.0)
		var raio := lerpf(c[2], c[3], f)
		var n := a + ab * f
		var d := p - n
		if d.length_squared() < raio * raio:
			if _no_peito and d.z < 0.0:   # capa sempre por trás da perna, mesmo girando depressa
				d.z *= -0.6
			d += Vector3(n.x, 0, n.z + 0.03) * 0.4 if _no_peito else (Vector3(n.x, 0, n.z) * 0.25 if _senta < 0.5 else Vector3(n.x * 0.5, 0, 0))   # para longe do meio do corpo
			p = n + (d.normalized() if d.length() > 0.001 else Vector3.BACK) * raio
	return p


## Saia: ela abraça as DUAS pernas juntas, como tecido esticado em volta delas (nunca entra no vão do meio, que é onde virava do avesso).
## Para cada altura e cada lado guarda até onde a perna mais saliente chega; o ponto daquela coluna nunca fica para dentro disso.
func _mede_alca(pecas: Array) -> void:
	_alca.fill(-1.0)
	for c: Array in pecas:
		if c[0] is Transform3D:
			continue
		for q in 4:
			var f := (q + 0.5) / 4.0
			var o: Vector3 = (c[0] as Vector3).lerp(c[1], f)
			var raio := lerpf(c[2], c[3], f)
			for b in range(maxi(0, int((o.y - raio - CHAO) / FAIXA)), mini(FAIXAS - 1, int((o.y + raio - CHAO) / FAIXA) + 1) + 1):
				var dy := maxf(0.0, absf(CHAO + (b + 0.5) * FAIXA - o.y) - FAIXA * 0.5)
				if dy >= raio:
					continue
				var rr := sqrt(raio * raio - dy * dy)
				var x := Vector2(o.x, o.z)
				for i in _nu:
					_alca[b * _nu + i] = maxf(_alca[b * _nu + i], x.dot(_rumo[i]) + rr)


func _na_alca(i: int, y: float) -> float:
	var g := clampf((y - CHAO) / FAIXA - 0.5, 0.0, FAIXAS - 1.001)
	var b := int(g)
	return lerpf(_alca[b * _nu + i], _alca[(b + 1) * _nu + i], g - b)


## Para o pano de cima: a que distância do meio este pano está, no rumo e na altura do ponto (-1 = não chega lá).
func raio_em(p: Vector3) -> float:
	var u := (atan2(p.x, p.z) + float(_c[0])) / (2.0 * float(_c[0])) * (_nu - 1)
	if u < 0.0 or u > _nu - 1:
		return -1.0
	var i := mini(int(u), _nu - 2)
	var f := u - i
	var antes := _p[i].lerp(_p[i + 1], f)
	if p.y > antes.y:
		return -1.0
	for j in range(1, _nv):
		var q := _p[j * _nu + i].lerp(_p[j * _nu + i + 1], f)
		if p.y >= q.y:
			q = antes.lerp(q, (antes.y - p.y) / maxf(antes.y - q.y, 0.0001))
			return Vector2(q.x, q.z).length()
		antes = q
	return -1.0


func _fora(p: Vector3, pecas: Array, k := -1) -> Vector3:
	var x := _f_peito * _peito0.affine_inverse() if _no_peito else Transform3D.IDENTITY
	var q := x.affine_inverse() * p
	var y := q.y / _escala.y
	if y > -0.06 and y < 0.34:
		var m := Silhueta.em(_especie, clampf(y, 0.0, 0.3))
		var e := Vector2(m.x * _escala.x, (m.y if q.z < 0.0 else m.z) * _escala.z)
		if _no_peito:
			e += Vector2(0.012, 0.012)
		var d := Vector2(q.x, q.z) / e
		if d.length() < 1.0 and d.length() > 0.01:
			d = d.normalized()
			p = x * Vector3(d.x * e.x, q.y, d.y * e.y)
	if _de_baixo != null:   # em cima de outro pano: por fora dele, onde ele estiver agora
		var fora: float = _de_baixo.raio_em(p) + (0.016 if _no_peito else 0.011)
		var x2 := Vector2(p.x, p.z)
		if fora > 0.1 and x2.length() < fora:
			x2 = x2.normalized() * fora
			p = Vector3(x2.x, p.y, x2.y)
	elif _saia.size() > 0 and y < 0.09:   # capa por cima do casaco: não entra na saia dele
		var v := clampf((float(_saia[1]) - y) / (float(_saia[1]) - float(_saia[2])), 0.0, 1.15)
		var m := Silhueta.em(_especie, 0.05)
		var e := Vector2((maxf(m.x, 0.125 * v) + float(_saia[5]) * v + 0.03) * _escala.x, (m.z + float(_saia[5]) * v + 0.03) * _escala.z)
		var d := Vector2(p.x, p.z) / e
		if d.length() < 1.0:
			p.z = maxf(p.z, e.y * sqrt(maxf(0.0, 1.0 - d.x * d.x)))
	if k >= 0 and not _no_peito and _senta > 0.5:
		p = _no_colo(p, k)
	elif k >= 0 and not _no_peito:
		var n := _rumo[k % _nu]
		var falta := _na_alca(k % _nu, p.y) - (p.x * n.x + p.z * n.y)
		if falta > 0.0:
			p += Vector3(n.x, 0, n.y) * falta
	if k < 0 or _no_peito or _senta < 0.5 or _rumo[k % _nu].y > -0.3:   # no colo as pernas já estão contadas
		p = _das_pernas(p, pecas)
	var b := _f_corpo   # chão ou assento
	var w := b * p
	var piso: float = 0.012
	if _f_sentado:   # almofada; na frente dela o pano cai solto até perto do chão
		piso = b.origin.y - lerpf(0.015, 0.235, smoothstep(-0.12, -0.16, p.z))
	if p.z > _f_costas and p.y < 0.34:
		p.z = _f_costas
	if w.y < piso:
		w.y = piso
		p = b.affine_inverse() * w
	return p


## Para os testes: quanto o pior ponto entrou no corpo (m).
func dentro() -> float:
	var pior := 0.0
	dono._volta_panos()
	tira_retrato(0.0)
	var pecas := _f_pecas
	if not _no_peito:
		_mede_alca(pecas)
	for k in range(_nu, _p.size()):
		pior = maxf(pior, _p[k].distance_to(_do_rabo(_fora(_p[k], pecas, k))))
	return pior
