## Donos da Praça: tudo o que fica em cima da mesa (tabuleiro, peões, dados, notas, sobrados, plaquinhas) e as animações.
## A cena chama toca(lista) com o que aconteceu e, no fim, monta(estado), que deixa tudo exatamente como o host mandou.
## Este nó fica no centro da mesa, com y = 0 no tampo. Mãos: só a direita de quem joga os dados, com eles na palma.
extends Node3D

const Dados := preload("res://scripts/donos/donos_dados.gd")
const Moveis := preload("res://scripts/moveis.gd")
const Voo := preload("res://scripts/voo.gd")
const Sfx := preload("res://scripts/sfx.gd")
const Pistola := preload("res://scripts/pistola.gd")
const Pegada := preload("res://scripts/pegada.gd")
const UITheme := preload("res://scripts/ui/ui_theme.gd")

const TOPO := 0.03               # altura do tabuleiro
const CANTO := 0.55              # do centro até o meio das casas
const LADO := 0.9 / 7.0          # largura de uma casa
const DADO := 0.035
## Os dois dados lado a lado na concha da mão (pegada.gd fecha os dedos em volta sem entrar neles).
const PEGA := {"formas": [[Vector3(-0.0165, 0, 0), Vector3(0.0165, 0, 0), 0.0175]], "jeito": "palma"}
const ANDAR := 0.03
const FORA_OBRA := -0.078        # onde fica cada coisa na casa, do meio para fora
const FORA_PLACA := 0.084
const BANCO := Vector3(0.29, TOPO, 0.29)
const BARALHO := Vector3(-0.29, TOPO, -0.29)
const VALORES := [5, 10, 50, 100, 500]   # as notas que existem
## Cor de cada jogador: disco do peão e plaquinhas.
const CORES := [Color(0.9, 0.22, 0.2), Color(0.2, 0.52, 0.95), Color(0.25, 0.75, 0.35), Color(0.98, 0.78, 0.15), Color(0.72, 0.36, 0.9), Color(0.98, 0.5, 0.15)]
const MAXIMO := 2.8              # segundos, no máximo, para mostrar uma jogada
const DURA := {"dados": 1.35, "paga": 0.5, "compra": 0.5, "leilao": 0.55, "obra": 0.3, "penhor": 0.25, "carta": 1.5, "preso": 0.7, "solto": 0.3, "troca": 0.7, "faliu": 0.8, "fim": 0.5}

var vel := 1.0                   # velocidade de agora (_base × pressa)
var pressa := 1.0:               # 1 = normal; a cena aumenta quando a fila cresce
	set(v):
		pressa = v
		vel = _base * v
var _base := 1.0
var quem_anda := -1              # peão que está andando agora (a câmera segue)
var eu := -1                     # meu número no jogo
var lugares: Array = []          # nó da cadeira de cada jogador
var bonecos := Callable()        # número do jogador → boneco (ou null)
var olho := Callable()           # → câmera que está valendo
var na_carta := Callable()       # chamada quando a fofoca vira
var peoes: Array = []
var _casa: Array = []            # onde cada peão está desenhado
var _preso: Array = []
var _fora: Array = []
var _pilhas: Array = []
var _pilha_n: Array = []
var _dono: Array = []
var _nivel: Array = []
var _penhor: Array = []
var _placas: Array = []
var _obras: Array = []
var _dados: Array = []
var _mao := {}
var _martelo: Node3D
var _leiloando := false
var _seta: MeshInstance3D
var _luz: MeshInstance3D
var _vez := -1
var _t := 0.0
static var _caixas := {}


func _ready() -> void:
	process_priority = -6        # a mão é decidida antes de os bonecos se mexerem
	for k in Dados.CASAS:
		_dono.append(-1)
		_nivel.append(0)
		_penhor.append(false)
		_placas.append(null)
		_obras.append(null)
	var tab := Moveis.model("donos_tabuleiro")
	if tab == null:
		tab = _de_mentira()
	elif TranslationServer.get_locale().begins_with("en"):
		_em_ingles(tab)
	add_child(tab)
	for k in 2:
		var d := Node3D.new()
		var m := _modelo("donos_dado", Vector3.ONE * DADO, Color(0.95, 0.93, 0.88))
		m.position = -_centro(m)
		d.add_child(m)
		add_child(d)
		d.position = Vector3(-0.03 + k * 0.07, TOPO + DADO / 2, 0.27)
		_dados.append(d)
	for k in 5:                  # monte das fofocas
		var c := _modelo("donos_carta", Vector3(0.062, 0.002, 0.09), Color(0.7, 0.2, 0.4))
		_deita(c, BARALHO + Vector3(0, k * 0.0025, 0), 0.785 + randf_range(-0.05, 0.05))
		add_child(c)
	for k in 3:
		var b := _modelo("donos_maco", Vector3(0.075, 0.02, 0.035), Color(0.4, 0.7, 0.45))
		b.position = BANCO + Vector3([-0.03, 0.03, 0.0][k], [0.0, 0.0, _altura(b)][k], [0.03, -0.03, 0.0][k])
		b.rotation.y = 0.785
		add_child(b)
	_martelo = _modelo("donos_martelo", Vector3(0.05, 0.05, 0.12), Color(0.45, 0.24, 0.12))
	_martelo.visible = false
	add_child(_martelo)
	_seta = MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 0.014
	cone.bottom_radius = 0.0
	cone.height = 0.024
	_seta.mesh = cone
	_seta.material_override = _tinta(UITheme.GOLD, 0.6)
	_seta.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_seta.visible = false
	add_child(_seta)
	_luz = MeshInstance3D.new()
	_luz.mesh = PlaneMesh.new()
	var lm := _tinta(Color(1, 0.95, 0.7, 0.28), 0.4)
	lm.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_luz.material_override = lm
	_luz.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_luz.visible = false
	add_child(_luz)


