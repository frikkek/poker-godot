## Noite dos Ossos: as ondas de esqueletos dentro da arena. O arena_main.gd cuida de gente, tiro, rede e mapa e chama este aqui.
## O host decide tudo: quem nasce, quem apanha, dentes, compras, socorro e prêmios; os clientes só mostram ("ar_z_*").
extends Node3D

const OR := preload("res://scripts/arena/ondas_regras.gd")
const Osso := preload("res://scripts/arena/arena_osso.gd")
const Ossada := preload("res://scripts/arena/arena_ossada.gd")
const Dados := preload("res://scripts/arena/arena_armas.gd")
const Arma := preload("res://scripts/arena/arena_arma.gd")
const Regras := preload("res://scripts/arena/arena_regras.gd")
const Teclas := preload("res://scripts/teclas.gd")
const Tela := preload("res://scripts/arena/ondas_tela.gd")
const CORES := {"ferro": Color(0.85, 0.25, 0.2), "cafe": Color(0.75, 0.5, 0.25), "pimenta": Color(1, 0.55, 0.1), "fermento": Color(0.6, 0.85, 0.3)}

const PREGO := 0.7                # segundos segurando para cada tábua

var M: Node                       # arena_main
var tela: Control
var ossada: Ossada
var ativa := false
var onda := 0
var ossos := {}                   # número → Osso
var postos: Array = []            # {tipo, p, giro, no}
var premios := {}                 # número → {tipo, p, no, t}
var saldo := 0                    # os meus dentes
var pocoes: Array = []            # as minhas
var forjadas: Array = []          # as minhas
var mortal := 0.0                 # segundos que faltam
var dobro := 0.0
var restam := 0                   # desta onda, para a tela
var perto := {}                   # posto ou amigo ao meu alcance
# host
var _faltam := 0
var _chefes := 0
var _n := OR.PRIMEIRO
var _n_premio := 0
var _solta_t := 0.0
var _pausa := 0.0
var _soltei := 0                  # prêmios nesta onda
var _jogados: Array = []          # ossos no ar: {p, v, no, t}
var _prego_t := 0.0
var _segura := 0.0
var _segura_env := 0.0
var _caixao: Node3D
var _voz_t := 2.0
var _monta_em := 0                # quadros até o mapa novo valer para a física


func monta(dono: Node) -> void:
	M = dono
	ossada = Ossada.new()
	add_child(ossada)
	tela = Tela.new()
	M._camada.add_child(tela)
	M._camada.move_child(tela, 1)
	tela.visible = false


func _gente_viva() -> Array:
	var out: Array = []
	for id in M.R.gente:
		if M.R.gente[id].vivo and M.corpos.has(id):
			out.append([id, M.corpos[id]])
	return out


func lista() -> Array:
	var out: Array = []
	for id in ossos:
		if ossos[id].vivo and ossos[id].sai < 0.5:
			out.append({"id": id, "no": ossos[id]})
	return out


# ---------------------------------------------------------------- começar e acabar (host)

func comeca() -> void:
	limpa()
	onda = 0
	_pausa = 6.0
	_faltam = 0
	for f in M.R.gente.values():
		f.erase("dentes")
		_ficha(f)
		f.extra = false   # sozinho: morreu, acabou; vale o recorde
		f.volta = 0.4
	ativa = true
	_monta_em = 6


## O que a noite guarda de cada pessoa. Quem entra no meio ganha uns dentes a mais para alcançar os outros.
func _ficha(f: Dictionary) -> void:
	if not f.has("dentes"):
		f.merge({"dentes": 500 + 400 * mini(onda, 12), "pocoes": [], "forja": [], "caido": 0.0, "ajuda": 0.0, "vida_max": float(Dados.VIDA), "rec_k": 1.0, "extra": false}, true)
		if onda > 0 and not f.bicho:
			f.arma = "pistola"


func _pacote_postos() -> Array:
	return postos.map(func(p): return [p.tipo, p.p, p.giro])


func pacote() -> Dictionary:   # quem chega no meio
	return {"onda": onda, "portas": M.mapa.portas_abertas(), "tabuas": M.mapa.tabuas.tem.duplicate() if M.mapa.tabuas != null else [], "postos": _pacote_postos(), "ossos": ossos.values().filter(func(o): return o.vivo).map(func(o): return [o.id, OR.NOMES.find(o.tipo), o.global_position]), "premios": premios.keys().map(func(k): return [k, premios[k].tipo, premios[k].p])}


func le(d: Dictionary) -> void:
	if ativa:
		return
	acontece("ar_z_comeca", [d.get("postos", []), d.get("portas", [])])
	onda = int(d.get("onda", 1))
	if M.mapa.tabuas != null and not d.get("tabuas", []).is_empty():
		M.mapa.tabuas.poe(d.tabuas)
	for o in d.get("ossos", []):
		acontece("ar_z_nasce", [o[0], o[1], o[2], 0.0])
	for p in d.get("premios", []):
		acontece("ar_z_premio", p)


func limpa() -> void:
	for o in ossos.values():
		o.queue_free()
	ossos.clear()
	for p in postos:
		if p.get("no") != null:
			p.no.queue_free()
	postos.clear()
	for p in premios.values():
		p.no.queue_free()
	premios.clear()
	for j in _jogados:
		j.no.queue_free()
	_jogados.clear()
	ossada.limpa()
	if M.mapa != null and M.mapa.has_method("abre_todas"):
		M.mapa.abre_todas()
		_ronda()
	for c in M._caixas:
		c.no.visible = true
	ativa = false
	saldo = 0
	pocoes = []
	forjadas = []
	mortal = 0.0
	dobro = 0.0
	perto = {}
	tela.visible = false


## Onde ficam as barracas: encostadas numa parede, espalhadas, e longe do ponto onde todo mundo começa.
func _escolhe_postos() -> Array:
	if not M.mapa.barracas.is_empty():
		return M.mapa.barracas.map(func(b): return {"tipo": b[0], "p": Vector3(b[1], 0, b[2]), "giro": deg_to_rad(b[3])})
	var esp: PhysicsDirectSpaceState3D = M.get_world_3d().direct_space_state
	var cand: Array = []
	var meio: Vector3 = _partida()
	for q: Vector3 in Array(M.mapa.pontos_de_ronda()) + M.mapa.nascer.map(func(l): return l.p):
		if q.y > 0.9:
			continue
		var melhor := {}
		var curto := 4.0
		for k in 12:
			var dir := Vector3(sin(TAU * k / 12.0), 0, cos(TAU * k / 12.0))
			var h: Dictionary = esp.intersect_ray(PhysicsRayQueryParameters3D.create(q + Vector3(0, 0.9, 0), q + Vector3(0, 0.9, 0) + dir * 4.0, 1))
			if h.is_empty() or absf(h.normal.y) > 0.1:
				continue
			var l: float = h.position.distance_to(q + Vector3(0, 0.9, 0))
			var n: Vector3 = h.normal
			var t := Vector3(-n.z, 0, n.x)
			var ok := l < curto and l > 0.7
			for s in [-0.7, 0.7]:   # a parede tem que ser larga: nada de barraca tapando porta
				if ok and esp.intersect_ray(PhysicsRayQueryParameters3D.create(h.position + n * 0.3 + t * s, h.position - n * 0.3 + t * s, 1)).is_empty():
					ok = false
				if ok and not esp.intersect_ray(PhysicsRayQueryParameters3D.create(h.position + n * 0.5, h.position + n * 0.5 + t * s * 1.3, 1)).is_empty():
					ok = false
			if ok:
				curto = l
				var chao: Dictionary = esp.intersect_ray(PhysicsRayQueryParameters3D.create(h.position + n * 0.5 + Vector3(0, 0.4, 0), h.position + n * 0.5 - Vector3(0, 2, 0), 1))
				if not chao.is_empty():
					melhor = {"p": chao.position, "giro": atan2(-n.x, -n.z) + PI}
		if not melhor.is_empty():
			cand.append(melhor)
	var quero := ["escopeta", "costureira", "caixao", "municao", "fuzil", "ferro", "pimenta", "olheiro", "cafe", "forja", "fermento", "municao"]
	var ideal := [9.0, 11.0, 15.0, 6.0, 18.0, 16.0, 20.0, 22.0, 20.0, 24.0, 26.0, 22.0]
	var out: Array = []
	for i in quero.size():
		var nota := INF
		var qual := {}
		for c in cand:
			var n := absf(c.p.distance_to(meio) - ideal[i])
			for o in out:
				n += maxf(0.0, 6.5 - o.p.distance_to(c.p)) * 5.0
			if n < nota:
				nota = n
				qual = c
		if not qual.is_empty():
			out.append({"tipo": quero[i], "p": qual.p, "giro": qual.giro})
			cand.erase(qual)
	return out


