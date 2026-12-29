## Base dos mapas do mata-mata. Cada mapa (arena_mapa_oeste/vegas/sombrio.gd) só traz a PLANTA e os móveis; daqui saem as colisões,
## os caminhos dos bichos, o minimapa, a luz e o céu. O Blender (tools/blender_arena.py) lê a mesma planta e faz os modelos arena_<mapa>_<grupo>.glb:
## mudou parede, rampa ou caixa? Rodar de novo o Blender com o nome do mapa. O que se vê é sempre o que se bate.
## Uso: var m := ArenaMapa.cria("oeste"); add_child(m); m.monta(); m.luz()
extends Node3D

const MAPAS := {"oeste": "Velho Oeste", "vegas": "Cassino", "sombrio": "Vila Fantasma", "casa": "A casa", "ossos": "Engenho dos Ossos"}
const TAM := Rect2(-30, -22, 60, 44)   # o do sombrio; cada mapa tem o seu em tam()
const CEL := 0.5            # malha de caminhos
const RAIO := 0.28          # meia largura do bicho
const ALTO := 1.4           # altura livre que ele precisa
const DEGRAU := 0.22

## Medidas em metros: x = leste, z = sul, y = altura da base.
## paredes: [material, x0, z0, x1, z1, y, altura, grossura, [[meio, largura, base, alto, tipo]...]]   rampas: [material, x0, z0, y0, x1, z1, y1, largura]
## pisos: [material, x0, z0, x1, z1, topo, grossura]   caixas: [material, x, y, z, sx, sy, sz, giro]   telhados: [material, x0, z0, x1, z1, y, altura, eixo x|z|p]
var nome := ""
var tamanho := TAM
var grupos := {}            # nome -> {paredes, pisos, rampas, caixas, telhados}
var moveis := {}            # modelo -> [[x, y, z, giro em graus, escala]...] ("arena_*" vai num MultiMesh; os outros já são do jogo)
var trilhas: Array = []     # caminhos de terra: linhas de Vector2
var praca := 0.0            # raio do largo no meio
var nasce_em: Array = []    # Vector2 ou Vector3
var nascer: Array = []      # {p, giro}
var caixas: Array = []
var ronda: Array = []
var portas: Array = []      # [x, z, giro, preço]: trancadas nas ondas, abertas no resto
var janelas: Array = []     # [x, z, giro]: vãos com tábuas no muro de fora (arena_tabuas.gd)
var tabuas: Node3D
var barracas: Array = []    # [tipo, x, z, giro]: lugar certo de cada uma nas ondas (vazio = o jogo escolhe)
var partida := Vector3.INF  # onde a turma começa nas ondas
var altos: Array = []       # [nome, ponto alto, [meio de cada acesso]] (só para o teste)
var chao_cores: Array = [Color(0.17, 0.20, 0.09), Color(0.36, 0.33, 0.13), Color(0.40, 0.25, 0.15), Color(0.60, 0.41, 0.25)]   # mato escuro/claro, terra escura/clara
var capim_cores: Array = [Color(0.16, 0.2, 0.1), Color(0.62, 0.6, 0.26)]

## Colisão dos modelos: [x, y da base, z, sx, sy, sz] (x e z do meio). Quem não está aqui usa a caixa do próprio modelo.
var col := {
	"arena_carroca": [[0, 0.5, 0, 1.36, 0.75, 2.7], [-0.78, 0, 0.75, 0.14, 1.1, 1.1], [0.78, 0, 0.75, 0.14, 1.1, 1.1], [-0.78, 0, -0.85, 0.14, 0.9, 0.9], [0.78, 0, -0.85, 0.14, 0.9, 0.9]],
	"arena_poco": [[0, 0, 0, 2.2, 0.9, 1.3], [0, 0, 0, 1.3, 0.9, 2.2], [0, 0, 0, 1.86, 0.9, 1.86], [-1.0, 0, 0, 0.18, 2.4, 0.18], [1.0, 0, 0, 0.18, 2.4, 0.18]],
	"arena_banca": [[0, 0, 0, 2.4, 0.92, 0.9]], "arena_banco": [[0, 0, 0, 2.0, 0.46, 0.46], [0, 0.46, 0.2, 2.0, 0.42, 0.07]],
	"arena_lapide_a": [[0, 0, 0, 0.7, 0.95, 0.2]], "arena_lapide_b": [[0, 0, 0, 0.7, 1.15, 0.2]], "arena_lapide_c": [[0, 0, 0, 0.62, 0.7, 0.24], [0, 0, 0.75, 0.75, 0.2, 1.3]],
	"arena_arvore": [[0, 0, 0, 0.44, 3.0, 0.44]], "arena_lampiao": [[0, 0, 0, 0.16, 2.6, 0.16]], "arena_pinheiro": [], "arena_moita": [], "arena_abobora": [[0, 0, 0, 0.4, 0.32, 0.4]],
	"arena_cocho": [[0, 0, 0, 2.2, 0.62, 0.7]], "arena_bigorna": [[0, 0, 0, 0.5, 0.85, 0.7]], "arena_trem": [[0, 0, 0, 2.2, 3.0, 8.0]], "arena_carro": [[0, 0, 0, 1.8, 0.95, 5.2], [0, 0.95, 0.2, 1.6, 0.5, 2.9]],
	"casa_cacto": [[0, 0, 0, 0.3, 1.5, 0.3]], "vegas_palmeira": [[0, 0, 0, 0.36, 4.5, 0.36]], "casa_poste": [[0, 0, 0, 0.2, 3.0, 0.2]], "casa_arvore": [[0, 0, 0, 0.36, 3.0, 0.36]], "caca_niquel": [[0, 0, -0.04, 0.72, 2.0, 0.72]],
	"casa_arbusto": [], "casa_alvo_bandido": [], "casa_alvo_pato": [], "casa_alvo_lata": [], "casa_alvo_garrafa": [], "lustre": [], "cortina": [], "porao_holofote": [], "casa_abajur": [], "mesa_poker": [[0, 0, 0, 2.7, 0.94, 1.7], [0, 0, 0, 1.9, 0.94, 2.2]],
	"vegas_chafariz": [[0, 0, 0, 3.2, 0.54, 1.5], [0, 0, 0, 1.5, 0.54, 3.2], [0, 0, 0, 2.4, 0.54, 2.4], [0, 0, 0, 0.8, 2.1, 0.8]], "roleta_mesa": [[0, 0, 0, 3.1, 0.86, 1.5]], "mesa_cartada": [[0, 0, 0, 2.3, 0.95, 1.5], [0, 0, 0, 1.5, 0.95, 2.3]]}