func _em_ingles(t: Node3D) -> void:
	for mi: MeshInstance3D in t.find_children("*", "MeshInstance3D", true, false):
		for i in mi.mesh.get_surface_count():
			var m := mi.get_active_material(i) as StandardMaterial3D
			if m != null and mi.mesh.surface_get_material(i) != null and mi.mesh.surface_get_material(i).resource_name.begins_with("impresso"):
				m = m.duplicate()
				m.albedo_texture = load("res://assets/donos/tabuleiro_en.png")
				mi.set_surface_override_material(i, m)


# ---------------------------------------------------------------- onde fica cada casa

## Meio da casa (x, z), para que lado é "fora" e para que lado se anda.
static func casa_eixos(c: int) -> Array:
	var lado := c / 8
	var k := c % 8
	var ao_longo := CANTO if k == 0 else 0.45 - (k - 0.5) * LADO
	var fora: Vector3 = [Vector3.BACK, Vector3.LEFT, Vector3.FORWARD, Vector3.RIGHT][lado]
	var anda: Vector3 = [Vector3.LEFT, Vector3.FORWARD, Vector3.RIGHT, Vector3.BACK][lado]
	return [fora * CANTO - anda * ao_longo, fora, anda]


static func casa_em(p: Vector3) -> int:
	if maxf(absf(p.x), absf(p.z)) > 0.65 or maxf(absf(p.x), absf(p.z)) < 0.45:
		return -1
	for c in Dados.CASAS:
		var e: Array = casa_eixos(c)
		var d: Vector3 = p - (e[0] as Vector3)
		var meio := 0.1 if c % 8 == 0 else LADO / 2
		if absf(d.dot(e[2])) <= meio and absf(d.dot(e[1])) <= 0.1:
			return c
	return -1


## Cada peão tem o seu cantinho na casa: dois nunca ficam no mesmo ponto, nem de passagem.
func lugar_peao(gi: int, c: int, preso := false) -> Vector3:
	var e: Array = casa_eixos(c)
	var n := peoes.size()
	var col := gi if n <= 3 else gi % 3
	var cols := mini(n, 3)
	var para_fora := 0.005 if n <= 3 else (-0.02 if gi < 3 else 0.034)
	var p: Vector3 = e[0]
	if c == 8:                   # xilindró: preso fica no canto de dentro; visita, na beirada
		p += Vector3(0.03, 0, -0.03) if preso else Vector3(-0.035, 0, 0.035)
	return p + (e[2] as Vector3) * (col - (cols - 1) / 2.0) * (0.05 if preso else 0.041) + (e[1] as Vector3) * para_fora + Vector3(0, TOPO, 0)


func _no(c: int, para_fora: float, alto := 0.0) -> Transform3D:
	var e: Array = casa_eixos(c)
	var f: Vector3 = e[1]
	return Transform3D(Basis(Vector3.UP.cross(f), Vector3.UP, f), (e[0] as Vector3) + f * para_fora + Vector3(0, TOPO + alto, 0))


func _bolso(gi: int) -> Vector3:    # as notas de cada um, na frente dele, entre as mãos
	var s: Node3D = lugares[gi]
	return to_local(s.global_transform * Vector3(0, 0, -0.53)) * Vector3(1, 0, 1)


func _de_quem(gi: int) -> Vector3:
	return _bolso(gi) if gi >= 0 and gi < lugares.size() else BANCO + Vector3(0, 0.045, 0)


# ---------------------------------------------------------------- estado final

## Deixa a mesa igual ao estado: quem chega no meio vê isto direto.
func monta(s: Dictionary, assentos: Array, meu: int) -> void:
	eu = meu
	lugares = assentos
	var ps: Array = s.players
	if peoes.size() != ps.size():
		limpa()
		for gi in ps.size():
			_novo_peao(gi)
	for gi in ps.size():
		var p: Dictionary = ps[gi]
		var no: Node3D = peoes[gi]
		_casa[gi] = int(p.casa)
		_fora[gi] = bool(p.fora)
		_prende(gi, int(p.preso) > 0 and not p.fora)
		no.visible = not p.fora
		no.rotation = Vector3(0, _parado(int(p.casa)), 0)
		no.scale = Vector3.ONE
		no.position = lugar_peao(gi, int(p.casa), _preso[gi])
		_pilha(gi, 0 if p.fora else int(p.notas))
	for c in Dados.CASAS:
		_poe_dono(c, int(s.dono[c]), bool(s.penhor[c]), false)
		_poe_obra(c, int(s.nivel[c]), false)
	var d: Array = s.dados
	if _mao.is_empty() and d.size() == 2:
		for k in 2:
			if int(d[k]) >= 1 and _cima(_dados[k].basis) != int(d[k]):
				_dados[k].basis = face(int(d[k]))
	_vez = -1 if s.phase == "fim" else int(s.turn)
	_leiloando = s.phase == "leilao"
	_martelo.visible = _leiloando
	if _leiloando:
		_poe_martelo()