func _partida() -> Vector3:
	if M.mapa.partida != Vector3.INF:
		return M.mapa.partida
	var m := Vector3.ZERO
	var c: Vector2 = M._tam().get_center()
	var l := INF
	for q: Vector3 in M.mapa.pontos_de_ronda():
		var d := Vector2(q.x - c.x, q.z - c.y).length()
		if q.y < 0.5 and d < l:
			l = d
			m = q
	return m


## Todos começam juntos; quem volta depois nasce perto de um amigo.
func lugar(id: int) -> Dictionary:
	var em := _partida()
	for g in _gente_viva():
		if g[0] != id:
			em = g[1].global_position
	return lugar_perto(em, id)


func lugar_perto(em: Vector3, id := 0) -> Dictionary:
	var esp: PhysicsDirectSpaceState3D = M.get_world_3d().direct_space_state
	for k in 24:
		var a := TAU * k / 8.0 + float(id % 7)
		var p := em + Vector3(sin(a), 0, cos(a)) * (1.0 + 0.5 * int(k / 8.0))
		if M.livre(em + Vector3(0, 0.9, 0), p + Vector3(0, 0.9, 0)):
			var h: Dictionary = esp.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.9, 0), p - Vector3(0, 1, 0), 1))
			if not h.is_empty() and M.corpos.values().all(func(c): return not c.vivo or c.global_position.distance_to(h.position) > 0.6):
				return {"p": h.position + Vector3(0, 0.05, 0), "giro": a}
	return {"p": em + Vector3(0, 0.1, 0), "giro": 0.0}


# ---------------------------------------------------------------- relógio (host)

func mando(delta: float) -> void:
	if not ativa:
		return
	for f in M.R.gente.values():
		_ficha(f)
	if _monta_em > 0:
		_monta_em -= 1
		if _monta_em == 0:
			postos = _escolhe_postos()
			M._conta("ar_z_comeca", [_pacote_postos(), []])
		return
	mortal = maxf(0.0, mortal - delta)
	dobro = maxf(0.0, dobro - delta)
	var viva := _gente_viva()
	_caidos(delta, viva)
	if M.R.fase != "jogo":
		return
	var turma := ossos.values()
	var de_pe := turma.size()
	if _pausa > 0.0:
		_pausa -= delta
		if _pausa <= 0.0:
			_nova_onda()
	elif _faltam + _chefes <= 0 and de_pe == 0:
		_fecha_onda()
	else:
		_solta_t -= delta
		if _solta_t <= 0.0 and _faltam + _chefes > 0 and de_pe < OR.juntos(onda, M.R.gente.size()) and not viva.is_empty():
			_solta_t = maxf(0.28, 1.7 - onda * 0.09) * randf_range(0.6, 1.4) / (1.0 + 0.12 * viva.size())
			_solta(viva)
	for o in turma:
		_cuida(o, delta, viva, turma)
	_ossos_no_ar(delta, viva)
	for k in premios.keys():
		var p: Dictionary = premios[k]
		p.t -= delta
		if p.t <= 0.0:
			M._conta("ar_z_some", [k, 0])
			continue
		for g in viva:
			if g[1].global_position.distance_to(p.p) < 1.15:
				_pega_premio(k, g[0])
				break


func _nova_onda() -> void:
	onda += 1
	var n: int = M.R.gente.size()
	_faltam = OR.quantos(onda, n)
	_chefes = OR.chefes(onda, n)
	_soltei = 0
	_solta_t = 1.0
	restam = _faltam + _chefes
	for f in M.R.gente.values():
		f["pregou"] = 0
	for id in M.bichos:   # os bichos da turma se viram: munição cheia a cada onda
		var f: Dictionary = M.R.gente[id]
		for a in f.reserva:
			f.reserva[a] = int(Dados.ARMAS[a].reserva)
	M._conta("ar_z_onda", [onda, restam])


func _fecha_onda() -> void:
	_pausa = OR.PAUSA
	if OR.especial(onda):
		_poe_premio("municao", _gente_viva()[0][1].global_position if not _gente_viva().is_empty() else _partida())
	for id in M.R.gente:
		var f: Dictionary = M.R.gente[id]
		if not f.vivo and f.volta == INF and M._prontos.has(id):
			f.caido = 0.0
			f.volta = 0.1
		if f.bicho:   # bicho melhora sozinho com as ondas
			f.dentes = 0
			if onda >= 5 and not f.forja.has(f.arma):
				f.forja.append(f.arma)
			if onda >= 3 and not f.pocoes.has("ferro"):
				f.pocoes.append("ferro")
				f.vida_max = Dados.VIDA * 2.0
	M._conta("ar_z_paz", [onda])


## Um canto do chão perto da turma, mas não em cima dela.
func _buraco(viva: Array) -> Vector3:
	var em: Vector3 = viva.pick_random()[1].global_position
	var bons: Array = []
	for q in M.mapa.nascer.map(func(l): return l.p) + Array(M.mapa.pontos_de_ronda()):
		var l: float = em.distance_to(q)
		if l > 6.0 and l < 26.0 and M.mapa.alcanca(q) and viva.all(func(g): return g[1].global_position.distance_to(q) > 5.0):
			bons.append(q)
	if bons.is_empty():
		bons = M.mapa.nascer.map(func(l): return l.p).filter(M.mapa.alcanca)
	bons.sort_custom(func(a, b): return em.distance_to(a) < em.distance_to(b))
	return bons.slice(0, 9).pick_random() + Vector3(randf_range(-0.3, 0.3), 0.02, randf_range(-0.3, 0.3))


## Uma janela perto da turma, com vaga e com o lado de dentro liberado (-1 = nenhuma).
func _janela(viva: Array) -> int:
	if M.mapa.tabuas == null:
		return -1
	var em: Vector3 = viva.pick_random()[1].global_position
	var boas: Array = []
	for k in M.mapa.janelas.size():
		var p: Vector3 = M.mapa.tabuas.dentro(k)
		if em.distance_to(p) < 24.0 and M.mapa.alcanca(p) and ossos.values().filter(func(o): return o.vivo and o.janela == k).size() < 4:
			boas.append(k)
	return boas.pick_random() if not boas.is_empty() else -1


