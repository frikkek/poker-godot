## Corpo mole: o boneco vira um monte de pontos soltos ligados por ossos (quadril, peito, cabeça, cotovelos, mãos, joelhos
## e pés). Cada um cai, bate no chão, nas paredes e nos móveis e arrasta os outros; o toon.gd põe o corpo onde eles estão.
extends RefCounted

enum {QUADRIL, PEITO, CABECA, OMB_E, OMB_D, COT_E, COT_D, MAO_E, MAO_D, COXA_E, COXA_D, JOE_E, JOE_D, PE_E, PE_D}
const RAIO := [0.13, 0.13, 0.2, 0.06, 0.06, 0.045, 0.045, 0.05, 0.05, 0.08, 0.08, 0.055, 0.055, 0.06, 0.06]
const PESO := [1.0, 1.0, 1.1, 1.0, 1.0, 3.0, 3.0, 4.0, 4.0, 1.0, 1.0, 2.0, 2.0, 2.6, 2.6]   # inverso da massa
const GRAV := 9.8
const PASSO := 1.0 / 120.0

var p: PackedVector3Array = []
var a: PackedVector3Array = []       # onde estava no passo anterior
var elos: Array = []                 # [i, j, distância, firmeza]
var longe: Array = []                # [i, j, distância mínima]: a cabeça e as juntas não dobram para dentro do corpo
var escala := 1.0
var chao := 0.0
var limite := Callable()             # func(ponto, raio) -> ponto: paredes e mesas de quem não tem colisão na cena
var quieto := 0.0                    # há quanto tempo está parado
var _sobra := 0.0
var _toca: Array = []                # normal do que cada ponto está tocando (para o atrito)
var bateu := 0.0                     # pancada mais forte deste quadro (para o som)


## onde = ponto do mundo que levou o golpe: quem está perto dele leva quase tudo e puxa o resto (tiro na cabeça vira de
## costas, na perna dá rasteira). Sem ponto, o golpe pega mais em cima e o giro é sorteado.
func comeca(pontos: PackedVector3Array, esc: float, vel: Vector3, piso: float, onde := Vector3.INF) -> void:
	p = pontos.duplicate()
	escala = esc
	chao = piso
	_toca.resize(p.size())
	for i in p.size():
		p[i].y = maxf(p[i].y, chao + RAIO[i] * escala)
	# o golpe pega mais em cima do que nas pernas, com um giro sorteado: cada queda sai diferente
	var giro := Vector3(randf_range(-3, 3), randf_range(-4, 4), randf_range(-3, 3)) + Vector3.UP.cross(vel) * 0.9
	var golpe := _golpe(vel, onde)
	a.resize(p.size())
	for i in p.size():
		var alto := clampf((p[i].y - p[QUADRIL].y) / (0.5 * escala), -1.0, 1.0)
		var v := vel * (0.75 + alto * 0.35) + giro.cross(p[i] - p[QUADRIL]) + Vector3(randf_range(-0.4, 0.4), randf_range(-0.2, 0.5), randf_range(-0.4, 0.4))
		if onde.is_finite():
			v = golpe[i] + Vector3(randf_range(-0.15, 0.15), 0, randf_range(-0.15, 0.15))
		a[i] = p[i] - v * PASSO
	elos.clear()
	var tronco := [QUADRIL, PEITO, OMB_E, OMB_D, COXA_E, COXA_D]
	for i in tronco.size():
		for j in range(i + 1, tronco.size()):
			var cima: bool = tronco[i] in [PEITO, OMB_E, OMB_D]
			var cima2: bool = tronco[j] in [PEITO, OMB_E, OMB_D]
			_elo(tronco[i], tronco[j], 1.0 if cima == cima2 else 0.35)   # a cintura cede
	_elo(QUADRIL, PEITO, 1.0)
	_elo(PEITO, CABECA, 1.0)
	for k in 2:
		_elo(OMB_E + k, COT_E + k, 1.0)
		_elo(COT_E + k, MAO_E + k, 1.0)
		_elo(COXA_E + k, JOE_E + k, 1.0)
		_elo(JOE_E + k, PE_E + k, 1.0)
	var e := escala
	longe = [[CABECA, QUADRIL, 0.44 * e], [CABECA, OMB_E, 0.2 * e], [CABECA, OMB_D, 0.2 * e], [CABECA, MAO_E, 0.22 * e], [CABECA, MAO_D, 0.22 * e], [CABECA, COT_E, 0.21 * e], [CABECA, COT_D, 0.21 * e],
		[JOE_E, JOE_D, 0.1 * e], [PE_E, PE_D, 0.1 * e], [PE_E, COXA_E, 0.15 * e], [PE_D, COXA_D, 0.15 * e], [MAO_E, PEITO, 0.17 * e], [MAO_D, PEITO, 0.17 * e], [MAO_E, QUADRIL, 0.17 * e], [MAO_D, QUADRIL, 0.17 * e],
		[COT_E, PEITO, 0.15 * e], [COT_D, PEITO, 0.15 * e], [JOE_E, PEITO, 0.24 * e], [JOE_D, PEITO, 0.24 * e], [PE_E, CABECA, 0.27 * e], [PE_D, CABECA, 0.27 * e], [JOE_E, CABECA, 0.26 * e], [JOE_D, CABECA, 0.26 * e]]


