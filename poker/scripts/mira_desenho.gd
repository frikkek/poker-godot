## A mira do centro da tela, do jeito que cada um escolheu (Configurações > Mira). Usada na arena, no salão e na prévia.
extends RefCounted

const FORMAS := ["Cruz", "Cruz sem o risco de cima", "Xis", "Círculo", "Círculo com cruz", "Só o ponto"]
const CORES := {"Branco": Color(1, 1, 1), "Verde": Color(0.2, 1, 0.35), "Ciano": Color(0.2, 0.95, 1), "Amarelo": Color(1, 0.92, 0.2), "Rosa": Color(1, 0.35, 0.85), "Vermelho": Color(1, 0.22, 0.2), "Laranja": Color(1, 0.6, 0.15), "Preto": Color(0.05, 0.05, 0.06)}
const PADRAO := {"forma": 0, "cor": "Branco", "tam": 8.0, "grossura": 2.0, "espaco": 3.0, "ponto": true, "contorno": true, "opaca": 0.95, "mexe": true, "mirando": false}
const PRONTAS := {"Clássica": {}, "Precisa": {"cor": "Verde", "tam": 5.0, "espaco": 2.0, "ponto": false, "mexe": false}, "Círculo": {"forma": 3, "tam": 12.0, "ponto": true}, "Pontinho": {"forma": 5, "cor": "Ciano", "grossura": 4.0}}


## Só aceita o que existe: arquivo velho ou mexido à mão não quebra a tela.
static func arruma(d: Variant) -> Dictionary:
	var r := PADRAO.duplicate()
	if d is Dictionary:
		for k in r:
			if d.has(k) and (typeof(d[k]) == typeof(r[k]) or (r[k] is float and d[k] is int)):
				r[k] = d[k]
	r.forma = clampi(r.forma, 0, FORMAS.size() - 1)
	r.cor = r.cor if CORES.has(r.cor) else "Branco"
	r.tam = clampf(r.tam, 2.0, 30.0)
	r.grossura = clampf(r.grossura, 1.0, 8.0)
	r.espaco = clampf(r.espaco, 0.0, 20.0)
	r.opaca = clampf(r.opaca, 0.2, 1.0)
	return r


## abre = quanto o tiro espalha agora, em pixels.
static func desenha(c: CanvasItem, m: Vector2, d: Dictionary, abre: float) -> void:
	var cor := Color(CORES[d.cor], d.opaca)
	var fundo := Color(0, 0, 0, 0.6 * d.opaca) if d.cor != "Preto" else Color(1, 1, 1, 0.6 * d.opaca)
	var w: float = d.grossura
	var g: float = maxf(d.espaco, abre) if d.mexe else float(d.espaco)
	var riscos: Array = []
	match int(d.forma):
		0, 4: riscos = [Vector2.UP, Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]
		1: riscos = [Vector2.DOWN, Vector2.LEFT, Vector2.RIGHT]
		2: riscos = [Vector2(1, 1).normalized(), Vector2(-1, 1).normalized(), Vector2(1, -1).normalized(), Vector2(-1, -1).normalized()]
	var raio: float = g + d.tam
	for camada in 2:   # primeiro todo o contorno, depois a cor: um risco não suja o outro
		if camada == 0 and not d.contorno:
			continue
		var x := cor if camada == 1 else fundo
		var mais := 1.0 if camada == 0 else 0.0
		for v: Vector2 in riscos:
			var de: float = g if d.forma != 4 else raio
			c.draw_line(m + v * (de - mais), m + v * (de + d.tam + mais), x, w + mais * 2.0, d.forma == 2)
		if d.forma in [3, 4]:
			c.draw_arc(m, raio, 0.0, TAU, 64, x, w + mais * 2.0, true)
		if d.ponto or d.forma == 5:
			c.draw_circle(m, maxf(1.0, w * 0.75) + mais, x, true, -1.0, true)