func limpa() -> void:
	for l in [peoes, _pilhas]:
		for n in l:
			n.queue_free()
		l.clear()
	_casa.clear()
	_preso.clear()
	_fora.clear()
	_pilha_n.clear()
	_vez = -1
	_leiloando = false
	_martelo.visible = false
	for c in Dados.CASAS:
		_poe_dono(c, -1, false, false)
		_poe_obra(c, 0, false)


func _novo_peao(gi: int) -> void:
	var n := _modelo("donos_peao_" + str(Dados.PEOES[gi]), Vector3(0.03, 0.06, 0.03), CORES[gi])
	var raiz := Node3D.new()
	if not _pinta_cor(n, CORES[gi]):   # sem o aro da base: um disco com a cor do jogador
		var disco := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.0185
		cm.bottom_radius = 0.0195
		cm.height = 0.004
		disco.mesh = cm
		disco.position.y = 0.002
		disco.material_override = _tinta(CORES[gi], 0.15)
		raiz.add_child(disco)
		n.position.y += 0.004
	raiz.add_child(n)
	add_child(raiz)
	peoes.append(raiz)
	_casa.append(0)
	_preso.append(false)
	_fora.append(false)
	var pilha := Node3D.new()
	add_child(pilha)
	pilha.position = _bolso(gi)
	pilha.rotation.y = lugares[gi].rotation.y
	_pilhas.append(pilha)
	_pilha_n.append(-1)


func _parado(c: int) -> float:   # parado, de frente para fora: cabe um do lado do outro
	var f: Vector3 = casa_eixos(c)[1]
	return atan2(f.x, f.z)


func _rumo(c: int) -> float:     # a frente do modelo é +Z: ele olha para onde anda
	var a: Vector3 = casa_eixos(c)[2]
	return atan2(a.x, a.z)


## Montinho de notas: quanto mais dinheiro, mais alto.
func _pilha(gi: int, notas: int) -> void:
	var n := clampi(int(ceil(notas / 220.0)), 0, 14)
	var p: Node3D = _pilhas[gi]
	p.position = _bolso(gi)
	p.rotation.y = lugares[gi].rotation.y
	if _pilha_n[gi] == n:
		return
	_pilha_n[gi] = n
	for c in p.get_children():
		c.queue_free()
	for k in n:
		var q := _nota(k % 5)
		q.position = Vector3(0.0, 0.001 + k * 0.0022, 0.0)
		q.rotation.y = sin(k * 2.4 + gi) * 0.16
		p.add_child(q)


func _nota(cor: int) -> Node3D:
	var n := Moveis.model("donos_nota_%d" % VALORES[cor])
	if n != null:
		return n
	return _modelo("donos_nota", Vector3(0.075, 0.0015, 0.035), [Color(0.55, 0.78, 0.55), Color(0.5, 0.7, 0.9), Color(0.95, 0.75, 0.45), Color(0.9, 0.55, 0.6), Color(0.75, 0.62, 0.88)][cor])


func _poe_dono(c: int, gi: int, penhorada: bool, anima: bool) -> void:
	if _dono[c] == gi and _penhor[c] == penhorada:
		return
	var era_dono: int = _dono[c]
	_dono[c] = gi
	_penhor[c] = penhorada
	var velho: Node3D = _placas[c]
	if velho != null:
		velho.queue_free()
		_placas[c] = null
	if gi < 0:
		return
	var cor: Color = CORES[gi]
	if penhorada:
		cor = cor.lerp(Color(0.35, 0.35, 0.38), 0.75)
	var p := _modelo("donos_placa", Vector3(0.03, 0.03, 0.006), cor)
	_pinta_cor(p, cor)
	var raiz := Node3D.new()
	raiz.add_child(p)
	add_child(raiz)
	raiz.transform = _no(c, FORA_PLACA)
	_placas[c] = raiz
	if penhorada:                # deitada, para dentro da casa
		raiz.transform = _no(c, FORA_PLACA - 0.006, 0.004)
		raiz.rotate_object_local(Vector3.RIGHT, -PI / 2)
	if anima and era_dono != gi:
		var fim := raiz.position
		raiz.position.y += 0.18
		_tw().tween_property(raiz, "position", fim, 0.32).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
	elif anima:
		raiz.scale = Vector3.ONE * 0.4
		_tw().tween_property(raiz, "scale", Vector3.ONE, 0.2).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)


## Pinta o material "cor" do modelo. false = o modelo não tem.
static func _pinta_cor(p: Node3D, cor: Color) -> bool:
	var achou := false
	for mi: MeshInstance3D in p.find_children("*", "MeshInstance3D", true, false) + ([p] if p is MeshInstance3D else []):
		for i in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(i)
			if m != null and m.resource_name.get_slice(".", 0) == "cor":
				mi.set_surface_override_material(i, _tinta(cor, 0.12))
				achou = true
	return achou