## Do lado de fora: vai até o vão, arranca as tábuas e pula para dentro. Tudo na conta, sem física (o mapa acaba no muro).
func _na_janela(o: Osso, delta: float, viva: Array) -> void:
	o.velocity = Vector3.ZERO
	if o.sai > 0.0:
		return
	var t: Node3D = M.mapa.tabuas
	var k := o.janela
	var para_dentro: Vector3 = t.onde(k, Vector3(0, 0, 1)) - t.onde(k, Vector3.ZERO)
	o._vira(para_dentro, delta, 8.0)
	if o.trepa > 0.0:
		var u := 1.0 - o.trepa / Osso.TREPA
		o.global_position = t.onde(k, Vector3(0, 0.6 * smoothstep(0.0, 0.32, u) * (1.0 - smoothstep(0.66, 1.0, u)), lerpf(-0.62, 0.8, smoothstep(0.12, 0.95, u))))
		if u > 0.96:
			o.global_position = t.onde(k, Vector3(0, 0.02, 0.8))
			o.trepa = 0.0
			o.janela = -1
			o.muda_rumo()
		return
	var vez := 0
	var pulando := false
	for q in ossos.values():
		if q != o and q.vivo and q.janela == k:
			pulando = pulando or q.trepa > 0.0
			if q.trepa <= 0.0 and q.id > o.id:   # os números descem: quem nasceu antes vai na frente
				vez += 1
	var abriu: bool = t.tem[k] == 0
	var meu := Vector3(0.0 if abriu and vez == 0 else ((0.34 if vez % 2 == 0 else -0.34)), 0, -0.62 - 0.75 * float(vez / 2) - (0.75 if abriu and vez == 1 else 0.0))
	var alvo: Vector3 = t.onde(k, meu)
	if o.bate <= 0.0:
		o.global_position = o.global_position.move_toward(alvo, maxf(o.veloc, 1.0) * delta)
	o.puxa_cd -= delta
	if o.bate > 0.0:
		if not o.bateu and o.bate < Osso.GOLPE * 0.5:
			o.bateu = true
			for g in viva:   # quem fica colado na janela leva a unhada
				if t.onde(k, Vector3(meu.x * 0.5, 0, 0.45)).distance_to(g[1].global_position) < 0.95:
					_machuca(g[0], float(o.d.dano) * OR.forca(onda), o.global_position, g[1].global_position + Vector3(0, 0.9, 0))
					return
			var i: int = t.de_cima(k)
			if i >= 0:
				M._conta("ar_z_tabua", [k, i, false, 0])
		return
	if o.global_position.distance_to(alvo) > 0.12:
		return
	if abriu:
		if vez == 0 and not pulando:
			o.trepa = Osso.TREPA
			M._conta("ar_z_trepa", [o.id])
	elif vez < 2 and o.puxa_cd <= 0.0:
		o.puxa_cd = Osso.GOLPE + randf_range(0.7, 1.3) * OR.folga_da_tabua(onda)
		o.bate = Osso.GOLPE
		o.bateu = false
		M._conta("ar_z_bate", [o.id])


## Os bichos da turma também pregam, quando estão do lado e sem esqueleto na janela.
func _bichos_pregam(delta: float, viva: Array) -> void:
	_prego_t -= delta
	if _prego_t > 0.0 or M.mapa.tabuas == null:
		return
	_prego_t = 1.4
	var t: Node3D = M.mapa.tabuas
	for g in viva:
		if not M.bichos.has(g[0]):
			continue
		for k in t.tem.size():
			if t.vaga(k) >= 0 and g[1].global_position.distance_to(t.dentro(k)) < 2.4 and not ossos.values().any(func(o): return o.vivo and o.janela == k):
				M._conta("ar_z_tabua", [k, t.vaga(k), true, g[0]])
				break


func _solta(viva: Array) -> void:
	var p := _buraco(viva)
	var tipo := ""
	if _chefes > 0 and (_faltam <= OR.quantos(onda, M.R.gente.size()) / 2):
		_chefes -= 1
		tipo = "rei"
	elif _faltam > 0:
		_faltam -= 1
		tipo = OR.sorteia(onda, randf())
	else:
		_chefes -= 1
		tipo = "rei"
	_n -= 1
	if _n < OR.PRIMEIRO - 30000:
		_n = OR.PRIMEIRO - 1
	var k := _janela(viva) if OR.TIPOS[tipo].esc <= 1.12 and tipo != "rasteja" and randf() < 0.7 else -1
	if k >= 0:
		p = M.mapa.tabuas.onde(k, Vector3(randf_range(-1.1, 1.1), 0, randf_range(-3.3, -2.3)))
	M._conta("ar_z_nasce", [_n, OR.NOMES.find(tipo), p, randf() * TAU])
	if k >= 0:
		ossos[_n].janela = k


func _cuida(o: Osso, delta: float, viva: Array, turma: Array) -> void:
	if not o.vivo:
		return
	if o.janela >= 0:
		_na_janela(o, delta, viva)
		return
	o.pensa(delta, viva, turma)
	if o.entalado > 3.5 and not viva.is_empty():
		M._conta("ar_z_muda", [o.id, _buraco(viva)])
		return
	if o.global_position.y < -7.0:
		_quebra(o, 0, "", false, Vector3.UP)
		return
	if o.bate > 0.0:
		if not o.bateu and o.bate < Osso.GOLPE * 0.5:
			o.bateu = true
			if o.pegou():
				_machuca(o.alvo_id, float(o.d.dano) * OR.forca(onda), o.global_position, o.alvo.global_position + Vector3(0, 0.9, 0))
		return
	if o.quer_bater():
		o.bate = Osso.GOLPE
		o.bateu = false
		M._conta("ar_z_bate", [o.id])
	elif o.tipo == "cozinheiro" and o.alvo != null and o.joga_cd <= 0.0 and o.sai <= 0.0:
		var a: Vector3 = o.alvo.global_position + Vector3(0, 0.85, 0)
		var de := o.global_position + Vector3(0, 1.35, 0)
		var l := de.distance_to(a)
		o.joga_cd = 0.5
		if l > 3.0 and l < 14.0 and M.livre(de, a):
			o.joga_cd = randf_range(2.6, 4.0)
			var t := l / 9.5
			M._conta("ar_z_joga", [de, (a - de) / t + Vector3(0, 4.9 * t, 0)])
	elif o.tipo == "pavio" and o.sai <= 0.0:
		if o.aceso < 0.0:
			if o.alvo != null and o.global_position.distance_to(o.alvo.global_position) < 2.3:
				o.aceso = 1.0
				M._conta("ar_z_acende", [o.id])
		elif o.aceso <= 0.0:
			_quebra(o, 0, "abacaxi", false, Vector3.UP * 3.0)


func _estouro(em: Vector3, autor: int) -> void:
	M._conta("ar_bum", [-1, em.x, em.y, em.z])
	for g in _gente_viva():
		var l: float = em.distance_to(g[1].global_position + Vector3(0, 0.6, 0))
		if l < 3.4 and M.livre(em, g[1].global_position + Vector3(0, 0.8, 0)):
			_machuca(g[0], 62.0 * OR.forca(onda) * clampf(1.25 - l / 3.4, 0.2, 1.0), em, g[1].global_position)
	fere_em_volta(em, 3.2, OR.vida(onda) * 1.2, autor)


func _ossos_no_ar(delta: float, viva: Array) -> void:
	for j in _jogados:
		if j.get("fim", false) or not j.get("vale", true):
			continue
		for g in viva:
			var c: Vector3 = g[1].global_position
			if Vector2(j.p.x - c.x, j.p.z - c.z).length() < 0.4 and j.p.y > c.y and j.p.y < c.y + 1.4:
				j.fim = true
				_machuca(g[0], 20.0 * OR.forca(onda), j.p - j.v, j.p)
				break


## Um esqueleto acertou alguém.
func _machuca(id: int, quanto: float, de: Vector3, onde: Vector3) -> void:
	if not M.R.gente.has(id):
		return
	if M.R.gente[id].bicho:
		quanto *= 0.45   # os bichos da turma são mais duros
	var agora := Time.get_ticks_msec()
	if agora - int(M.R.gente[id].get("apanhou", -9999)) < 450:   # cercado: um golpe de cada vez
		return
	M.R.gente[id]["apanhou"] = agora
	var r: Dictionary = M.R.fere(id, 0, quanto)
	if float(r.dano) <= 0.0:
		return
	M._conta("ar_dano", [id, 0, float(r.dano), false, de.x, de.z, onde.x, onde.y, onde.z])
	if M.bichos.has(id):
		M.bichos[id].levou(de)
	if bool(r.morreu):
		caiu(id, (onde - de).normalized() * 3.0 + Vector3(0, 1.2, 0), onde)