var piso_de := {"arena_poco": "pedra", "arena_lapide_a": "pedra", "arena_lapide_b": "pedra", "arena_lapide_c": "pedra", "arena_lampiao": "metal", "arena_bigorna": "metal", "arena_trem": "metal", "arena_carro": "metal",
	"caca_niquel": "metal", "casa_poste": "metal", "vegas_chafariz": "pedra", "estatua": "metal", "ala_coluna": "pedra", "porao_caldeira": "metal"}

var _corpos := {}
var _mats := {}
var _astar: AStar3D
var _andares := {}          # célula -> [[y, rampa (-1 = chão reto), id]...]
var _solidos: Array = []
var _trancas := {}          # porta fechada → {no, ids}
var _alcance := {}          # pontos aonde se chega com as portas de agora (vazio = todos)
static var _feitos := {}    # nome do mapa -> {astar, andares}: os caminhos só se calculam uma vez
static var _plantas := {}
static var _caixas_de := {}


static func cria(qual: String) -> Node3D:
	match qual:
		"vegas":
			return load("res://scripts/arena/arena_mapa_vegas.gd").new()
		"sombrio":
			return load("res://scripts/arena/arena_mapa_sombrio.gd").new()
		"casa":
			return load("res://scripts/arena/arena_mapa_casa.gd").new()
		"ossos":
			return load("res://scripts/arena/arena_mapa_ossos.gd").new()
	return load("res://scripts/arena/arena_mapa_oeste.gd").new()


func tam() -> Rect2:
	return tamanho


func monta() -> void:
	_solidos = solidos()
	_fisica()
	_caminhos()
	_nascer()
	_chao()
	for g: String in grupos:
		_por_modelo("arena_%s_%s" % [nome, g])
	_por_moveis()
	_enfeites()
	if not janelas.is_empty():
		tabuas = load("res://scripts/arena/arena_tabuas.gd").new()
		add_child(tabuas)
		tabuas.monta(self)


## Cada mapa põe aqui o que é só dele (mato, luz da rua, letreiros...).
func _enfeites() -> void:
	pass


# ---------------------------------------------------------------- lista de sólidos (serve para a física, os caminhos e o minimapa)

## Parede com vãos vira caixas: {c = meio, s = tamanho, giro}
static func _corta(p: Array) -> Array:
	var a := Vector2(p[1], p[2])
	var b := Vector2(p[3], p[4])
	var comp := a.distance_to(b)
	var d := (b - a) / comp
	var e: float = p[7]
	var ao_x := absf(d.x) > 0.5
	var cortes: Array = [-e / 2, comp + e / 2]
	for v: Array in p[8]:
		cortes.append(v[0] - v[1] / 2.0)
		cortes.append(v[0] + v[1] / 2.0)
	cortes.sort()
	var out := []
	for i in cortes.size() - 1:
		var u0: float = cortes[i]
		var u1: float = cortes[i + 1]
		if u1 - u0 < 0.01:
			continue
		var m := (u0 + u1) / 2.0
		var faixas := []
		for v: Array in p[8]:
			if absf(m - v[0]) < v[1] / 2.0:
				faixas.append([float(v[2]), float(v[2] + v[3])])
		faixas.sort()
		faixas.append([float(p[5] + p[6]), 0.0])
		var y: float = p[5]
		for f: Array in faixas:
			if f[0] - y > 0.01:
				var c := a + d * m
				out.append({"c": Vector3(c.x, (y + f[0]) / 2.0, c.y), "s": Vector3(u1 - u0 if ao_x else e, f[0] - y, e if ao_x else u1 - u0), "giro": 0.0})
			y = f[1]
	return out


static func _som(m: String) -> String:
	for q: String in ["pedra", "reboco", "telha", "tijolo", "marmore", "tex_"]:
		if m.begins_with(q):
			return "pedra"
	return "metal" if m.begins_with("metal") else "madeira"


func solidos() -> Array:
	var out := []
	for g: String in grupos:
		var d: Dictionary = grupos[g]
		for p: Array in d.get("paredes", []):
			for s: Dictionary in _corta(p):
				s.piso = _som(p[0])
				out.append(s)
		for c: Array in d.get("caixas", []):
			out.append({"c": Vector3(c[1], c[2] + c[5] / 2.0, c[3]), "s": Vector3(c[4], c[5], c[6]), "giro": deg_to_rad(c[7]), "piso": _som(c[0])})
		for p: Array in d.get("pisos", []):
			out.append({"c": Vector3((p[1] + p[3]) / 2.0, p[5] - p[6] / 2.0, (p[2] + p[4]) / 2.0), "s": Vector3(p[3] - p[1], p[6], p[4] - p[2]), "giro": 0.0, "piso": _som(p[0]), "andar": true})
	for n: String in moveis:
		for m: Array in moveis[n]:
			var giro := deg_to_rad(m[3])
			var k: float = m[4]
			for c: Array in _col(n):
				out.append({"c": Vector3(m[0], m[1], m[2]) + Basis(Vector3.UP, giro) * (Vector3(c[0], c[1] + c[4] / 2.0, c[2]) * k), "s": Vector3(c[3], c[4], c[5]) * k, "giro": giro, "piso": piso_de.get(n, "madeira")})
	return out


func _col(n: String) -> Array:
	if col.has(n):
		return col[n]
	if not _caixas_de.has(n):
		var a := AABB()
		var cam := "res://assets/models/%s.glb" % n
		if ResourceLoader.exists(cam):
			var m: Node = (load(cam) as PackedScene).instantiate()
			for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
				var b := mi.transform * mi.get_aabb()
				a = b if a.size == Vector3.ZERO else a.merge(b)
			m.free()
		var c := a.get_center()
		_caixas_de[n] = [[c.x, 0.0, c.z, a.size.x * 0.94, a.end.y, a.size.z * 0.94]]
	return _caixas_de[n]


func rampas() -> Array:
	var out := []
	for g: String in grupos:
		for r: Array in grupos[g].get("rampas", []):
			var a := Vector2(r[1], r[2])
			var b := Vector2(r[4], r[5])
			out.append({"a": a, "b": b, "y0": float(r[3]), "y1": float(r[6]), "l": float(r[7]), "d": (b - a).normalized(), "comp": a.distance_to(b), "piso": _som(r[0])})
	return out


# ---------------------------------------------------------------- física

func _corpo(piso: String) -> StaticBody3D:
	if not _corpos.has(piso):
		var b := StaticBody3D.new()
		b.name = "Fis_" + piso
		b.collision_layer = 1
		b.collision_mask = 0
		b.set_meta("piso", piso)
		add_child(b)
		_corpos[piso] = b
	return _corpos[piso]


func _forma(piso: String, sh: Shape3D, t: Transform3D) -> void:
	var c := CollisionShape3D.new()
	c.shape = sh
	c.transform = t
	_corpo(piso).add_child(c)


