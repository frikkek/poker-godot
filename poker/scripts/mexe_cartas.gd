## Mãos nas cartas, só o que o jogo pede: abre o leque ao receber, joga e compra. No resto do tempo, segura quieto.
## O jogo chama passo() a cada quadro e põe cada carta em pe * carta(k). Pé: y = para cima das cartas, z = lado do rosto.
extends RefCounted

const DUR := {"abre": 0.95, "joga": 0.6, "recebe": 0.85}
var t: Node3D
var gesto := ""
var u := 0.0
var n := 0
var raio := 0.17      # distância do pé ao meio da carta quando o leque gira
var meio := 0.06      # altura do meio da carta reta
var alto := 0.135     # altura da carta
var largo := 0.16     # ângulo entre duas cartas (aberto)
var grosso := 0.0012
var _abre := 0.0
var _k := 0
var _sobe := 0.0
var _lento := 1.0
var _ang := 0.0


func _init(boneco: Node3D) -> void:
	t = boneco
	var id := str(boneco.look.get("id", ""))
	_lento = 1.7 if id == "preguica" else 0.85 + float(absi(hash(id)) % 40) / 100.0


func faz(o: String) -> void:
	gesto = o
	u = 0.0
	_sobe = 0.0
	if n > 0:
		_k = randi() % n


func solta() -> void:
	if gesto != "" and t._agarra[1] != null and not t._pousada[1]:
		t.hold[1] = null
		t._agarra[1] = null
	gesto = ""
	_sobe = 0.0


static func _vai(p: float, a: float, b: float) -> float:
	return smoothstep(a, b, p)


## base = onde o leque descansa. Devolve o pé do leque agora.
func passo(delta: float, base: Transform3D, quantas: int) -> Transform3D:
	if quantas != n:
		var antes := n
		n = quantas
		if n > 0:
			faz("abre" if antes == 0 else ("recebe" if n > antes else "joga"))
			if antes == 0:
				_abre = 0.0
	if n == 0:
		solta()
		return base
	var alvo_ang := minf(largo, 1.5 / maxf(n, 1.0))
	_ang = lerpf(_ang, alvo_ang, clampf(delta * 8.0, 0.0, 1.0)) if _ang > 0.0 else alvo_ang
	if t.gesture != "" or t.emote != "" or t._busy or t.mole != null or t.carry != null:   # a mão direita está ocupada: fica só segurando
		solta()
		_abre = lerpf(_abre, 1.0, clampf(delta * 6.0, 0.0, 1.0))
		return base
	if gesto == "":
		_abre = lerpf(_abre, 1.0, clampf(delta * 6.0, 0.0, 1.0))
		return base
	u += delta / (float(DUR[gesto]) * (_lento if not gesto in ["joga", "recebe"] else 1.0))
	if u >= 1.0:
		solta()
		return base
	var pe := base
	var p := u
	var fim := _ang * (n - 1) * 0.5
	match gesto:
		"abre":   # polegar na frente, o dedo da outra mão varre a borda de cima e as cartas seguem
			var v := _vai(p, 0.25, 0.75)
			_abre = v
			pe.basis = pe.basis * Basis(Vector3.BACK, 0.25 * (1.0 - v))
			if p > 0.02 and p < 0.86:
				_pinca(pe, lerpf(-fim, fim, v) + 0.12, 0.012, "aponta")
		"joga":
			_abre = 1.0
			var f := _vai(p, 0.15, 0.55)
			var solto := base.origin - base.basis.z.slide(Vector3.UP).normalized() * 0.26 - Vector3.UP * 0.02 + base.basis.x * 0.08
			if p < 0.3:
				_pinca(pe, _angulo(mini(_k, n - 1)), 0.03, "fino")
			else:
				_mao(base.origin.lerp(solto, f), -base.basis.z.slide(Vector3.UP), Vector3.DOWN, "aberta" if p > 0.5 else "fino")
		"recebe":
			_abre = 1.0
			_k = n - 1
			_sobe = 0.09 * (1.0 - _vai(p, 0.55, 0.85))
			if p < 0.4:
				_mao(base.origin - base.basis.z.slide(Vector3.UP).normalized() * 0.24 + base.basis.x * 0.09 - Vector3.UP * 0.05, -base.basis.z.slide(Vector3.UP), Vector3.DOWN, "fino")
			elif p < 0.9:
				_pinca(pe, _angulo(_k), _sobe, "fino")
	return pe


func _angulo(k: int) -> float:
	return (k - (n - 1) / 2.0) * _ang * _abre


## Meio da carta k dentro do pé do leque (y para cima, z para o rosto do dono).
func carta(k: int) -> Transform3D:
	var a := _angulo(k)
	var sobe := _sobe if k == _k else 0.0
	var b := Basis(Vector3.BACK, -a)
	var c := Vector3(sin(a) * raio, cos(a) * raio + meio - raio, k * grosso)
	return Transform3D(b, c + b.y * sobe)


## Mão direita pega a borda de cima da carta neste ângulo: dedos atrás, polegar na frente.
func _pinca(pe: Transform3D, a: float, sobe: float, pose: String) -> void:
	var y := Vector3(sin(a), cos(a), 0)
	var ponta := y * (raio + alto * 0.5 + sobe) + Vector3(0, meio - raio, 0)
	var d := (Vector3(-0.86, 0.3, -0.12)).normalized()   # entra pela direita, por baixo da ponta: não tapa as cartas
	_mao(pe * (ponta - d * 0.05 + Vector3(0.018, -0.014, -0.008)), pe.basis * d, pe.basis.z, pose)


func _mao(ponto: Vector3, dedos: Vector3, palma: Vector3, pose: String) -> void:
	t._pousada[1] = false
	t.agarra(1, ponto, dedos, palma, pose)
