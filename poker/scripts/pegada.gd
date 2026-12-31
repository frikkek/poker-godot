## Como cada coisa é segurada. O objeto é descrito por bolas e cápsulas simples; daqui sai onde ele encosta na palma e
## quanto cada dedo fecha até tocar, sem entrar. O objeto anda preso na mão: se a mão vira, ele vira junto.
## Item novo: ponha uma linha em ITENS (ou meta "pega" no nó). Conferir com tests/pegada_teste.tscn.
extends RefCounted

const DEDO := 0.0135            # raio do dedo (e do polegar); no casco é mais grosso
const CASCO := 0.024
## formas: [[a, b, raio]...] no espaço do objeto (metros, antes da escala da mão)
## jeito: "lado" = palma para dentro, dedos para a frente, objeto em pé · "palma" = palma para cima, objeto em cima dela
##        "bola" = palma meio para cima · "pinca" = ponta dos dedos
## gira = giro do objeto em pé (graus); eixo = para onde aponta o "cima" do objeto
const ITENS := {
	"maca": {"formas": [[Vector3.ZERO, Vector3.ZERO, 0.045]], "jeito": "bola"},
	"maca_verde": {"formas": [[Vector3.ZERO, Vector3.ZERO, 0.045]], "jeito": "bola"},
	"laranja": {"formas": [[Vector3.ZERO, Vector3.ZERO, 0.045]], "jeito": "bola"},
	"pao": {"formas": [[Vector3(-0.036, 0, 0), Vector3(0.036, 0, 0), 0.031]], "jeito": "lado", "eixo": Vector3(1, 0, 0)},
	"banana": {"formas": [[Vector3(-0.08, 0.026, 0), Vector3(-0.035, -0.013, 0), 0.0175]], "jeito": "lado", "eixo": Vector3(0.75, -0.66, 0), "gira": 0.0},
	"rosquinha": {"formas": [[Vector3(0.036, 0, 0), Vector3(0.018, 0, 0.031), 0.021], [Vector3(-0.018, 0, 0.031), Vector3(-0.036, 0, 0), 0.021], [Vector3(-0.018, 0, -0.031), Vector3(0.018, 0, -0.031), 0.021]], "jeito": "palma"},
	"algodao_doce": {"formas": [[Vector3(0, -0.15, 0), Vector3(0, -0.055, 0), 0.0085]], "jeito": "lado"},
	"pipoca": {"formas": [[Vector3(0, -0.05, 0), Vector3(0, 0.0, 0), 0.047]], "jeito": "lado"},
	"amendoim": {"formas": [[Vector3(0, 0.046, 0), Vector3(0, 0.046, 0), 0.064]], "jeito": "palma"},
	"copo_uisque": {"formas": [[Vector3(0, -0.025, 0), Vector3(0, 0.022, 0), 0.0375]], "jeito": "lado"},
	"copo_limonada": {"formas": [[Vector3(0, -0.03, 0), Vector3(0, 0.02, 0), 0.0335]], "jeito": "lado"},
	"jarra": {"formas": [[Vector3(0, 0.03, 0), Vector3(0, 0.075, 0), 0.051]], "jeito": "lado", "gira": 180.0},
	"xicara": {"formas": [[Vector3(0, -0.008, 0), Vector3(0, 0.016, 0), 0.0365]], "jeito": "lado", "gira": 180.0},
	"chope": {"formas": [[Vector3(0, -0.03, 0), Vector3(0, 0.03, 0), 0.0405]], "jeito": "lado", "gira": 180.0},
	"taca_vinho": {"formas": [[Vector3(0, -0.068, 0), Vector3(0, -0.012, 0), 0.0065], [Vector3(0, 0.036, 0), Vector3(0, 0.045, 0), 0.034]], "jeito": "lado"},
	"coquetel": {"formas": [[Vector3(0, 0.018, 0), Vector3(0, 0.04, 0), 0.035]], "jeito": "lado"},
	"hamburguer": {"formas": [[Vector3(0, -0.004, 0), Vector3(0, 0.022, 0), 0.05]], "jeito": "bola"},
	"batata_frita": {"formas": [[Vector3(-0.014, -0.045, 0), Vector3(-0.014, 0.0, 0), 0.0195], [Vector3(0.014, -0.045, 0), Vector3(0.014, 0.0, 0), 0.0195]], "jeito": "lado", "gira": 90.0},
	"pizza": {"formas": [[Vector3(-0.066, 0.003, -0.04), Vector3(-0.071, 0.003, 0.0), 0.011], [Vector3(-0.071, 0.003, 0.0), Vector3(-0.066, 0.003, 0.04), 0.011], [Vector3(-0.05, 0.0, 0), Vector3(0.04, 0.0, 0), 0.007],
		[Vector3(-0.04, 0.0, -0.025), Vector3(-0.04, 0.0, 0.025), 0.007]], "jeito": "palma", "gira": -90.0},
	"coxinha": {"formas": [[Vector3(0, -0.012, 0), Vector3(0, -0.006, 0), 0.0375], [Vector3(0, 0.01, 0), Vector3(0, 0.04, 0), 0.016]], "jeito": "lado"},
	"pudim": {"formas": [[Vector3(-0.03, -0.024, 0), Vector3(0.03, -0.024, 0), 0.008], [Vector3(0, -0.024, -0.03), Vector3(0, -0.024, 0.03), 0.008], [Vector3(0, -0.016, 0), Vector3(0, -0.016, 0), 0.02]], "jeito": "palma"},
	"casca_banana": {"formas": [[Vector3(0, 0.022, 0), Vector3(0, 0.022, 0), 0.02], [Vector3(-0.055, 0.004, 0), Vector3(0.055, 0.004, 0), 0.004], [Vector3(0, 0.004, -0.055), Vector3(0, 0.004, 0.055), 0.004]], "jeito": "palma"},
	"pelucia": {"formas": [[Vector3(0, -0.045, 0), Vector3(0, -0.045, 0), 0.066], [Vector3(-0.04, -0.095, 0.03), Vector3(-0.04, -0.095, 0.07), 0.024], [Vector3(0.04, -0.095, 0.03), Vector3(0.04, -0.095, 0.07), 0.024]], "jeito": "palma"},
	"pelucia_polvo": {"formas": [[Vector3(0, 0.0, 0), Vector3(0, 0.0, 0), 0.074]], "jeito": "palma"},
	"pelucia_abacaxi": {"formas": [[Vector3(0, -0.035, 0), Vector3(0, -0.035, 0), 0.068]], "jeito": "palma"},
	"dardo": {"formas": [[Vector3(0, 0, -0.03), Vector3(0, 0, 0.03), 0.008]], "jeito": "lado", "livre": true}}
