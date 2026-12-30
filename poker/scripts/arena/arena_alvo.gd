## Onde o tiro pega em cada boneco: só cinco cilindros (cabeça, tronco, pernas e um em cada braço), do mesmo tamanho para todos os bichos. É só conta: não cria corpo de física, e só olha quem está perto da linha do tiro.
extends RefCounted

const PERTO := 1.15          # triagem: quem está mais longe que isso da linha do tiro nem entra na conta
const FOLGA := 0.012         # o contorno preto também é boneco
const CABECA := 0.2          # raios nas medidas do boneco (sem a escala)
const TRONCO := 0.145
const BRACO := 0.052         # um por braço, do ombro à mão
const PERNAS := 0.115        # um cilindro só para as duas
const MEIO_CABECA := 0.17    # do pescoço ao meio da cabeça


## Cinco cilindros de ponta redonda: [ponta, outra ponta, raio, é cabeça] no mundo. Seguem os ossos (agachar, inclinar, derrapar).
static func capsulas(toon: Node3D) -> Array:
	var esq: Skeleton3D = toon.esq
	var e: float = toon.body.global_basis.get_scale().y
	var cab: Transform3D = (toon.head_fx as Node3D).global_transform
	var sobe := cab.basis.y.normalized()
	var meio := cab.origin + sobe * MEIO_CABECA * e
	var b: Transform3D = toon.body.global_transform
	var quadril := b.origin
	var pe := b * Vector3(0, -0.26, 0)
	if esq != null:
		var g := esq.global_transform
		quadril = g * esq.get_bone_global_pose(esq.find_bone("quadril")).origin
		pe = g * ((esq.get_bone_global_pose(esq.find_bone("pe_E")).origin + esq.get_bone_global_pose(esq.find_bone("pe_D")).origin) * 0.5)
	var saida := [[meio, meio + sobe * 0.03 * e, CABECA * e + FOLGA, true],
		[quadril.lerp(cab.origin, 0.3), quadril.lerp(cab.origin, 0.62), TRONCO * e + FOLGA, false],
		[quadril, pe.lerp(quadril, 0.12), PERNAS * e + FOLGA, false]]
	if esq != null:
		var g := esq.global_transform
		for lado in ["E", "D"]:
			var om := g * esq.get_bone_global_pose(esq.find_bone("braco_" + lado)).origin
			var mao := g * esq.get_bone_global_pose(esq.find_bone("mao_" + lado)).origin
			saida.append([om, mao + (mao - om).normalized() * 0.04 * e, BRACO * e + FOLGA, false])
	if toon.has_meta("recuo"):   # deitado, quem hospeda desenha o próprio corpo mais para trás; o alvo fica onde os outros veem
		var r: Vector3 = toon.get_meta("recuo")
		for c in saida:
			c[0] -= r
			c[1] -= r
	return saida


## A linha passa perto o bastante para valer a conta?
static func perto(de: Vector3, ate: Vector3, pe: Vector3) -> bool:
	var c := pe + Vector3(0, 0.7, 0)
	return Geometry3D.get_closest_point_to_segment(c, de, ate).distance_squared_to(c) < PERTO * PERTO


## Primeiro ponto em que a linha entra no boneco: [distância, ponto, é cabeça], ou [] se passou no vão.
static func bate(caps: Array, de: Vector3, ate: Vector3, engorda := 0.0) -> Array:
	var d := (ate - de).normalized()
	var melhor := []
	for c in caps:
		var r: float = c[2] + engorda
		var q := Geometry3D.get_closest_points_between_segments(de, ate, c[0], c[1])
		var l2 := q[0].distance_squared_to(q[1])
		if l2 > r * r:
			continue
		var t := maxf(0.0, (q[0] - de).dot(d) - sqrt(r * r - l2))
		if melhor.is_empty() or t < float(melhor[0]):
			melhor = [t, de + d * t, c[3]]
	return melhor
