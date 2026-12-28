## Esconde-esconde de objetos na arena: uns procuram, os outros viram coisas do cenário. Mora dentro do arena_main (M).
## Time 0 = procura, time 1 = objeto. O host espalha objetos de mentira, troca os lados a cada rodada e conta os pontos.
## Quem é achado passa a procurar. Atirar em objeto de verdade tira vida de quem atirou.
extends Node

const Regras := preload("res://scripts/arena/arena_regras.gd")
const Dados := preload("res://scripts/arena/arena_armas.gd")
const Arma := preload("res://scripts/arena/arena_arma.gd")
const Outro := preload("res://scripts/arena/arena_outro.gd")
const Moveis := preload("res://scripts/moveis.gd")
const Coisas := preload("res://scripts/coisas.gd")
const Tela := preload("res://scripts/arena/esconde_tela.gd")
const ESCONDE_T := 25.0          # para se esconder, com quem procura de olhos fechados
const PAUSA := 7.0               # entre as rodadas
const ASSOBIO := 30.0            # de quanto em quanto tempo o objeto solta um barulho sozinho
const FALSOS := {"oeste": 44, "vegas": 50, "sombrio": 44, "casa": 60}
const CAMADA := Outro.OBJETO               # objetos de mentira e disfarces: seguram quem procura, mas não bala nem caminho de bicho
## [modelo, tamanho]: o número na lista é o que vai na rede
const TIPOS := {
	"oeste": [["casa_barril", 1.0], ["casa_caixote", 1.0], ["casa_feno", 0.8], ["casa_cacto", 0.8], ["casa_cadeira", 1.0], ["banqueta", 0.8], ["arena_bigorna", 1.0], ["arena_rocha", 0.7], ["casa_tronco_banco", 0.8], ["chapeu_cauboi", 1.6], ["garrafa_3", 1.8], ["porao_caixotes", 0.8]],
	"vegas": [["caca_niquel", 0.9], ["cadeira", 0.8], ["banqueta", 0.8], ["vaso_planta", 0.8], ["mesinha", 0.8], ["poltrona", 0.8], ["casa_abajur", 1.3], ["jukebox", 0.8], ["coisa_pelucia_urso", 2.2], ["garrafa_5", 1.8], ["casa_radio", 1.3], ["casa_barril", 0.9]],
	"sombrio": [["arena_lapide_a", 1.0], ["arena_lapide_b", 1.0], ["arena_abobora", 1.2], ["casa_barril", 1.0], ["casa_caixote", 1.0], ["arena_rocha", 0.7], ["casa_criado_mudo", 1.0], ["casa_cadeira", 1.0], ["casa_abajur", 1.3], ["arena_caixao", 0.8], ["porao_caixotes", 0.8], ["chapeu_bruxo", 1.6]],
	"casa": [["cadeira", 0.8], ["poltrona", 0.8], ["vaso_planta", 0.8], ["mesinha", 0.8], ["casa_criado_mudo", 1.0], ["banqueta", 0.8], ["casa_abajur", 1.3], ["casa_barril", 0.9], ["casa_caixote", 0.9], ["casa_radio", 1.3], ["coisa_pelucia_urso", 2.2], ["garrafa_2", 1.8], ["coisa_pelucia_sapo", 2.2], ["cesta", 1.0]]}
const SONS := ["mola", "bonk", "esquisito", "sino", "tinido"]

var M: Node
var ativa := false
var fase := ""                   # esconde, procura, pausa
var rodada := 0
var total := 0
var falsos: Array = []           # [{k, p, giro, no, caixa}]
var veste := {}                  # id → número do objeto
var tela: Control
var _pacote := PackedFloat32Array()
var _raiz: Node3D
var _moldes := {}                # modelo → [cena pronta, AABB]
var _ja := {}                    # id → quantas vezes já procurou
var _nota := {}                  # bicho que procura → {objeto: até quando está desconfiado}
var _olha_t := 0.0
var _apito := {}                 # id → segundos para o próximo barulho
var _cd := {}                    # id → espera para provocar ou trocar
var _trocas := {}
var _seg := {}                   # id → segundos escondido nesta rodada
var _mente := {}                 # bicho escondido → {para, giro, t, k}
var _palpite := {}               # bicho que procura → espera para atirar numa coisa qualquer
var _espera := 0.0               # o mapa ainda não sabe os caminhos
var _meu_giro := 0.0