func _bloco(piso: String, t3: Vector3, t: Transform3D) -> void:
	var b := BoxShape3D.new()
	b.size = t3
	_forma(piso, b, t)


func _casco(piso: String, pts: PackedVector3Array) -> void:
	var h := ConvexPolygonShape3D.new()
	h.points = pts
	_forma(piso, h, Transform3D.IDENTITY)


func _fisica() -> void:
	_bloco("terra", Vector3(160, 1, 140), Transform3D(Basis.IDENTITY, Vector3(0, -0.5, 0)))
	for s: Dictionary in _solidos:
		_bloco(s.piso, s.s, Transform3D(Basis(Vector3.UP, s.giro), s.c))
	for r: Dictionary in rampas():   # cunha cheia até embaixo: ninguém fica preso debaixo da escada
		var l: Vector2 = Vector2(-r.d.y, r.d.x) * r.l / 2.0
		var pts := PackedVector3Array()
		for q: Vector2 in [l, -l]:
			pts.append(Vector3(r.a.x + q.x, r.y0 - 0.02, r.a.y + q.y))
			pts.append(Vector3(r.b.x + q.x, r.y0 - 0.02, r.b.y + q.y))
			pts.append(Vector3(r.b.x + q.x, r.y1, r.b.y + q.y))
		_casco(r.piso, pts)
	for g: String in grupos:
		for t: Array in grupos[g].get("telhados", []):
			_telhado(t)
	# bordas: o que se vê (cerca, muro) até 2 m e parede invisível até o céu
	var c := tamanho.get_center()
	var m := tamanho.size / 2.0 - Vector2(0.25, 0.25)
	for b: Array in [[c.x, c.y - m.y, m.x * 2, 0.3], [c.x, c.y + m.y, m.x * 2, 0.3], [c.x - m.x, c.y, 0.3, m.y * 2], [c.x + m.x, c.y, 0.3, m.y * 2]]:
		var pe := 2.0 if janelas.is_empty() else 2.3   # com janelas, o muro de pedra já fecha embaixo e o vão fica livre para a bala
		if janelas.is_empty():
			_bloco("madeira", Vector3(b[2], 2.0, b[3]), Transform3D(Basis.IDENTITY, Vector3(b[0], 1, b[1])))
		_bloco("terra", Vector3(b[2], 18.0 - pe, b[3]), Transform3D(Basis.IDENTITY, Vector3(b[0], (18.0 + pe) / 2.0, b[1])))


func _telhado(t: Array) -> void:
	var x0: float = t[1]
	var z0: float = t[2]
	var x1: float = t[3]
	var z1: float = t[4]
	var y: float = t[5]
	var h: float = t[6]
	if t[7] == "p":
		_casco("pedra", PackedVector3Array([Vector3(x0, y, z0), Vector3(x1, y, z0), Vector3(x0, y, z1), Vector3(x1, y, z1), Vector3((x0 + x1) / 2, y + h, (z0 + z1) / 2)]))
		return
	var ao_x: bool = t[7] == "x"
	var meia := (z1 - z0 if ao_x else x1 - x0) / 2.0
	var comp := (x1 - x0 if ao_x else z1 - z0) + 0.8
	var ang := atan2(h, meia)
	var lado := sqrt(h * h + meia * meia) + 0.5
	for s in [-1.0, 1.0]:
		var f := Vector3(0, -sin(ang), s * cos(ang)) if ao_x else Vector3(s * cos(ang), -sin(ang), 0)   # desce do espigão
		var eixo := Vector3(1, 0, 0) if ao_x else Vector3(0, 0, 1)
		var no := Vector3((x0 + x1) / 2, y + h, (z0 + z1) / 2) + f * lado / 2.0
		_bloco("madeira", Vector3(comp, 0.12, lado), Transform3D(Basis(eixo, f.cross(eixo), f), no))
	if t[0] == "telha_azul" or t.size() > 8:   # aberto dos lados
		return
	for s in [-1.0, 1.0]:   # oitões
		var pts := PackedVector3Array()
		for e in [-0.1, 0.1]:
			if ao_x:
				var x: float = (x0 if s < 0 else x1) + e
				pts.append_array([Vector3(x, y, z0), Vector3(x, y, z1), Vector3(x, y + h, (z0 + z1) / 2)])
			else:
				var z: float = (z0 if s < 0 else z1) + e
				pts.append_array([Vector3(x0, y, z), Vector3(x1, y, z), Vector3((x0 + x1) / 2, y + h, z)])
		_casco("madeira", pts)


# ---------------------------------------------------------------- caminhos

func _cel(p: Vector3) -> Vector2i:
	return Vector2i(floori((p.x - tamanho.position.x) / CEL), floori((p.z - tamanho.position.y) / CEL))


func _meio(c: Vector2i) -> Vector2:
	return tamanho.position + (Vector2(c) + Vector2(0.5, 0.5)) * CEL


static func _na_rampa(r: Dictionary, p: Vector2, folga: float) -> float:
	var q: Vector2 = p - r.a
	var u: float = q.dot(r.d)
	if u < -folga or u > r.comp + folga or absf(q.dot(Vector2(-r.d.y, r.d.x))) > r.l / 2.0 + folga:
		return -99.0
	return lerpf(r.y0, r.y1, clampf(u / r.comp, 0, 1))