const ESCALA := 1.15            # os objetos aparecem um pouco maiores na mão

static var _guarda := {}        # contas já feitas
static var _autos := {}


static func item(nome: String) -> Dictionary:
	return ITENS["pelucia"] if nome.begins_with("pelucia") and not ITENS.has(nome) else ITENS.get(nome, {})


## Garrafa, copo ou outra coisa em pé sem linha própria: mede a grossura do modelo na altura da pegada.
static func auto(n: Node3D, alto: float) -> Dictionary:
	var mi: MeshInstance3D = n as MeshInstance3D
	if mi == null:
		var l := n.find_children("*", "MeshInstance3D", true, false)
		if l.is_empty():
			return {"formas": [[Vector3(0, alto, 0), Vector3(0, alto, 0), 0.03]], "jeito": "lado"}
		mi = l[0]
	alto = minf(alto, mi.mesh.get_aabb().end.y * 0.5)   # caneca baixa: pega no meio
	var ch := [mi.mesh, snappedf(alto, 0.01)]
	if _autos.has(ch):
		return _autos[ch]
	var r: Array = []
	for f: Vector3 in mi.mesh.get_faces():
		if absf(f.y - alto) < 0.05:
			r.append([Vector2(f.x, f.z).length(), atan2(f.z, f.x)])
	var raio := 0.03
	var gira := 0.0
	if r.size() > 8:
		var d: Array = r.map(func(q): return q[0])
		d.sort()
		raio = clampf(float(d[int(d.size() * 0.6)]), 0.008, 0.07)
		if float(d[-1]) > raio * 1.45:   # tem asa: ela fica do lado de fora da mão
			for q in r:
				if q[0] == d[-1]:
					gira = 180.0 + rad_to_deg(float(q[1]))
	var o := {"formas": [[Vector3(0, alto - 0.03, 0), Vector3(0, alto + 0.03, 0), raio]], "jeito": "lado", "gira": gira}
	_autos[ch] = o
	return o