func _poe_obra(c: int, n: int, anima: bool) -> void:
	var era: int = _nivel[c]
	if era == n:
		return
	_nivel[c] = n
	if _obras[c] == null:
		_obras[c] = Node3D.new()
		add_child(_obras[c])
		_obras[c].transform = _no(c, FORA_OBRA)
	var raiz: Node3D = _obras[c]
	var so_um := anima and n == era + 1 and n < 5
	if not so_um:
		for q in raiz.get_children():
			q.queue_free()
	var cor: Color = Dados.CORES[int(Dados.TABULEIRO[c].get("grupo", 0))].lerp(Color.WHITE, 0.2)
	if n == 5:
		var pr := _modelo("donos_predio", Vector3(0.042, 0.14, 0.042), CORES_PREDIO)
		_pinta_cor(pr, cor)
		raiz.add_child(pr)
		if anima:
			pr.scale = Vector3(1, 0.05, 1)
			_tw().tween_property(pr, "scale", Vector3.ONE, 0.4).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
		return
	for k in range(n - 1 if so_um else 0, n):
		var a := _modelo("donos_andar", Vector3(0.035, ANDAR, 0.035), cor)
		_pinta_cor(a, cor)
		a.position.y = k * ANDAR
		raiz.add_child(a)
		if so_um:
			a.position.y += 0.16
			_tw().tween_property(a, "position:y", k * ANDAR, 0.28).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


	if n == 0 or not ResourceLoader.exists("res://assets/models/donos_telhado.glb"):
		return
	var tl := raiz.get_node_or_null("Telhado") as Node3D   # o telhado sobe junto com o último andar
	if tl == null or tl.is_queued_for_deletion():
		if tl != null:
			tl.name = "Velho"
		tl = Moveis.model("donos_telhado")
		tl.name = "Telhado"
		raiz.add_child(tl)
	tl.position.y = n * ANDAR
	if so_um:
		tl.position.y += 0.2
		_tw().tween_property(tl, "position:y", n * ANDAR, 0.32).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)


const CORES_PREDIO := Color(0.93, 0.85, 0.65)


## Grade em volta do peão preso.
func _prende(gi: int, sim: bool) -> void:
	if _preso[gi] == sim:
		return
	_preso[gi] = sim
	var no: Node3D = peoes[gi]
	var g := no.get_node_or_null("Grade")
	if not sim:
		if g != null:
			g.name = "Velha"
			g.queue_free()
		return
	var raiz := Node3D.new()
	raiz.name = "Grade"
	var ferro := _tinta(Color(0.2, 0.2, 0.23), 0.0)
	ferro.metallic = 0.6
	ferro.roughness = 0.4
	for k in 8:
		var b := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.0012
		cm.bottom_radius = 0.0012
		cm.height = 0.07
		cm.radial_segments = 6
		b.mesh = cm
		b.material_override = ferro
		b.position = Vector3(cos((k + 0.5) * TAU / 8) * 0.0235, 0.035, sin((k + 0.5) * TAU / 8) * 0.0235)
		raiz.add_child(b)
	var tampa := MeshInstance3D.new()
	var tm := CylinderMesh.new()
	tm.top_radius = 0.0245
	tm.bottom_radius = 0.0245
	tm.height = 0.003
	tampa.mesh = tm
	tampa.material_override = ferro
	tampa.position.y = 0.0715
	raiz.add_child(tampa)
	no.add_child(raiz)


# ---------------------------------------------------------------- animações

## Quanto dura mostrar esta lista (já com a pressa de caber em MAXIMO). O host usa a mesma conta para esperar.
static func dura(lista: Array) -> float:
	return minf(_soma(lista), MAXIMO)


static func _soma(lista: Array) -> float:
	var t := 0.0
	for ev: Dictionary in lista:
		t += dura_ev(ev)
	return t


static func dura_ev(ev: Dictionary) -> float:
	if ev.t == "anda":
		return 0.75 if ev.get("direto", false) else 0.14 * _passos(ev) + 0.1
	return float(DURA.get(ev.t, 0.0))


static func _passos(ev: Dictionary) -> int:
	return posmod((int(ev.para) - int(ev.de)) * (1 if ev.get("frente", true) else -1), Dados.CASAS)


## Mostra, em ordem, tudo o que aconteceu.
func toca(lista: Array) -> void:
	_base = maxf(1.0, _soma(lista) / MAXIMO)
	vel = _base * pressa
	for ev: Dictionary in lista:
		await _mostra(ev)
	_base = 1.0
	vel = pressa
	quem_anda = -1


