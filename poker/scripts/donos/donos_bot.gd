## O bicho do Donos da Praça. decide() olha o jogo e devolve [ação, arg], ou [] se não é com ele. Não muda nada no jogo.
extends RefCounted

const D := preload("res://scripts/donos/donos_dados.gd")
const INVEJA := 0.35             # quanto o ganho do outro pesa contra na hora de trocar
const ESPERA := 4                # rodadas até repetir um pedido recusado


static func decide(g: RefCounted, gi: int) -> Array:
	if gi < 0 or gi >= g.players.size() or g.players[gi].fora:
		return []
	match g.phase:
		"leilao": return _lance(g, gi)
		"proposta":
			if g.proposta.para != gi:
				return []
			return ["aceitar", null] if _bom_negocio(g, gi, g.proposta) and g.pode(gi).aceitar else ["negar", null]
		"divida": return _junta(g, gi) if g.divida.quem == gi else []
	if gi != g.turn or g.phase == "fim":
		return []
	var p: Dictionary = g.players[gi]
	if g.phase == "comprar":
		var preco: int = D.TABULEIRO[p.casa].preco
		var folga := 0 if fecha_grupo(g, gi, p.casa) or atrapalha(g, gi, p.casa) else mini(reserva(g, gi), 150)
		return ["comprar", null] if p.notas - preco >= folga else ["recusar", null]
	var faz := _obras(g, gi)
	if not faz.is_empty():
		return faz
	if g.phase == "rolar":
		if p.preso > 0 and _quer_sair(g):
			if p.livres > 0:
				return ["usar_carta", null]
			if p.notas >= 50 + reserva(g, gi):
				return ["pagar_saida", null]
		return ["rolar", null]
	faz = _troca(g, gi)
	return ["encerrar", null] if faz.is_empty() else faz


## Para quem deixou o tempo acabar: a saída mais mansa, sem gastar nada.
static func no_tempo(g: RefCounted, gi: int) -> Array:
	if gi < 0 or gi >= g.players.size() or g.players[gi].fora:
		return []
	match g.phase:
		"leilao": return ["passar_leilao", null] if g.pode(gi).passar_leilao else []
		"proposta": return ["negar", null] if g.proposta.para == gi else []
		"divida": return _junta(g, gi) if g.divida.quem == gi else []
	if gi != g.turn or g.phase == "fim":
		return []
	return [{"rolar": "rolar", "comprar": "recusar"}.get(g.phase, "encerrar"), null]


# ---------------------------------------------------------------- quanto vale

static func fecha_grupo(g: RefCounted, gi: int, casa: int) -> bool:
	var gr: int = D.TABULEIRO[casa].get("grupo", -1)
	return gr >= 0 and g.do_grupo(gr).all(func(c): return c == casa or g.dono[c] == gi)


## Outra pessoa completaria o grupo com esta casa.
static func atrapalha(g: RefCounted, gi: int, casa: int) -> bool:
	return g.vivos().any(func(i): return i != gi and fecha_grupo(g, i, casa))


## Quanto valem para gi as casas dele, já contando grupos (donos = quem é dono de cada casa).
static func carteira(g: RefCounted, donos: Array, gi: int) -> float:
	var v := 0.0
	for c in D.CASAS:
		if donos[c] == gi and g.penhor[c]:
			v -= g.custo_resgate(c)
	for gr in 8:
		var cs: Array = g.do_grupo(gr)
		var meu := 0.0
		var n := 0
		for c in cs:
			if donos[c] == gi:
				n += 1
				meu += D.TABULEIRO[c].preco
		v += meu * (2.3 if n == cs.size() else (1.3 if n == 2 else 1.0))
	for par in [["transporte", [0.0, 1.0, 1.1, 1.25, 1.4]], ["servico", [0.0, 0.9, 1.2]]]:
		var n := 0
		var preco := 0.0
		for c in D.CASAS:
			if donos[c] == gi and D.TABULEIRO[c].tipo == par[0]:
				n += 1
				preco += D.TABULEIRO[c].preco
		v += preco * float(par[1][n])
	return v


## O que alguém teria a mais com esta casa.
static func ganho(g: RefCounted, gi: int, casa: int) -> float:
	var depois: Array = g.dono.duplicate()
	depois[casa] = gi
	return carteira(g, depois, gi) - carteira(g, g.dono, gi)


## Guarda para o pior aluguel das próximas 12 casas.
static func reserva(g: RefCounted, gi: int) -> int:
	var pior := 0
	for k in range(1, 13):
		var c: int = (g.players[gi].casa + k) % D.CASAS
		if g.dono[c] != gi:
			pior = maxi(pior, g.aluguel(c))
	return clampi(40 + pior / 2, 60, 450)


## No começo é melhor andar e comprar; depois que a praça tem dono, o xilindró é sossego.
static func _quer_sair(g: RefCounted) -> bool:
	return range(D.CASAS).filter(func(c): return D.TABULEIRO[c].has("preco") and g.dono[c] < 0).size() > 5


# ---------------------------------------------------------------- jogadas

static func _lance(g: RefCounted, gi: int) -> Array:
	var q: Dictionary = g.pode(gi)
	if not q.passar_leilao:
		return []
	var casa: int = g.leilao.casa
	var gosto := 0.75 + 0.3 * float(posmod(hash([gi, casa, g.rodada]), 100)) / 100.0   # cada um avalia de um jeito, sempre o mesmo neste leilão
	var teto: float = ganho(g, gi, casa) * gosto
	if atrapalha(g, gi, casa):
		teto = maxf(teto, float(D.TABULEIRO[casa].preco) * 1.3 * gosto)
	teto = minf(teto, g.players[gi].notas - (0 if fecha_grupo(g, gi, casa) else 60))
	if q.lance_min == 0 or q.lance_min > teto:
		return ["passar_leilao", null]
	var sobe := 10 * int(maxf(0.0, teto - q.lance_min) / 40.0)   # longe do teto sobe mais depressa
	return ["lance", int(q.lance_min) + mini(sobe, 100)]