## Caiu: fica no chão esperando socorro.
func caiu(id: int, golpe: Vector3, onde: Vector3) -> void:
	var f: Dictionary = M.R.gente[id]
	f.volta = INF
	f.caido = OR.SOCORRO
	f.ajuda = 0.0
	var so: bool = f.get("extra", false)
	if so:   # sozinho: uma segunda chance por noite
		f.extra = false
		f.caido = 4.0
	M._placar_sujo = true
	M._conta("ar_morte", [id, 0, "", false, golpe.x, golpe.y, golpe.z, onde.x, onde.y, onde.z, f.caido])
	M._conta("ar_z_caiu", [id, f.caido, so])
	if not so and _gente_viva().is_empty() and not M.R.gente.values().any(func(q): return q.has("sozinho")):
		M._acaba()
	elif so:
		f["sozinho"] = true


func _caidos(delta: float, viva: Array) -> void:
	for id in M.R.gente:
		var f: Dictionary = M.R.gente[id]
		if f.vivo or float(f.get("caido", 0.0)) <= 0.0:
			continue
		f.caido -= delta
		if f.has("sozinho"):
			if f.caido <= 0.0:
				f.erase("sozinho")
				fere_em_volta(M.corpos[id].global_position, 6.0, 1.0e6, 0)
				levanta(id, 0)
			continue
		var onde := onde_caiu(id)
		for g in viva:   # os bichos socorrem quando chegam perto
			if M.bichos.has(g[0]):
				var b: Node = M.bichos[g[0]]
				if g[1].global_position.distance_to(onde) < 1.9:
					f.ajuda += delta * 0.7
				elif not b.vendo or g[1].global_position.distance_to(onde) < 8.0:
					b._onde = onde
					b._sumiu_ha = 1.0
		f.ajuda = maxf(0.0, f.ajuda - delta * 0.35)
		if f.ajuda >= OR.LEVANTA:
			levanta(id, 0)
		elif f.caido <= 0.0:
			f.ajuda = 0.0
			M._conta("ar_z_foi", [id])


func onde_caiu(id: int) -> Vector3:
	var c: Node3D = M.corpos[id]
	return c.toon.onde_caiu() if c.toon.mole != null else c.global_position


func levanta(id: int, quem: int) -> void:
	var f: Dictionary = M.R.gente[id]
	f.caido = 0.0
	f.vivo = true
	f.vida = float(f.vida_max) * 0.6
	f.protegido = Regras.PROTEGE
	f.rec_arma = ""
	f.danos = {}
	f.vidas += 1
	if quem != 0:
		ganha(quem, OR.GANHA.socorro)
	var p: Vector3 = M.corpos[id].global_position
	M._conta("ar_nasce", [id, p.x, p.y + 0.05, p.z, 0.0, f.arma, int(f.vidas)])
	_acerta(id)


## Depois de nascer ou comprar: munição, poções e forja certas na tela da pessoa.
func _acerta(id: int) -> void:
	var f: Dictionary = M.R.gente[id]
	M._so_para(id, "ar_z_eu", [int(f.dentes), f.pocoes.duplicate(), f.forja.duplicate()])
	for n in [f.arma, "pistola"]:
		M._corrige(id, n)


func nasceu(id: int) -> void:   # host, logo depois do R.nasce
	var f: Dictionary = M.R.gente[id]
	f.vida = float(f.get("vida_max", 100.0))
	if not f.bicho:
		_acerta(id)


# ---------------------------------------------------------------- apanhar (host)

func ganha(id: int, quanto: int) -> void:
	if not M.R.gente.has(id) or M.R.gente[id].bicho:
		return
	if dobro > 0.0:
		quanto *= 2
	M.R.gente[id].dentes += quanto
	M.R.gente[id].pontos += quanto
	M._placar_sujo = true
	M._so_para(id, "ar_z_dentes", [int(M.R.gente[id].dentes), quanto])


## Tiro de alguém num esqueleto, já conferido o ângulo e a distância pelo arena_main.
func tiro(alvo: int, autor: int, dano: float, nome: String, cabeca: bool, dir: Vector3, p: Vector3) -> void:
	var o: Osso = ossos.get(alvo)
	if o == null or not o.vivo or o.sai > 0.9:
		return
	var alto := p.y - o.global_position.y
	if Vector2(p.x - o.global_position.x, p.z - o.global_position.z).length() > 0.9 + 0.4 * o.esc or alto < -0.4 or alto > 1.9 * o.esc:
		return
	cabeca = cabeca and (alto > 0.85 * o.esc or o.tipo == "rasteja")
	var f: Dictionary = M.R.gente.get(autor, {})
	if f.get("forja", []).has(nome):
		dano *= OR.FORJA
	if f.get("pocoes", []).has("fermento"):
		dano *= 1.4
	if nome == "frigideira":
		dano *= 2.0 + onda * 0.35
	if cabeca and nome != "frigideira":
		dano *= OR.CABECA
	_apanha(o, autor, dano, nome, cabeca, dir)


func _apanha(o: Osso, autor: int, dano: float, nome: String, cabeca: bool, dir: Vector3) -> void:
	if mortal > 0.0 and o.tipo != "rei":
		dano = 1.0e6
	o.vida -= dano
	o.tranco = 1.0 if o.esc < 1.2 or dano > o.vida * 0.3 else 0.3
	if o.vida <= 0.0:
		_quebra(o, autor, nome, cabeca, dir * clampf(dano * 0.05, 1.5, 5.0))
	else:
		ganha(autor, OR.GANHA.acerto)
		M._conta("ar_z_doeu", [o.id, cabeca])


func _quebra(o: Osso, autor: int, nome: String, cabeca: bool, golpe: Vector3) -> void:
	if not o.vivo:
		return
	o.vivo = false
	restam = maxi(0, restam - 1)
	if M.R.gente.has(autor):
		M.R.gente[autor].abates += 1
		ganha(autor, OR.GANHA.chefe if o.tipo == "rei" else (OR.GANHA.frigideira if nome == "frigideira" else (OR.GANHA.cabeca if cabeca else OR.GANHA.corpo)))
	var em := o.global_position
	M._conta("ar_z_cai", [o.id, golpe, restam])
	if o.tipo == "pavio":
		_estouro(em + Vector3(0, 0.7, 0), autor)
	if o.tipo == "rei":
		_poe_premio("municao", em)
	elif autor != 0 and _soltei < 3 and randf() < 0.035 and em.y > -1.0:
		_soltei += 1
		_poe_premio(OR.PREMIOS.pick_random(), em)


func fere_em_volta(em: Vector3, raio: float, dano: float, autor: int) -> void:
	for o in ossos.values():
		var l: float = em.distance_to(o.global_position + Vector3(0, 0.6, 0))
		if o.vivo and l < raio:
			_apanha(o, autor, dano * lerpf(1.0, 0.35, l / raio), "abacaxi", false, (o.global_position - em).normalized() + Vector3(0, 0.8, 0))


# ---------------------------------------------------------------- prêmios, compras e socorro (host)

func _poe_premio(tipo: String, em: Vector3) -> void:
	_n_premio += 1
	M._conta("ar_z_premio", [_n_premio, tipo, em])


func _pega_premio(k: int, quem: int) -> void:
	var tipo: String = premios[k].tipo
	M._conta("ar_z_some", [k, quem])
	match tipo:
		"municao":
			for id in M.R.gente:
				_enche(id)
		"bomba":
			for o in ossos.values():
				if o.vivo and o.tipo != "rei":
					_quebra(o, 0, "", false, Vector3(0, 3, 0))
				elif o.vivo:
					o.vida -= o.vida * 0.3
			for id in M.R.gente:
				ganha(id, 400)
		"mortal": mortal = OR.DURA_PREMIO
		"dobro": dobro = OR.DURA_PREMIO
	M._conta("ar_z_efeito", [tipo])


