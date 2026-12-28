## Uma porta de verdade: cada folha gira na dobradiça com peso, só anda se um corpo encosta nela, continua no embalo
## e a mola a devolve devagar até o trinco pegar. A do faroeste não tem trinco: passa do meio e balança até parar.
## Roda igual em cada computador, a partir de onde cada um está: nada vai pela rede.
extends RefCounted

const CORPO := 0.31          # raio de quem está só perto
const BRACO := 0.78          # indo de frente para o vão: empurra com o braço esticado, a porta abre antes do rosto
const LIMITE := 1.72
const PORTA := {"mola": 2.7, "freio": 2.1}
const SALOON := {"mola": 30.0, "freio": 1.7}

var g: Node3D
var folhas: Array = []       # {no, s (lado da dobradiça), x (dobradiça), c (comprimento), a (ângulo), v}
var sons: Array = []         # o que tocar neste quadro: [nome, volume]
var _saloon := false
var _rangeu := 0.0
var _larg := 1.0
var _onde: Array = []        # onde cada um estava no quadro passado
var _alcance: Array = []     # o alcance de cada um agora


func setup(raiz: Node3D, pecas: Array, tipo: String, largura: float) -> void:
	g = raiz
	_saloon = tipo == "saloon"
	_larg = largura
	for f in pecas:
		var s: float = f[1]
		folhas.append({"no": f[0], "s": s, "x": f[0].position.x, "c": largura - 0.04 if pecas.size() == 1 else largura / 2.0 - 0.03, "a": 0.0, "v": 0.0})


func abertura() -> float:   # a folha mais aberta, com sinal
	var m := 0.0
	for f in folhas:
		if absf(f.a) > absf(m):
			m = f.a
	return m


func fecha() -> void:
	for f in folhas:
		f.a = 0.0
		f.v = 0.0
		f.no.rotation.y = 0.0


func passo(gente: Array, delta: float) -> void:
	sons.clear()
	_rangeu -= delta
	var perto: Array = []
	var parada := true
	if _onde.size() != gente.size():
		_onde = gente.map(func(q): return g.to_local(q))
		_alcance.resize(gente.size())
		_alcance.fill(CORPO)
	for i in gente.size():
		var l: Vector3 = g.to_local(gente[i])
		var v: Vector3 = (l - _onde[i]) / maxf(delta, 0.001)
		_onde[i] = l
		if absf(l.x) > 2.2 or absf(l.z) > 1.6 or absf(l.y) > 1.2:
			_alcance[i] = CORPO
			continue
		var indo := -v.z * signf(l.z)   # velocidade contra a porta
		var entra := indo > 0.35 and indo > absf(v.x) and absf(l.x + v.x * absf(l.z) / maxf(indo, 0.1)) < _larg / 2.0
		_alcance[i] = move_toward(_alcance[i], BRACO if entra else CORPO, delta * (5.0 if entra else 1.6))
		perto.append([l, _alcance[i]])
	for f in folhas:
		if f.a != 0.0 or f.v != 0.0:
			parada = false
	if parada and perto.is_empty():
		return
	var t := minf(delta, 0.05)
	var n := ceili(t / 0.012)
	for k in n:
		for f in folhas:
			_gira(f, perto, t / n)
	for f in folhas:
		f.no.rotation.y = f.a * f.s


func _gira(f: Dictionary, perto: Array, t: float) -> void:
	var m := SALOON if _saloon else PORTA
	var antes: float = f.a
	var fechada: bool = f.a == 0.0 and f.v == 0.0
	if not fechada:
		f.v += (-f.a * m.mola - signf(f.a) * (0.0 if _saloon else 0.5) - f.v * m.freio) * t
		f.a += f.v * t
	var tocou := false
	for quem in perto:
		var l: Vector3 = quem[0]
		var raio: float = quem[1]
		var u: float = (l.x - f.x) * f.s   # no espaço da folha: fechada, ela vai de (0, 0) a (c, 0); aberta (+), gira para -z
		var d := Vector2(u, l.z).length()
		if d >= f.c + raio or d < 0.08:
			continue
		var fi := atan2(-l.z, u)
		var folga := 0.0             # ângulo que o corpo ocupa visto da dobradiça
		if d * d <= f.c * f.c + raio * raio:
			folga = asin(minf(1.0, raio / d))
		else:
			folga = acos(clampf((d * d + f.c * f.c - raio * raio) / (2.0 * d * f.c), -1.0, 1.0))
		var dif: float = antes - fi
		if absf(dif) >= folga and absf(f.a - fi) >= folga:
			continue
		var novo := fi + folga * (1.0 if dif >= 0.0 else -1.0)   # a folha sai para o lado em que já estava
		if absf(novo) > LIMITE:
			if signf(novo) != signf(f.a) and f.a != 0.0:
				continue
			novo = LIMITE * signf(novo)
		tocou = true
		if fechada and absf(novo) < 0.035:
			continue                 # só roçou: o trinco segura
		var v := clampf((novo - f.a) / t, -7.0, 7.0)
		f.a = novo
		if absf(v) > absf(f.v) or v * f.v < 0.0:   # leva o embalo de quem empurrou
			f.v = lerpf(f.v, v * 0.85, minf(1.0, t * 22.0))
	if absf(f.a) > LIMITE:
		if absf(f.v) > 2.4:
			_toca("porta_bate", linear_to_db(clampf(absf(f.v) / 7.0, 0.25, 1.0)) - 4.0)
		f.a = LIMITE * signf(f.a)
		f.v *= -0.22
	if fechada and f.a != 0.0 and _quietas(f):
		_toca("porta_mola" if _saloon else "porta", clampf(-9.0 + absf(f.v) * 1.2, -9.0, -3.0))
	if _saloon:
		if not tocou and absf(f.a) < 0.006 and absf(f.v) < 0.03:
			f.a = 0.0
			f.v = 0.0
		return
	if not fechada and not tocou and (antes * f.a <= 0.0 or absf(f.a) < 0.012):   # chegou no batente: o trinco pega
		if _quietas(f):          # a última folha que chega é a que faz o trinco
			_toca("porta_fecha", clampf(-10.0 + absf(f.v) * 3.0, -10.0, -4.0))
		f.a = 0.0
		f.v = 0.0
	elif not tocou and absf(f.a) < 0.9 and absf(antes) >= 0.9 and _rangeu <= 0.0:
		_rangeu = 4.0
		_toca("porta_range", -7.0)


func _quietas(menos: Dictionary) -> bool:   # as outras folhas estão fechadas?
	for f in folhas:
		if not is_same(f, menos) and f.a != 0.0:
			return false
	return true


func _toca(nome: String, vol: float) -> void:
	for s in sons:               # as duas folhas da mesma porta fazem um som só
		if s[0] == nome:
			return
	sons.append([nome, vol - 9.0])
