## Coreografias dos bonecos em pé (passos nossos, por código). Cada dança diz, a cada batida, onde vão
## o quadril, os pés, as mãos e a cabeça; o toon.gd dobra joelhos e cotovelos para chegar lá.
## Assim o pé de apoio fica plantado no chão enquanto o corpo balança, e a mão vai aonde tem que ir.
extends RefCounted

## nome -> batidas por minuto
const BPM := {"samba": 104.0, "forro": 116.0, "frevo": 132.0, "passinho": 126.0, "ginga": 84.0, "disco": 116.0,
	"robo": 100.0, "deslize": 100.0, "galinha": 120.0, "sapateado": 112.0, "onda": 96.0, "agachadinho": 112.0}


## Vai de um valor ao outro a cada batida, chegando depressa e segurando (sharp maior = mais seco).
static func key(vals: Array, b: float, sharp := 2.0) -> Variant:
	var i := int(floor(b))
	var f := clampf((b - i) * sharp, 0.0, 1.0)
	f = f * f * (3.0 - 2.0 * f)
	var a: Variant = vals[posmod(i - 1, vals.size())]
	return lerp(a, vals[posmod(i, vals.size())], f)


## Altura do pé durante o passo: só levanta quando ele muda de lugar.
static func lift(vals: Array, b: float, h: float, sharp := 2.0) -> float:
	var i := int(floor(b))
	if vals[posmod(i - 1, vals.size())] == vals[posmod(i, vals.size())]:
		return 0.0
	return sin(PI * clampf((b - i) * sharp, 0.0, 1.0)) * h