func _caminhos() -> void:
	if _astar != null:
		return
	if _feitos.has(nome):
		_astar = _feitos[nome].astar
		_andares = _feitos[nome].andares
		return
	if _solidos.is_empty():
		_solidos = solidos()
	_astar = AStar3D.new()
	var nx := int(tamanho.size.x / CEL)
	var nz := int(tamanho.size.y / CEL)
	var rs := rampas()
	var bloq := {}   # célula -> [[y0, y1]...]
	var piso := {}   # célula -> [[y, -1]...]
	for s: Dictionary in _solidos:
		var b := Basis(Vector3.UP, -s.giro)
		var raio := (Vector2(s.s.x, s.s.z).length() if s.giro != 0.0 else maxf(s.s.x, s.s.z)) / 2.0 + RAIO
		var a := _cel(s.c - Vector3(raio, 0, raio)).clamp(Vector2i.ZERO, Vector2i(nx - 1, nz - 1))
		var z := _cel(s.c + Vector3(raio, 0, raio)).clamp(Vector2i.ZERO, Vector2i(nx - 1, nz - 1))
		for i in range(a.x, z.x + 1):
			for j in range(a.y, z.y + 1):
				var c := Vector2i(i, j)
				var m := _meio(c)
				var q := b * Vector3(m.x - s.c.x, 0, m.y - s.c.z)
				if absf(q.x) < s.s.x / 2.0 + RAIO and absf(q.z) < s.s.z / 2.0 + RAIO:
					bloq.get_or_add(c, []).append([s.c.y - s.s.y / 2.0, s.c.y + s.s.y / 2.0])
				if s.has("andar") and absf(q.x) <= s.s.x / 2.0 and absf(q.z) <= s.s.z / 2.0:
					piso.get_or_add(c, []).append([s.c.y + s.s.y / 2.0, -1])
	for i in range(1, nx - 1):
		for j in range(1, nz - 1):
			var c := Vector2i(i, j)
			var m := _meio(c)
			if not tamanho.grow(-0.7).has_point(m):
				continue
			var ys: Array = [[0.0, -1]] + piso.get(c, [])
			for k in rs.size():
				var h := _na_rampa(rs[k], m, 0.0)
				if h > -1 and absf((m - rs[k].a).dot(Vector2(-rs[k].d.y, rs[k].d.x))) < rs[k].l / 2.0 - 0.18:
					ys.append([h, k])
			for y: Array in ys:
				var livre := true
				for b: Array in bloq.get(c, []):
					if b[0] < y[0] + ALTO and b[1] > y[0] + DEGRAU:
						livre = false
						break
				if livre:
					for k in rs.size():
						if k != y[1]:
							var h := _na_rampa(rs[k], m, RAIO)
							if h > y[0] + DEGRAU and rs[k].y0 < y[0] + ALTO:
								livre = false
								break
				if livre:
					var id: int = (i * nz + j) * 6 + _andares.get(c, []).size()
					_andares.get_or_add(c, []).append([y[0], y[1], id])
					_astar.add_point(id, Vector3(m.x, y[0], m.y))
	for c: Vector2i in _andares:
		for d: Vector2i in [Vector2i(1, 0), Vector2i(0, 1), Vector2i(1, 1), Vector2i(1, -1)]:
			for a: Array in _andares[c]:
				var b := _passa(a, c, c + d, rs)
				if b.is_empty():
					continue
				if d.x != 0 and d.y != 0 and (_passa(a, c, c + Vector2i(d.x, 0), rs).is_empty() or _passa(a, c, c + Vector2i(0, d.y), rs).is_empty()):
					continue
				_astar.connect_points(a[2], b[2])
	# tira as ilhas (sala fechada, em cima do forro...): fica só o maior pedaço
	var visto := {}
	var maior := {}
	for id0 in _astar.get_point_ids():
		if visto.has(id0):
			continue
		var ilha := {id0: true}
		var fila: Array = [id0]
		while not fila.is_empty():
			for v in _astar.get_point_connections(fila.pop_back()):
				if not ilha.has(v):
					ilha[v] = true
					fila.append(v)
		visto.merge(ilha)
		if ilha.size() > maior.size():
			maior = ilha
	for c: Vector2i in _andares.keys():
		for a: Array in _andares[c].duplicate():
			if not maior.has(a[2]):
				_astar.remove_point(a[2])
				_andares[c].erase(a)
		if _andares[c].is_empty():
			_andares.erase(c)
	_feitos[nome] = {"astar": _astar, "andares": _andares}


## Dá para passar do andar "a" (célula c) para a célula vizinha n? Devolve o andar de lá.
func _passa(a: Array, c: Vector2i, n: Vector2i, rs: Array) -> Array:
	for b: Array in _andares.get(n, []):
		var dy: float = absf(a[0] - b[0])
		if a[1] == b[1]:
			if dy <= (0.55 if a[1] >= 0 else DEGRAU):
				return b
		elif dy <= 0.4:
			var r: Dictionary = rs[maxi(a[1], b[1])]
			if absf(Vector2(n - c).normalized().dot(r.d)) > 0.9:
				return b
	return []


func _perto(p: Vector3) -> int:
	var c := _cel(p)
	var melhor := -1
	var nota := INF
	for r in 7:
		for i in range(-r, r + 1):
			for j in range(-r, r + 1):
				if maxi(absi(i), absi(j)) != r:
					continue
				for a: Array in _andares.get(c + Vector2i(i, j), []):
					if _astar.is_point_disabled(a[2]):
						continue
					var n := _meio(c + Vector2i(i, j)).distance_to(Vector2(p.x, p.z)) + absf(a[0] - p.y) * 2.5
					if n < nota:
						nota = n
						melhor = a[2]
		if melhor >= 0 and nota < r * CEL + 0.4:
			break
	return melhor


## Caminho andável (sobe escada, entra em casa). Vazio = não há.
func caminho(de: Vector3, ate: Vector3) -> PackedVector3Array:
	_caminhos()
	var a := _perto(de)
	var b := _perto(ate)
	if a < 0 or b < 0:
		return PackedVector3Array()
	var p := _astar.get_point_path(a, b)
	if p.size() < 3:
		return p
	var out := PackedVector3Array([p[0]])   # estica o barbante: tira as quinas à toa
	var i := 0
	while i < p.size() - 1:
		var j := mini(i + 16, p.size() - 1)
		while j > i + 1 and not _reto(p[i], p[j]):
			j -= 1 if j - i < 6 else 3
		j = maxi(j, i + 1)
		out.append(p[j])
		i = j
	return out


## Anda em linha reta de a até b sem sair do que é andável (com a largura do corpo)?
func _reto(a: Vector3, b: Vector3) -> bool:
	var plano := Vector2(b.x - a.x, b.z - a.z)
	var n := ceili(plano.length() / 0.2)
	var l := plano.normalized().orthogonal() * 0.3
	for lado in [Vector2.ZERO, l, -l]:
		var y := a.y
		for i in range(1, n):
			var p := a.lerp(b, float(i) / n) + Vector3(lado.x, 0, lado.y)
			var achou := false
			for q: Array in _andares.get(_cel(p), []):
				if absf(q[0] - y) < 0.4 and absf(q[0] - p.y) < 0.35:
					y = q[0]
					achou = true
					break
			if not achou:
				return false
	return true


## Já dá para perguntar caminhos?
func pronto() -> bool:
	return true


## Um lugar qualquer onde dá para ficar de pé.
func ponto_solto() -> Vector3:
	_caminhos()
	var ids := _astar.get_point_ids()
	return _astar.get_point_position(ids[randi() % ids.size()])


func pontos_de_ronda() -> Array:
	return ronda if _alcance.is_empty() else ronda.filter(alcanca)


# ---------------------------------------------------------------- portas trancadas (Noite dos Ossos)