func monta(dono: Node) -> void:
	M = dono
	tela = Tela.new()
	M._camada.add_child(tela)
	M._camada.move_child(tela, 1)
	tela.visible = false


func tipos() -> Array:
	return TIPOS.get(M.mapa_nome, TIPOS.oeste)


func _exit_tree() -> void:
	for m in _moldes.values():
		m[0].free()


# ---------------------------------------------------------------- os objetos

## O modelo com os pés no zero, no meio e já no tamanho; e a caixa que ele ocupa.
func molde(k: int) -> Array:
	var t: Array = tipos()[clampi(k, 0, tipos().size() - 1)]
	var n: String = t[0]
	if not _moldes.has(n):
		var m: Node3D
		if n.begins_with("coisa_"):
			m = Coisas.modelo(n.trim_prefix("coisa_"))
		else:
			m = Moveis.model(n)
			if n.begins_with("arena_") and m != null:
				for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
					for s in mi.mesh.get_surface_count():
						mi.set_surface_override_material(s, M.mapa.material(mi.mesh.surface_get_material(s)))
		if m == null:
			push_error("sem o modelo " + n)
			m = Node3D.new()
		var g := Node3D.new()
		g.add_child(m)
		m.scale *= float(t[1])
		var c := _caixa(g, Transform3D.IDENTITY)
		var meio := c.get_center()
		m.position -= Vector3(meio.x, c.position.y, meio.z)
		_moldes[n] = [g, AABB(Vector3(-c.size.x / 2, 0, -c.size.z / 2), c.size)]
	return _moldes[n]


static func _caixa(no: Node, x: Transform3D) -> AABB:
	var out := AABB()
	for c in no.get_children():
		if not c is Node3D:
			continue
		var y: Transform3D = x * c.transform
		var q := _caixa(c, y)
		if c is MeshInstance3D and c.mesh != null:
			var a: AABB = y * (c as MeshInstance3D).get_aabb()
			q = a if q.size == Vector3.ZERO else q.merge(a)
		if q.size != Vector3.ZERO:
			out = q if out.size == Vector3.ZERO else out.merge(q)
	return out


func _poe_falsos(p: PackedFloat32Array) -> void:
	_tira_falsos()
	_pacote = p
	_raiz = Node3D.new()
	add_child(_raiz)
	for i in range(0, p.size() - 4, 5):
		var k := int(p[i])
		var m := molde(k)
		var no: Node3D = m[0].duplicate()
		no.add_child(Outro.casco(m[1]))
		_raiz.add_child(no)
		no.position = Vector3(p[i + 1], p[i + 2], p[i + 3])
		no.rotation.y = p[i + 4]
		falsos.append({"k": k, "p": no.position, "giro": p[i + 4], "no": no, "caixa": m[1]})


func _tira_falsos() -> void:
	falsos.clear()
	_pacote = PackedFloat32Array()
	if _raiz != null:
		_raiz.queue_free()
		_raiz = null