static func _obras(g: RefCounted, gi: int) -> Array:
	var q: Dictionary = g.pode(gi)
	var sobra: int = g.players[gi].notas - reserva(g, gi)
	for c in q.resgatar:   # primeiro o que trava um grupo completo
		if g.completo(c) and g.custo_resgate(c) <= sobra:
			return ["resgatar", c]
	var melhor := -1
	var nota := 0.0
	for c in q.construir:
		if g.custo_obra(c) > sobra:
			continue
		var n: int = g.nivel[c]
		var ate := maxi(3, n + 1)   # o pulo bom é o terceiro andar: olha até lá
		var r := float(D.aluguel_lote(c, ate, true) - D.aluguel_lote(c, n, true)) / float((ate - n) * g.custo_obra(c))
		if r > nota:
			nota = r
			melhor = c
	if melhor >= 0:
		return ["construir", melhor]
	for c in q.resgatar:
		if g.custo_resgate(c) + 200 <= sobra:
			return ["resgatar", c]
	return []


## Está devendo: penhora o que faz menos falta, depois vende obra. Se nada alcança, desiste.
static func _junta(g: RefCounted, gi: int) -> Array:
	if g.alcance(gi) < int(g.divida.valor):
		return ["desistir", null]
	var q: Dictionary = g.pode(gi)
	var falta: int = int(g.divida.valor) - int(g.players[gi].notas)
	var melhor := -1
	var nota := INF
	for c in q.penhorar:
		var v: int = g.valor_penhor(c)
		var custo := float(g.aluguel(c)) + (1000.0 if g.completo(c) else 0.0) + (0.0 if v >= falta else 100.0) + v * 0.1
		if custo < nota:
			nota = custo
			melhor = c
	if melhor >= 0 and (nota < 1000.0 or q.vender.is_empty()):
		return ["penhorar", melhor]
	nota = INF
	for c in q.vender:
		var perde := float(D.aluguel_lote(c, g.nivel[c], true) - D.aluguel_lote(c, g.nivel[c] - 1, true)) / float(g.custo_obra(c))
		if perde < nota:
			nota = perde
			melhor = c
	return ["desistir", null] if melhor < 0 else ["vender" if melhor in q.vender else "penhorar", melhor]


# ---------------------------------------------------------------- troca

## [ganho de quem oferece, ganho de quem responde]
static func _ganhos(g: RefCounted, t: Dictionary) -> Array:
	var depois: Array = g.dono.duplicate()
	for c in t.da.casas:
		depois[c] = t.para
	for c in t.quer.casas:
		depois[c] = t.de
	var n: float = t.quer.notas - t.da.notas + 40 * (t.quer.livres - t.da.livres)
	return [carteira(g, depois, t.de) - carteira(g, g.dono, t.de) + n - g.juros(t.quer.casas), carteira(g, depois, t.para) - carteira(g, g.dono, t.para) - n - g.juros(t.da.casas)]


static func _bom_negocio(g: RefCounted, gi: int, t: Dictionary) -> bool:
	var v := _ganhos(g, t)
	if t.de == gi:
		v.reverse()
	return v[1] >= 10.0 and v[1] - INVEJA * v[0] > 0.0


## Procura uma troca que complete um grupo: dá notas e, se ajudar, uma casa que o outro quer.
static func _troca(g: RefCounted, gi: int) -> Array:
	if not g.pode(gi).propor:
		return []
	var p: Dictionary = g.players[gi]
	var minhas: Array = g.pode(gi).trocar.filter(func(c): return not g.completo(c))
	for gr in range(7, -1, -1):
		var cs: Array = g.do_grupo(gr)
		var faltam := cs.filter(func(c): return g.dono[c] != gi)
		if faltam.is_empty() or faltam.size() == cs.size():
			continue
		var de: int = g.dono[faltam[0]]
		if de < 0 or faltam.any(func(c): return g.dono[c] != de or g.grupo_com_obra(c)):
			continue
		if int(g.recusadas.get(g.chave(gi, de, faltam), -99)) > g.rodada - ESPERA:
			continue
		var melhor := {}
		for c in [-1] + minhas.filter(func(x): return not x in cs):
			var t := {"de": gi, "para": de, "da": {"casas": [] if c < 0 else [c], "notas": 0, "livres": 0}, "quer": {"casas": faltam, "notas": 0, "livres": 0}}
			var v := _ganhos(g, t)
			var paga := (INVEJA * float(v[0]) - float(v[1])) / (1.0 + INVEJA)   # o tanto de notas que deixa o outro contente
			t.da.notas = maxi(0, ceili(maxf(paga, 10.0 - float(v[1])) / 10.0) * 10 + 10)
			if p.notas - t.da.notas < 80 or g._troca_ruim(t) != "" or not _bom_negocio(g, gi, t) or not _bom_negocio(g, de, t):
				continue
			if melhor.is_empty() or t.da.notas < melhor.da.notas:
				melhor = t
		if not melhor.is_empty():
			return ["propor", {"para": de, "da": melhor.da, "quer": melhor.quer}]
	return []
