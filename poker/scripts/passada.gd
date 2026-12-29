## O desenho do passo, medido quadro a quadro em animações de verdade (Quaternius Universal Animation Library, CC0: Walk e Jog).
## Cada curva vai do momento em que o pé sai do chão (0) até ele pisar de novo (1). Quem usa é o toon.gd (_pisa e os braços).
extends RefCounted

# frente: -1 = onde o pé largou o chão, 1 = onde vai pisar; sobe: altura do tornozelo em comprimentos de perna; ponta: + dedos para cima
const ANDA := {
	"frente": [-1.0, -1.0, -0.69, -0.21, 0.28, 0.68, 0.92, 1.0],
	"sobe": [0.09, 0.167, 0.25, 0.28, 0.24, 0.15, 0.05, 0.0],
	"ponta": [-0.64, -0.85, -0.74, -0.6, -0.45, -0.15, 0.25, 0.42]}
const CORRE := {
	"frente": [-1.0, -1.19, -1.27, -1.3, -1.28, -1.08, -0.6, -0.05, 0.38, 0.72, 0.94, 1.04, 1.07, 1.0],
	"sobe": [0.1, 0.25, 0.34, 0.4, 0.44, 0.43, 0.36, 0.3, 0.28, 0.3, 0.31, 0.25, 0.12, 0.0],
	"ponta": [-0.8, -0.65, -0.62, -0.52, -0.42, -0.38, -0.42, -0.5, -0.4, -0.1, 0.15, 0.28, 0.34, 0.3]}
# no chão (0 = pisou, 1 = largou): bate o calcanhar, assenta logo e o calcanhar começa a subir antes da metade
const CHAO_ANDA := [0.42, 0.0, 0.0, 0.0, -0.04, -0.17, -0.34, -0.5, -0.6, -0.64]
const CHAO_CORRE := [0.3, 0.02, 0.0, 0.0, -0.08, -0.22, -0.4, -0.58, -0.72, -0.8]


static func le(c: Array, w: float) -> float:
	var x := clampf(w, 0.0, 1.0) * (c.size() - 1)
	var i := mini(int(x), c.size() - 2)
	return cubic_interpolate(c[i], c[i + 1], c[maxi(i - 1, 0)], c[mini(i + 2, c.size() - 1)], x - i)


static func mistura(qual: String, w: float, corre: float) -> float:
	return lerpf(le(ANDA[qual], w), le(CORRE[qual], w), corre)


static func chao(w: float, corre: float) -> float:
	return lerpf(le(CHAO_ANDA, w), le(CHAO_CORRE, w), corre)