## Um canto onde esta caixa cabe: encostada numa parede, com passagem livre na frente. {} = não achou.
func canto(c: AABB, perto := Vector3.INF, raio := 0.0) -> Dictionary:
	var esp: PhysicsDirectSpaceState3D = M.get_world_3d().direct_space_state
	for _k in 60:
		var p: Vector3 = M.mapa.ponto_solto()
		if perto != Vector3.INF and p.distance_to(perto) > raio:
			continue
		var h := esp.intersect_ray(PhysicsRayQueryParameters3D.create(p + Vector3(0, 0.6, 0), p + Vector3(0, -0.8, 0), 1))
		if h.is_empty() or (h.normal as Vector3).y < 0.98:
			continue
		p = h.position
		var alto := Vector3(0, 0.35, 0)
		var a := randf() * TAU
		for i in 4:
			var d := Vector3(sin(a + i * PI / 2), 0, cos(a + i * PI / 2))
			var bate := esp.intersect_ray(PhysicsRayQueryParameters3D.create(p + alto, p + alto + d * 2.2, 1))
			if bate.is_empty() or absf((bate.normal as Vector3).y) > 0.1:
				continue
			var n: Vector3 = bate.normal
			var q: Vector3 = bate.position + n * (c.size.z / 2.0 + 0.04) - alto
			var giro := atan2(n.x, n.z)
			var l := n.cross(Vector3.UP)
			var frente := esp.intersect_ray(PhysicsRayQueryParameters3D.create(q + alto, q + alto + n * (c.size.z / 2.0 + 1.25), 1))
			if not frente.is_empty():
				continue
			var vao := 0
			for s in [-1.0, 1.0]:
				if not esp.intersect_ray(PhysicsRayQueryParameters3D.create(q + alto, q + alto + l * s * (c.size.x / 2.0 + 0.9), 1)).is_empty():
					vao += 1
			if vao == 2 or esp.intersect_ray(PhysicsRayQueryParameters3D.create(q + Vector3(0, 0.3, 0), q + Vector3(0, -0.15, 0), 1)).is_empty():
				continue
			if _cabe(c, q, giro):
				return {"p": q, "giro": giro}
	return {}


func _cabe(c: AABB, p: Vector3, giro: float) -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	var s := BoxShape3D.new()
	s.size = c.size * Vector3(0.96, 0.9, 0.96)
	q.shape = s
	q.collision_mask = 1 | CAMADA
	q.transform = Transform3D(Basis(Vector3.UP, giro), p + Vector3(0, c.size.y / 2.0 + 0.06, 0))
	if not M.get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty():
		return false
	for f in falsos:
		if (f.p as Vector3).distance_to(p) < (f.caixa.size.length() + c.size.length()) * 0.32:
			return false
	return true


func _espalha() -> PackedFloat32Array:
	_tira_falsos()
	var out := PackedFloat32Array()
	var n: int = FALSOS.get(M.mapa_nome, 44)
	for i in n:
		var k := i % tipos().size()
		var c: AABB = molde(k)[1]
		var l := canto(c)
		if l.is_empty():
			continue
		falsos.append({"p": l.p, "caixa": c})   # só para o próximo não cair em cima
		out.append_array([float(k), l.p.x, l.p.y, l.p.z, float(l.giro)])
	return out


# ---------------------------------------------------------------- partida (host)

func comeca() -> void:
	limpa()
	ativa = true
	rodada = 0
	total = int(M.R.regras.rodadas)
	_ja.clear()
	for id in M.R.gente:
		M.R.gente[id].erase("vida_max")
		M.R.gente[id].volta = INF
		M.R.gente[id].time = 1
	_espera = 0.25


func _nova_rodada() -> void:
	rodada += 1
	var ids: Array = M.R.gente.keys()
	ids.shuffle()
	ids.sort_custom(func(a, b): return int(_ja.get(a, 0)) < int(_ja.get(b, 0)))   # procura quem procurou menos
	var n := clampi(roundi(ids.size() / 4.0), 1, maxi(1, ids.size() - 1))
	for i in ids.size():
		var f: Dictionary = M.R.gente[ids[i]]
		f.time = 0 if i < n else 1
		f.vivo = false
		f.volta = 0.35 if M._prontos.has(ids[i]) else INF
		if i < n:
			_ja[ids[i]] = int(_ja.get(ids[i], 0)) + 1
	_nota.clear()
	_mente.clear()
	_seg.clear()
	_apito.clear()
	_trocas.clear()
	fase = "esconde"
	M.R.tempo = ESCONDE_T
	var p := _espalha()
	M._conta("ar_e_rodada", [rodada, total, p])
	M._mudou(true)
	M._manda_placar()


func escondidos() -> Array:
	return M.R.gente.keys().filter(func(id): return int(M.R.gente[id].time) == 1)


func _fim_da_rodada() -> void:
	fase = "pausa"
	M.R.tempo = PAUSA
	var sobraram := escondidos()
	for id in sobraram:
		M.R.gente[id].pontos += 3
	M._conta("ar_e_fim", [sobraram.size(), sobraram])
	M._manda_placar()