func fecha_portas() -> void:
	abre_todas()
	if portas.is_empty():
		return
	_caminhos()
	for k in portas.size():
		var p: Array = portas[k]
		var b := Basis(Vector3.UP, deg_to_rad(p[2]))
		var ids: Array = []
		var c := _cel(Vector3(p[0], 0, p[1]))
		for i in range(-3, 4):
			for j in range(-3, 4):
				var cel := c + Vector2i(i, j)
				var m := _meio(cel) - Vector2(p[0], p[1])
				var q := Vector3(m.x, 0, m.y) * b   # na medida da porta: x ao longo dela
				if absf(q.x) < 1.2 and absf(q.z) < 0.6:
					for a: Array in _andares.get(cel, []):
						if a[0] < 1.0:
							ids.append(a[2])
							_astar.set_point_disabled(a[2], true)
		var no := StaticBody3D.new()
		no.collision_layer = 1
		no.collision_mask = 0
		no.set_meta("piso", "madeira")
		no.transform = Transform3D(b, Vector3(p[0], 0, p[1]))
		var cs := CollisionShape3D.new()
		var cx := BoxShape3D.new()
		cx.size = Vector3(1.86, 2.4, 0.3)
		cs.shape = cx
		cs.position.y = 1.2
		no.add_child(cs)
		var mo: Node3D = (load("res://assets/models/arena_tranca.glb") as PackedScene).instantiate()
		mo.name = "Tabuas"
		no.add_child(mo)
		for mi: MeshInstance3D in mo.find_children("*", "MeshInstance3D", true, false):
			for s in mi.mesh.get_surface_count():
				mi.set_surface_override_material(s, material(mi.mesh.surface_get_material(s)))
		for lado: float in [-1.0, 1.0]:
			var r := Label3D.new()
			r.text = str(int(p[3]))
			r.font_size = 72
			r.outline_size = 16
			r.pixel_size = 0.0036
			r.modulate = Color(1, 0.86, 0.45)
			r.position = Vector3(0, 1.72, 0.24 * lado)
			r.rotation.y = 0.0 if lado > 0.0 else PI
			r.visibility_range_end = 15.0
			no.add_child(r)
		add_child(no)
		_trancas[k] = {"no": no, "ids": ids}
	_recalcula()


func porta_fechada(k: int) -> bool:
	return _trancas.has(k)


func portas_abertas() -> Array:
	return range(portas.size()).filter(func(k): return not _trancas.has(k))


## Devolve as tábuas soltas, para quem chamou derrubar com gosto (null = já estava aberta).
func abre_porta(k: int, conta := true) -> Node3D:
	if not _trancas.has(k):
		return null
	var t: Dictionary = _trancas[k]
	_trancas.erase(k)
	for id in t.ids:
		_astar.set_point_disabled(id, false)
	var mo: Node3D = t.no.get_node("Tabuas")
	mo.reparent(self)
	t.no.queue_free()
	if conta:
		_recalcula()
	return mo


func abre_todas() -> void:
	for k in _trancas.keys():
		abre_porta(k, false).queue_free()
	_alcance = {}


func _exit_tree() -> void:   # os caminhos são guardados para a próxima vez: não deixar porta trancada neles
	for t in _trancas.values():
		for id in t.ids:
			_astar.set_point_disabled(id, false)


func _recalcula() -> void:
	_alcance = {}
	if _trancas.is_empty():
		return
	var comeco := _perto(partida)
	var viu := {comeco: true}
	var fila: Array = [comeco]
	while not fila.is_empty():
		for v in _astar.get_point_connections(fila.pop_back()):
			if not viu.has(v) and not _astar.is_point_disabled(v):
				viu[v] = true
				fila.append(v)
	_alcance = viu


## Dá para chegar aqui com as portas de agora?
func alcanca(p: Vector3) -> bool:
	return _alcance.is_empty() or _alcance.has(_perto(p))


func _nascer() -> void:
	nascer.clear()
	for p in nasce_em:
		var q := _astar.get_point_position(_perto(p if p is Vector3 else Vector3(p.x, 0, p.y)))
		nascer.append({"p": q, "giro": atan2(q.x, q.z)})   # olha para o meio (frente = -Z)


# ---------------------------------------------------------------- o que se vê

func _por_modelo(n: String) -> void:
	var c := "res://assets/models/%s.glb" % n
	if not ResourceLoader.exists(c):
		return
	var m: Node3D = (load(c) as PackedScene).instantiate()
	for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		for s in mi.mesh.get_surface_count():
			mi.set_surface_override_material(s, material(mi.mesh.surface_get_material(s)))
	add_child(m)


## Material com textura pelo nome (veio, reboco, pedra, telha, tex_<arquivo de assets/casa>); a cor vem do modelo. "acende" = luz própria.
func material(velho: Material) -> Material:
	var b := velho as BaseMaterial3D
	if b == null:
		return velho
	var nm := b.resource_name.to_lower()
	if _mats.has(nm):
		return _mats[nm]
	var m := StandardMaterial3D.new()
	m.albedo_color = b.albedo_color
	m.roughness = 0.92
	var esc := Vector3.ZERO
	var tex := ""
	if nm.begins_with("tex_"):
		m.albedo_texture = load("res://assets/casa/%s.png" % nm.substr(4))
		m.uv1_triplanar = true
		m.uv1_scale = Vector3.ONE * 0.42
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
	elif nm.begins_with("veio_"):
		tex = "veio"
		esc = {"x": Vector3(0.22, 2.6, 2.6), "y": Vector3(2.6, 0.22, 2.6), "z": Vector3(2.6, 2.6, 0.22)}[nm[5]]
	elif nm.begins_with("reboco"):
		tex = "reboco"
		esc = Vector3.ONE * 0.32
	elif nm.begins_with("marmore"):
		tex = "reboco"
		esc = Vector3.ONE * 0.6
		m.roughness = 0.25
	elif nm.begins_with("pedra") or nm.begins_with("tijolo"):
		tex = "pedra"
		esc = Vector3.ONE * 0.9
	elif nm.begins_with("telha") or nm.begins_with("palha") or nm.begins_with("casca"):
		tex = "pedra"
		esc = Vector3(1.6, 0.5, 1.6)
	elif nm.begins_with("acende"):
		m.emission_enabled = true
		m.emission = b.albedo_color
		m.emission_energy_multiplier = 2.1
	elif nm.begins_with("ferro") or nm.begins_with("latao") or nm.begins_with("ouro"):
		m.metallic = 0.75
		m.roughness = 0.4
	elif nm.begins_with("pintura"):
		m.metallic = 0.2
		m.roughness = 0.22
	elif nm.begins_with("folha"):
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
	if tex != "":
		m.albedo_texture = _ruido(tex, false)
		m.normal_enabled = true
		m.normal_texture = _ruido(tex, true)
		m.normal_scale = 0.55
		m.uv1_triplanar = true
		m.uv1_scale = esc
	_mats[nm] = m
	return m