func _mostra(ev: Dictionary) -> void:
	var gi := int(ev.get("quem", -1))
	if gi >= peoes.size():
		return
	match str(ev.t):
		"dados":
			await _joga_dados(gi, int(ev.a), int(ev.b))
		"anda":
			await _anda(gi, ev)
		"paga":
			_notas_voam(int(ev.de), int(ev.para), int(ev.valor))
			await _espera(DURA.paga)
		"compra":
			if _leiloando:
				_bate_martelo(1)
				_leiloando = false
			_notas_voam(gi, -1, int(ev.valor))
			_poe_dono(int(ev.casa), gi, false, true)
			_som("madeira", _dentro(int(ev.casa)), -6.0)
			await _espera(DURA.compra)
			_martelo.visible = false
		"leilao":
			_leiloando = true
			_martelo.visible = true
			_poe_martelo()
			_bate_martelo(2)
			await _espera(DURA.leilao)
		"lance":
			_som("ficha", _de_quem(gi), -6.0)
		"obra":
			var sobe: bool = int(ev.nivel) > int(_nivel[int(ev.casa)])
			_poe_obra(int(ev.casa), int(ev.nivel), true)
			_troco(ev)
			_som("pedra" if sobe else "guardar", _dentro(int(ev.casa)), -4.0)
			await _espera(DURA.obra)
		"penhor":
			_poe_dono(int(ev.casa), _dono[int(ev.casa)], bool(ev.sim), true)
			_troco(ev)
			_som("carta_fora", _dentro(int(ev.casa)), -4.0)
			await _espera(DURA.penhor)
		"carta":
			await _vira_carta(gi, int(ev.qual))
		"preso":
			var de: Vector3 = peoes[gi].position
			_pula(peoes[gi], de, lugar_peao(gi, 8, true), 0.42, 0.22)
			_casa[gi] = 8
			await _espera(0.44)
			_prende(gi, true)
			_som("porta_bate", lugar_peao(gi, 8), -8.0)
			await _espera(0.26)
		"solto":
			_prende(gi, false)
			_som("algema", lugar_peao(gi, 8), -4.0)
			_pula(peoes[gi], peoes[gi].position, lugar_peao(gi, 8), 0.24, 0.05)
			await _espera(DURA.solto)
		"troca":
			await _troca(ev)
		"faliu":
			var n: Node3D = peoes[gi]
			_fora[gi] = true
			_tw().tween_property(n, "rotation:x", PI / 2, 0.35).set_trans(Tween.TRANS_BOUNCE).set_ease(Tween.EASE_OUT)
			_som("lata_cai", n.position, -8.0)
			await _espera(0.45)
			_tw().tween_property(n, "scale", Vector3.ONE * 0.01, 0.3)
			_pilha(gi, 0)
			await _espera(0.35)
		"fim":
			if gi >= 0:
				_pula(peoes[gi], peoes[gi].position, peoes[gi].position, 0.45, 0.14)
			await _espera(DURA.fim)


## Obra e penhor: valor positivo vem do banco, negativo vai para ele.
func _troco(ev: Dictionary) -> void:
	var v := int(ev.get("valor", 0))
	var gi := int(ev.get("quem", -1))
	_notas_voam(gi if v < 0 else -1, -1 if v < 0 else gi, absi(v))


func _dentro(c: int) -> Vector3:
	return _no(clampi(c, 0, Dados.CASAS - 1), 0.0).origin


func _troca(ev: Dictionary) -> void:
	for lado in [["da", int(ev.de), int(ev.para)], ["quer", int(ev.para), int(ev.de)]]:
		var q: Dictionary = ev.get(lado[0], {})
		if int(q.get("notas", 0)) > 0:
			_notas_voam(lado[1], lado[2], int(q.notas))
		for c in q.get("casas", []):
			_poe_dono(int(c), lado[2], _penhor[int(c)], true)
	_som("carta", _de_quem(int(ev.de)), 0.0)
	await _espera(DURA.troca)


func _anda(gi: int, ev: Dictionary) -> void:
	var no: Node3D = peoes[gi]
	quem_anda = gi
	var para := posmod(int(ev.para), Dados.CASAS)
	if ev.get("direto", false):
		_pula(no, no.position, lugar_peao(gi, para), 0.55, 0.24)
		await _espera(0.56)
		_pousou(no, para)
		_casa[gi] = para
		await _espera(0.19)
		return
	var passo := 1 if ev.get("frente", true) else -1
	var c := int(ev.de)
	for k in _passos(ev):
		c = posmod(c + passo, Dados.CASAS)
		_pula(no, no.position, lugar_peao(gi, c), 0.125, 0.045)
		no.rotation.y = _rumo(c)
		_casa[gi] = c
		await _espera(0.14)
		_som("tique" if c != para else "pedra", no.position, -9.0 if c != para else -5.0)
		if c == 0 and passo > 0 and c != para:
			_som("moedas", no.position, -8.0)
	var gira := lerp_angle(no.rotation.y, _parado(c), 1.0)
	_tw().tween_property(no, "rotation:y", gira, 0.09)
	await _espera(0.1)


func _pousou(no: Node3D, c: int) -> void:
	no.rotation.y = _parado(c)
	_som("pedra", no.position, -4.0)


## Um pulo em arco: desce exatamente em "ate".
func _pula(no: Node3D, de: Vector3, ate: Vector3, secs: float, alto: float) -> void:
	_tw().tween_method(func(f: float): no.position = de.lerp(ate, smoothstep(0.0, 1.0, f)) + Vector3(0, 4.0 * alto * f * (1.0 - f), 0), 0.0, 1.0, secs)


func _notas_voam(de: int, para: int, valor: int) -> void:
	if de == para or valor <= 0:
		return
	var a := _de_quem(de) + Vector3(0, 0.03, 0)
	var b := _de_quem(para) + Vector3(0, 0.03, 0)
	var quais: Array = []         # as notas daquele valor, das maiores para as menores, até 6
	var resto := valor
	for q in [4, 3, 2, 1, 0]:
		while resto >= int(VALORES[q]) and quais.size() < 6:
			resto -= int(VALORES[q])
			quais.append(q)
	if quais.is_empty():
		quais = [0]
	var n := quais.size()
	var giro := 0.785 if para < 0 else float(lugares[para].rotation.y)
	for k in n:
		var q := _nota(quais[k])
		add_child(q)
		q.position = a + Vector3(0, k * 0.002, 0)
		q.rotation.y = randf() * TAU
		var fim := Transform3D(Basis(Vector3.UP, giro + randf_range(-0.2, 0.2)), b + Vector3(0, k * 0.002, 0))
		Voo.arremessa(q, fim, 0.28, 0.34, randf_range(-1.5, 1.5), k * 0.03).set_speed_scale(vel)
		var tw := q.create_tween().set_speed_scale(vel)
		tw.tween_interval(0.62)
		tw.tween_callback(q.queue_free)
	_som("carta", a, -3.0)
	var ts := create_tween().set_speed_scale(vel)
	ts.tween_interval(0.3)
	ts.tween_callback(func(): _som("fichas_puxa" if valor >= 150 else "ficha", b, -7.0))


