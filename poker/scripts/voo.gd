## Voo de cartas e peças: arco de verdade (sobe e cai com a gravidade), gira no caminho, encosta e escorrega
## um tiquinho até parar. Usado no poker, na Cartada e no dominó.
extends RefCounted


## Leva "no" até "alvo" (transform local). altura = topo do arco; giro = voltas no ar (rad); pouso = chamado ao encostar.
static func arremessa(no: Node3D, alvo: Transform3D, dur := 0.42, altura := 0.12, giro := 0.0, atraso := 0.0, pouso := Callable()) -> Tween:
	var de := no.transform
	var plano := Vector3(alvo.origin.x - de.origin.x, 0, alvo.origin.z - de.origin.z)
	var resvala := plano.limit_length(0.035)      # encosta um pouco antes e desliza até o lugar
	var toque := alvo.origin - resvala
	var qa := de.basis.get_rotation_quaternion()
	var qb := alvo.basis.get_rotation_quaternion()
	var ea := de.basis.get_scale()
	var eb := alvo.basis.get_scale()
	var tw := no.create_tween()
	if atraso > 0.0:
		tw.tween_interval(atraso)
	tw.tween_method(func(f: float):
		var p := de.origin.lerp(toque, f)
		p.y += 4.0 * altura * f * (1.0 - f)
		var q := qa.slerp(qb, smoothstep(0.0, 0.92, f))
		no.transform = Transform3D(Basis(Vector3.UP, giro * (1.0 - f) * f * 2.0) * Basis(q).scaled_local(ea.lerp(eb, f)), p), 0.0, 1.0, dur)
	if pouso.is_valid():
		tw.tween_callback(pouso)
	tw.tween_method(func(f: float): no.transform = Transform3D(alvo.basis, toque + resvala * f), 0.0, 1.0, 0.16).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	return tw