static var _ruidos := {}
static func _ruido(qual: String, normal: bool) -> NoiseTexture2D:
	var k := qual + str(normal)
	if not _ruidos.has(k):
		var n := FastNoiseLite.new()
		n.seed = hash(qual) % 999
		n.noise_type = FastNoiseLite.TYPE_CELLULAR if qual == "pedra" else FastNoiseLite.TYPE_SIMPLEX_SMOOTH
		n.frequency = {"veio": 0.028, "reboco": 0.012, "pedra": 0.03}[qual]
		n.fractal_octaves = 5
		var t := NoiseTexture2D.new()
		t.width = 512
		t.height = 512
		t.seamless = true
		t.noise = n
		t.as_normal_map = normal
		if normal:
			t.bump_strength = 5.0
		else:
			var g := Gradient.new()
			g.set_color(0, Color(0.62, 0.58, 0.56) if qual == "veio" else Color(0.7, 0.68, 0.7))
			g.set_color(1, Color(1.12, 1.1, 1.06))
			t.color_ramp = g
		_ruidos[k] = t
	return _ruidos[k]


func _por_moveis() -> void:
	for n: String in moveis:
		if n.begins_with("arena_"):   # nosso e leve: todos num desenho só
			var ts := []
			for m: Array in moveis[n]:
				ts.append(Transform3D(Basis(Vector3.UP, deg_to_rad(m[3])).scaled(Vector3.ONE * m[4]), Vector3(m[0], m[1], m[2])))
			_varios(n, ts)
		else:                          # do jogo: um por um, para cada um ficar mais simples de longe (LOD)
			for m: Array in moveis[n]:
				_peca(n, Vector3(m[0], m[1], m[2]), deg_to_rad(m[3]), m[4])


## Modelo que o jogo já tem, no lugar. longe = some a partir dessa distância (0 = nunca).
func _peca(n: String, em: Vector3, giro := 0.0, k := 1.0, longe := 0.0) -> Node3D:
	var m: Node3D = preload("res://scripts/moveis.gd").model(n)
	if m == null:
		return null
	m.position = em
	m.rotation.y = giro
	m.scale = Vector3.ONE * k
	for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		mi.lod_bias = 0.55
		mi.visibility_range_end = longe
	add_child(m)
	return m


## Modelos repetidos: um MultiMesh por malha.
func _varios(n: String, ts: Array, sombra := true) -> void:
	var c := "res://assets/models/%s.glb" % n
	if not ResourceLoader.exists(c) or ts.is_empty():
		return
	var m: Node3D = (load(c) as PackedScene).instantiate()
	for mi: MeshInstance3D in m.find_children("*", "MeshInstance3D", true, false):
		var malha: ArrayMesh = mi.mesh.duplicate()
		for s in malha.get_surface_count():
			malha.surface_set_material(s, material(malha.surface_get_material(s)))
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = malha
		mm.instance_count = ts.size()
		for i in ts.size():
			mm.set_instance_transform(i, ts[i] * mi.transform)
		var no := MultiMeshInstance3D.new()
		no.name = "Mm_" + n
		no.multimesh = mm
		if not sombra:
			no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(no)
	m.free()


## Cerca (arena_cerca, 2,5 m cada) em volta do mapa.
func _cerca(modelo := "arena_cerca") -> void:
	var c := tamanho.get_center()
	var m := tamanho.size / 2.0
	var ts := []
	var n := ceili(m.x * 2 / 2.5)
	for i in n:
		for s in [-1, 1]:
			ts.append(Transform3D(Basis(Vector3.UP, 0.0 if s < 0 else PI).scaled_local(Vector3(m.x * 2 / n / 2.5, 1, 1)), Vector3(c.x - m.x + (i + 0.5) * m.x * 2 / n, 0, c.y + s * (m.y - 0.3))))
	n = ceili(m.y * 2 / 2.5)
	for i in n:
		for s in [-1, 1]:
			ts.append(Transform3D(Basis(Vector3.UP, -PI / 2 * s).scaled_local(Vector3(m.y * 2 / n / 2.5, 1, 1)), Vector3(c.x + s * (m.x - 0.3), 0, c.y - m.y + (i + 0.5) * m.y * 2 / n)))
	_varios(modelo, ts)


## Coisas em volta, do lado de fora da cerca. perto/longe = vezes o tamanho do mapa.
func _em_volta(modelo: String, quantos: int, perto: float, longe: float, k0: float, k1: float, sorte: RandomNumberGenerator) -> void:
	var ts := []
	var m := tamanho.size / 2.0
	for i in quantos:
		var a := TAU * i / quantos
		var d := Vector2(cos(a), sin(a))
		var k := minf(m.x / maxf(absf(d.x), 0.001), m.y / maxf(absf(d.y), 0.001))
		var p := tamanho.get_center() + d * (k * sorte.randf_range(perto, longe) + 0.8)
		var e := sorte.randf_range(k0, k1)
		var t := Transform3D(Basis(Vector3.UP, sorte.randf() * TAU).scaled(Vector3(e, e * sorte.randf_range(0.9, 1.2), e)), Vector3(p.x, -0.08, p.y))
		if not janelas.any(func(j): return Vector2(j[0], j[1]).distance_to(p) < 4.2):   # nada na frente das janelas
			ts.append(t)
	_varios(modelo, ts, false)


## Tufos de capim longe das trilhas e das casas.
func _capim(quantos: int, sorte: RandomNumberGenerator) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in 7:
		var a := TAU * i / 7.0
		var d := Vector3(cos(a), 0, sin(a))
		var l := Vector3(-d.z, 0, d.x) * 0.018
		var b := d * 0.05
		for v: Array in [[b - l, 0.0], [b + l, 0.0], [d * 0.13 + Vector3(0, 0.2 + 0.05 * (i % 3), 0), 1.0]]:
			st.set_normal(Vector3.UP)
			st.set_color((capim_cores[0] as Color).lerp(capim_cores[1], v[1]))
			st.add_vertex(v[0])
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 1.0
	st.set_material(m)
	var malha := st.commit()
	var quadras := {}   # em quadras de 15 m: o que está fora da vista não é desenhado
	for i in quantos:
		var p := tamanho.position + Vector2(sorte.randf(), sorte.randf()) * tamanho.size
		var d := _da_trilha(p)
		if d < 1.5 or p.length() < praca + 1.8 or (d < 3.0 and sorte.randf() < 0.6) or _dentro(p):
			continue
		var livre := false
		for a: Array in _andares.get(_cel(Vector3(p.x, 0, p.y)), []):
			livre = livre or a[0] < 0.01
		if livre:
			quadras.get_or_add(Vector2i((p - tamanho.position) / 15.0), []).append(Transform3D(Basis(Vector3.UP, sorte.randf() * TAU).scaled(Vector3.ONE * sorte.randf_range(0.6, 1.4)), Vector3(p.x, 0, p.y)))
	for q: Vector2i in quadras:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = malha
		mm.instance_count = quadras[q].size()
		for i in mm.instance_count:
			mm.set_instance_transform(i, quadras[q][i])
		var no := MultiMeshInstance3D.new()
		no.multimesh = mm
		no.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		no.visibility_range_end = 34.0
		add_child(no)