## Do outro lado do chafariz: os dados ainda estão perto de quem jogou.
func _poe_martelo() -> void:
	var d: Vector3 = (_dados[0].position + _dados[1].position) * Vector3(-0.5, 0, -0.5)
	d = Vector3(0, 0, 1) if d.length() < 0.05 else d.normalized()
	_martelo.position = d * 0.25 - d.cross(Vector3.UP) * 0.05 + Vector3(0, TOPO, 0)
	_martelo.rotation = Vector3(0, atan2(d.x, d.z) + PI / 2, 0)


func _bate_martelo(vezes: int) -> void:
	var m := _martelo.find_child("martelo", true, false) as Node3D   # gira na ponta do cabo; a base fica
	if m == null:
		m = _martelo
	var tw := _tw()
	for k in vezes:
		tw.tween_property(m, "rotation:x", 0.55, 0.1).set_ease(Tween.EASE_OUT)
		tw.tween_property(m, "rotation:x", 0.0, 0.07).set_ease(Tween.EASE_IN)
		tw.tween_callback(func(): _som("taco", _martelo.position, 2.0))
		tw.tween_interval(0.08)


## A carta sai do monte, para na frente de quem tirou, vira e volta. Se fui eu, vem até a minha câmera.
func _vira_carta(gi: int, qual: int) -> void:
	var c := Node3D.new()
	var m := _modelo("donos_carta", Vector3(0.062, 0.002, 0.09), Color(0.7, 0.2, 0.4))
	var cx := _caixa(m)
	if cx.size.y < 0.02:         # modelo deitado: fica em pé, com a frente (o texto) para +Z
		m.rotation.x = PI / 2
	else:
		m.position.y = -cx.get_center().y
	c.add_child(m)
	if qual >= 0 and qual < Dados.FOFOCAS.size():
		var l := Label3D.new()
		l.text = str(Dados.FOFOCAS[qual].texto)
		l.font = UITheme.body_font()
		l.font_size = 40
		l.pixel_size = 0.00017
		l.outline_size = 0
		l.modulate = Color(0.16, 0.1, 0.12)
		l.width = 300
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.position = Vector3(0, -0.009, 0.0022)
		c.add_child(l)
	add_child(c)
	c.transform = Transform3D(Basis(Vector3.UP, 0.785) * Basis(Vector3.RIGHT, PI / 2), BARALHO + Vector3(0, 0.016, 0))   # de costas para cima
	var cam: Camera3D = olho.call() if olho.is_valid() else null
	var ate := to_local(lugares[gi].global_transform * Vector3(0, 0, -0.62)) * Vector3(1, 0, 1) + Vector3(0, 0.3, 0)
	var tam := 1.7
	if cam != null and gi == eu:
		ate = to_local(cam.global_transform * Vector3(0.0, cam.v_offset - 0.03, -0.42))
		tam = 1.25
	var frente := (to_local(cam.global_position) - ate).normalized() if cam != null else Vector3.UP
	var alto := Vector3.UP if absf(frente.y) < 0.95 else (cam.global_basis.y if cam != null else Vector3.FORWARD)
	var x := alto.cross(frente).normalized()
	var virada := Basis(x, frente.cross(x), frente)
	var de := c.transform
	_som("carta", BARALHO, 0.0)
	_tw().tween_method(func(f: float):
		var g := smoothstep(0.0, 1.0, f)
		var p := de.origin.lerp(ate, g)
		p.y += 4.0 * 0.12 * f * (1.0 - f)
		c.transform = Transform3D(Basis(de.basis.get_rotation_quaternion().slerp(virada.get_rotation_quaternion(), g)).scaled(Vector3.ONE * lerpf(1.0, tam, g)), p), 0.0, 1.0, 0.45)
	await _espera(0.46)
	_som("carta_mesa", ate, 0.0)
	if na_carta.is_valid():
		na_carta.call(qual)
	await _espera(0.74)
	_tw().tween_property(c, "transform", Transform3D(de.basis.scaled(Vector3.ONE * 0.6), de.origin), 0.26).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)
	await _espera(0.3)
	c.queue_free()


# ---------------------------------------------------------------- dados

## Giro que deixa a face n para cima (1 em +Y, 6 em -Y, 2 em +Z, 5 em -Z, 3 em +X, 4 em -X).
static func face(n: int) -> Basis:
	match n:
		6: return Basis(Vector3.RIGHT, PI)
		2: return Basis(Vector3.RIGHT, -PI / 2)
		5: return Basis(Vector3.RIGHT, PI / 2)
		3: return Basis(Vector3.BACK, PI / 2)
		4: return Basis(Vector3.BACK, -PI / 2)
	return Basis.IDENTITY


static func _cima(b: Basis) -> int:
	var melhor := 1
	for n in range(1, 7):
		var eixo: Vector3 = face(n).inverse() * Vector3.UP
		if (b * eixo).y > (b * (face(melhor).inverse() * Vector3.UP)).y:
			melhor = n
	return melhor


func valor_dado(k: int) -> int:
	return _cima(_dados[k].basis)