## Pose na batida "b":
##   hip = deslocamento do corpo; rot = inclinação (x frente, y giro, z lado); head = rotação da cabeça
##   feet = [esq, dir]: deslocamento do pé a partir do lugar de repouso (x = direita do boneco é +1)
##   hands = [esq, dir]: posição da mão no corpo (x = para fora, y = altura: 0,13 cintura, 0,32 ombro; z negativo = frente)
##   pole = para onde aponta o cotovelo (x = para fora)
static func pose(name: String, b: float) -> Dictionary:
	var hip := Vector3.ZERO
	var rot := Vector3.ZERO
	var head := Vector3.ZERO
	var fl := Vector3.ZERO
	var fr := Vector3.ZERO
	var hl := Vector3(0.24, 0.12, -0.08)
	var hr := Vector3(0.24, 0.12, -0.08)
	var pole := Vector3(0.6, -0.5, 0.6)
	var s := sin(PI * b)            # lado a lado a cada batida
	var bounce := absf(cos(PI * b))
	match name:
		"samba":   # samba no pé: pés miudinhos, quadril solto, braços abertos regendo
			var q := b * 2.0
			var w := sin(PI * q)
			hip = Vector3(w * 0.028, -0.025 + absf(cos(PI * q)) * 0.018, 0)
			rot = Vector3(-0.06, w * 0.22, -w * 0.13)
			head = Vector3(-0.08, -w * 0.18 + sin(PI * b / 4.0) * 0.3, w * 0.1)
			fl = Vector3(0.0, maxf(0.0, w) * 0.035, 0.05 * w)
			fr = Vector3(0.0, maxf(0.0, -w) * 0.035, -0.05 * w)
			var arc := sin(PI * b / 2.0)
			hl = Vector3(0.27, 0.36 + arc * 0.1, -0.1)
			hr = Vector3(0.27, 0.36 - arc * 0.1, -0.1)
		"forro":   # dois pra lá, dois pra cá, abraçando um par invisível
			var bx := [0.06, 0.12, 0.18, 0.18, 0.12, 0.06, 0.0, 0.0]
			var lx := [0.0, 0.12, 0.12, 0.19, 0.08, 0.08, 0.0, 0.0]
			var rx := [0.12, 0.12, 0.22, 0.22, 0.22, 0.08, 0.08, 0.0]
			hip = Vector3(key(bx, b) - 0.09, -0.02 + bounce * 0.015, 0)
			fl = Vector3(key(lx, b) - 0.09, lift(lx, b, 0.03), 0)
			fr = Vector3(key(rx, b) - 0.09, lift(rx, b, 0.03), 0)
			rot = Vector3(0, sin(PI * b / 4.0) * 0.2, -s * 0.11)
			head = Vector3(0.05, 0.25, s * 0.08)
			hl = Vector3(0.24, 0.33, -0.17)
			hr = Vector3(0.02, 0.2, -0.24)
			pole = Vector3(0.9, 0.1, 0.2)
		"frevo":   # agacha e estica chutando, sombrinha na mão direita
			var up: float = key([0.0, 1.0], b, 2.2)
			var turn := 1.0 if posmod(int(floor(b / 2.0)), 2) == 0 else -1.0
			hip = Vector3(0, lerpf(-0.115, 0.035, up), 0)
			rot = Vector3(-0.05, turn * 0.35 * up, turn * 0.08 * up)
			var kick := Vector3(0.13, 0.07, -0.1) * up
			if turn > 0.0:
				fr = kick
				fl = Vector3(-0.02, 0, 0.02)
			else:
				fl = Vector3(-kick.x, kick.y, kick.z)
				fr = Vector3(0.02, 0, 0.02)
			hr = Vector3(0.23, 0.5 + up * 0.07, -0.08)
			hl = Vector3(0.28, 0.2 + up * 0.14, -0.05)
			head = Vector3(-0.1, -turn * 0.25 * up, 0)
		"passinho":   # pés cruzando e abrindo, corpo baixo, braços na contramão
			var x := [0.05, -0.07]
			var q := b * 2.0
			var c: float = key(x, q, 1.6)
			hip = Vector3(sin(PI * b / 2.0) * 0.03, -0.055 + absf(sin(PI * q)) * 0.02, 0)
			fl = Vector3(-c, lift(x, q, 0.025, 1.6), -0.05 * sin(PI * b))
			fr = Vector3(c, lift(x, q, 0.025, 1.6), 0.05 * sin(PI * b))
			rot = Vector3(-0.14, s * 0.28, 0)
			head = Vector3(0.1, -s * 0.25, s * 0.06)
			hl = Vector3(0.14 + s * 0.1, 0.17, -0.235)
			hr = Vector3(0.14 - s * 0.1, 0.17, -0.235)
		"ginga":   # capoeira: passo atrás alternado, braço protegendo o rosto
			var side: float = key([1.0, 1.0, -1.0, -1.0], b, 1.1)
			var back := absf(side)
			hip = Vector3(side * 0.07, -0.085 + (1.0 - back) * 0.035, 0.02)
			rot = Vector3(-0.2, side * 0.45, side * 0.08)
			fl = Vector3(-0.05 + maxf(side, 0.0) * 0.02, (1.0 - back) * 0.02, maxf(side, 0.0) * 0.17)
			fr = Vector3(0.05 - maxf(-side, 0.0) * 0.02, (1.0 - back) * 0.02, maxf(-side, 0.0) * 0.17)
			hl = Vector3(lerpf(0.26, 0.02, clampf(side, 0.0, 1.0)), lerpf(0.12, 0.33, clampf(side, 0.0, 1.0)), lerpf(0.05, -0.24, clampf(side, 0.0, 1.0)))
			hr = Vector3(lerpf(0.26, 0.02, clampf(-side, 0.0, 1.0)), lerpf(0.12, 0.33, clampf(-side, 0.0, 1.0)), lerpf(0.05, -0.24, clampf(-side, 0.0, 1.0)))
			head = Vector3(0.12, -side * 0.4, 0)
		"disco":   # dedo para o alto, dedo para o chão, mão na cintura
			var u: float = key([1.0, 0.0], b, 2.4)
			hip = Vector3(lerpf(-0.04, 0.05, u), -0.03 + bounce * 0.02, 0)
			rot = Vector3(0, lerpf(0.35, -0.2, u), lerpf(0.12, -0.14, u))
			fl = Vector3(-0.05, 0, 0)
			fr = Vector3(0.06, 0, -0.02)
			hr = Vector3(lerpf(-0.08, 0.32, u), lerpf(0.08, 0.55, u), lerpf(-0.25, -0.06, u))
			hl = Vector3(0.15, 0.1, -0.05)
			pole = Vector3(1.0, 0.0, lerpf(-0.45, 0.25, u))   # dedo no chão: o cotovelo vai para a frente, não para dentro da barriga
			head = Vector3(lerpf(0.15, -0.12, u), lerpf(0.3, -0.5, u), 0)
		"robo":   # trancos secos, uma parte do corpo de cada vez
			var sh := 7.0
			rot = Vector3(0, key([0.0, 0.45, 0.45, -0.45], b, sh), key([0.0, 0.0, 0.12, 0.0], b, sh))
			head = Vector3(key([0.0, 0.0, 0.25, 0.0], b + 0.5, sh), key([0.5, -0.5, 0.0, 0.5], b + 0.5, sh), 0)
			hip = Vector3(0, key([-0.01, -0.045], b, sh), 0)
			hl = key([Vector3(0.2, 0.22, -0.2), Vector3(0.2, 0.46, -0.12), Vector3(0.2, 0.22, -0.2), Vector3(0.2, 0.05, -0.04)], b, sh)
			hr = key([Vector3(0.2, 0.05, -0.04), Vector3(0.2, 0.22, -0.2), Vector3(0.2, 0.46, -0.12), Vector3(0.2, 0.22, -0.2)], b, sh)
			fr = Vector3(0, lift([0, 1, 1, 1], b, 0.05, sh * 0.5), 0)
			fl = Vector3(0, lift([0, 0, 1, 1], b, 0.05, sh * 0.5), 0)
			pole = Vector3(0.35, -1.0, 0.3)
		"deslize":   # anda para trás escorregando, mão na aba do chapéu
			var p := fposmod(b, 1.0)
			p = p * p * (3.0 - 2.0 * p)
			var left := posmod(int(floor(b)), 2) == 0
			var slide := lerpf(-0.09, 0.09, p)
			var heel := Vector3(0, 0.03 * sin(PI * minf(p * 1.2, 1.0)), lerpf(0.09, -0.09, p))
			fl = Vector3(0, 0, slide) if left else heel
			fr = heel if left else Vector3(0, 0, slide)
			hip = Vector3(0, -0.03, 0.02 + sin(TAU * b / 16.0) * 0.12)
			rot = Vector3(-0.17, 0, (0.05 if left else -0.05))
			head = Vector3(0.22, 0, 0)
			hr = Vector3(0.16, 0.46, -0.21)
			hl = Vector3(0.23, 0.1, -0.02 - s * 0.08)
		"galinha":   # bica, bate asa e rebola
			var part := posmod(int(floor(b / 2.0)), 2)
			var flap := absf(sin(PI * b * 2.0))
			hip = Vector3(0, -0.05, 0.02)
			rot = Vector3(-0.3, 0, 0)
			hl = Vector3(0.185, 0.235, -0.07)
			hr = hl
			pole = Vector3(1.0, -0.6 + flap * 1.5, 0.25)
			head = Vector3(0.3 - bounce * 0.35, 0, 0)
			if part == 0:
				var pk := [0.0, 1.0]
				fl = Vector3(0, lift(pk, b, 0.06), 0) if posmod(int(floor(b)), 2) == 0 else Vector3.ZERO
				fr = Vector3(0, lift(pk, b, 0.06), 0) if posmod(int(floor(b)), 2) == 1 else Vector3.ZERO
			else:
				var wag := sin(TAU * b * 2.0)
				hip.y = -0.1
				hip.x = wag * 0.03
				rot.y = wag * 0.22
				rot.z = -wag * 0.08
		"sapateado":   # calcanhar, ponta, calcanhar, chuta
			var q := b * 2.0
			var st := posmod(int(floor(q)), 4)
			var tap := sin(PI * fposmod(q, 1.0))
			var foot := Vector3(0.02, tap * (0.09 if st == 3 else 0.035), [-0.08, 0.05, -0.05, -0.16][st] * tap)
			if posmod(int(floor(b / 2.0)), 2) == 0:
				fr = foot
			else:
				fl = Vector3(-foot.x, foot.y, foot.z)
			hip = Vector3(0, -0.015 + absf(sin(PI * q)) * 0.022, 0)
			rot = Vector3(-0.05, sin(PI * b / 2.0) * 0.25, 0)
			hl = Vector3(0.27, 0.17 + s * 0.05, -0.1)
			hr = Vector3(0.27, 0.17 - s * 0.05, -0.1)
			head = Vector3(-0.05, sin(PI * b / 2.0) * -0.2, s * 0.08)
		"onda":   # a onda entra por uma mão, passa pelo corpo e sai pela outra
			var ph := b * PI
			hl = Vector3(0.29, 0.33 + sin(ph) * 0.13, -0.04)
			hr = Vector3(0.29, 0.33 + sin(ph - 2.4) * 0.13, -0.04)
			pole = Vector3(0.1, sin(ph - 1.0), 0.3)
			hip = Vector3(sin(ph - 1.2) * 0.045, -0.03 + sin(ph - 1.2) * 0.015, 0)
			rot = Vector3(sin(ph - 1.6) * 0.08, 0, sin(ph - 1.2) * 0.15)
			head = Vector3(0, sin(ph - 1.2) * 0.35, -sin(ph - 1.2) * 0.14)
			fl = Vector3(-0.04, 0, 0)
			fr = Vector3(0.04, 0, 0)
		"agachadinho":   # vai descendo até o chão rebolando, mãos nos joelhos, e sobe
			var cyc := fposmod(b, 8.0)
			var low := smoothstep(0.0, 3.5, cyc) * (1.0 - smoothstep(6.0, 7.6, cyc))
			var w := sin(PI * b * 2.0)
			hip = Vector3(w * 0.035, -0.03 - low * 0.12, 0.02 + low * 0.03)
			rot = Vector3(-0.1 - low * 0.22, w * 0.12, -w * 0.12)
			fl = Vector3(-0.05, 0, 0)
			fr = Vector3(0.05, 0, 0)
			hl = Vector3(0.17, 0.12 - low * 0.02, -0.16 - low * 0.03)
			hr = hl
			head = Vector3(0.1 + low * 0.2, -w * 0.1, w * 0.08)
	return {"hip": hip, "rot": rot, "head": head, "feet": [fl, fr], "hands": [hl, hr], "pole": pole}