func _enche(id: int) -> void:
	var f: Dictionary = M.R.gente[id]
	for n in [f.arma, "pistola"]:
		f.pente[n] = Dados.capacidade(n, f.pares)
		f.reserva[n] = int(Dados.ARMAS[n].reserva)
	f.abacaxis = int(Dados.ABACAXI.leva)
	if f.vivo:
		for n in [f.arma, "pistola"]:
			M._corrige(id, n)


func pedido(id: int, nome: String, a: Array) -> void:
	if not ativa or M.R.fase != "jogo" or not M.R.gente.has(id) or not M.R.gente[id].vivo or not M.corpos.has(id):
		return
	var f: Dictionary = M.R.gente[id]
	var eu_em: Vector3 = M._olho_de(id)
	if (a.size() != 1 and not (nome == "z_compra" and a.size() == 2)) or not a[0] is int:
		return
	match nome:
		"z_ajuda":
			var q: int = a[0]
			if M.R.gente.has(q) and not M.R.gente[q].vivo and float(M.R.gente[q].get("caido", 0.0)) > 0.0 and eu_em.distance_to(onde_caiu(q)) < 3.0:
				M.R.gente[q].ajuda = float(M.R.gente[q].ajuda) + 0.25 + 0.0875
				if M.R.gente[q].ajuda >= OR.LEVANTA:
					levanta(q, id)
		"z_compra":
			var k: int = a[0]
			if k < 0 or k >= postos.size() or eu_em.distance_to(postos[k].p) > 3.4:
				return
			var o: String = postos[k].tipo
			var alvo: String = f.arma
			if o == "forja" and a.size() == 2:
				if not a[1] is String or not a[1] in [f.arma, "pistola"]:
					return
				alvo = a[1]
			var custa := OR.preco(o, f.arma == o)
			if int(f.dentes) < custa or _de_nada(f, o, alvo):
				return
			f.dentes -= custa
			_entrega(id, f, o, k, alvo)
		"z_prega":
			var k: int = a[0]
			var t: Node3D = M.mapa.tabuas
			var agora := Time.get_ticks_msec()
			if t == null or k < 0 or k >= t.tem.size() or t.vaga(k) < 0 or eu_em.distance_to(t.dentro(k)) > 3.2 or agora - int(f.get("pregou_em", -9999)) < 550 / Engine.time_scale:
				return
			if ossos.values().any(func(o): return o.vivo and o.janela == k and o.trepa > 0.0):
				return
			f["pregou_em"] = agora
			M._conta("ar_z_tabua", [k, t.vaga(k), true, id])
			if int(f.get("pregou", 0)) < OR.PREGA_PAGA:   # tábua paga, mas só até um tanto por onda
				f["pregou"] = int(f.get("pregou", 0)) + 1
				ganha(id, OR.GANHA.tabua)
		"z_porta":
			var k: int = a[0]
			if not M.mapa.porta_fechada(k):
				return
			var d: Array = M.mapa.portas[k]
			if Vector2(eu_em.x - d[0], eu_em.z - d[1]).length() > 3.4 or int(f.dentes) < int(d[3]):
				return
			f.dentes -= int(d[3])
			M._conta("ar_z_porta", [k, id])
			_acerta(id)


## Comprar isto não mudaria nada?
static func _de_nada(f: Dictionary, o: String, alvo := "") -> bool:
	if o in OR.POCOES:
		return f.pocoes.has(o)
	if o == "forja":
		return f.forja.has(f.arma if alvo == "" else alvo)
	return false


func _entrega(id: int, f: Dictionary, o: String, k: int, alvo := "") -> void:
	match o:
		"municao": _enche(id)
		"ferro":
			f.pocoes.append(o)
			f.vida_max = Dados.VIDA * 2.0
			f.vida = f.vida_max
		"cafe", "fermento": f.pocoes.append(o)
		"pimenta":
			f.pocoes.append(o)
			f.rec_k = 0.55
		"forja":
			if alvo == "":
				alvo = f.arma
			f.forja.append(alvo)
			if alvo in Dados.DUPLAS and not f.pares.has(alvo):
				f.pares.append(alvo)
				f.rec_arma = ""
				M._mudou(true)
			_enche(id)
		"caixao":
			var ops := (Dados.PRINCIPAIS + Dados.DA_SORTE).filter(func(q): return q != f.arma)
			var saiu: String = ops.pick_random()
			M._conta("ar_z_caixao", [k, Regras.NOMES.find(saiu)])
			Net.after(self, SORTEIO, func():   # entrega quando o caixão termina de escolher
				if M.R.gente.get(id) != f or M.R.fase != "jogo":
					return
				if randf() < 0.18 and not f.forja.has(saiu) and not saiu in Dados.DUPLAS:   # sorte grande: já vem forjada
					f.forja.append(saiu)
				_arma_nova(id, f, saiu)
				_acerta(id))
		_:
			if f.arma == o:
				_enche(id)
			else:
				_arma_nova(id, f, o)
	M._conta("ar_z_comprou", [id, k])
	_acerta(id)


func _arma_nova(id: int, f: Dictionary, qual: String) -> void:
	f.arma = qual
	f.rec_arma = ""
	f.pente[qual] = Dados.capacidade(qual, f.pares)
	f.reserva[qual] = int(Dados.ARMAS[qual].reserva)
	M._mudou()
	M._conta("ar_z_arma", [id, Regras.NOMES.find(qual)])


# ---------------------------------------------------------------- rede: onde cada um está

func estados() -> PackedFloat32Array:
	var p := PackedFloat32Array()
	for o in ossos.values():
		if o.vivo:
			p.append_array([float(o.id), o.global_position.x, o.global_position.y, o.global_position.z, o.olhar.x])
	return p


func recebe(p: PackedFloat32Array) -> void:
	for k in range(0, p.size() - 4, 5):
		var o: Osso = ossos.get(int(p[k]))
		if o != null:
			o.net_p = Vector3(p[k + 1], p[k + 2], p[k + 3])
			o.net_giro = p[k + 4]


# ---------------------------------------------------------------- o que aconteceu (todos)

