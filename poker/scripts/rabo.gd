## Rabo com ossos (modelos: tools/blender_corpos.py -- rabos). Uma corrente de vértebras presa no quadril: cada uma puxa a seguinte,
## a raiz é firme e a ponta é mole, por isso o movimento passa da raiz para a ponta com atraso (onda em C e em S).
## SÓ VISUAL: não leva tiro nem esbarra em nada do mundo. A conta de colisão é só para não entrar no próprio corpo, no chão e no assento.
extends Node3D

## espécie: grossura na raiz, no meio e na ponta (m); firmeza na raiz e na ponta (0 a 1); quanto pesa; jeito de mexer
const TIPOS := {
	"dog": [0.034, 0.038, 0.02, 0.5, 0.2, 0.1, "abana"], "chihuahua": [0.03, 0.05, 0.02, 0.5, 0.2, 0.05, "abana"], "dachshund": [0.03, 0.022, 0.008, 0.5, 0.22, 0.05, "abana"],
	"bulldog": [0.03, 0.03, 0.026, 0.6, 0.4, 0.0, "toco"], "tortoise": [0.032, 0.022, 0.01, 0.6, 0.4, 0.0, "toco"], "sloth": [0.036, 0.034, 0.03, 0.6, 0.4, 0.0, "toco"],
	"hippo": [0.026, 0.022, 0.022, 0.5, 0.3, 0.1, "toco"], "pig": [0.014, 0.014, 0.01, 0.6, 0.45, 0.0, "toco"],
	"cat": [0.034, 0.032, 0.028, 0.42, 0.12, 0.05, "felino"], "snowleopard": [0.05, 0.066, 0.045, 0.4, 0.11, 0.15, "felino"], "lion": [0.024, 0.02, 0.04, 0.36, 0.08, 0.3, "felino"],
	"panther": [0.04, 0.037, 0.03, 0.4, 0.11, 0.12, "felino"], "rat": [0.034, 0.021, 0.008, 0.36, 0.08, 0.2, "felino"],
	"wolf": [0.042, 0.076, 0.02, 0.36, 0.13, 0.25, "vassoura"],
	"critter": [0.04, 0.1, 0.03, 0.36, 0.14, 0.2, "vassoura"], "raccoon": [0.045, 0.08, 0.035, 0.38, 0.16, 0.15, "vassoura"],
	"squirrel": [0.05, 0.1, 0.04, 0.5, 0.24, 0.0, "esquilo"], "monkey": [0.03, 0.022, 0.016, 0.36, 0.16, 0.05, "macaco"],
	"horse": [0.034, 0.05, 0.02, 0.32, 0.1, 0.35, "mosca"],
	"donkey": [0.022, 0.018, 0.04, 0.26, 0.07, 0.5, "mosca"], "gator": [0.062, 0.045, 0.012, 0.6, 0.16, 0.5, "jacare"]}
const PASSO := 1.0 / 60.0
const Medidas := preload("res://scripts/medidas.gd")
const ENCOSTO := 0.15   # distância do quadril ao encosto dos assentos (medida do corpo; ver FRENTE em medidas.gd)
const MARCHA := {"toco": 0.4, "esquilo": 0.35, "abana": 0.8, "jacare": 1.5, "mosca": 0.7}   # quanto balança no passo
const ESTICA := {"toco": 0.0, "esquilo": 0.15, "jacare": 0.25}   # quanto estica na corrida