static func _raio(b: Basis) -> float:   # quanto do dado fica abaixo do centro neste giro: ele nunca entra na mesa
	return DADO / 2 * (absf(b.x.y) + absf(b.y.y) + absf(b.z.y))


func _palma(sobe: float, vai: float) -> Vector3:
	var s: Node3D = lugares[_mao.gi]
	return s.global_transform * Vector3(0.09, 0, -0.5 - vai) + Vector3(0, global_position.y - s.global_position.y + 0.14 + sobe, 0)


func _joga_dados(gi: int, a: int, b: int) -> void:
	if gi < 0:
		return
	var s: Node3D = lugares[gi]
	_mao = {"gi": gi, "t": 0.0, "solta": false}
	var veio: Array = [_dados[0].transform, _dados[1].transform]
	_tw().tween_method(func(f: float):      # sobem até a palma, chacoalham, e vão junto com a mão
		if _mao.is_empty() or _mao.solta:
			return
		for k in 2:
			var na := _na_palma(k)
			var g := smoothstep(0.0, 1.0, minf(1.0, f / 0.4))
			var x: Transform3D = (veio[k] as Transform3D).interpolate_with(na, g)
			x.origin.y += 4.0 * 0.2 * g * (1.0 - g)
			if f > 0.4:
				x.basis = na.basis * Basis(Vector3(1, 0.6 - k, 0.4).normalized(), (f - 0.4) * 16.0)
				x.origin.y += absf(sin((f - 0.4) * 21.0 + k)) * 0.016 + _raio(x.basis) - DADO / 2
			_dados[k].transform = x, 0.0, 1.0, 0.6)
	await _espera(0.3)
	_som("fichas_batem", _bolso(gi), -4.0)
	await _espera(0.3)
	if not _mao.is_empty():
		_mao.solta = true
	var perto := (to_local(s.global_position) * Vector3(1, 0, 1)).normalized() * 0.24
	var lado := s.global_basis.x.normalized()
	var valores := [a, b]
	for k in 2:
		var d: Node3D = _dados[k]
		var de := d.position
		var ate := perto + lado * ((k - 0.5) * 0.085) + lado.cross(Vector3.UP) * randf_range(-0.02, 0.02)
		var fim := Basis(Vector3.UP, randf() * TAU) * face(clampi(valores[k], 1, 6))
		var eixo := ((ate - de) * Vector3(1, 0, 1)).normalized().cross(Vector3.DOWN).rotated(Vector3.UP, randf_range(-0.4, 0.4))
		var voltas := randf_range(9.0, 12.0)
		_tw().tween_method(func(f: float):
			var bas := Basis(eixo, -voltas * pow(1.0 - f, 1.5)) * fim
			var h := 0.0
			var anda := 0.0
			if f < 0.52:                    # sai da palma e passa por cima dos sobrados e dos prédios
				var g := f / 0.52
				anda = 0.84 * g
				h = maxf(0.0, de.y - TOPO - DADO / 2) * (1.0 - g) + 4.0 * 0.22 * g * (1.0 - g)
			else:                           # quica duas vezes, rolando, e para
				var r := (f - 0.52) / 0.48
				anda = 0.84 + 0.16 * (1.0 - pow(1.0 - r, 2.0))
				if r < 0.55:
					h = 4.0 * 0.04 * (r / 0.55) * (1.0 - r / 0.55)
				elif r < 0.82:
					h = 4.0 * 0.01 * ((r - 0.55) / 0.27) * (1.0 - (r - 0.55) / 0.27)
			d.transform = Transform3D(bas, Vector3(lerpf(de.x, ate.x, anda), TOPO + _raio(bas) + h, lerpf(de.z, ate.z, anda))), 0.0, 1.0, 0.62 + k * 0.05)
	await _espera(0.33)
	_som("pedra", perto, -3.0)
	await _espera(0.17)
	_som("pedra", perto, -9.0)
	await _espera(0.25)


func _na_palma(k: int) -> Transform3D:
	var c: Node3D = _mao.get("punhado")
	if c != null and _mao.get("pegou", 0) > 1:   # presos na mão de verdade: aonde ela for, eles vão
		var x := c.global_transform
		var b := x.basis.orthonormalized()
		return global_transform.affine_inverse() * Transform3D(b, x.origin + b.x * (k - 0.5) * 0.038)
	var s: Node3D = lugares[_mao.gi]
	var p: Vector3 = _mao.get("palma", _palma(0.0, 0.0))
	return Transform3D(Basis(Vector3.UP, s.global_rotation.y), to_local(p + s.global_basis.x * (k - 0.5) * 0.038 + s.global_basis.z * 0.012 + Vector3(0, DADO / 2 + 0.002, 0)))


