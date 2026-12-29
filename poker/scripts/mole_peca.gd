## Peça de roupa um pouco mole (capuz caído): dois ossos, um preso no corpo e um que atrasa, balança uma vez e assenta.
extends Skeleton3D

const PASSO := 1.0 / 120.0
var _descanso := Vector3.ZERO
var _q := Vector3.INF      # onde a ponta está, no mundo
var _v := Vector3.ZERO
var _sobra := 0.0
var _presos: Array = []    # enfeites que andam junto: [nó, posição parada, quanto acompanha]


func monta(ponta: Vector3) -> void:
	_descanso = ponta
	add_bone("fixo")
	add_bone("ponta")
	set_bone_rest(1, Transform3D(Basis.IDENTITY, ponta))
	set_bone_pose_position(1, ponta)


func prende(n: Node3D, w: float) -> void:
	_presos.append([n, n.position, w])


func passo(delta: float) -> void:
	var g := (get_parent() as Node3D).global_transform
	var alvo := g * _descanso
	if _q == Vector3.INF or _q.distance_to(alvo) > 0.6:
		_q = alvo
		_v = Vector3.ZERO
	_sobra = minf(_sobra + delta, 0.05)
	while _sobra >= PASSO:
		_sobra -= PASSO
		_v += ((alvo - _q) * 210.0 - _v * 15.0) * PASSO
		_q += _v * PASSO
	var d := g.affine_inverse() * _q - _descanso
	d = d.limit_length(0.05)
	d.z = maxf(d.z, -0.006)   # nunca entra nas costas
	d.y = clampf(d.y, -0.03, 0.045)
	set_bone_pose_position(1, _descanso + d)
	for p in _presos:
		if is_instance_valid(p[0]):
			(p[0] as Node3D).position = (p[1] as Vector3) + d * float(p[2])