func _dentro(p: Vector2) -> bool:
	for g: String in grupos:
		for t: Array in grupos[g].get("telhados", []):
			if Rect2(t[1], t[2], t[3] - t[1], t[4] - t[2]).has_point(p):
				return true
	return false


func _da_trilha(p: Vector2) -> float:
	var d := INF
	for t: Array in trilhas:
		for i in t.size() - 1:
			d = minf(d, p.distance_to(Geometry2D.get_closest_point_to_segment(p, t[i], t[i + 1])))
	return d


## Chão de terra: mato fora das trilhas, marca de roda no meio delas, assoalho dentro das casas.
func _chao() -> void:
	var sh := Shader.new()
	var seg := ""
	for t: Array in trilhas:
		for i in t.size() - 1:
			seg += "\td = min(d, trecho(p, vec2(%f, %f), vec2(%f, %f)));\n" % [t[i].x, t[i].y, t[i + 1].x, t[i + 1].y]
	var casas := ""
	for g: String in grupos:
		for t: Array in grupos[g].get("telhados", []):
			casas += "\tcasa = max(casa, quadra(p, vec4(%f, %f, %f, %f)));\n" % [t[1], t[2], t[3], t[4]]
	sh.code = """shader_type spatial;
uniform sampler2D ruido : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grao : repeat_enable, filter_linear_mipmap_anisotropic;
uniform sampler2D grao_n : hint_normal, repeat_enable, filter_linear_mipmap_anisotropic;
uniform vec3 c0 : source_color; uniform vec3 c1 : source_color; uniform vec3 c2 : source_color; uniform vec3 c3 : source_color;
uniform float praca;
varying vec2 pos;
float trecho(vec2 p, vec2 a, vec2 b) { vec2 q = p - a, r = b - a; return length(q - r * clamp(dot(q, r) / dot(r, r), 0.0, 1.0)); }
float quadra(vec2 p, vec4 r) { return step(r.x, p.x) * step(p.x, r.z) * step(r.y, p.y) * step(p.y, r.w); }
void vertex() { pos = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xz; UV = pos * 0.45; }
void fragment() {
	vec2 p = pos;
	float n = texture(ruido, p * 0.045).r, n2 = texture(ruido, p * 0.21).r, g = texture(grao, p * 0.45).r;
	float d = 99.0, casa = 0.0;
%s%s	float roda = smoothstep(0.24, 0.05, abs(abs(d) - 0.62)) * step(praca, length(p));
	d = min(d, length(p) - praca + 1.4);
	float terra = 1.0 - smoothstep(1.1, 2.5, d + (n - 0.8) * 3.4);
	vec3 mato = mix(c0, c1, smoothstep(0.6, 1.0, n));
	mato = mix(mato, c2, smoothstep(0.82, 1.0, n2) * 0.6);
	vec3 barro = mix(c2, c3, n2) * (1.0 - roda * terra * 0.24);
	vec3 c = mix(mato, barro, terra) * (0.62 + 0.42 * g);
	vec2 t = p * vec2(0.5, 4.2);
	float ripa = fract(sin(floor(t.y) * 71.7) * 437.5);
	vec3 tabua = mix(vec3(0.055, 0.026, 0.013), vec3(0.13, 0.065, 0.03), ripa) * (0.7 + 0.35 * texture(ruido, vec2(p.x * 0.07 + ripa, p.y * 0.9)).r);
	tabua *= smoothstep(0.0, 0.07, fract(t.y)) * smoothstep(0.0, 0.012, fract(t.x + ripa));
	ALBEDO = mix(c, tabua, casa);
	ROUGHNESS = 0.95;
	NORMAL_MAP = texture(grao_n, p * 0.45).rgb;
	NORMAL_MAP_DEPTH = 0.7 * (1.0 - casa);
}""" % [seg, casas]
	var m := ShaderMaterial.new()
	m.shader = sh
	for i in 4:
		m.set_shader_parameter("c%d" % i, chao_cores[i])
	m.set_shader_parameter("praca", praca)
	m.set_shader_parameter("ruido", _ruido("reboco", false))
	m.set_shader_parameter("grao", _ruido("pedra", false))
	m.set_shader_parameter("grao_n", _ruido("pedra", true))
	_plano(Rect2(-90, -80, 180, 160), 0.0, m)


func _plano(r: Rect2, y: float, m: Material) -> MeshInstance3D:
	var pl := PlaneMesh.new()
	pl.size = r.size
	pl.material = m
	var mi := MeshInstance3D.new()
	mi.mesh = pl
	mi.position = Vector3(r.get_center().x, y, r.get_center().y)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi


# ---------------------------------------------------------------- luz e céu

func luz() -> void:
	pass