func _segura_dados(delta: float) -> void:
	_mao.t = float(_mao.t) + delta * vel
	var t: float = _mao.t
	var s: Node3D = lugares[_mao.gi]
	var b: Node3D = bonecos.call(int(_mao.gi)) if bonecos.is_valid() else null
	var sobe := absf(sin(t * 14.0)) * 0.02 if t > 0.25 and t < 0.5 else 0.0
	var vai := 0.0
	if t > 0.5:                      # impulso para a frente e para cima
		var g := smoothstep(0.5, 0.66, t)
		vai = 0.1 * g
		sobe = 0.05 * g
	_mao.palma = _palma(sobe, vai)
	if _mao.solta or t > 0.95 or b == null:   # os dados saíram: a mão não carrega mais nada
		var velho: Node3D = _mao.get("punhado")
		if velho != null:
			if b != null and b.carry == velho:
				b.carry = null
			velho.queue_free()
			_mao.erase("punhado")
	if t > 0.95 or b == null:
		if b != null:
			b.hold[1] = null
		if t > 0.95:
			_mao = {}
		return
	b._pousada[1] = false
	b.gesture = ""                   # jogar os dados passa na frente de joinha, palmas...
	if _mao.solta or b.esq == null or b.carry != null and b.carry != _mao.get("punhado"):
		b.agarra(1, _mao.palma, -s.global_basis.z, Vector3.UP, "aberta" if t > 0.58 else "concha")
		return
	if not _mao.has("punhado"):
		var c := Node3D.new()
		c.set_meta("pega", PEGA.duplicate())
		add_child(c)
		_mao.punhado = c
		b.carry = c
	_mao.pegou = int(_mao.get("pegou", 0)) + 1
	var m: Array = Pegada.mao(PEGA, -s.global_basis.z, s.global_basis.x)
	b.hold[1] = (_mao.palma as Vector3) - ((m[0] as Vector3) * 0.052 + (m[1] as Vector3) * 0.029) * float(b.body.global_basis.get_scale().x)


# ---------------------------------------------------------------- quadro a quadro

func _process(delta: float) -> void:
	_t += delta
	if not _mao.is_empty():
		_segura_dados(delta)
	_seta.visible = _vez >= 0 and _vez < peoes.size() and not _fora[_vez]
	if _seta.visible:
		_seta.position = peoes[_vez].position + Vector3(0, 0.095 + sin(_t * 4.0) * 0.006, 0)
		_seta.rotation.y = _t * 2.0


## Casa embaixo do mouse acende de leve.
func acende(c: int) -> void:
	_luz.visible = c >= 0
	if c < 0:
		return
	var canto := c % 8 == 0
	(_luz.mesh as PlaneMesh).size = Vector2(0.2 if canto else LADO, 0.2)
	_luz.transform = _no(c, 0.0, 0.0025)


# ---------------------------------------------------------------- ferramentas

func _tw() -> Tween:
	return create_tween().set_speed_scale(vel)


## Espera com um relógio próprio: some junto com a mesa e não acorda ninguém depois.
func _espera(secs: float) -> void:
	var tm := Timer.new()
	tm.one_shot = true
	tm.wait_time = maxf(secs / vel, 0.005)
	add_child(tm)
	tm.start()
	await tm.timeout
	tm.queue_free()


func _som(nome: String, em: Vector3, db := 0.0) -> void:
	if vel < 5.0:                # muito apressado: seria só barulho
		Pistola.toca(self, Sfx.get_sound(nome), to_global(em), 0.0, db)


static func _tinta(c: Color, brilho: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.roughness = 0.6
	if brilho > 0.0:
		m.emission_enabled = true
		m.emission = c
		m.emission_energy_multiplier = brilho
	return m


## Modelo do Blender ou, se ainda não existe, uma caixa do tamanho certo com a base em y = 0.
static func _modelo(nome: String, tam: Vector3, cor: Color) -> Node3D:
	var n := Moveis.model(nome)
	if n != null:
		return n
	n = Node3D.new()
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = tam
	mi.mesh = b
	mi.position.y = tam.y / 2
	mi.material_override = _tinta(cor, 0.0)
	n.add_child(mi)
	n.set_meta("tam", tam)
	return n


## Caixa que envolve o modelo, no espaço dele.
static func _caixa(n: Node3D) -> AABB:
	var tudo := AABB()
	var primeiro := true
	for mi: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false) + ([n] if n is MeshInstance3D else []):
		var x := Transform3D.IDENTITY
		var q: Node = mi
		while q != n and q is Node3D:
			x = (q as Node3D).transform * x
			q = q.get_parent()
		var a := x * mi.mesh.get_aabb()
		tudo = a if primeiro else tudo.merge(a)
		primeiro = false
	return tudo


static func _centro(n: Node3D) -> Vector3:
	return _caixa(n).get_center()


static func _altura(n: Node3D) -> float:
	return _caixa(n).size.y


## Carta deitada, virada para baixo.
func _deita(c: Node3D, em: Vector3, giro: float) -> void:
	c.transform = Transform3D(Basis(Vector3.UP, giro) * (Basis(Vector3.BACK, PI) if _altura(c) < 0.02 else Basis(Vector3.RIGHT, PI / 2)), em)


## Tabuleiro provisório, enquanto o modelo não vem.
func _de_mentira() -> Node3D:
	var r := _modelo("", Vector3(1.3, TOPO, 1.3), Color(0.82, 0.76, 0.62))
	for c in Dados.CASAS:
		var q: Dictionary = Dados.TABULEIRO[c]
		var l := Label3D.new()
		l.text = str(q.nome)
		l.font_size = 26
		l.pixel_size = 0.0004
		l.width = 270
		l.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
		l.modulate = Color.BLACK
		l.outline_size = 0
		l.transform = _no(c, 0.02, 0.001) * Transform3D(Basis(Vector3.RIGHT, -PI / 2), Vector3.ZERO)
		r.add_child(l)
		if q.has("grupo"):
			var f := _modelo("", Vector3(LADO - 0.006, 0.001, 0.042), Dados.CORES[q.grupo])
			f.transform = _no(c, FORA_OBRA)
			r.add_child(f)
	return r