func mando(delta: float) -> void:
	if not ativa or M.R.fase != "jogo":
		return
	if _espera > 0.0:
		_espera -= delta
		if _espera <= 0.0:
			if not M.mapa.pronto():
				_espera = 0.2
				return
			_nova_rodada()
		return
	for id in _cd.keys():
		_cd[id] = float(_cd[id]) - delta
	match fase:
		"esconde":
			for id in M.R.gente:
				M.R.gente[id].protegido = 1.0
			if M.R.tempo <= 0.0:
				fase = "procura"
				M.R.tempo = float(M.R.regras.minutos) * 60.0
				for id in M.R.gente:
					M.R.gente[id].protegido = 0.0
					_apito[id] = ASSOBIO * randf_range(0.7, 1.1)
				M._conta("ar_e_vale", [])
				M._manda_placar()
		"procura":
			for id in escondidos():
				var f: Dictionary = M.R.gente[id]
				if not f.vivo:
					continue
				_seg[id] = float(_seg.get(id, 0.0)) + delta
				if _seg[id] >= 15.0:
					_seg[id] = 0.0
					f.pontos += 1
					M._placar_sujo = true
				_apito[id] = float(_apito.get(id, ASSOBIO)) - delta
				if _apito[id] <= 0.0:
					_barulho(id)
			if escondidos().is_empty() or M.R.tempo <= 0.0:
				_fim_da_rodada()
		"pausa":
			if M.R.tempo <= 0.0:
				if rodada >= total or M.R.gente.size() < 2:
					M._acaba()
				else:
					_nova_rodada()
	_pensa(delta)


func _barulho(id: int) -> void:
	_apito[id] = ASSOBIO * randf_range(0.85, 1.15)
	if not M.corpos.has(id):
		return
	M._conta("ar_e_som", [id, randi() % SONS.size()])
	for b in M.bichos:
		if int(M.R.gente[b].time) == 0:
			M.bichos[b].escuta(M.corpos[id].global_position, 22.0)


## Quem pode atirar agora: só quem procura, e só depois do sinal.
func pode_atirar(id: int) -> bool:
	return fase == "procura" and int(M.R.gente[id].time) == 0


## Atirou e não acertou ninguém escondido: dói em quem atirou.
func errou(id: int, nome: String) -> void:
	var a: Dictionary = Dados.ARMAS[nome]
	var custo := 2.0 if nome == "frigideira" else clampf(float(a.dano) * int(a.bagos) * 0.12, 2.0, 9.0)
	if M.R.gente[id].bicho:
		custo *= 0.3
	var c: Vector3 = M.corpos[id].global_position
	M._fere(id, 0, custo, "", false, Vector3(0, 2.5, 0), c + Vector3(0, 0.7, 0))


func caiu(alvo: int, autor: int) -> void:
	var f: Dictionary = M.R.gente[alvo]
	if int(f.time) != 1:
		return
	f.time = 0       # achado: volta procurando
	veste.erase(alvo)
	if M.R.gente.has(autor) and autor != alvo:
		M.R.gente[autor].pontos += 2    # com o 1 da queda, 3
	M._mudou(true)


func lugar(id: int) -> Dictionary:
	if int(M.R.gente[id].time) == 0:
		return M.mapa.nascer[posmod(id, M.mapa.nascer.size())] if fase == "esconde" else M.mapa.nascer.pick_random()
	return {"p": M.mapa.ponto_solto() + Vector3(0, 0.08, 0), "giro": randf() * TAU}


func pedido(id: int, nome: String, a: Array) -> void:
	if not ativa or not M.R.gente[id].vivo or int(M.R.gente[id].time) != 1 or fase == "pausa" or float(_cd.get(id, 0.0)) > 0.0:
		return
	if nome == "e_vira" and a.size() == 1 and (a[0] is int or a[0] is float) and is_finite(float(a[0])):
		if fase == "procura":
			if int(_trocas.get(id, 0)) >= 3:
				M._so_para(id, "ar_e_nao", [])
				return
			_trocas[id] = int(_trocas.get(id, 0)) + 1
		_cd[id] = 0.35
		_vira(id, posmod(int(a[0]), tipos().size()))
	elif nome == "e_provoca" and fase == "procura":
		_cd[id] = 8.0
		M.R.gente[id].pontos += 1
		M._placar_sujo = true
		_barulho(id)