var dono: Node3D                 # o boneco (toon.gd)
var ossos: Skeleton3D
var ult := 0                     # última vértebra (a pontinha)
var _base: Array[Vector3] = []   # vértebras paradas, no espaço do corpo
var _dir: Array[Vector3] = []    # para onde cada vértebra aponta, parada
var _comp: Array[float] = []
var _r: Array[float] = []
var _rest: Array[Quaternion] = []
var _id: Array[int] = []
var _p: Array[Vector3] = []
var _ant: Array[Vector3] = []
var _antes: Variant = null
var _raiz: Variant = null         # onde o boneco estava
var _vel := Vector3.ZERO         # velocidade alisada: só o que muda (arrancar, frear, pular) puxa o rabo
var _anda := 0.0                 # 0 parado, 1 andando ou correndo
var _sobra := 0.0
var _t := 0.0
var _tipo: Array = TIPOS["cat"]
const SOB_A_CAPA := ["wolf", "critter", "raccoon", "squirrel", "snowleopard", "chihuahua", "dog"]   # rabo cheio: guardado embaixo do pano
var _folgas := false
var _parede := INF
var _onde := ""                  # em que assento está: "vao", "cheio", "banco" ou "" (em pé); ver Medidas.encosto
var _movel := ""
const COSTAS := [0.125, 0.25]     # vão da cadeira: onde o encosto começa e termina atrás do quadril
const VAO := [-0.03, 0.095]       # e entre que alturas o rabo passa
var _giro0: Array[Quaternion] = []
var _solto: Array = []           # direções, giros e pontos sem a capa: sentado, o rabo sai pelo vão da cadeira em vez de furar o assento
var _preso: Array = []


## recua = quanto a raiz anda para trás, para nascer na superfície deste corpo.
func monta(cena: Node, boneco: Node3D, especie: String, recua: float) -> void:
	dono = boneco
	_tipo = TIPOS.get(especie, TIPOS["cat"])
	ossos = cena.find_children("*", "Skeleton3D", true, false)[0]
	ult = ossos.get_bone_count() - 1
	for i in ult + 1:
		var b := ossos.find_bone("v%d" % i)
		_id.append(b)
		_base.append(ossos.get_bone_global_rest(b).origin + Vector3(0, 0, recua))
		_rest.append(ossos.get_bone_global_rest(b).basis.get_rotation_quaternion())
		var f := float(i) / ult
		_r.append(lerpf(_tipo[0], _tipo[1], f * 2.0) if f < 0.5 else lerpf(_tipo[1], _tipo[2], f * 2.0 - 1.0))
	for i in ult:
		_dir.append((_base[i + 1] - _base[i]).normalized())
		_comp.append(_base[i + 1].distance_to(_base[i]))
	_solto = [_dir.duplicate(), _rest.duplicate(), _base.duplicate(), [] as Array[Quaternion]]
	if dono.Roupas.peca(dono.look, "costas") in ["manto", "capa"]:   # debaixo da capa o rabo fica pendurado junto das pernas
		for i in ult:
			var velho := _dir[i]
			_dir[i] = Vector3(0, -1, 0.9 if i == 0 else 0.06).normalized()
			if _base[i].y < (-0.13 if especie == "wolf" else -0.24):   # chegou perto do chão: a ponta vira para trás e aparece na barra
				_dir[i] = Vector3(0, -0.45, 1).normalized()
			_giro0.append(_arco(velho, _dir[i]))
			_rest[i] = _giro0[i] * _rest[i]
			_base[i + 1] = _base[i] + _dir[i] * _comp[i]
		_rest[ult] = _giro0[ult - 1] * _rest[ult]
		_preso = [_dir, _rest, _base, _giro0]
	_t = randf() * 20.0
	solta()
	_poe()


## O desenho parado é sempre válido: perto da raiz a colisão usa só a folga que o próprio desenho tem.
func _mede_folga() -> void:
	var pecas := _pecas().slice(0, dono.leg_pivots.size() * 2)
	for i in range(2, ult + 1):
		for _n in 12:
			if _fora(_base[i], _r[i], pecas).distance_to(_base[i]) < 0.001:
				break
			_r[i] *= 0.88


## Volta para a pose parada (trocou de lugar de repente).
func solta() -> void:
	_p = _base.duplicate()
	_ant = _base.duplicate()
	_antes = null
	_raiz = null
	_vel = Vector3.ZERO