func acontece(kind: String, d: Array) -> void:
	match kind:
		"ar_z_comeca":
			var eram := postos
			postos = []
			if not M.manda():
				limpa()
			else:
				for q in eram:
					if q.get("no") != null:
						q.no.queue_free()
			ativa = true
			saldo = 500
			for q in d[0]:
				postos.append({"tipo": str(q[0]), "p": q[1], "giro": float(q[2]), "no": _barraca(str(q[0]), q[1], float(q[2]))})
			M.mapa.fecha_portas()
			if M.mapa.tabuas != null:
				M.mapa.tabuas.enche()
			for k in d[1]:
				M.mapa.abre_porta(int(k)).queue_free()
			_ronda()
			for c in M._caixas:
				c.no.visible = false
			tela.zera()
			tela.visible = true
		"ar_z_onda":
			onda = int(d[0])
			restam = int(d[1])
			tela.nova_onda(onda, OR.especial(onda), onda % OR.CHEFE == 0)
			Arma.toca(M, "sino", _ouvido() + Vector3(0, 4, 0), 0.0, 0.62, 20.0)
		"ar_z_paz":
			restam = 0
			tela.paz()
		"ar_z_nasce":
			if ossos.has(int(d[0])):
				return
			var o := Osso.new()
			o.local = M.manda()
			o.prepara(int(d[0]), OR.NOMES[int(d[1])], d[2], float(d[3]))
			if o.local:
				var n: int = M.R.gente.size()
				o.vida = OR.vida(onda) * float(o.d.vida) * (1.0 + 0.14 * (n - 1) if o.tipo == "rei" else 1.0)
				o.veloc = clampf(OR.veloc(onda) * float(o.d.veloc) * randf_range(0.75, 1.2), 0.8, 5.2)
				o.caminho = func(de: Vector3, ate: Vector3) -> PackedVector3Array: return M.mapa.caminho(de, ate)
			M.add_child(o)
			ossos[o.id] = o
			var cs: Array = o.d.chapeus
			ossada.poe_chapeu(o, cs[absi(o.id * 7) % cs.size()])
			if not Arma.longe(M, d[2], 18.0):
				Arma.Pistola.fumaca(M, d[2] + Vector3(0, 0.1, 0), 0.3, Color(0.4, 0.3, 0.2, 0.6), Vector3(0, 0.5, 0), 1.0)
				Arma.toca(M, "passo_areia", d[2], 0.0, 0.6, 5.0)
			if o.tipo == "rei":
				Arma.toca(M, "esqueleto", d[2] + Vector3(0, 1.5, 0), 6.0, 0.55, 25.0)
		"ar_z_muda":
			var o: Osso = ossos.get(int(d[0]))
			if o != null:
				o.muda(d[1])
				if not Arma.longe(M, d[1], 18.0):
					Arma.Pistola.fumaca(M, d[1] + Vector3(0, 0.1, 0), 0.3, Color(0.4, 0.3, 0.2, 0.6), Vector3(0, 0.5, 0), 1.0)
		"ar_z_bate":
			var o: Osso = ossos.get(int(d[0]))
			if o != null:
				o.bate = Osso.GOLPE
				Arma.toca(M, "ar", o.olho(), -4.0, 0.9 / o.esc, 4.0)
		"ar_z_acende":
			var o: Osso = ossos.get(int(d[0]))
			if o != null:
				o.aceso = 1.0
				Arma.toca(M, "chama", o.olho(), 0.0, 1.3, 6.0)
		"ar_z_doeu":
			var o: Osso = ossos.get(int(d[0]))
			if o != null:
				o.tranco = maxf(o.tranco, 0.7 if o.esc < 1.2 else 0.25)
				o.quente = 1.0
				Arma.toca(M, "osso", o.olho(), -3.0, randf_range(0.85, 1.1) / o.esc, 5.0)
		"ar_z_cai":
			var o: Osso = ossos.get(int(d[0]))
			restam = int(d[2])
			if o == null:
				return
			o.vivo = false
			var chao := _chao(o.global_position)
			ossada.desmonta(o, d[1], chao)
			Arma.toca(M, "osso_quebra", o.olho(), -2.0, randf_range(0.9, 1.15) / o.esc, 6.0)
			Arma.toca(M, "ossos_caem", o.global_position, -4.0, randf_range(0.9, 1.1), 5.0)
			if o.tipo == "rei":
				Arma.toca(M, "esqueleto_morre", o.olho(), 6.0, 0.6, 25.0)
			ossos.erase(o.id)
			o.queue_free()
		"ar_z_joga":
			var no: Node3D = _modelo("arena_osso_braco")
			M.add_child(no)
			no.global_position = d[0]
			no.scale = Vector3.ONE * 1.3
			_jogados.append({"p": d[0], "v": d[1], "no": no, "t": 0.0})
			Arma.toca(M, "ar", d[0], 0.0, 1.0, 5.0)
		"ar_z_premio":
			var no := _premio(str(d[1]))
			M.add_child(no)
			no.global_position = d[2] + Vector3(0, 0.55, 0)
			premios[int(d[0])] = {"tipo": str(d[1]), "p": d[2], "no": no, "t": 25.0}
			Arma.toca(M, "tinido", d[2], 0.0, 1.3, 7.0)
		"ar_z_some":
			var p: Dictionary = premios.get(int(d[0]), {})
			if not p.is_empty():
				p.no.queue_free()
				premios.erase(int(d[0]))
		"ar_z_efeito":
			if d[0] == "mortal":
				mortal = OR.DURA_PREMIO
			elif d[0] == "dobro":
				dobro = OR.DURA_PREMIO
			tela.premio(str(d[0]))
			Arma.toca(M, "moedas", _ouvido(), 0.0, 1.0, 10.0)
			if d[0] == "bomba":
				Arma.toca(M, "explosao", _ouvido() + Vector3(0, 3, 0), -2.0, 0.8, 20.0)
				M.jogador.treme(4.0)
		"ar_z_dentes":
			tela.mais(int(d[1]))
			saldo = int(d[0])
		"ar_z_eu":
			saldo = int(d[0])
			pocoes = d[1]
			forjadas = d[2]
			M.jogador.turbo = 1.18 if pocoes.has("cafe") else 1.0
			M.jogador.rec_k = 0.55 if pocoes.has("pimenta") else 1.0
			M.jogador.arma.forja(forjadas)
			if M.R.gente.has(M.eu):
				M.R.gente[M.eu].vida_max = Dados.VIDA * (2.0 if pocoes.has("ferro") else 1.0)
		"ar_z_arma":
			var id := int(d[0])
			var qual: String = Regras.NOMES[int(d[1])]
			if M.R.gente.has(id):
				M.R.gente[id].arma = qual
			if id == M.eu:
				M.jogador.arma_nova(qual)
			elif M.corpos.has(id):
				M.corpos[id].arma.troca(qual)
			if M.bichos.has(id):
				M.bichos[id].arma = qual
		"ar_z_comprou":
			if int(d[1]) < postos.size():
				var p: Dictionary = postos[int(d[1])]
				Arma.toca(M, "moedas", p.p + Vector3(0, 1, 0), 0.0, 1.0, 5.0)
				if p.tipo in OR.POCOES and M.corpos.has(int(d[0])):
					var arma_: Node3D = M.corpos[int(d[0])].arma
					if int(d[0]) == M.eu:
						M.jogador._rec = -1.0
					arma_.bebe(CORES[p.tipo])
				elif p.tipo == "forja":
					Arma.toca(M, "bate_metal", p.p + Vector3(0, 0.8, 0), 3.0, 0.9, 8.0)
					Arma.faiscas(M, p.p + Vector3(0, 0.95, 0), Vector3.UP, 14, Color(1, 0.7, 0.25))
		"ar_z_tabua":
			var t: Node3D = M.mapa.tabuas
			if t == null or int(d[0]) >= t.tem.size():
				return
			if d[2]:
				t.prega(int(d[0]), int(d[1]))
				if int(d[3]) == M.eu:
					Net.after(self, t.PREGA, func(): M.jogador.treme(0.7))
			else:
				t.arranca(int(d[0]), int(d[1]))
		"ar_z_trepa":
			if ossos.has(int(d[0])):
				ossos[int(d[0])].trepa = Osso.TREPA
		"ar_z_porta":
			_derruba(int(d[0]))
			_ronda()
			if int(d[1]) != M.eu:
				M.aviso(tr("%s abriu uma porta") % M.R.gente.get(int(d[1]), {}).get("nome", ""))
		"ar_z_caixao":
			_abre_caixao(int(d[0]), Regras.NOMES[int(d[1])])
		"ar_z_caiu":
			if M.R.gente.has(int(d[0])):
				M.R.gente[int(d[0])]["caido"] = float(d[1])
			if int(d[0]) == M.eu:
				tela.cai(float(d[1]), bool(d[2]))
			else:
				M.aviso("%s caiu!" % M.R.gente.get(int(d[0]), {}).get("nome", ""))
		"ar_z_foi":
			if M.R.gente.has(int(d[0])):
				M.R.gente[int(d[0])]["caido"] = 0.0


func _ouvido() -> Vector3:
	var c := get_viewport().get_camera_3d()
	return c.global_position if c != null else Vector3.ZERO


func _chao(p: Vector3) -> float:
	var h: Dictionary = M.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.4, 0), p - Vector3(0, 6, 0), 1))
	return h.position.y if not h.is_empty() else p.y


# ---------------------------------------------------------------- portas e recorde

func _ronda() -> void:   # os bichos da turma só passeiam por onde já abriu
	for b in M.bichos.values():
		b.ronda = M.mapa.pontos_de_ronda()


