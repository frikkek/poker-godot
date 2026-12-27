## Embaralhar de verdade entre as rodadas: corta em dois montes, as pontas caem intercaladas (cascata), faz a ponte,
## deixa cair e acerta a beirada. Só visual; o baralho de verdade é embaralhado pelas regras, no host.
extends Node3D

const Carta3D := preload("res://scripts/carta3d.gd")
const N := 9              # cartas de cada monte
const DUR := 3.0
var t: Node3D
var pronto := Callable()  # chamada em cada estalo, para o som
var vale := Callable()    # some se a rodada nova já começou
var destino := Vector3.ZERO
var _u := 0.0
var _cartas: Array = []
var _tam := Vector2.ONE
var _som := 0


## lugar = Transform do assento; frente = distância até as cartas; tam = tamanho da carta.
static func faz(pai: Node3D, boneco: Node3D, em: Transform3D, tam: Vector2, verso: Texture2D, fim: Vector3) -> Node3D:
	var e := new()
	e.t = boneco
	e._tam = tam
	e.destino = fim
	pai.add_child(e)
	e.global_transform = em
	for k in N * 2:
		var c: Node3D = Carta3D.nova(tam, verso, verso, Color(0.96, 0.94, 0.9))
		e.add_child(c)
		e._cartas.append(c)
	e._process(0.0)
	return e


func _process(delta: float) -> void:
	_u += delta / DUR
	if not is_instance_valid(t) or _u >= 1.0 or (vale.is_valid() and not vale.call()):
		_solta()
		queue_free()
		return
	var p := _u
	var corta := smoothstep(0.04, 0.16, p)
	var ponte := smoothstep(0.52, 0.6, p)
	var junta := smoothstep(0.7, 0.8, p)
	var sai := smoothstep(0.88, 1.0, p)
	var alto := Vector3(0, 0.05, 0)
	for k in N * 2:
		var lado := -1.0 if k % 2 == 0 else 1.0     # as cartas caem uma de cada lado
		var i := k / 2
		var c: Node3D = _cartas[k]
		# no monte: levantado do lado de fora, com a ponta de dentro solta
		var abre := lado * (_tam.y * 0.5 + 0.018) * corta
		var pm := alto * corta + Vector3(abre, 0.004 + i * 0.0022 + (0.0 if corta > 0.0 else k * 0.001), 0)
		var rm := -lado * 0.42 * corta
		# caída: entra embaixo da outra metade
		var h := 0.2 + 0.3 * float(k) / (N * 2)
		var cai := smoothstep(h, h + 0.045, p)
		var pc := Vector3(lado * _tam.y * 0.34, 0.003 + k * 0.0014, 0)
		var pos := pm.lerp(pc, cai)
		var rot := lerpf(rm, 0.0, cai)
		# ponte: o conjunto arqueia para cima e desaba carta por carta
		var desaba := smoothstep(0.6 + 0.08 * float(k) / (N * 2), 0.65 + 0.08 * float(k) / (N * 2), p)
		var arco := ponte * (1.0 - desaba)
		pos.y += arco * 0.045
		rot += -lado * 0.5 * arco
		pos.x = lerpf(pos.x, 0.0, junta)
		var gira := PI / 2 * (1.0 - sai)
		c.transform = Transform3D(Basis(Vector3.BACK, rot) * Basis(Vector3.UP, gira) * Basis(Vector3.RIGHT, -PI / 2), pos)
		if sai > 0.0:
			var alvo := to_local(destino) + Vector3(0, k * 0.0014, 0)
			c.position = pos.lerp(alvo, sai) + Vector3(0, sin(sai * PI) * 0.03, 0)
		if cai > 0.5 and _som <= k:
			_som = k + 1
			if k % 3 == 0 and pronto.is_valid():
				pronto.call()
	if p < 0.88:   # cada mão no seu monte: palma por fora, dedos por cima da ponta
		for m in 2:
			var s := -1.0 if m == 0 else 1.0
			var x := lerpf(_tam.y * 0.5 + 0.03, _tam.y + 0.028, corta)
			x = lerpf(x, _tam.y * 0.84, smoothstep(0.45, 0.55, p))
			x = lerpf(x, _tam.y * 0.5 + 0.02, junta)
			var y := 0.03 + 0.055 * corta * (1.0 - smoothstep(0.4, 0.52, p)) + 0.03 * ponte * (1.0 - smoothstep(0.66, 0.7, p))
			if p > 0.8:   # dá uns tapinhas para alinhar
				x += absf(sin((p - 0.8) * 60.0)) * 0.012
			t._pousada[m] = false
			t.agarra(m, global_transform * Vector3(s * x, y, 0.02), global_basis * Vector3(-s * 0.45, -0.12, -1), global_basis * Vector3(-s, -0.35, 0), "segura" if p < 0.8 else "aberta")
	else:
		_solta()


func _solta() -> void:
	if not is_instance_valid(t):
		return
	for m in 2:
		if t._agarra[m] != null and not t._pousada[m]:
			t.hold[m] = null
			t._agarra[m] = null