## Quanto cada vértebra vira sozinha nesta hora: (lado, altura) em radianos. É o jeito de mexer de cada animal.
func _jeito(i: int) -> Vector2:
	var f := float(i) / ult
	var alegre: bool = dono.emote != "" or dono.gesture != ""
	match str(_tipo[6]):
		"abana":   # cachorro: abana pela raiz, em rajadas; a ponta só vai atrás
			var forca := 1.0 if alegre else smoothstep(0.0, 0.5, sin(_t * 0.55)) * 0.8
			return Vector2(sin(_t * 10.0) * ((0.3 if _r[1] > 0.045 else 0.42) if i == 0 else 0.06) * forca + sin(_t * 1.6) * 0.04, 0)
		"felino":   # gato: raiz quieta, a ponta desenha um S devagar e às vezes dá um estalo
			var estalo := pow(maxf(0.0, sin(_t * 0.7)), 30.0) * sin(_t * 16.0)
			return Vector2(sin(_t * 1.5 - f * 3.2) * (0.03 + 0.2 * f) + estalo * 0.35 * f, sin(_t * 0.9 - f * 2.0) * 0.07 * f)
		"vassoura":   # raposa e guaxinim: rabo cheio e pesado, balanço largo e preguiçoso
			return Vector2(sin(_t * 1.15 - f * 1.7) * 0.11, sin(_t * 0.8 - f) * 0.045)
		"esquilo":   # tremidinhas nervosas para cima, com pausa
			return Vector2(sin(_t * 1.1) * 0.02, sin(_t * 17.0) * 0.03 * smoothstep(0.82, 0.95, sin(_t * 0.9)) + sin(_t * 1.4) * 0.015)
		"macaco":   # a ponta enrola e desenrola, como quem procura galho
			return Vector2(sin(_t * 0.9 - f * 2.0) * 0.07, sin(_t * 0.75) * 0.16 * f * f)
		"mosca":   # burro: pendurado e quieto; de vez em quando uma chicotada para espantar mosca
			var ch := fposmod(_t, 4.6)
			return Vector2(sin(ch * 9.0) * 0.75 * (1.0 - ch / 0.7) if ch < 0.7 and i < 3 else sin(_t * 1.3) * 0.02, 0)
		"jacare":   # nadador: onda de lado, lenta e pesada, crescendo da raiz para a ponta
			return Vector2(sin(_t * 0.8 - f * 2.6) * (0.025 + 0.09 * f), 0)
	return Vector2(sin(_t * 15.0) * 0.16 * (1.0 if alegre else smoothstep(0.7, 0.9, sin(_t * 0.8))), 0)   # toco: treme e para


## No passo: um balanço por passada, contra o giro do quadril e atrasado na ponta. É a soma pelo rabo todo que dá o tamanho.
func _na_marcha(i: int) -> Vector2:
	var f := float(i) / ult
	var c: float = dono._walk_phase + PI * dono._apoio
	var corre: float = dono._corre
	var lado := cos(c - 0.35 - f * 1.5) * lerpf(0.2, 0.1, corre) * float(MARCHA.get(_tipo[6], 1.0))
	return Vector2(lado, sin(c * 2.0 - f * 1.2) * 0.07 * corre) / minf(ult, 5.0)


func passo(delta: float) -> void:
	if ossos == null or delta <= 0.0:
		return
	var g: Transform3D = (get_parent() as Node3D).global_transform
	var chao: Transform3D = dono.global_transform
	_anda = lerpf(_anda, clampf(dono.walk_speed / 0.5, 0.0, 1.0) if dono.standing else 0.0, 1.0 - exp(-6.0 * delta))
	if _antes == null or g.origin.distance_to((_antes as Transform3D).origin) > 0.8:
		solta()
	else:   # o corpo andou, virou ou pulou: o rabo queria ficar onde estava no mundo
		var m := g.affine_inverse() * (_antes as Transform3D)
		# andando, o sobe e desce, o giro e a ginga do quadril não são tranco: o rabo vai junto e balança no ritmo (_na_marcha)
		var agora: Vector3 = (chao.origin - (_raiz as Transform3D).origin) / delta
		var tranco := (g.basis.inverse() * ((_vel - agora) * delta) * 0.6 * _anda).limit_length(0.03)
		_vel = _vel.lerp(agora, 1.0 - exp(-7.0 * delta))
		var volta := Basis(Vector3.UP, -wrapf(chao.basis.get_euler().y - (_raiz as Transform3D).basis.get_euler().y, -PI, PI))
		for i in range(1, ult + 1):
			var d := ((m * _p[i] - _p[i]) * (0.75 if _giro0.is_empty() else 0.2)).limit_length(0.07) * (1.0 - _anda)
			d += tranco + (volta * _p[i] - _p[i]) * 0.5 * _anda
			_p[i] += d
			_ant[i] += d
	if not _folgas:
		_folgas = true
		_mede_folga()
	_antes = g
	_raiz = chao
	_sobra = minf(_sobra + delta, PASSO * 4.0)
	while _sobra >= PASSO:
		_sobra -= PASSO
		_t += PASSO
		_simula()
	_poe()