## Vida pelo tamanho: coisinha pequena é difícil de ver e cai rápido.
func _vira(id: int, k: int) -> void:
	var f: Dictionary = M.R.gente[id]
	var antes := float(f.vida) / maxf(1.0, float(f.get("vida_max", Dados.VIDA)))
	f.vida_max = roundf(clampf(20.0 + 62.0 * (molde(k)[1] as AABB).size.length(), 35.0, 140.0))
	f.vida = f.vida_max * antes
	veste[id] = k
	M._conta("ar_e_vira", [id, k, f.vida_max])


## Nasceu alguém (host, logo depois do ar_nasce).
func nasceu(id: int) -> void:
	var f: Dictionary = M.R.gente[id]
	f.abacaxis = 0
	f.erase("vida_max")
	for n in f.reserva:
		if n != "frigideira":
			f.reserva[n] = 999
	f.vida = float(Dados.VIDA)
	if int(f.time) == 1:
		_vira(id, randi() % tipos().size())
	else:
		veste.erase(id)
		f.protegido = 0.0


# ---------------------------------------------------------------- bichos (host)

func inimigos_de(id: int) -> Array:
	var out: Array = []
	if fase == "procura" and int(M.R.gente[id].time) == 0:
		for o in _nota.get(id, {}):
			if M.R.gente.has(o) and M.R.gente[o].vivo and int(M.R.gente[o].time) == 1 and M.corpos.has(o) and float(_nota[id][o]) > M.R.agora:
				out.append({"id": o, "no": M.corpos[o]})
	return out


func _pensa(delta: float) -> void:
	_olha_t -= delta
	var olha := _olha_t <= 0.0
	if olha:
		_olha_t = 0.25
	for id in M.bichos:
		var b: Node = M.bichos[id]
		if not M.R.gente[id].vivo:
			continue
		var some := int(M.R.gente[id].time) == 1
		b.foge = some
		if some:
			b.parado = fase == "pausa"
			_mente_de(id, b, delta)
			continue
		b.parado = fase != "procura"
		if b.parado:
			continue
		if olha:
			var n: Dictionary = _nota.get_or_add(id, {})
			for o in escondidos():
				if not M.R.gente[o].vivo or not M.corpos.has(o):
					continue
				var c: Node3D = M.corpos[o]
				var d: float = c.global_position.distance_to(b.corpo.global_position)
				if d > 16.0 or not b.ve(c):
					continue
				var v: Vector3 = c.velocity if c.get("andar") == null else c.andar
				var sabe: bool = float(n.get(o, -1.0)) > M.R.agora
				if Vector2(v.x, v.z).length() > 0.7 or (sabe and d < 11.0 and randf() < 0.93) or (d < 3.4 and randf() < [0.012, 0.028, 0.05][b.nivel]):
					n[o] = M.R.agora + 2.2
		# palpite: de vez em quando atira numa coisa qualquer que está perto
		_palpite[id] = float(_palpite.get(id, randf_range(5.0, 11.0))) - delta
		if _palpite[id] <= 0.0 and not b.vendo:
			_palpite[id] = randf_range(5.0, 12.0)
			for f in falsos:
				var alvo: Vector3 = f.p + Vector3(0, f.caixa.size.y * 0.5, 0)
				if alvo.distance_to(b.corpo.global_position) < 6.0 and M.livre(b.corpo.olho(), alvo):
					b._olha = alvo - Vector3(0, 0.9, 0)
					b._espia = 1.3
					var qual: String = b.corpo.arma.tipo
					Net.after(self, 0.95, func():
						if ativa and is_instance_valid(b) and M.bichos.has(id) and b.corpo.vivo and qual == b.corpo.arma.tipo:
							M._bicho_atira(qual, b.corpo.olho(), (alvo - b.corpo.olho()).normalized(), id))
					break