## A porta abre: as tábuas tombam para o outro lado, batem no chão e somem.
func _derruba(k: int) -> void:
	var mo: Node3D = M.mapa.abre_porta(k)
	if mo == null:
		return
	var em := mo.global_position
	Arma.toca(M, "bate_metal", em + Vector3(0, 1, 0), 0.0, 0.8, 8.0)
	Arma.toca(M, "madeira", em + Vector3(0, 1, 0), 3.0, 0.6, 10.0)
	if DisplayServer.get_name() == "headless":
		mo.queue_free()
		return
	Arma.faiscas(M, em + Vector3(0, 1.05, 0), Vector3.UP, 10, Color(1, 0.8, 0.35))
	var lado := 1.0 if (mo.global_transform.affine_inverse() * M.jogador.global_position).z < 0.0 else -1.0
	var tw := mo.create_tween()
	tw.tween_property(mo, "rotation:x", PI / 2.0 * lado, 0.75).as_relative().set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	tw.parallel().tween_property(mo, "position:y", 0.14, 0.75).as_relative()
	tw.tween_callback(func():
		Arma.toca(M, "madeira", em, 4.0, 0.8, 12.0)
		Arma.Pistola.fumaca(M, em + Vector3(0, 0.15, 0), 0.6, Color(0.5, 0.45, 0.4, 0.5), Vector3(0, 0.4, 0), 1.4))
	tw.tween_interval(2.2)
	tw.tween_property(mo, "position:y", -0.6, 1.2).as_relative()
	tw.tween_callback(mo.queue_free)


## A melhor noite de cada mapa, com quem estava. Cada computador guarda a sua; devolve {onda, turma, novo}.
func recorde() -> Dictionary:
	var chave := "ossos_" + str(M.mapa_nome)
	var velho: Dictionary = Settings.recordes.get(chave, {})
	if onda <= int(velho.get("onda", 0)) or not M.R.gente.has(M.eu):
		return {"onda": int(velho.get("onda", 0)), "turma": velho.get("turma", []), "novo": false}
	var turma: Array = []
	for g in M.R.gente.values():
		if not g.bicho:
			turma.append(str(g.nome))
	Settings.recordes[chave] = {"onda": onda, "turma": turma}
	Settings.save_settings()
	return {"onda": onda, "turma": turma, "novo": true}


# ---------------------------------------------------------------- barracas

func _modelo(n: String) -> Node3D:
	return (load("res://assets/models/%s.glb" % n) as PackedScene).instantiate()


## Barril com a coisa em cima, a cor dela e o preço. Quase tudo aqui já existia no jogo.
func _barraca(tipo: String, p: Vector3, giro: float) -> Node3D:
	var g := Node3D.new()
	add_child(g)
	g.global_position = p
	g.rotation.y = giro
	var corpo := StaticBody3D.new()
	corpo.collision_layer = 32   # só gente bate: os caminhos dos esqueletos não contam com as barracas
	corpo.collision_mask = 0
	var cs := CollisionShape3D.new()
	var cx := BoxShape3D.new()
	cx.size = Vector3(0.6, 1.0, 0.6) if tipo != "caixao" else Vector3(0.9, 0.5, 1.95)
	cs.shape = cx
	cs.position.y = cx.size.y / 2.0
	corpo.add_child(cs)
	g.add_child(corpo)
	var alto := 1.0
	var cor := Color(1, 0.8, 0.4)
	if tipo == "caixao":
		g.rotation.y = giro - PI / 2.0
		g.add_child(_modelo("arena_caixao"))
		var eixo := Node3D.new()
		eixo.name = "Eixo"
		eixo.position = Vector3(-0.43, 0.4, 0)
		eixo.add_child(_modelo("arena_caixao_tampa"))
		g.add_child(eixo)
		cor = Color(0.7, 0.4, 1)
		alto = 0.6
	elif tipo == "forja":
		var b := _modelo("arena_bigorna")
		b.scale = Vector3.ONE * 1.1
		g.add_child(b)
		cor = Color(1, 0.45, 0.12)
	elif tipo == "municao":
		var c := _modelo("arma_caixa_municao")
		c.scale = Vector3.ONE * 1.5
		g.add_child(c)
		cor = Color(0.6, 0.85, 0.4)
		alto = 0.6
	else:
		var b := _modelo("casa_barril")
		var a := AABB()
		for mi: MeshInstance3D in b.find_children("*", "MeshInstance3D", true, false):
			a = mi.transform * mi.get_aabb() if a.size == Vector3.ZERO else a.merge(mi.transform * mi.get_aabb())
		b.scale = Vector3.ONE * (0.85 / maxf(a.size.y, 0.1))
		g.add_child(b)
		if tipo in OR.POCOES:
			cor = CORES[tipo]
			var gr: Node3D = Arma.pocao(cor)
			gr.position = Vector3(0, 0.85, 0)
			gr.scale = Vector3.ONE * 1.8
			g.add_child(gr)
			alto = 1.35
		else:
			var gira := Node3D.new()
			gira.name = "Gira"
			gira.position = Vector3(0, 1.12, 0)
			var m: Node3D = Arma.faz(tipo)
			var am := AABB()
			for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
				am = mi.transform * mi.get_aabb() if am.size == Vector3.ZERO else am.merge(mi.transform * mi.get_aabb())
			m.position = -am.get_center() * 1.25
			m.scale = Vector3.ONE * 1.25
			gira.add_child(m)
			g.add_child(gira)
			alto = 1.3
	if DisplayServer.get_name() != "headless":
		var l := OmniLight3D.new()
		l.light_color = cor
		l.light_energy = 1.3
		l.omni_range = 3.4
		l.position = Vector3(0, alto + 0.3, 0.4)
		l.distance_fade_enabled = true
		l.distance_fade_begin = 16.0
		l.distance_fade_length = 6.0
		g.add_child(l)
	var r := Label3D.new()
	r.text = str(OR.VENDE[tipo][1])
	r.font_size = 48
	r.outline_size = 12
	r.pixel_size = 0.0032
	r.modulate = Color(1, 0.86, 0.45)
	r.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	r.position = Vector3(0, alto + 0.35, 0)
	r.visibility_range_begin = 2.6   # de perto o aviso da tela já diz o preço
	r.visibility_range_end = 14.0
	g.add_child(r)
	return g


const SORTEIO := 2.2   # segundos até a arma do caixão chegar na mão


func tw_sobe(gira: Node3D) -> void:   # a arma sobe girando, com luz roxa de dentro
	var l := OmniLight3D.new()
	l.light_color = Color(0.75, 0.45, 1)
	l.light_energy = 2.5
	l.omni_range = 3.0
	gira.add_child(l)
	var tw := gira.create_tween().set_parallel()
	tw.tween_property(gira, "position:y", 1.1, 1.6).set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_OUT)
	tw.tween_property(gira, "rotation:y", TAU * 1.5, 2.8)


func _abre_caixao(k: int, arma: String) -> void:
	if k >= postos.size() or DisplayServer.get_name() == "headless":
		return
	var g: Node3D = postos[k].no
	var eixo: Node3D = g.get_node("Eixo")
	Arma.toca(M, "madeira", g.global_position, 0.0, 0.7, 6.0)
	var gira := Node3D.new()
	g.add_child(gira)
	gira.position = Vector3(0, 0.4, 0)
	var tw := g.create_tween()
	tw.tween_property(eixo, "rotation:z", 1.42, 0.35).set_trans(Tween.TRANS_BACK)
	tw.tween_callback(func(): tw_sobe(gira))
	var ops: Array = Dados.PRINCIPAIS + Dados.DA_SORTE
	var i := randi() % ops.size()
	for q in 9:   # passa as armas uma por uma, cada vez mais devagar
		i += 1
		var esta: String = arma if q == 8 else ops[i % ops.size()]
		tw.tween_callback(func():
			for c in gira.get_children():
				if not c is OmniLight3D:
					c.queue_free()
			gira.add_child(Arma.faz(esta))
			Arma.toca(M, "tique" if q < 8 else "sino", g.global_position, -6.0 if q < 8 else -3.0, 1.0 + 0.06 * q, 5.0))
		tw.tween_interval(0.08 + 0.028 * q)
	tw.tween_interval(0.5)
	tw.tween_callback(gira.queue_free)
	tw.tween_property(eixo, "rotation:z", 0.0, 0.4).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