func _simula() -> void:
	_ve_assento()
	_parede = ENCOSTO if _onde == "cheio" else INF
	var era := _p.duplicate()
	var giro := Quaternion.IDENTITY
	if _onde == "cheio" and _tipo[6] != "toco":   # o bicho senta e o rabo vai para o lado da coxa, em vez de furar o encosto
		giro = Quaternion(Vector3.UP, 1.05)
	var alvo := _p[0]
	var estica: float = _anda * dono._corre * float(ESTICA.get(_tipo[6], 0.55)) * (1.0 if _giro0.is_empty() else 0.0)
	for i in ult:   # cada vértebra quer continuar a anterior, com a curva do bicho e o jeito dele mexer
		var j := _jeito(i).lerp(_na_marcha(i), _anda * 0.85) * (1.0 if i == 0 else minf(1.0, 5.0 / ult)) * (1.0 if _giro0.is_empty() else 0.25)   # rabo de muitas vértebras: cada uma vira menos
		giro = giro * Quaternion(Vector3.UP, j.x) * Quaternion(Vector3.RIGHT, j.y)
		var dir := _dir[i]
		if estica > 0.01:   # correndo: o rabo se alinha com o corpo, esticado para trás
			dir = dir.lerp(Vector3(dir.x * 0.3, clampf(dir.y, -0.25, 0.3), 1.0).normalized(), estica).normalized()
		if _onde == "vao" and _giro0.is_empty() and _p[i].z < COSTAS[1] + _r[i] * 0.6:   # sai reto pelo vão do encosto e só depois faz a curva dele
			dir = Vector3(-_p[i].x, (VAO[0] + VAO[1]) * 0.5 - _p[i].y, 0.12).normalized()
			giro = Quaternion.IDENTITY
		alvo = _p[i] + giro * dir * _comp[i]
		var k := lerpf(_tipo[3], _tipo[4], float(i) / ult)
		var v := (_p[i + 1] - _ant[i + 1]) * 0.5   # mais solto que isto (era 0.86) a corrente se realimenta e o rabo roda para sempre
		_ant[i + 1] = _p[i + 1]
		_p[i + 1] += v + (alvo - _p[i + 1]) * k + Vector3(0, -0.0022 * float(_tipo[5]), 0)
		_p[i + 1] = _p[i] + _dobra(giro * dir, (_p[i + 1] - _p[i]).normalized()) * _comp[i]
		giro = _arco(giro * dir, (_p[i + 1] - _p[i]).normalized()) * giro
	var pecas := _pecas()
	for i in range(2, ult + 1):   # a raiz nasce de dentro do quadril: só o resto precisa ficar de fora
		var antes := _p[i]
		var d := (_p[i] - _p[i - 1]).normalized()
		for n in 6:   # a anterior já está fora: virando para trás aos poucos, esta sempre acha saída
			_p[i] = _p[i - 1] + d * _comp[i - 1]
			var q := _fora(_p[i], _r[i], pecas)
			if q.distance_squared_to(_p[i]) < 0.000004:
				break
			d = ((q - _p[i - 1]).normalized() + Vector3(0, 0, 0.22 * n)).normalized()
		_ant[i] += (_p[i] - antes) * 0.85   # encostou: perde a pancada, não quica
	for i in range(1, ult + 1):   # quase parado: assenta em vez de tremer entre duas peças do corpo
		var d: Vector3 = _p[i] - era[i]
		_p[i] = era[i] + d * lerpf(0.5, 1.0, smoothstep(0.0, 0.012, d.length()))