## Bicho escondido: acha um canto, vai até lá e fica quieto. Se apanha, foge para outro.
func _mente_de(id: int, b: Node, delta: float) -> void:
	var m: Dictionary = _mente.get_or_add(id, {"para": Vector3.INF, "giro": 0.0, "t": 0.0, "vida": 999.0, "quieto": 0.0})
	var vida := float(M.R.gente[id].vida)
	if vida < float(m.vida) - 1.0 and m.quieto > 0.0 and randf() < 0.85:
		m.para = Vector3.INF
		m.t = 0.0
	m.vida = vida
	m.t -= delta
	if m.para == Vector3.INF:
		if m.t > 0.0 or not veste.has(id):
			return
		m.t = 0.5
		var l := canto(molde(veste[id])[1], b.corpo.global_position, 26.0)
		if l.is_empty():
			return
		m.para = l.p
		m.giro = l.giro
		m.quieto = 0.0
		m.t = 14.0
		b._rota_t = 0.0
		b._fim = Vector3.INF
		b.vai_para(l.p)
		return
	if m.quieto > 0.0:
		m.quieto += delta
		b.corpo.olhar.x = lerp_angle(b.corpo.olhar.x, m.giro, clampf(delta * 6.0, 0.0, 1.0))
		if m.quieto > 45.0 and randf() < delta * 0.02:   # cansou de ficar parado
			m.para = Vector3.INF
		return
	if b.chegou() or m.t <= 0.0:
		var c: Vector3 = b.corpo.global_position
		if Vector2(c.x - m.para.x, c.z - m.para.z).length() < 1.6 and M.livre(c + Vector3(0, 0.4, 0), m.para + Vector3(0, 0.4, 0)):
			b.corpo.global_position = c.move_toward(m.para, delta * 2.0)
			if c.distance_to(m.para) < 0.06 or m.t < -1.0:
				m.quieto = 0.01
		elif m.t <= 0.0:
			m.quieto = 0.01   # não deu para chegar: fica onde está
		elif b.chegou():
			b._rota_t = 0.0
			b._fim = Vector3.INF
			b.vai_para(m.para)


# ---------------------------------------------------------------- todos

func pacote() -> Dictionary:
	return {"rodada": rodada, "total": total, "fase": fase, "falsos": _pacote, "veste": veste, "vidas": _vidas()}


func _vidas() -> Dictionary:
	var out := {}
	for id in veste:
		if M.R.gente.has(id):
			out[id] = float(M.R.gente[id].get("vida_max", Dados.VIDA))
	return out


## Cheguei com a rodada andando.
func le(d: Dictionary) -> void:
	if ativa or (d.get("falsos", PackedFloat32Array()) as PackedFloat32Array).is_empty():
		return
	acontece("ar_e_rodada", [d.rodada, d.total, d.falsos])
	fase = str(d.fase)
	for id in d.veste:
		acontece("ar_e_vira", [id, d.veste[id], float(d.vidas.get(id, 100.0))])


func limpa() -> void:
	_tira_falsos()
	for id in M.corpos:
		M.corpos[id].despe()
	veste.clear()
	for c in M._caixas:
		c.no.visible = true
	for b in M.bichos.values():
		b.foge = false
	ativa = false
	fase = ""
	tela.visible = false
	M.jogador.collision_mask = 1 | 32