func _premio(tipo: String) -> Node3D:
	var g := Node3D.new()
	var m: Node3D
	var cor := Color(1, 0.8, 0.3)
	match tipo:
		"municao":
			m = _modelo("arma_caixa_municao")
			cor = Color(0.5, 1, 0.4)
		"mortal":
			m = _modelo("arena_osso_cranio")
			m.position.y = -0.2
			cor = Color(1, 0.35, 0.3)
		"dobro":
			m = _modelo("arena_osso_dente")
			m.scale = Vector3.ONE * 2.4
		_:
			m = _modelo("arma_abacaxi")
			m.scale = Vector3.ONE * 2.2
			cor = Color(1, 0.55, 0.15)
	g.add_child(m)
	if DisplayServer.get_name() != "headless":
		var l := OmniLight3D.new()
		l.light_color = cor
		l.light_energy = 2.0
		l.omni_range = 3.0
		g.add_child(l)
	return g


# ---------------------------------------------------------------- cada quadro

func _process(delta: float) -> void:
	if not ativa:
		return
	if DisplayServer.get_name() != "headless":
		ossada.desenha(ossos.values(), delta)
	if not M.manda():
		mortal = maxf(0.0, mortal - delta)
		dobro = maxf(0.0, dobro - delta)
	for j in _jogados:
		j.t += delta
		var antes: Vector3 = j.p
		j.v.y -= 9.8 * delta
		j.p += j.v * delta
		j.no.global_position = j.p
		j.no.rotate(Vector3(0.6, 0.2, 0.77).normalized(), delta * 14.0)
		if not M.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(antes, j.p, 1)).is_empty():
			j.fim = true
			Arma.toca(M, "osso", j.p, -4.0, 1.0, 4.0)
		if j.t > 4.0:
			j.fim = true
		if j.get("fim", false):
			j.no.queue_free()
	_jogados = _jogados.filter(func(j): return not j.get("fim", false))
	for p in premios.values():
		p.no.rotation.y += delta * 2.0
		p.no.position.y = p.p.y + 0.55 + sin(Time.get_ticks_msec() * 0.003) * 0.08
		if not M.manda():
			p.t -= delta
		p.no.visible = p.t > 6.0 or fmod(p.t, 0.4) > 0.16
	for p in postos:
		var g: Node = p.no.get_node_or_null("Gira")
		if g != null:
			g.rotation.y += delta * 0.8
	_vozes(delta)
	_meu_lado(delta)


func _vozes(delta: float) -> void:
	_voz_t -= delta
	if _voz_t > 0.0 or ossos.is_empty():
		return
	_voz_t = randf_range(0.7, 2.2)
	var o: Osso = ossos.values().pick_random()
	if not Arma.longe(M, o.global_position, 22.0):
		Arma.toca(M, "esqueleto", o.olho(), -5.0, randf_range(0.85, 1.2) / pow(o.esc, 0.8), 6.0)


## O que está ao alcance da mão: barraca (E compra) ou amigo caído (segurar E).
func _meu_lado(delta: float) -> void:
	perto = {}
	var j: Node3D = M.jogador
	var f: Dictionary = M.R.gente.get(M.eu, {})
	if j.vivo and M.R.fase == "jogo" and not f.is_empty():
		var melhor := 1.9
		for id in M.R.gente:
			var q: Dictionary = M.R.gente[id]
			if id != M.eu and not q.vivo and float(q.get("caido", 0.0)) > 0.0 and M.corpos.has(id):
				var l: float = j.global_position.distance_to(onde_caiu(id))
				if l < melhor:
					melhor = l
					perto = {"amigo": id, "nome": q.nome}
		if perto.is_empty():
			for k in postos.size():
				var l: float = j.global_position.distance_to(postos[k].p)
				if l < melhor:
					melhor = l
					var t: String = postos[k].tipo
					perto = {"posto": k, "tipo": t, "preco": OR.preco(t, f.arma == t), "dupla": t == "forja" and j.atual in Dados.DUPLAS and not j.atual in j.arma.pares, "tem": pocoes.has(t) or t == "forja" and forjadas.has(f.arma if j.atual == "frigideira" else j.atual), "municao": f.arma == t}
			for k in M.mapa.portas.size():
				var d: Array = M.mapa.portas[k]
				var l := Vector2(j.global_position.x - d[0], j.global_position.z - d[1]).length()
				if l < melhor and M.mapa.porta_fechada(k):
					melhor = l
					perto = {"porta": k, "preco": int(d[3]), "tem": false}
			if M.mapa.tabuas != null:
				for k in M.mapa.tabuas.tem.size():
					var l: float = j.global_position.distance_to(M.mapa.tabuas.dentro(k))
					if l < minf(melhor, 1.7) and M.mapa.tabuas.vaga(k) >= 0:
						melhor = l
						perto = {"janela": k, "faltam": 6 - M.mapa.tabuas.quantas(k)}
	for id in M.R.gente:
		var q: Dictionary = M.R.gente[id]
		if not M.manda() and float(q.get("caido", 0.0)) > 0.0:
			q.caido -= delta
	if perto.has("amigo") and M.prende_mouse and Teclas.segura(KEY_E) and not j.travado:
		_segura = minf(_segura + delta, OR.LEVANTA)
		_segura_env -= delta
		if _segura_env <= 0.0:
			_segura_env = 0.25
			M.pede("z_ajuda", [int(perto.amigo)])
	elif perto.has("janela") and M.prende_mouse and Teclas.segura(KEY_E) and not j.travado:
		_segura += delta
		if _segura >= PREGO:
			_segura = 0.0
			M.pede("z_prega", [int(perto.janela)])
	else:
		_segura = 0.0
		_segura_env = 0.0
	tela.poe({"onda": onda, "restam": restam, "saldo": saldo, "pocoes": pocoes, "mortal": mortal, "dobro": dobro, "perto": perto, "segura": _segura / (PREGO if perto.has("janela") else OR.LEVANTA), "vivo": j.vivo})


func tecla(k: int) -> bool:
	if k == KEY_E and (perto.has("posto") and not perto.tem or perto.has("porta")):
		if saldo >= int(perto.preco):
			var j: Node3D = M.jogador
			var pedido := [int(perto.get("porta", perto.get("posto", 0)))]
			if perto.get("tipo", "") == "forja" and j.atual != "frigideira":
				pedido.append(j.atual)
			M.pede("z_porta" if perto.has("porta") else "z_compra", pedido)
		else:
			tela.falta()
			Arma.toca(M, "sem_bala", _ouvido(), -4.0, 1.0, 3.0)
		return true
	return k == KEY_E


## Pontos para o minimapa.
func radar() -> Array:
	var pts: Array = []
	for p in postos:
		pts.append({"p": p.p, "cor": CORES.get(p.tipo, Color(1, 0.8, 0.35)) if p.tipo != "caixao" else Color(0.75, 0.45, 1)})
	for k in M.mapa.portas.size():
		if M.mapa.porta_fechada(k):
			pts.append({"p": Vector3(M.mapa.portas[k][0], 0, M.mapa.portas[k][1]), "cor": Color(0.75, 0.42, 0.2)})
	for p in premios.values():
		pts.append({"p": p.p, "cor": Color(0.5, 1, 0.5)})
	for o in ossos.values():
		if o.sai <= 0.0 and o.global_position.distance_to(M.jogador.global_position) < (17.0 if restam > 3 else 90.0):
			pts.append({"p": o.global_position, "cor": Color(1, 0.25, 0.2)})
	for id in M.R.gente:
		if id != M.eu and M.corpos.has(id) and (M.R.gente[id].vivo or float(M.R.gente[id].get("caido", 0.0)) > 0.0):
			pts.append({"p": M.corpos[id].global_position, "cor": Color(0.4, 0.8, 1) if M.R.gente[id].vivo else Color(1, 0.6, 0.1)})
	return pts