## Velocidade que cada ponto ganha: o empurrão total é o mesmo, concentrado perto de onde bateu. Longe do ponto quase nada
## acontece na hora; são os ossos que levam o resto do corpo junto e fazem ele rodar do jeito certo.
func _golpe(vel: Vector3, onde: Vector3) -> PackedVector3Array:
	var out := PackedVector3Array()
	var soma := 0.0
	var massa := 0.0
	var peso: Array = []
	for i in p.size():
		var w := exp(-pow(p[i].distance_to(onde) / (0.2 * escala), 2.0)) + 0.06 if onde.is_finite() else 1.0
		var m: float = 1.0 / float(PESO[i])
		peso.append(w)
		soma += w * m
		massa += m
	for i in p.size():
		out.append((vel * float(peso[i]) * minf(massa / maxf(soma, 0.01), 7.0)).limit_length(11.0))
	return out


func _elo(i: int, j: int, f: float) -> void:
	elos.append([i, j, maxf(p[i].distance_to(p[j]), 0.01), f])


## Empurrão no meio da queda (outro tiro, alguém chutando).
func empurra(vel: Vector3, onde := Vector3.INF) -> void:
	var golpe := _golpe(vel, onde)
	for i in p.size():
		a[i] -= golpe[i] * PASSO
	quieto = 0.0


func anda(delta: float, mundo: World3D, fora: Array[RID]) -> void:
	bateu = 0.0
	_sobra = minf(_sobra + delta, PASSO * 6.0)
	var antes := p.duplicate()
	while _sobra >= PASSO:
		_sobra -= PASSO
		for i in p.size():
			var v := (p[i] - a[i]) * 0.9985
			if _toca[i] != null:   # atrito: escorrega pouco
				var n: Vector3 = _toca[i]
				var normal := n * v.dot(n)
				v = normal * 0.7 + (v - normal) * 0.9
				_toca[i] = null
			a[i] = p[i]
			p[i] += v.limit_length(12.0 * PASSO) + Vector3(0, -GRAV * PASSO * PASSO, 0)
		for _k in 7:
			for e in elos:
				var d := p[e[1]] - p[e[0]]
				var l := maxf(d.length(), 0.0001)
				var wa: float = PESO[e[0]]
				var wb: float = PESO[e[1]]
				d *= (l - float(e[2])) / l / (wa + wb) * float(e[3])
				p[e[0]] += d * wa
				p[e[1]] -= d * wb
			for e in longe:
				var d := p[e[1]] - p[e[0]]
				var l := maxf(d.length(), 0.0001)
				if l < float(e[2]):
					var wa: float = PESO[e[0]]
					var wb: float = PESO[e[1]]
					d *= (l - float(e[2])) / l / (wa + wb) * 0.5
					p[e[0]] += d * wa
					p[e[1]] -= d * wb
			for i in p.size():
				_piso(i)
	if mundo != null and mundo.direct_space_state != null:
		_batidas(mundo.direct_space_state, antes, fora)
	var anda_ := 0.0
	for i in p.size():
		anda_ = maxf(anda_, (p[i] - antes[i]).length())
	quieto = quieto + delta if anda_ < 0.25 * maxf(delta, 0.001) else 0.0


func _piso(i: int) -> void:
	var r: float = RAIO[i] * escala
	if p[i].y < chao + r:
		if (a[i].y - p[i].y) / PASSO > bateu:
			bateu = (a[i].y - p[i].y) / PASSO
		p[i].y = chao + r
		_toca[i] = Vector3.UP
	if limite.is_valid():
		var q: Vector3 = limite.call(p[i], r)
		if q != p[i]:
			_toca[i] = (q - p[i]).normalized()
			p[i] = q


## Móveis e paredes da cena: raio do ponto antigo ao novo (não atravessa) e do quadril até cada ponta.
func _batidas(esp: PhysicsDirectSpaceState3D, antes: PackedVector3Array, fora: Array[RID]) -> void:
	var rq := PhysicsRayQueryParameters3D.new()
	rq.collision_mask = 1
	rq.exclude = fora
	for i in p.size():
		var r: float = RAIO[i] * escala
		var d := p[i] - antes[i]
		if d.length() < 0.0005:
			d = Vector3.DOWN * 0.001
		rq.from = antes[i]
		rq.to = p[i] + d.normalized() * r
		var h := esp.intersect_ray(rq)
		if h.is_empty() and i != QUADRIL:
			rq.from = p[QUADRIL]
			rq.to = p[i]
			h = esp.intersect_ray(rq)
		if h.is_empty() or (h.normal as Vector3) == Vector3.ZERO:
			continue
		var n: Vector3 = h.normal
		var v := (p[i] - a[i]) / PASSO
		bateu = maxf(bateu, -v.dot(n))
		p[i] = (h.position as Vector3) + n * r
		var vn := n * v.dot(n)
		a[i] = p[i] - ((v - vn) * 0.8 - vn * 0.25) * PASSO   # quica um tiquinho
		_toca[i] = n


func corpo_base() -> Basis:
	var cima := (p[PEITO] - p[QUADRIL]).normalized()
	var x := (p[OMB_D] - p[OMB_E]) + (p[COXA_D] - p[COXA_E])
	x = (x - cima * x.dot(cima)).normalized()
	if not x.is_normalized() or not cima.is_normalized():
		return Basis.IDENTITY
	return Basis(x, cima, x.cross(cima))