## Cada junta de vértebra dobra pouco (uns 23°): a curva se espalha pelo rabo em vez de quebrar num lugar só.
func sentado() -> bool:
	return dono.sitting or not dono.standing


## Descobre o assento quando o boneco senta. Fora do salão todas as mesas têm cadeira de encosto aberto.
func _ve_assento() -> void:
	if not _preso.is_empty() and sentado() == (_giro0.size() > 0):
		var q: Array = _solto if sentado() else _preso
		_dir = q[0]
		_rest = q[1]
		_base = q[2]
		_giro0 = q[3]
	if not sentado():
		_onde = ""
		return
	if _onde != "":
		return
	_movel = "cadeira"
	var cena := dono.get_tree().current_scene
	if cena != null and "seats" in cena:
		for s in cena.seats:
			if s is Dictionary and s.has("movel") and (s.pos as Vector3).distance_to(dono.global_position) < 0.3:
				_movel = s.movel
				break
	_onde = Medidas.encosto(_movel)


func _dobra(quer: Vector3, foi: Vector3) -> Vector3:
	var a := quer.angle_to(foi)
	return foi if a < 0.4 or a > 3.1 else quer.slerp(foi, 0.4 / a).normalized()


## Pernas e braços como cápsulas: [ponta a, ponta b, raio, é perna].
func _pecas() -> Array:
	var o: Array = []
	for i in dono.leg_pivots.size():
		var l: Node3D = dono.leg_pivots[i]
		var j: Vector3 = l.transform * (dono.knee_pivots[i] as Node3D).position
		var pe: Vector3 = l.transform * ((dono.knee_pivots[i] as Node3D).transform * ((dono.knee_pivots[i] as Node3D).position))
		o.append([l.position, j, 0.04, true])
		o.append([j, pe, 0.036, true])
	if _anda < 0.4 and dono.arm_pivots.size() == 2 and dono.elbow_pivots.size() == 2:
		for i in 2:
			var b: Array = dono.braco_pontos(i)
			o.append([b[1], b[2], 0.03, false])
			o.append([b[2], b[3], 0.034, false])
	return o


func _fora(p: Vector3, r: float, pecas: Array) -> Vector3:
	p = _fora_tronco(p, r)
	for c in pecas:
		p = _fora_peca(p, r, c)
	if not _giro0.is_empty():   # entre as pernas e a capa
		p.x = clampf(p.x, -0.06, 0.06)
		if p.y > -0.22:
			p.z = minf(p.z, 0.16)
	if p.z < 0.04 and absf(p.x) < 0.4:   # nunca dá a volta para a frente do quadril
		p.z = 0.04
	if _onde != "" and _giro0.is_empty():
		var alto: float = VAO[0] - dono.body.position.y + dono.body_y   # topo da almofada
		if _onde == "vao" and p.z > COSTAS[0] and p.z < COSTAS[1] + r:   # dentro do encosto: só pelo vão
			var folga := maxf(0.0, (VAO[1] - VAO[0]) * 0.5 - r)
			var meio: float = (VAO[0] + VAO[1]) * 0.5
			p.x = clampf(p.x, -0.1, 0.1)
			p.y = clampf(p.y, meio - folga, meio + folga)
		elif p.z < (0.13 if _onde == "banco" else COSTAS[1]) and (absf(p.x) < 0.17 or _onde == "cheio"):
			p.y = maxf(p.y, alto + r)   # pousado na almofada
		if _movel == "poltrona" and p.y < 0.14 + r:   # entre os braços
			p.x = clampf(p.x, r - 0.2, 0.2 - r)
	if p.z > _parede - r:   # encosto da cadeira: rente a ele e saindo pelo lado do corpo
		p.z = maxf(_parede - r, 0.035)
		if p.y > -0.05 and p.y < 0.5:
			var m: Vector3 = dono.Silhueta.em(dono.species(), clampf(p.y, 0.0, 0.27))
			var fz: float = clampf(p.z / (m.z * dono._grosso.z + r), 0.0, 1.0)
			var ax: float = (m.x * dono._grosso.x + r * 0.8) * sqrt(1.0 - fz * fz)
			if absf(p.x) < ax:
				p.x = lerpf(p.x, ax, 0.6)
	var x: Transform3D = (dono.body as Node3D).transform   # chão (o rabo deita nele)
	var n := x * p
	if n.y < r:
		n.y = r
		p = x.affine_inverse() * n
	return p