func acontece(kind: String, d: Array) -> void:
	match kind:
		"ar_e_rodada":
			ativa = true
			rodada = int(d[0])
			total = int(d[1])
			fase = "esconde"
			veste.clear()
			for id in M.corpos:
				M.corpos[id].despe()
			M._some_todos()
			M._morto_por = 0
			M._abrindo = true
			_poe_falsos(d[2])
			for c in M._caixas:
				c.no.visible = false
			tela.visible = true
			tela.zera()
		"ar_e_vale":
			fase = "procura"
			tela.anuncia("Valendo!", Color(1, 0.85, 0.4), 1.4)
			_som_tela("gongo")
		"ar_e_vira":
			var id := int(d[0])
			veste[id] = int(d[1])
			if M.R.gente.has(id):
				M.R.gente[id].vida_max = float(d[2])
			_poe_veste(id)
		"ar_e_nao":
			M.aviso("Acabaram as trocas")
		"ar_e_som":
			var id := int(d[0])
			if M.corpos.has(id):
				Arma.toca(M, SONS[posmod(int(d[1]), SONS.size())], M.corpos[id].global_position + Vector3(0, 0.4, 0), 2.0, 1.0, 5.0)
		"ar_e_fim":
			fase = "pausa"
			for id in M.corpos:
				M.corpos[id].despe()
			veste.clear()
			var n := int(d[0])
			tela.anuncia("Acharam todo mundo!" if n == 0 else ("Sobrou 1 escondido!" if n == 1 else tr("Sobraram %d escondidos!") % n), Color(1, 0.85, 0.4), 4.0)
			_som_tela("palmas")


func _som_tela(n: String) -> void:
	var c: Camera3D = M.get_viewport().get_camera_3d()
	if c != null:
		Arma.toca(M, n, c.global_position, -8.0)


func _poe_veste(id: int) -> void:
	if not M.corpos.has(id) or not veste.has(id) or not M.corpos[id].vivo or int(M.R.gente.get(id, {}).get("time", 1)) == 0:
		return
	var m := molde(veste[id])
	M.corpos[id].disfarca(m[0].duplicate(), m[1], id)
	Arma.estrelas(M, M.corpos[id].global_position + Vector3(0, 0.4, 0), 4)


## Um corpo acabou de nascer na minha tela (todos).
func nasceu_aqui(id: int) -> void:
	var f: Dictionary = M.R.gente[id]
	if id == M.eu:
		var j: Node = M.jogador
		j.abacaxis = 0
		for n in j.reserva:
			j.reserva[n] = 999
		j.collision_mask = 1 | 32 | (CAMADA if int(f.time) == 0 else 0)
		if fase == "esconde":
			tela.anuncia("Você procura" if int(f.time) == 0 else "Esconda-se!", Regras.CORES[int(f.time)].lightened(0.3) if int(f.time) >= 0 else Color.WHITE, 2.2)
	if int(f.time) == 0:   # foi achado: agora procura
		veste.erase(id)
	if veste.has(id):
		_poe_veste(id)


## Eu estou de olhos fechados?
func cego() -> bool:
	return ativa and fase == "esconde" and int(M.R.gente[M.eu].time) == 0


## Objeto de mentira na mira, ou -1.
func na_mira() -> int:
	var c: Camera3D = M.jogador.camera
	var melhor := -1
	var nota := 0.93
	for f in falsos:
		var alvo: Vector3 = f.p + Vector3(0, f.caixa.size.y * 0.5, 0)
		if alvo.distance_to(M.jogador.global_position) > 4.5:
			continue
		var q: float = (alvo - c.global_position).normalized().dot(-c.global_basis.z)
		if q > nota:
			nota = q
			melhor = int(f.k)
	return melhor


func tecla(k: int) -> bool:
	if M.jogador.disfarce == null:
		return false
	match k:
		KEY_E, KEY_F:
			var alvo := na_mira()
			if alvo >= 0:
				M.pede("e_vira", [alvo])
			return true
		KEY_Q:
			M.pede("e_vira", [int(veste.get(M.eu, 0)) + 1])
			return true
		KEY_T:
			M.pede("e_provoca", [])
			return true
	return false


func _process(_delta: float) -> void:
	if not ativa or not M.R.gente.has(M.eu):
		return
	tela.visible = M.R.fase == "jogo"
	var eu_some := int(M.R.gente[M.eu].time) == 1
	for id in M.corpos:
		if id != M.eu:
			M.corpos[id].sem_nome = M.corpos[id].disfarce != null and not eu_some
	var falta: int = M.R.gente.values().filter(func(f): return int(f.time) == 1).size()
	tela.poe({"rodada": rodada, "total": total, "faltam": falta, "some": eu_some, "cego": cego(), "tempo": M.R.tempo, "fase": fase, "disfarcado": M.jogador.disfarce != null and M.jogador.vivo, "mira": M.jogador.disfarce != null and na_mira() >= 0})