## d: cima, lado, baixo, forca (ambiente); nevoa [cor, densidade]; sol {giro, cor, forca}; ceu {alto, meio, baixo, sol, sol_em, morro, morro2, estrelas, nuvem, nuvem2, luar}
func _clima(d: Dictionary) -> void:
	var env := Environment.new()
	preload("res://scripts/luz.gd").ambiente(env, d.cima, d.lado, d.baixo, d.forca * (0.74 if d.has("sol") else 0.9))   # menos luz geral: a sombra do sol fica de verdade
	preload("res://scripts/luz.gd").cantos(env, 2.4)
	env.background_mode = Environment.BG_COLOR
	env.background_color = d.ceu.baixo
	env.fog_enabled = d.nevoa[1] > 0.0
	env.fog_light_color = d.nevoa[0]
	env.fog_density = d.nevoa[1]
	env.fog_sky_affect = 0.0
	env.fog_sun_scatter = 0.35       # contra o sol, a poeira do ar brilha
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)
	if d.get("ciclo", false):   # o dia passa neste mapa: sol, lua, neblina e luz geral saem do ceu.gd
		var dia := preload("res://scripts/ceu.gd").new()
		dia.env = env
		dia.forca = 1.25
		for l: Array in d.get("lampioes", []):   # acendem quando escurece
			var em := Vector3(l[0], 2.2, l[2]) + Basis(Vector3.UP, deg_to_rad(l[3])) * Vector3(0.42, 0, 0)
			dia.postes.append([_lamp(em, Color(1.0, 0.7, 0.36), 2.6, 8.0), 3.2])
			dia.postes.append([preload("res://scripts/luz.gd").halo(self, em, Color(1.0, 0.7, 0.36), 2.4, 0.3), 1.0])
		add_child(dia)
	elif d.has("sol"):
		var sol := DirectionalLight3D.new()
		sol.name = "Sol"
		sol.rotation_degrees = d.sol.giro
		sol.light_color = d.sol.cor
		sol.light_energy = d.sol.forca * 1.3
		sol.shadow_enabled = true
		sol.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
		sol.directional_shadow_max_distance = 48.0
		sol.directional_shadow_split_1 = 0.24
		sol.shadow_blur = 1.2
		sol.shadow_normal_bias = 1.4
		add_child(sol)
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, ambient_light_disabled;
#include "res://shaders/ceu.gdshaderinc"
uniform vec3 alto : source_color; uniform vec3 meio : source_color; uniform vec3 baixo : source_color; uniform vec3 sol : source_color;
uniform vec3 morro : source_color; uniform vec3 morro2 : source_color; uniform vec3 nuvem : source_color; uniform vec3 nuvem2 : source_color;
uniform vec3 sol_em; uniform float estrelas; uniform float mesa; uniform float ciclo; uniform float tem_lua;
varying vec3 mundo;
void vertex() { mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment() {
	vec3 d = normalize(mundo - CAMERA_POSITION_WORLD);
	float a = atan(d.x, d.z);
	vec3 em = normalize(sol_em), baixo_ = vec3(0.0, -1.0, 0.0);
	vec3 c = ciclo > 0.5 ? ceu_agora(d, TIME) : ceu_pinta(d, alto, meio, baixo, tem_lua > 0.5 ? baixo_ : em, tem_lua > 0.5 ? vec3(0.0) : sol, tem_lua > 0.5 ? em : baixo_, estrelas, nuvem, nuvem2, TIME);
	vec3 esc = mix(vec3(1.0), vec3(0.05, 0.07, 0.16), ciclo * ceu_noite);
	float m1 = 0.075 + 0.045 * sin(a * 3.0 + 1.0) + 0.02 * sin(a * 7.0);
	float m2 = 0.035 + 0.02 * sin(a * 5.0) + 0.012 * abs(sin(a * 40.0));
	float chapada = 0.03 + 0.11 * smoothstep(0.30, 0.36, sin(a * 4.0 + 0.7)) + 0.05 * smoothstep(0.55, 0.6, sin(a * 7.0)) + 0.006 * sin(a * 31.0);
	float chapada2 = 0.022 + 0.05 * smoothstep(0.5, 0.58, sin(a * 5.0 + 2.0)) + 0.005 * sin(a * 23.0);
	m1 = mix(m1, chapada, mesa); m2 = mix(m2, chapada2, mesa);
	vec3 mo = mix(mix(morro, ceu_baixo, 0.25 * ciclo), morro * 0.82, mesa * step(0.5, fract(d.y * 60.0 + 0.3 * sin(a * 20.0))));
	c = mix(c, mo * esc, smoothstep(m1 + 0.003, m1 - 0.003, d.y));
	c = mix(c, morro2 * esc, smoothstep(m2 + 0.003, m2 - 0.003, d.y));
	ALBEDO = c;
}"""
	var m := ShaderMaterial.new()
	m.shader = sh
	for k: String in d.ceu:
		m.set_shader_parameter(k, d.ceu[k])
	m.set_shader_parameter("ciclo", 1.0 if d.get("ciclo", false) else 0.0)
	m.set_shader_parameter("tem_lua", 1.0 if nome in ["vegas", "ossos"] else 0.0)
	var sp := SphereMesh.new()
	sp.radius = 180
	sp.height = 360
	sp.material = m
	var ceu := MeshInstance3D.new()
	ceu.name = "Ceu"
	ceu.mesh = sp
	ceu.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(ceu)


## Lâmpada sem sombra, que some de longe.
func _lamp(em: Vector3, cor: Color, forca: float, raio: float, halo := false) -> OmniLight3D:
	var o := OmniLight3D.new()
	o.position = em
	o.light_color = cor
	o.light_energy = forca * 1.25
	o.omni_range = raio
	o.light_specular = 0.2
	o.distance_fade_enabled = true
	o.distance_fade_begin = 34.0
	o.distance_fade_length = 8.0
	add_child(o)
	if halo:   # só onde existe um lampião de verdade
		preload("res://scripts/luz.gd").halo(self, em, cor, clampf(raio * 0.3, 1.0, 2.4), 0.26)
	return o


# ---------------------------------------------------------------- minimapa

## Vista de cima, norte para cima, 10 pontos por metro; o canto da imagem é tam().position.
func planta() -> Texture2D:
	if _plantas.has(nome):
		return _plantas[nome]
	if _solidos.is_empty():
		_solidos = solidos()
	var k := 10.0
	var o := tamanho.position
	var im := Image.create(int(tamanho.size.x * k), int(tamanho.size.y * k), false, Image.FORMAT_RGBA8)
	im.fill((chao_cores[1] as Color).darkened(0.25))
	var terra := (chao_cores[3] as Color).darkened(0.1)
	for t: Array in trilhas:
		for i in t.size() - 1:
			for q in 40:
				im.fill_rect(Rect2i((t[i].lerp(t[i + 1], q / 40.0) - o) * k - Vector2(13, 13), Vector2(26, 26)), terra)
	var r := int(praca * k)
	for x in range(-r, r + 1):
		var h := sqrt(float(r * r - x * x))
		im.fill_rect(Rect2i(int(-o.x * k) + x, int(-o.y * k - h), 1, int(h * 2)), terra)
	for g: String in grupos:
		for t: Array in grupos[g].get("telhados", []):
			im.fill_rect(Rect2i((Vector2(t[1], t[2]) - o) * k, Vector2(t[3] - t[1], t[4] - t[2]) * k), Color(0.42, 0.33, 0.33))
	for s: Dictionary in _solidos:   # andares de cima, mais claros
		if s.has("andar") and s.c.y < 5.0:
			im.fill_rect(Rect2i((Vector2(s.c.x - s.s.x / 2, s.c.z - s.s.z / 2) - o) * k, Vector2(s.s.x, s.s.z) * k), Color(0.52, 0.42, 0.38))
	for q: Dictionary in rampas():
		var l: Vector2 = (Vector2(-q.d.y, q.d.x) * q.l / 2.0).abs()
		im.fill_rect(Rect2i((q.a.min(q.b) - l - o) * k, ((q.a - q.b).abs() + l * 2) * k), Color(0.76, 0.62, 0.4))
	for s: Dictionary in _solidos:
		if s.has("andar") or s.c.y - s.s.y / 2.0 > 1.0:
			continue
		var m := Vector2(s.s.x, s.s.z).max(Vector2(0.3, 0.3))
		im.fill_rect(Rect2i((Vector2(s.c.x, s.c.z) - m / 2.0 - o) * k, m * k), Color(0.93, 0.87, 0.74) if s.s.y > 1.3 else Color(0.7, 0.62, 0.5))
	_plantas[nome] = ImageTexture.create_from_image(im)
	return _plantas[nome]