## Tronco e cabeça vistos pelo rabo: uma parede nas costas que empurra para trás (e um pouco para o lado). Assim a ponta não
## fica presa na fresta do pescoço, com o tronco e a cabeça empurrando um contra o outro.
func _fora_tronco(p: Vector3, r: float) -> Vector3:
	var peito: Transform3D = (dono.chest as Node3D).transform
	var q := peito.affine_inverse() * p + Vector3(0, dono.PEITO_Y * dono._grosso.y, 0)
	var y: float = q.y / dono._grosso.y
	if y > -0.07 and y < 0.4:
		var m: Vector3 = dono.Silhueta.em(dono.species(), clampf(y, 0.0, 0.27))
		var cap := sqrt(maxf(0.0, 1.0 - pow(minf(y, 0.0) / 0.07, 2)))   # embaixo o quadril arredonda
		q = _sai(q, Vector3(0, q.y, 0), Vector3((m.x * dono._grosso.x + r) * cap, 1, ((m.y if q.z < 0.0 else m.z) * dono._grosso.z + r) * cap))
		p = peito * (q - Vector3(0, dono.PEITO_Y * dono._grosso.y, 0))
	return _sai(p, (dono.head as Node3D).position + Vector3(0, 0.21, 0), Vector3(0.175, 0.165, 0.17) + Vector3.ONE * r)


## Tira p de dentro da elipse (centro c, raios e), andando para trás e um pouco para o lado em que já está.
func _sai(p: Vector3, c: Vector3, e: Vector3) -> Vector3:
	if e.x < 0.001:
		return p
	var d := (p - c) / e
	if d.length_squared() >= 1.0:
		return p
	var n := Vector3(clampf(d.x, -1, 1) * 0.5, 0, maxf(d.z, 0.45)).normalized()
	var v := n / e
	var qa := v.length_squared()
	var qb := d.dot(v)
	return p + n * ((-qb + sqrt(maxf(0.0, qb * qb - qa * (d.length_squared() - 1.0)))) / qa)


func _fora_peca(p: Vector3, r: float, c: Array) -> Vector3:
	var q := Geometry3D.get_closest_point_to_segment(p, c[0], c[1])
	var d := p - q
	var m: float = r + float(c[2])
	if d.length() >= m:
		return p
	d.z = maxf(d.z, 0.02)   # sai sempre para trás, nunca pelo meio das pernas
	return q + (d.normalized() if d.length() > 0.001 else Vector3.BACK) * m


func _arco(a: Vector3, b: Vector3) -> Quaternion:
	return Quaternion(a, b) if a.dot(b) > -0.9999 else Quaternion(Vector3.UP, PI)


func _poe() -> void:
	var giro := Quaternion.IDENTITY
	for i in ult + 1:
		if i < ult:
			giro = _arco(giro * _dir[i], (_p[i + 1] - _p[i]).normalized()) * giro
		ossos.set_bone_pose_position(_id[i], _p[i])
		ossos.set_bone_pose_rotation(_id[i], giro * _rest[i])


## Para os testes: quanto a pior vértebra entrou no tronco ou nas pernas (m).
var onde := ""
func dentro() -> float:
	var pior := 0.0
	var pecas := _pecas()
	for i in range(2, ult + 1):
		for k in pecas.size() + 1:
			var q: Vector3 = _fora_tronco(_p[i], _r[i] * 0.8) if k == 0 else _fora_peca(_p[i], _r[i] * 0.8, pecas[k - 1])
			if _p[i].distance_to(q) > pior:
				pior = _p[i].distance_to(q)
				onde = "v%d/%d peca %d" % [i, ult, k]
	return pior