## Para onde vão os dedos e a palma (frente e direita do boneco): [dedos, palma].
static func mao(p: Dictionary, frente: Vector3, direita: Vector3) -> Array:
	match str(p.jeito):
		"bandeja": return [(frente * 0.9 - direita * 0.45).normalized(), Vector3.UP]   # palma reta por baixo
		"palma": return [(frente * 0.95 - direita * 0.35).normalized(), (Vector3.UP * 0.96 - direita * 0.2).normalized()]
		"bola": return [(frente * 0.8 + Vector3.UP * 0.45 - direita * 0.2).normalized(), (Vector3.UP * 0.55 - direita * 0.75).normalized()]
	return [frente, -direita]


## j = juntas da mão, g = osso até a palma, e = tamanho da mão no mundo, base = mão no mundo, lado = +1 esquerda, -1 direita.
## Devolve {pose (9 ângulos), x (onde o objeto fica no espaço da mão, em metros)}.
static func resolve(p: Dictionary, j: Dictionary, g: float, e: float, base: Basis, frente: Vector3, lado: float) -> Dictionary:
	# como o objeto fica virado, no mundo
	var cima := Vector3.UP
	var eixo: Vector3 = (p.get("eixo", Vector3.UP) as Vector3).normalized()
	var w := Basis(Vector3.UP, atan2(-frente.x, -frente.z) + PI + deg_to_rad(float(p.get("gira", 0.0))))
	if not eixo.is_equal_approx(Vector3.UP):
		w = w * Basis(Quaternion(eixo, cima))
	var rel := (base.inverse() * w).orthonormalized()
	var k := float(p.get("escala", ESCALA)) / e
	var f: Array = (p.formas as Array).map(func(q): return [rel * (q[0] as Vector3) * k, rel * (q[1] as Vector3) * k, float(q[2]) * k])
	var meio := Vector3.ZERO
	var maior := 0.0
	for q in f:
		meio += ((q[0] as Vector3) + (q[1] as Vector3)) * 0.5 / f.size()
		maior = maxf(maior, q[2])
	# centro da pegada na linha da palma; objeto grosso vai um pouco para os dedos
	var em := Vector3(lado * 0.3, -0.05 - maior * 0.22, 0.0) - Vector3(0, meio.y, meio.z)
	if p.has("indicador") and j.has("d1a") and j.has("d0a"):
		var ponto: Vector3 = j.d0a - rel * (p.indicador as Vector3) * k
		em.y = ponto.y
		em.z = ponto.z
	for q in p.get("obstaculos", []):
		f.append([rel * (q[0] as Vector3) * k, rel * (q[1] as Vector3) * k, float(q[2]) * k])
	var passo := 0.0
	var toca := INF   # chega pela frente da palma até encostar
	for y in [-0.02, -0.035, -0.05, -0.062]:
		for z in [-0.034, -0.017, 0.0, 0.017, 0.034]:
			for q in f:
				var a: Vector3 = q[0] + em
				var b: Vector3 = q[1] + em
				toca = minf(toca, _raio_x(a, b, q[2], y, z, lado))
	passo = toca - (g + 0.001) if toca < INF else 0.3 - g - maior
	em.x -= lado * passo
	f = f.map(func(q): return [q[0] + em, q[1] + em, q[2]])
	var pose: Array = [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	if p.has("pose"):
		em.x += lado * float(p.get("folga", 0.0))
		return {"pose": p.pose, "x": Transform3D(rel.scaled(Vector3.ONE * float(p.get("escala", ESCALA))), em * e), "formas": f}
	var casco := not j.has("d1a")
	var gp := 0.0195 if casco else DEDO   # polegar
	var gr := CASCO if casco else DEDO
	for q in 3:
		var na := "d%da" % q
		if not j.has(na):
			continue
		var a0: Vector3 = j[na]
		var l1: Vector3 = (j["d%db" % q] as Vector3) - a0
		var l2 := l1.normalized() * l1.length() * 0.95
		var ma := -0.3
		while ma < 1.45 and _livre(f, a0, a0 + Basis(Vector3.BACK, (ma + 0.03) * lado) * l1, gr, 0.35):
			ma += 0.03
		var r1 := Basis(Vector3.BACK, ma * lado)
		var c := a0 + r1 * l1
		var mb := -0.1
		while mb < 1.6 and _livre(f, c, c + r1 * Basis(Vector3.BACK, (mb + 0.03) * lado) * l2, gr * 0.93, 0.0):
			mb += 0.03
		pose[q * 2] = ma
		pose[q * 2 + 1] = mb
	if j.has("pola"):   # polegar: de todas as posições livres, a que encosta mais
		var a0: Vector3 = j.pola
		var l1: Vector3 = (j.polb as Vector3) - a0
		var l2 := l1.normalized() * 0.032
		var melhor := INF
		for x in range(-6, 13):
			for y in range(-4, 9):
				var ba := Basis(Vector3.UP, -x * 0.1 * lado) * Basis(Vector3.RIGHT, y * 0.12)
				var c := a0 + ba * l1
				if not _livre(f, a0.lerp(c, 0.3), c, gp * 1.05, 0.0):
					continue
				for z in range(0, 6):
					var t := c + ba * Basis(Vector3.UP, -z * 0.1 * lado) * l2
					if not _livre(f, c, t, gp, 0.0):
						continue
					var nota := _dist(f, t) - gp + 0.35 * maxf(0.0, _dist(f, c) - gp) + absf(y) * 0.0004
					if nota < melhor:
						melhor = nota
						pose[6] = x * 0.1
						pose[7] = z * 0.1
						pose[8] = y * 0.12
	return {"pose": pose, "x": Transform3D(rel.scaled(Vector3.ONE * float(p.get("escala", ESCALA))), em * e), "formas": f}


## Igual ao resolve, guardando a conta (a mão muda pouco de tamanho).
static func pega(p: Dictionary, j: Dictionary, g: float, e: float, base: Basis, frente: Vector3, lado: float) -> Dictionary:
	var ch := [p, j.get("d0b"), snappedf(e, 0.06), lado]
	if not _guarda.has(ch):
		if _guarda.size() > 400:
			_guarda.clear()
		_guarda[ch] = resolve(p, j, g, snappedf(e, 0.06), base, frente, lado)
	return _guarda[ch]


## Onde a reta (y, z) paralela a X encontra a cápsula pelo lado da palma (distância do osso).
static func _raio_x(a: Vector3, b: Vector3, r: float, y: float, z: float, lado: float) -> float:
	var m := INF
	for i in 9:
		var c := a.lerp(b, i / 8.0)
		var d2 := r * r - (c.y - y) * (c.y - y) - (c.z - z) * (c.z - z)
		if d2 > 0.0:
			m = minf(m, c.x * lado - sqrt(d2))
	return m


static func _dist(f: Array, p: Vector3) -> float:
	var m := INF
	for q in f:
		var a: Vector3 = q[0]
		var ab: Vector3 = q[1] - a
		var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 1e-9), 0.0, 1.0)
		m = minf(m, p.distance_to(a + ab * t) - float(q[2]))
	return m


static func _livre(f: Array, a: Vector3, b: Vector3, gr: float, pula: float) -> bool:
	for i in range(1, 7):
		var u := i / 6.0
		if u >= pula and _dist(f, a.lerp(b, u)) < gr:
			return false
	return true
