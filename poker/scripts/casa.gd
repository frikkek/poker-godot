## A casa em volta do cassino: sala de música, corredor, dois quartos, banheiro, cozinha, estande de faroeste e sala dos fundos.
## Tudo em unidades do mundo (o cassino é montado maior e encolhido). Também dá o caminho dos bichos entre as salas.
extends Node3D

const Medidas := preload("res://scripts/medidas.gd")
const Sfx := preload("res://scripts/sfx.gd")
const Mat := preload("res://scripts/materiais.gd")
const Bebida := preload("res://scripts/bebida.gd")

const ALTURA := 3.4              # pé-direito: 2,6 deixava tudo apertado
const PORTA_H := 1.96
const PortaFisica := preload("res://scripts/porta_fisica.gd")
const ESPELHO_Y := 1.31          # os olhos dos bonecos ficam a 1,05 m
## Sala → [chão (x, z, largura, fundo), altura, textura do chão, metros por repetição, textura da parede, metros, cor da luz, força]
const Luz := preload("res://scripts/luz.gd")
const SALAS := {
	"cassino": [Rect2(-12, -8.8, 24, 17.6)],
	"musica": [Rect2(12, 0, 9, 8.8), ALTURA, "tabuas", 2.4, "papel_verde", 1.6, Color(1, 0.8, 0.58), 1.5],
	"corredor": [Rect2(12, -2, 15, 2), ALTURA, "tabuas", 2.4, "papel_creme", 1.6, Color(1, 0.84, 0.62), 1.0],
	"quarto1": [Rect2(12, -8.8, 5, 6.8), ALTURA, "tabuas_claras", 2.4, "papel_azul", 1.6, Color(1, 0.86, 0.68), 1.1],
	"quarto2": [Rect2(17, -8.8, 5, 6.8), ALTURA, "tabuas_claras", 2.4, "papel_rosa", 1.6, Color(1, 0.86, 0.72), 1.1],
	"banheiro": [Rect2(22, -8.8, 5, 6.8), ALTURA, "xadrez", 1.6, "azulejo_menta", 1.3, Color(0.95, 0.98, 1.0), 1.4],
	"cozinha": [Rect2(21, 0, 6, 8.8), ALTURA, "xadrez", 2.0, "azulejo_branco", 1.3, Color(1, 0.94, 0.82), 1.5],
	"faroeste": [Rect2(-12, 8.8, 12, 13.2), 5.0, "areia", 3.0, "tabuas", 2.4, Color(1, 0.88, 0.66), 2.6],
	"fundos": [Rect2(1, 8.8, 10, 8.2), ALTURA, "tabuas", 2.0, "tijolo", 1.8, Color(1, 0.62, 0.36), 0.9],
	"jogos": [Rect2(-18, -41.2, 35, 32.4), 8.4, "grama", 3.0, "tijolo", 1.8, Color(0.72, 0.66, 1.0), 0.75],   # a Praça da Sorte, a céu aberto: quem monta é o casa_jogos.gd
	"deposito": [Rect2(17, -17.7, 7, 8.9), ALTURA, "tabuas", 2.0, "tijolo", 1.8, Color(1, 0.7, 0.42), 0.75],
	"pavio": [Rect2(17, -25.7, 8, 8), 3.2],   # o porão, 3,2 m abaixo: quem monta é o pavio/porao.gd
	"descida": [Rect2(11, 11.6, 5, 1.8), 3.2],   # escada da discoteca, ao lado da sala dos fundos: quem monta é o discoteca.gd
	"disco": [Rect2(16, 9.4, 11, 11.2), 3.9],    # a Toca do Grave, também 3,2 m abaixo
	"quintal": [Rect2(-38, -20, 20, 22), 6.0, "grama", 3.0, "tijolo", 1.8, Color(0.55, 0.62, 1.0), 0.5]}
## Portas: [sala, sala, centro (x, z), a parede é um plano de x fixo?, largura, tipo]
const PORTAS := [
	["cassino", "musica", Vector2(12, 3.52), true, 1.5, "dupla"], ["cassino", "faroeste", Vector2(-7.5, 8.8), false, 1.5, "saloon"],
	["cassino", "fundos", Vector2(7.5, 8.8), false, 1.2, "dupla"], ["musica", "corredor", Vector2(19, 0), false, 1.2, "dupla"],
	["corredor", "quarto1", Vector2(14.5, -2), false, 0.94, "porta"], ["corredor", "quarto2", Vector2(19.5, -2), false, 0.94, "porta"],
	["corredor", "banheiro", Vector2(24.5, -2), false, 0.94, "porta"], ["corredor", "cozinha", Vector2(24, 0), false, 1.2, "dupla"],
	["musica", "cozinha", Vector2(21, 6), true, 1.2, "dupla"],
	["cassino", "jogos", Vector2(0, -8.8), false, 3.4, "arco"],
	["jogos", "deposito", Vector2(17, -16.9), true, 1.3, "dupla"], ["deposito", "pavio", Vector2(21, -17.7), false, 1.5, "alcapao"],
	["fundos", "descida", Vector2(11, 12.5), true, 1.3, "dupla"], ["descida", "disco", Vector2(16, 12.5), true, 1.8, "arco"],
	["jogos", "quintal", Vector2(-18, -18.2), true, 1.5, "dupla"]]

const ARCO_H := 2.8              # altura da passagem para a praça dos jogos
var lobby: Node3D
var salas := {}                 # nome → Node3D com tudo da sala (some quando está longe)
var pontos: Array = []          # {p, r, txt (Callable), faz (Callable), sala}
var programas: Array = []       # o que os bichos podem fazer: {alvo, olha, sala, tipo}
var estado := {}                # torneira aberta, luz apagada... (o host passa para quem chega)
var _portas: Array = []
var _vistas := ""             # salas à mostra agora
var salas_jogos: Node3D
var discoteca: Node3D
var _fogos: Array = []
var fogueira := Vector3.INF      # onde fica o fogo que queima quem pisa
var _onde := ""
var _espelho: SubViewport
var _esp_cam: Camera3D
var _tv_mat: ShaderMaterial
var _aguas := {}
var _luzes := {}
var _noite := 1.0
var _cor_sol := Color.WHITE
var ceu: Node3D                   # ceu.gd: o dia passando
var _lampadas := {}           # sala → {sonda, teto, vidros, tecla...}: o que muda quando o interruptor é apertado
const AMBIENTE := 0.5         # luz geral com a lâmpada acesa (o resto vem dela)
const BREU := 0.075            # e apagada: dá para achar a porta, e só
const LUAR := Color(0.55, 0.64, 1.0)
## Interruptores: sala → [onde (x, z), para onde a frente olha]. Do lado da maçaneta, na altura do peito dos bonecos.
const INTERRUPTOR := {
	"musica": [Vector2(12.2, 4.6), PI / 2], "corredor": [Vector2(20.0, -0.12), PI], "quarto1": [Vector2(15.3, -2.12), PI], "quarto2": [Vector2(20.3, -2.12), PI],
	"banheiro": [Vector2(25.3, -2.12), PI], "cozinha": [Vector2(24.95, 0.12), 0.0], "fundos": [Vector2(8.45, 9.0), 0.0], "deposito": [Vector2(17.12, -15.85), PI / 2]}
var _gel: Node3D
var _mats := {}
## Alçapão no chão do depósito e a escada até o porão. Nenhum outro cômodo fica em cima do porão: cada (x, z) tem um só chão,
## e por isso o mapa dos bichos continua plano (ver chao()).
const FUNDO := -3.2
const VAO := Rect2(20.25, -16.4, 1.5, 2.5)      # o buraco no chão (x, z)
const DESCIDA := Rect2(11.9, 11.6, 4.1, 1.8)      # a escada da discoteca desce para +x
const ESCADA := Rect2(20.25, -17.65, 1.5, 3.75)   # começa em z = -13.9 e desce para o fundo da casa
static var _cenas := {}


static func tem(nome: String) -> bool:
	return ResourceLoader.exists("res://assets/models/%s.glb" % nome)


## Em que sala está o ponto ("" = fora da casa).
static func sala_de(p: Vector3) -> String:
	for s in SALAS:
		if (SALAS[s][0] as Rect2).has_point(Vector2(p.x, p.z)):
			return s
	return ""


## Tipo de chão naquele ponto, para o som dos passos (passos.gd).
static func piso_em(p: Vector3) -> String:
	if p.y < -1.0:
		return "piso" if p.z > 0.0 else "pedra"   # discoteca e porão
	var s := sala_de(p)
	if s in ["jogos", "quintal"]:
		return (load("res://scripts/casa_jogos.gd") as GDScript).piso_em(p)
	if s == "cassino":
		return "tapete" if absf(p.x) < 1.1 and p.z < 4.1 else "madeira"
	if s == "corredor" and absf(p.z + 1.0) < 0.55:
		return "tapete"
	return {"xadrez": "piso", "areia": "areia", "carpete": "tapete"}.get(SALAS[s][2] if s != "" and SALAS[s].size() > 2 else "tabuas", "madeira")


## Altura do chão naquele ponto.
static func chao(p: Vector3) -> float:
	var q := Vector2(p.x, p.z)
	if ESCADA.has_point(q):
		return FUNDO * (ESCADA.end.y - q.y) / ESCADA.size.y
	if DESCIDA.has_point(q):
		return FUNDO * (q.x - DESCIDA.position.x) / DESCIDA.size.x
	return FUNDO if (SALAS["pavio"][0] as Rect2).has_point(q) or (SALAS["disco"][0] as Rect2).has_point(q) else 0.0


func setup(l: Node3D) -> void:
	lobby = l
	for s in SALAS:
		if s != "cassino":
			var n := Node3D.new()
			n.name = s
			add_child(n)
			salas[s] = n
			if not s in ["pavio", "descida", "disco"]:
				_casca(s)
	for i in PORTAS.size():
		_porta(i)
	_musica()
	_corredor()
	_quartos()
	_banheiro()
	_cozinha()
	_faroeste()
	_fundos()
	_por_do_sol()
	Luz.sonda(self, Vector3(0, 2.2, 0), Vector3(24.1, 4.9, 17.7), Color(1.0, 0.89, 0.8), 0.66)   # o salão: quem ilumina são os lustres e as luminárias das mesas
	ceu = preload("res://scripts/ceu.gd").new()
	ceu.ao_mudar.append(_hora)
	ceu.liga = _quanto_sol
	salas_jogos = preload("res://scripts/casa_jogos.gd").new()
	add_child(salas_jogos)
	salas_jogos.monta(self)
	discoteca = preload("res://scripts/discoteca.gd").new()
	salas["disco"].add_child(discoteca)
	discoteca.monta(self)
	add_child(ceu)
	Net.after(self, 0.4, _mapa)


# ---------------------------------------------------------------- paredes, chão e portas

func _papel(nome: String, metros: float, rugoso := 0.85) -> StandardMaterial3D:
	var k := "%s%.1f" % [nome, metros]
	if not _mats.has(k):
		var m := StandardMaterial3D.new()
		m.albedo_texture = load("res://assets/casa/%s.png" % nome)
		var piso_simples := Settings.teste() and "--sem-cenario" in OS.get_cmdline_user_args() and not nome.begins_with("teto")
		if piso_simples and ResourceLoader.exists("res://assets/casa/%s_n.png" % nome):
			m.albedo_texture = null
			m.albedo_color = Color(0.48, 0.42, 0.35)
		elif ResourceLoader.exists("res://assets/casa/%s_n.png" % nome):   # com relevo (tools/gerar_pisos.py)
			m.normal_enabled = true
			m.normal_texture = load("res://assets/casa/%s_n.png" % nome)
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_scale = Vector3.ONE / metros
		m.roughness = rugoso
		m.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
		_mats[k] = m
	return _mats[k]


## A mesma textura, encardida (depósito e escada do porão).
func _escuro(m: StandardMaterial3D) -> StandardMaterial3D:
	if not _mats.has(m):
		var e: StandardMaterial3D = m.duplicate()
		e.albedo_color = Color(0.5, 0.44, 0.42)
		_mats[m] = e
	return _mats[m]


func _cor(c: Color, brilho := 0.0, rugoso := 0.7) -> StandardMaterial3D:
	var k := "%s%.1f%.1f" % [c.to_html(), brilho, rugoso]
	if not _mats.has(k):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = rugoso
		if c.a < 1.0:
			m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		if brilho > 0.0:
			m.emission_enabled = true
			m.emission = c
			m.emission_energy_multiplier = brilho
		_mats[k] = m
	return _mats[k]


## Teto branco com um tiquinho de brilho próprio: a luz da sala rebatida nele.
func _claro() -> StandardMaterial3D:
	if not _mats.has("teto"):
		var m: StandardMaterial3D = _papel("teto_gesso", 1.5).duplicate()
		m.albedo_color = Color(0.99, 0.97, 0.93)
		m.roughness = 0.95
		m.emission_enabled = true
		m.emission = Color(0.93, 0.9, 0.86)
		m.emission_energy_multiplier = 0.16
		_mats["teto"] = m
	return _mats["teto"]


func caixa(pai: Node3D, tam: Vector3, em: Vector3, m: Material, solido := false) -> MeshInstance3D:
	var b := BoxMesh.new()
	b.size = tam
	var mi := MeshInstance3D.new()
	mi.mesh = b
	mi.material_override = m
	mi.position = em
	pai.add_child(mi)
	if solido:
		parede_fis(pai, tam, em)
	return mi


func parede_fis(pai: Node3D, tam: Vector3, em: Vector3, giro := 0.0) -> StaticBody3D:
	var b := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var sh := BoxShape3D.new()
	sh.size = tam
	cs.shape = sh
	b.add_child(cs)
	b.position = em
	b.rotation.y = giro
	pai.add_child(b)
	return b


## Chão, teto, luz e as quatro paredes de uma sala, já com os vãos das portas.
func _casca(s: String) -> void:
	var d: Array = SALAS[s]
	var r: Rect2 = d[0]
	var pai: Node3D = salas[s]
	var h: float = d[1]
	var c := r.get_center()
	var pisos: Array = [r]
	if s == "deposito":   # em volta do alçapão
		pisos = [Rect2(r.position.x, r.position.y, VAO.position.x - r.position.x, r.size.y), Rect2(VAO.end.x, r.position.y, r.end.x - VAO.end.x, r.size.y),
			Rect2(VAO.position.x, r.position.y, VAO.size.x, VAO.position.y - r.position.y), Rect2(VAO.position.x, VAO.end.y, VAO.size.x, r.end.y - VAO.end.y)]
	for q: Rect2 in pisos:
		var grosso := 0.2 if q.size.x > 1.5 or s != "deposito" or q.position.y > -15.0 else 0.08   # fino em cima da escada: ninguém bate a cabeça
		caixa(pai, Vector3(q.size.x, grosso, q.size.y), Vector3(q.get_center().x, -grosso / 2, q.get_center().y), _papel(d[2], d[3], 0.5 if not d[2] in ["areia", "grama", "carpete"] else 1.0), true)
	var teto: StandardMaterial3D = _claro().duplicate() if not s in ["fundos", "deposito"] else _papel("teto_tabuas", 2.4)
	if not s in ["quintal", "jogos"]:
		caixa(pai, Vector3(r.size.x, 0.1, r.size.y), Vector3(c.x, h + 0.05, c.y), teto if s != "faroeste" else _tarde()).layers = 1 << (Luz.TETO - 1)
	var plafons: Array = []
	if not s in ["quintal", "faroeste", "deposito", "jogos"]:   # plafons de vidro
		var n := maxi(1, int(maxf(r.size.x, r.size.y) / 6.5))
		for i in n:
			var k := (i + 0.5) / n
			var pf := _peca(pai, "casa_plafon", Vector3(r.position.x + r.size.x * k if r.size.x > r.size.y else c.x, h, c.y if r.size.x > r.size.y else r.position.y + r.size.y * k), 0.0, 1.0 if s != "corredor" else 0.75)
			plafons.append(pf)
	var luz := OmniLight3D.new()
	luz.light_color = (d[6] as Color).lerp(Color.WHITE, 0.08)
	luz.light_volumetric_fog_energy = 0.0
	if INTERRUPTOR.has(s):   # a lâmpada carrega a sala: forte perto dela, canto na penumbra, e a parede segura a luz
		luz.position = Vector3(c.x, h - 0.75, c.y)
		luz.light_energy = d[7] * 1.75
		luz.omni_range = Vector2(r.size.x, r.size.y).length() * 0.5 + 4.0
		luz.omni_attenuation = 0.95
		luz.light_size = 0.12
		luz.shadow_enabled = true
		luz.omni_shadow_mode = OmniLight3D.SHADOW_DUAL_PARABOLOID
		luz.shadow_opacity = 0.8
		luz.shadow_blur = 1.6
		Luz.macia(luz, 0.25)
		var sonda := Luz.sonda(pai, Vector3(c.x, h / 2.0 - 0.05, c.y), Vector3(r.size.x + 0.1, h + 0.4, r.size.y + 0.1), (d[6] as Color).lerp(Color(0.8, 0.82, 1.0), 0.35), AMBIENTE)
		_lampadas[s] = {"sonda": sonda, "teto": teto, "brilho": teto.emission_energy_multiplier, "cor": sonda.ambient_color, "vidros": [], "janelas": []}
		for pf: Node3D in plafons:
			for mi: MeshInstance3D in pf.find_children("*", "MeshInstance3D", true, false):
				mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				for k in mi.mesh.get_surface_count():
					var mt := mi.get_active_material(k) as BaseMaterial3D
					if mt != null and mt.emission_enabled:
						mt = mt.duplicate()
						mi.set_surface_override_material(k, mt)
						_lampadas[s].vidros.append([mt, mt.emission_energy_multiplier])
		_interruptor(s)
	else:
		luz.position = Vector3(c.x, h - 1.0, c.y)
		luz.light_energy = d[7] * 1.35
		luz.omni_range = maxf(r.size.x, r.size.y) * 0.9 + 2.5
		luz.omni_attenuation = 0.6
		Luz.macia(luz, 0.08)
	pai.add_child(luz)
	_luzes[s] = luz
	if s in ["quintal", "jogos"]:   # ao ar livre: o casa_jogos.gd faz a cerca e o céu
		return
	var pm := _papel(d[4], d[5]) if s != "deposito" else _escuro(_papel(d[4], d[5]))
	var rodape := Mat.wood(Color(0.32, 0.16, 0.08)) if s != "banheiro" and s != "cozinha" else _cor(Color(0.95, 0.95, 0.93))
	for lado in 4:   # 0 = x mínimo, 1 = x máximo, 2 = z mínimo, 3 = z máximo
		var em_x := lado < 2
		var plano: float = [r.position.x, r.end.x, r.position.y, r.end.y][lado]
		var dentro := 1.0 if lado % 2 == 0 else -1.0
		var folga := 0.08 if (em_x and is_equal_approx(plano, 12.0)) or (not em_x and is_equal_approx(plano, 8.8) and s in ["faroeste", "fundos"]) else 0.0
		var t0: float = r.position.y if em_x else r.position.x
		var t1: float = r.end.y if em_x else r.end.x
		var vaos: Array = []
		for p in PORTAS:
			if (p[0] == s or p[1] == s) and p[5] != "alcapao" and p[3] == em_x and is_equal_approx(p[2].x if em_x else p[2].y, plano):
				var m: float = p[2].y if em_x else p[2].x
				vaos.append(Vector2(m - p[4] / 2.0, m + p[4] / 2.0))
		vaos.sort_custom(func(a, b): return a.x < b.x)
		var de := t0
		var trechos: Array = []
		for v in vaos:
			trechos.append([de, v.x, 0.0])
			trechos.append([v.x, v.y, PORTA_H])
			de = v.y
		trechos.append([de, t1, 0.0])
		for t in trechos:
			var comp: float = t[1] - t[0]
			if comp < 0.01:
				continue
			var meio: float = (t[0] + t[1]) / 2.0
			var alto: float = h - t[2]
			var off := plano + dentro * (0.06 + folga)
			caixa(pai, Vector3(0.12, alto, comp) if em_x else Vector3(comp, alto, 0.12), Vector3(off, t[2] + alto / 2.0, meio) if em_x else Vector3(meio, t[2] + alto / 2.0, off), pm, t[2] == 0.0)
			if t[2] == 0.0 and s != "faroeste":
				off = plano + dentro * (0.135 + folga)
				caixa(pai, Vector3(0.03, 0.12, comp) if em_x else Vector3(comp, 0.12, 0.03), Vector3(off, 0.06, meio) if em_x else Vector3(meio, 0.06, off), rodape)


## Batente, folhas que abrem sozinhas e nada de placa: cada sala se reconhece pelo que tem dentro.
func _porta(i: int) -> void:
	var d: Array = PORTAS[i]
	if d[5] == "alcapao":
		_alcapao(i)
		return
	var g := Node3D.new()
	add_child(g)
	g.position = Vector3(d[2].x, FUNDO if d[1] == "disco" else 0.0, d[2].y)
	g.rotation.y = PI / 2 if d[3] else 0.0   # no espaço da porta a parede fica no eixo X
	var w: float = d[4]
	var fundo := 0.34 if d[0] == "cassino" else 0.28
	var m := Mat.wood(Color(0.36, 0.17, 0.08))
	var alto := PORTA_H if d[5] != "arco" else ARCO_H - (0.5 if d[1] == "disco" else 0.0)   # arco: passagem larga, sem folha nenhuma (sempre à vista dos dois lados)
	if d[5] == "arco":
		m = Mat.brass(Color(0.8, 0.58, 0.22))
	for s in [-1.0, 1.0]:
		caixa(g, Vector3(0.09, alto + 0.09, fundo), Vector3(s * (w / 2 + 0.02), (alto + 0.09) / 2, 0), m)
	caixa(g, Vector3(w + 0.22, 0.11, fundo + 0.03), Vector3(0, alto + 0.045, 0), m)
	var folhas: Array = []
	if d[5] == "porta":
		var f := _peca(g, "casa_porta", Vector3(-0.45, 0, 0))
		folhas.append([f, 1.0])
	elif d[5] == "dupla":   # duas folhas que se encontram no meio
		for s in [1.0, -1.0]:
			var f := _peca(g, "casa_porta", Vector3(-s * (w / 2 - 0.025), 0, 0))
			f.scale = Vector3(s * (w / 2 - 0.03) / 0.9, 1, 1)
			folhas.append([f, s])
	elif d[5] == "saloon":
		folhas.append([_peca(g, "casa_portinhola", Vector3(-0.73, 0.1, 0)), 1.0])
		var o := _peca(g, "casa_portinhola", Vector3(0.73, 0.1, 0))
		o.scale.x = -1.0
		folhas.append([o, -1.0])
	if not folhas.is_empty():
		var fisica := PortaFisica.new()
		fisica.setup(g, folhas, d[5], w)
		_portas.append({"g": g, "f": folhas, "a": 0.0, "tipo": d[5], "aberta": false, "i": i, "w": w, "fisica": fisica})


## Duas folhas no chão que abrem para os lados, a escada e as paredes do buraco. Abre com [F]; sozinho para quem sobe e para os bichos.
func _alcapao(i: int) -> void:
	_vao = Node3D.new()
	add_child(_vao)
	var topo := Vector3(VAO.get_center().x, 0, VAO.end.y)
	_peca(_vao, "porao_escada", topo)
	var tij := _escuro(_papel("tijolo", 1.8))
	var comp := ESCADA.size.y + 0.15
	for s in [-1.0, 1.0]:
		caixa(_vao, Vector3(0.1, -FUNDO - 0.2, comp), Vector3(topo.x + s * (VAO.size.x / 2 + 0.05), FUNDO / 2 - 0.1, topo.z - comp / 2), tij, true)
	var fosco := Mat.wood(Color(0.2, 0.11, 0.06))
	caixa(_vao, Vector3(VAO.size.x, 0.04, 1.4), Vector3(topo.x, -0.1, VAO.position.y - 0.7), fosco)   # o chão do depósito visto de baixo
	caixa(_vao, Vector3(VAO.size.x + 0.2, -FUNDO - 0.2, 0.1), Vector3(topo.x, FUNDO / 2 - 0.1, topo.z + 0.05), tij)   # o fundo, atrás da escada: por entre os degraus via-se o vazio
	caixa(_vao, Vector3(VAO.size.x + 0.2, 0.1, comp + 0.1), Vector3(topo.x, FUNDO - 0.06, topo.z - comp / 2), tij)   # e o chão embaixo dela
	for q in [[Vector3(0.1, 0.07, VAO.size.y + 0.2), Vector3(-0.8, 0, -VAO.size.y / 2)], [Vector3(0.1, 0.07, VAO.size.y + 0.2), Vector3(0.8, 0, -VAO.size.y / 2)],
			[Vector3(1.7, 0.07, 0.1), Vector3(0, 0, 0.05)], [Vector3(1.7, 0.07, 0.1), Vector3(0, 0, -VAO.size.y - 0.05)]]:   # moldura
		caixa(_vao, q[0], topo + q[1] + Vector3(0, -0.012, 0), fosco)
	var ramp := parede_fis(_vao, Vector3(VAO.size.x, 0.2, Vector2(ESCADA.size.y, FUNDO).length() + 0.1), topo + Vector3(0, FUNDO / 2 - 0.09, -ESCADA.size.y / 2))   # 4 cm acima: não engancha na quina do chão
	ramp.rotation.x = -atan2(-FUNDO, ESCADA.size.y)
	_luzinha(_vao, topo + Vector3(0, -1.0, -2.6), Color(1, 0.55, 0.25), 0.9, 3.4)
	var folhas: Array = []
	var corpos: Array = []
	for s in [1.0, -1.0]:
		var f := _peca(_vao, "porao_alcapao", topo + Vector3(-s * VAO.size.x / 2, 0, 0))
		f.scale = Vector3(s, 1, VAO.size.y / 2.25)
		folhas.append([f, s])
		corpos.append(parede_fis(_vao, Vector3(0.1, 0.8, VAO.size.y), topo + Vector3(-s * (VAO.size.x / 2 + 0.03), 0.4, -VAO.size.y / 2)).get_child(0))   # aberta: vira cerca
	var tampa: CollisionShape3D = parede_fis(_vao, Vector3(VAO.size.x, 0.12, VAO.size.y), topo + Vector3(0, -0.06, -VAO.size.y / 2)).get_child(0)
	for c in corpos + [tampa]:   # livres até o mapa dos bichos ficar pronto
		c.disabled = true
	var g := Node3D.new()
	g.position = topo + Vector3(0, 0, -VAO.size.y / 2)
	_vao.add_child(g)
	_portas.append({"g": g, "f": folhas, "a": 0.0, "v": 0.0, "tipo": "alcapao", "aberta": false, "i": i, "w": VAO.size.x, "cercas": corpos, "tampa": tampa})
	ponto("deposito", topo + Vector3(0, 0, -0.5), 1.9, func(): return "[F] Fechar o alçapão" if int(estado.get("alcapao", 0)) == 1 else "[F] Abrir o alçapão", func(): muda("alcapao", 1 - int(estado.get("alcapao", 0))))


## Folhas do alçapão: abertas se alguém mandou, se tem gente na escada ou se um bicho vem chegando.
func _move_alcapao(p: Dictionary, delta: float) -> void:
	var alvo := 1.72 if int(estado.get("alcapao", 0)) == 1 else 0.0
	if alvo == 0.0:
		var perto: Array = lobby.npcs.map(func(b): return b.global_position)
		for q: Vector3 in _gente():
			if ESCADA.grow(0.12).has_point(Vector2(q.x, q.z)) and q.y < -0.12 or q in perto and VAO.grow(0.75).has_point(Vector2(q.x, q.z)) and q.z > VAO.position.y:
				alvo = 1.72
				break
	p.a = move_toward(p.a, alvo, delta * (2.9 if alvo > 0.0 else 3.6))
	var abriu: bool = alvo > 0.0
	if abriu != p.aberta:
		p.aberta = abriu
		lobby._play_at(Sfx.get_sound("alcapao" if abriu else "alcapao_fecha"), p.g.global_position, 0.0, -2.0)
	for f in p.f:
		f[0].rotation.z = p.a * f[1]
	if _grade != null:
		p.tampa.disabled = abriu
		for c in p.cercas:
			c.disabled = p.a < 1.0


func _gente() -> Array:
	var l: Array = [lobby.player.global_position]
	for r in lobby.remotes.values():
		l.append(r.node.global_position)
	for n in lobby.npcs:
		l.append(n.global_position)
	return l


func _process(delta: float) -> void:
	if lobby == null or lobby.camera == null:
		return
	var cam: Vector3 = lobby.camera.global_position
	var s := sala_de(cam)
	if s != "":
		_onde = s
	_mostra()
	var gente := _gente()
	for p in _portas:   # portas: empurradas pelo corpo de quem passa (porta_fisica.gd)
		var g: Node3D = p.g
		if g.global_position.distance_to(cam) > 16.0 and p.tipo != "alcapao":
			if p.a != 0.0:
				p.fisica.fecha()
				p.a = 0.0
			continue
		if p.tipo == "alcapao":
			_move_alcapao(p, delta)
			continue
		p.fisica.passo(gente, delta)
		p.a = p.fisica.abertura()
		p.aberta = absf(p.a) > 0.15
		for som in p.fisica.sons:   # [nome, volume]
			lobby._play_at(Sfx.get_sound(som[0]), g.global_position + Vector3(0, 1, 0), 0.0, som[1])
	for f in _fogos:
		if f[0].is_visible_in_tree():
			var k := 0.82 + 0.18 * sin(Time.get_ticks_msec() / 90.0 + f[2]) * sin(Time.get_ticks_msec() / 47.0)
			f[1].light_energy = f[3] * k
	_reflexo(cam)
	if lobby.ambiente != null:   # o porão é escuro; a casa não
		var e: Environment = lobby.ambiente
		var la: bool = cam.y < -0.6 and s in ["pavio", "deposito"]
		Luz.so_de_antes(e, la)
		Settings.sem_filtro(la)
		e.ambient_light_energy = move_toward(e.ambient_light_energy, lerpf(1.0, 0.4, clampf(-cam.y / 2.0, 0.0, 1.0)), delta * 1.5)


## Só desenha a sala onde estou e as que dá para ver por uma porta aberta (até duas portas adiante).
func _mostra() -> void:
	if _onde == "":
		return
	var perto := {_onde: 0}
	var fila: Array = [_onde]
	while not fila.is_empty():
		var a: String = fila.pop_front()
		if perto[a] >= 2:
			continue
		for d in PORTAS:
			if d[5] == "arco" and a in [d[0], d[1]]:
				var o: String = d[1] if d[0] == a else d[0]
				if not perto.has(o):
					perto[o] = perto[a] + 1
					fila.append(o)
		for p in _portas:
			var d: Array = PORTAS[p.i]
			if (d[0] != a and d[1] != a) or (p.tipo != "saloon" and absf(p.a) < 0.02):
				continue
			var b: String = d[1] if d[0] == a else d[0]
			if not perto.has(b):
				perto[b] = perto[a] + 1
				fila.append(b)
	var chave := ",".join(perto.keys())
	if chave == _vistas:
		return
	_vistas = chave
	for n in salas:
		salas[n].visible = perto.has(n)
	_vao.visible = perto.has("deposito") or perto.has("pavio")
	if lobby.has_node("Cenario"):
		lobby.get_node("Cenario").visible = perto.has("cassino")


# ---------------------------------------------------------------- móveis

static func cena(nome: String) -> PackedScene:
	if not _cenas.has(nome):
		_cenas[nome] = load(Medidas.arquivo(nome)) if tem(nome) else null
	return _cenas[nome]


func _peca(pai: Node3D, nome: String, em: Vector3, giro := 0.0, escala := 1.0) -> Node3D:
	var c := cena(nome)
	var n: Node3D = c.instantiate() if c != null else Node3D.new()
	Mat.apply_to(n)
	n.position = em
	n.rotation.y = giro
	n.scale = Medidas.escala(nome, escala)
	pai.add_child(n)
	return n


## Móvel com colisão do tamanho dele.
func movel(sala: String, nome: String, em: Vector3, giro := 0.0, escala := 1.0, solido := true) -> Node3D:
	var n := _peca(salas[sala], nome, em, giro, escala)
	if solido:
		var cx := AABB()
		for mi in n.find_children("*", "MeshInstance3D", true, false):
			var a: AABB = (mi as MeshInstance3D).transform * (mi as MeshInstance3D).get_aabb()
			cx = a if cx.size == Vector3.ZERO else cx.merge(a)
		cx = AABB(cx.position * n.scale, cx.size * n.scale)
		parede_fis(salas[sala], cx.size * Vector3(0.94, 1, 0.94), em + Basis(Vector3.UP, giro) * cx.get_center(), giro)
	return n


var estantes: Array = []


## Lugar de sentar: "giro" é o do móvel (frente = +Z dele); alto = altura do assento.
func assento(em: Vector3, giro: float, alto: float, extra := {}, movel_nome := "") -> void:
	var f := Basis(Vector3.UP, giro) * Vector3(0, 0, 1)
	var fora := em + f * 0.62
	em += f * float(Medidas.FRENTE.get(movel_nome, 0.0))
	fora.y = chao(fora) + 0.05
	var s := {"pos": Vector3(em.x, em.y + (Medidas.quadril(movel_nome) if movel_nome != "" else alto + Medidas.FOLGA) - 0.4, em.z), "yaw": atan2(-f.x, -f.z), "out": fora, "table": false, "who": null, "movel": movel_nome}
	s.merge(extra, true)
	lobby.seats.append(s)


func ponto(sala: String, em: Vector3, raio: float, txt: Variant, faz: Callable) -> void:
	pontos.append({"p": em, "r": raio, "txt": txt, "faz": faz, "sala": sala})


func programa(sala: String, alvo: Vector3, olha: Vector3, tipo: String) -> void:
	programas.append({"alvo": alvo, "olha": olha, "sala": sala, "tipo": tipo})


func _luzinha(pai: Node3D, em: Vector3, c: Color, forca: float, alcance: float) -> OmniLight3D:
	var l := OmniLight3D.new()
	l.position = em
	l.light_color = c
	l.light_energy = forca * 1.0
	Luz.macia(l, 0.2)
	l.omni_range = alcance
	l.light_volumetric_fog_energy = 0.0
	pai.add_child(l)
	return l


func _interruptor(s: String) -> void:
	var q: Array = INTERRUPTOR[s]
	var em := Vector3(q[0].x, 0.92, q[0].y)
	var g := _peca(salas[s], "casa_interruptor", em, q[1])
	_lampadas[s].tecla = g.find_child("tecla", true, false)
	var nome := "luz_" + s
	ponto(s, em, 0.8, func() -> String: return "[F] Acender a luz" if estado.get(nome, 1) == 0 else "[F] Apagar a luz",
		func(): muda(nome, 1 - int(estado.get(nome, 1))))
	_acende(s, true, true)


## Lâmpada do teto: a luz, o vidro, o teto e a luz geral da sala acendem e apagam juntos. Apagada, sobra o luar da janela.
func _acende(s: String, on: bool, na_hora := false) -> void:
	var l: Dictionary = _lampadas[s]
	if l.get("tecla") != null:
		(l.tecla as Node3D).rotation.x = -0.16 if on else 0.16
	var sonda: ReflectionProbe = l.sonda
	var teto: StandardMaterial3D = l.teto
	var luz: OmniLight3D = _luzes[s] if _luzes.has(s) else null
	if luz != null and not luz.has_meta("f"):
		luz.set_meta("f", luz.light_energy)
	var poe := func(k: float):   # 0 = apagada, 1 = acesa
		l.k = k
		_claridade(l)
		teto.emission_energy_multiplier = float(l.brilho) * k
		for v in l.vidros:
			v[0].emission_energy_multiplier = lerpf(0.0, float(v[1]), k)
		if luz != null:
			luz.light_energy = float(luz.get_meta("f")) * k
			luz.visible = k > 0.01
	if na_hora:
		poe.call(1.0 if on else 0.0)
		sonda.max_distance += 0.01 if on else -0.01
		return
	var tw := create_tween()   # a lâmpada esquenta e esfria: não é um corte seco
	tw.tween_method(poe, 0.0 if on else 1.0, 1.0 if on else 0.0, 0.14 if on else 0.22).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func(): sonda.max_distance += 0.01 if on else -0.01)   # tira outra foto para o reflexo


## Luz geral de uma sala: a da lâmpada, a que entra pela janela (de dia muito, de noite só o luar) ou quase nada.
func _claridade(l: Dictionary) -> void:
	var k: float = l.get("k", 1.0)
	var dia: float = 1.0 - _noite if not l.janelas.is_empty() else 0.0
	l.sonda.ambient_color = LUAR.lerp(Color(0.95, 0.95, 1.0), dia).lerp(l.cor, k * (1.0 - 0.4 * dia))
	l.sonda.ambient_color_energy = maxf(lerpf(BREU, AMBIENTE, k), 0.34 * dia * (1.0 + 0.5 * k))
	for j: Light3D in l.janelas:
		j.light_color = LUAR.lerp(_cor_sol, dia)
		j.light_energy = lerpf(lerpf(9.0, 0.8, k), lerpf(13.0, 7.0, k), dia)


## Lá fora o sol vale inteiro; de dentro do salão ele só clareia a praça quando se chega perto do arco (a sombra dele custa na placa).
func _quanto_sol() -> float:
	if not (salas["jogos"].visible or salas["quintal"].visible) or lobby.camera == null:
		return 0.0
	var cam: Vector3 = lobby.get_viewport().get_camera_3d().global_position
	return 1.0 if cam.z < -8.8 or cam.x < -18.0 else smoothstep(11.0, 5.0, Vector2(cam.x, cam.z + 8.8).length())


## A hora mudou (ceu.gd).
func _hora(p: Dictionary) -> void:
	_noite = p.noite
	_cor_sol = p.cor
	for s in _lampadas:
		if not _lampadas[s].janelas.is_empty():
			_claridade(_lampadas[s])


func _abajur(sala: String, nome: String, em: Vector3) -> void:
	movel(sala, "casa_abajur", em, 0.0, 1.0, false)
	_luzes[nome] = _luzinha(salas[sala], em + Vector3(0, 0.3, 0), Color(1, 0.78, 0.5), 0.9, 3.2)
	ponto(sala, em, 0.95, func() -> String: return "[F] Acender o abajur" if estado.get(nome, 1) == 0 else "[F] Apagar o abajur",
		func(): muda(nome, 1 - int(estado.get(nome, 1))))


func _quadro(sala: String, k: int, em: Vector3, giro: float, larg := 0.9) -> void:
	var g := Node3D.new()
	g.position = em
	g.rotation.y = giro
	salas[sala].add_child(g)
	caixa(g, Vector3(larg + 0.1, larg * 0.75 + 0.1, 0.04), Vector3(0, 0, 0.02), Mat.wood(Color(0.42, 0.25, 0.1)))
	var q := QuadMesh.new()
	q.size = Vector2(larg, larg * 0.75)
	var mi := MeshInstance3D.new()
	mi.mesh = q
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/casa/quadro_%d.png" % k)
	m.roughness = 0.9
	mi.material_override = m
	mi.position.z = 0.045
	g.add_child(mi)


func _tapete(sala: String, em: Vector3, tam: Vector2, c: Color, borda: Color) -> void:
	caixa(salas[sala], Vector3(tam.x, 0.012, tam.y), em + Vector3(0, 0.006, 0), _cor(borda, 0.0, 1.0))
	caixa(salas[sala], Vector3(tam.x - 0.22, 0.014, tam.y - 0.22), em + Vector3(0, 0.008, 0), _cor(c, 0.0, 1.0))


## Janela de verdade: vão fundo na parede com a noite lá fora (shaders/janela.gdshader), caixilho, peitoril e cortina de pano.
## acesa = vista do quintal para dentro de um cômodo com a luz ligada.
func _janela(sala: String, em: Vector3, giro: float, acesa := false) -> void:
	var g := Node3D.new()
	g.position = em
	g.rotation.y = giro
	salas[sala].add_child(g)
	var branco := _cor(Color(0.93, 0.9, 0.84), 0.0, 0.55) if not acesa else Mat.wood(Color(0.42, 0.22, 0.12))
	var vista := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2(1.04, 1.0)
	vista.mesh = q
	var m := ShaderMaterial.new()
	m.shader = preload("res://shaders/janela.gdshader")
	preload("res://scripts/ceu.gd").longe(m, "cidade", 3.0)
	m.set_shader_parameter("alto", em.y)
	m.set_shader_parameter("casa_acesa", 1.0 if acesa else 0.0)
	m.set_shader_parameter("semente", snappedf(fposmod(em.x * 0.37 + em.z, 7.0), 0.01))
	vista.material_override = m
	vista.position.z = 0.012
	vista.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	g.add_child(vista)
	for s in [-1.0, 1.0]:   # moldura
		caixa(g, Vector3(0.09, 1.18, 0.06), Vector3(0.56 * s, 0, 0.03), branco)
		caixa(g, Vector3(1.21, 0.09, 0.06), Vector3(0, 0.545 * s, 0.031), branco)
	for s in [-1.0, 1.0]:   # duas folhas, cada uma com o seu caixilho e uma travessa
		var x: float = 0.26 * s
		for l in [-1.0, 1.0]:
			caixa(g, Vector3(0.038, 1.0, 0.035), Vector3(x + 0.241 * l, 0, 0.03), branco)
			caixa(g, Vector3(0.45, 0.038, 0.034), Vector3(x, 0.481 * l, 0.03), branco)
		caixa(g, Vector3(0.45, 0.022, 0.026), Vector3(x, 0.12, 0.028), branco)
	var metal := _cor(Color(0.72, 0.56, 0.28), 0.0, 0.3)
	caixa(g, Vector3(0.022, 0.1, 0.02), Vector3(0.02, -0.06, 0.056), metal)
	caixa(g, Vector3(0.018, 0.018, 0.045), Vector3(0.02, -0.02, 0.07), metal)
	caixa(g, Vector3(1.34, 0.04, 0.17), Vector3(0, -0.61, 0.085), branco)
	if acesa:
		return
	if _lampadas.has(sala):   # o luar passa pelos vidros e desenha a janela no chão
		var lua := SpotLight3D.new()
		lua.position = Vector3(0, 0.75, 0.16)
		lua.rotation = Vector3(-0.72, PI, 0)
		lua.light_color = LUAR
		lua.light_projector = _grade_luz()
		lua.spot_angle = 34.0
		lua.spot_angle_attenuation = 0.4
		lua.spot_range = 6.0
		lua.spot_attenuation = 0.5
		lua.light_specular = 0.2
		lua.light_volumetric_fog_energy = 0.0
		lua.light_energy = 0.8
		lua.shadow_enabled = true      # sem sombra o desenho do projetor não aparece
		lua.shadow_blur = 1.5
		g.add_child(lua)
		_lampadas[sala].janelas.append(lua)
	var pano := StandardMaterial3D.new()
	pano.albedo_color = {"quarto2": Color(0.93, 0.62, 0.72), "cozinha": Color(0.95, 0.86, 0.66)}.get(sala, Color(0.7, 0.24, 0.2))
	pano.roughness = 1.0
	pano.cull_mode = BaseMaterial3D.CULL_DISABLED
	pano.backlight_enabled = true
	pano.backlight = Color(0.25, 0.2, 0.16)
	for s in [-1.0, 1.0]:
		var c := MeshInstance3D.new()
		c.mesh = _pano()
		c.material_override = pano
		c.position = Vector3(0.78 * s, 0.7, 0.1)
		c.scale.x = -s
		g.add_child(c)
	var varao := MeshInstance3D.new()
	var cil := CylinderMesh.new()
	cil.top_radius = 0.014
	cil.bottom_radius = 0.014
	cil.height = 1.72
	varao.mesh = cil
	varao.material_override = metal
	varao.rotation.z = PI / 2
	varao.position = Vector3(0, 0.71, 0.1)
	g.add_child(varao)
	for s in [-1.0, 1.0]:
		var bola := MeshInstance3D.new()
		var esf := SphereMesh.new()
		esf.radius = 0.028
		esf.height = 0.056
		bola.mesh = esf
		bola.material_override = metal
		bola.position = Vector3(0.87 * s, 0.71, 0.1)
		g.add_child(bola)
		caixa(g, Vector3(0.02, 0.02, 0.1), Vector3(0.82 * s, 0.71, 0.05), metal)


static var _grade_t: ImageTexture


## Sombra dos caixilhos para o projetor do luar: seis vidros de borda macia.
static func _grade_luz() -> Texture2D:
	if _grade_t == null:
		var im := Image.create(128, 128, false, Image.FORMAT_RGB8)
		for y in 128:
			for x in 128:
				var u := Vector2(x + 0.5, y + 0.5) / 128.0
				var f := 0.0
				for v: Rect2 in [Rect2(0.22, 0.16, 0.25, 0.24), Rect2(0.53, 0.16, 0.25, 0.24), Rect2(0.22, 0.45, 0.25, 0.39), Rect2(0.53, 0.45, 0.25, 0.39)]:
					var d := minf(minf(u.x - v.position.x, v.end.x - u.x), minf(u.y - v.position.y, v.end.y - u.y))
					f = maxf(f, smoothstep(-0.012, 0.02, d))
				im.set_pixel(x, y, Color(f, f, f))
		im.generate_mipmaps()
		_grade_t = ImageTexture.create_from_image(im)
	return _grade_t


static var _pano_malha: ArrayMesh


## Meia cortina com pregas, presa no meio por uma faixa. A borda de fora fica em x = 0 e o pano abre para +x.
static func _pano() -> ArrayMesh:
	if _pano_malha != null:
		return _pano_malha
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const NX := 48
	const NY := 26
	for j in NY + 1:
		var v := float(j) / NY
		var presa := exp(-pow((v - 0.62) / 0.13, 2.0))
		var larg := lerpf(lerpf(0.36, 0.3, v), 0.13, presa)
		for i in NX + 1:
			var u := float(i) / NX
			var onda := sin(u * TAU * 5.0 + sin(v * 5.0) * 0.35)
			st.set_uv(Vector2(u, v))
			st.add_vertex(Vector3(u * larg - 0.04, -v * 1.32, onda * lerpf(0.02, 0.034, v) * lerpf(1.0, 0.7, presa) + 0.012 * sin(u * 9.0 + v * 6.0)))
	for j in NY:
		for i in NX:
			var a := j * (NX + 1) + i
			for k in [a, a + 1, a + NX + 1, a + 1, a + NX + 2, a + NX + 1]:
				st.add_index(k)
	st.generate_normals()
	_pano_malha = st.commit()
	return _pano_malha


func _musica() -> void:
	var s := "musica"
	_tapete(s, Vector3(14.4, 0, 6.8), Vector2(3.0, 2.4), Color(0.5, 0.12, 0.14), Color(0.86, 0.68, 0.34))
	_tapete(s, Vector3(15.6, 0, 2.3), Vector2(2.8, 2.2), Color(0.15, 0.32, 0.3), Color(0.86, 0.75, 0.5))
	var tv := movel(s, "casa_tv_grande", Vector3(15.4, 0, 0.42))
	_tela_tv(tv, movel(s, "casa_video", Vector3(17.25, 0, 0.29)))
	ponto(s, Vector3(15.4, 0, 1.0), 1.5, func(): return tv_clipes.dica_tv(), func(): tv_clipes.usa(true))
	ponto(s, Vector3(17.25, 0, 0.75), 1.15, func(): return tv_clipes.dica(), func(): tv_clipes.usa())
	movel(s, "sofa", Vector3(15.6, 0, 3.0), PI, 0.8)
	for x in [-0.58, 0.0, 0.58]:
		assento(Vector3(15.6 + x, 0, 3.0), PI, Medidas.ASSENTO, {}, "sofa")
	movel(s, "casa_criado_mudo", Vector3(17.05, 0, 3.05), PI, 0.9)   # o controle fica à mão de quem está no sofá
	_controle_mesa = movel(s, "controle_tv", Vector3(17.13, Medidas.sobre("casa_criado_mudo", 0.47, 0.45), 3.02), 2.9, 1.25, false)
	controle.setup(lobby, self, _controle_mesa)
	ponto(s, Vector3(17.05, 0, 3.05), 1.15, func(): return controle.dica_mesa(), func(): controle.usa_mesa())
	movel(s, "casa_criado_mudo", Vector3(12.45, 0, 5.6), PI / 2)
	movel(s, "casa_radio", Vector3(12.45, Medidas.sobre("casa_criado_mudo", 0.5, 0.5), 5.6), PI / 2, 1.15, false)
	ponto(s, Vector3(12.9, 0, 5.6), 1.2, "[F] Rádio", func(): lobby.juke_tela.abre())
	ponto("cassino", Vector3(0, 0, -6.9), 1.4, "[F] Jukebox", func(): lobby.juke_tela.abre())
	movel(s, "casa_lareira", Vector3(17.7, 0, 8.32), PI)
	_fogo(s, Vector3(17.7, 0.16, 8.3), 0.24, 1.5)
	for x in [-1.05, 1.05]:
		movel(s, "poltrona", Vector3(17.7 + x, 0, 6.3), -0.35 * signf(x), 0.8)
		assento(Vector3(17.7 + x, 0, 6.3), -0.35 * signf(x), Medidas.ASSENTO, {}, "poltrona")
	for z in [2.2, 3.75]:   # a prateleira do meio recebe os livros de verdade (livro.gd)
		estantes.append(movel(s, "casa_estante_titulos", Vector3(20.66, 0, z), -PI / 2))
	programa(s, Vector3(19.9, 0, 3.0), Vector3(20.6, 0, 3.0), "livro")
	programa(s, Vector3(17.7, 0, 7.3), Vector3(17.7, 0, 8.3), "fogo")
	_quadro(s, 0, Vector3(12.22, 1.32, 6.8), PI / 2, 1.2)
	_quadro(s, 1, Vector3(20.86, 1.32, 7.6), -PI / 2)


const CHAMA := preload("res://shaders/chama.gdshader")
const FIO := preload("res://shaders/agua_fio.gdshader")


func _fogo(sala: String, em: Vector3, tam: float, forca: float) -> void:
	var g := Node3D.new()
	g.position = em
	salas[sala].add_child(g)
	for k in 5:   # labaredas de tamanhos diferentes, a do meio maior
		var q := QuadMesh.new()
		var alto: float = tam * [2.5, 1.9, 1.75, 1.3, 1.2][k]
		q.size = Vector2(alto * 0.62, alto)
		q.center_offset = Vector3(0, alto / 2, 0)
		var m := ShaderMaterial.new()
		m.shader = CHAMA
		m.set_shader_parameter("semente", k * 0.37)
		m.set_shader_parameter("ritmo", 0.8 + k * 0.07)
		var mi := MeshInstance3D.new()
		mi.mesh = q
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = Vector3([0.0, -0.62, 0.6, -1.1, 1.08][k] * tam, 0, [0.04, 0.0, 0.01, -0.03, -0.04][k])
		g.add_child(mi)
	g.add_child(_gotas(14, 1.5, Vector3(tam, 0.03, 0.05), Vector3.UP, 0.35, 0.75, Vector3(0, 0.25, 0), 0.007, _cor(Color(1, 0.55, 0.12), 3.0)))   # fagulhas
	var l := _luzinha(salas[sala], em + Vector3(0, 0.4, 0) + (Vector3(0, 0, -0.5) if sala == "musica" else Vector3.ZERO), Color(1, 0.5, 0.18), forca, 4.0)
	_fogos.append([g, l, randf() * 9.0, forca])
	_laco(salas[sala], "lareira", em, -12.0).play()


## Bolinhas que saem de uma caixinha (fagulha, respingo, vapor, gota do chuveiro).
func _gotas(quantas: int, vida: float, caixa_: Vector3, dir: Vector3, vel0: float, vel1: float, grav: Vector3, raio: float, mat: Material, abre := 18.0, cresce := false) -> GPUParticles3D:
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX
	pm.emission_box_extents = caixa_
	pm.direction = dir
	pm.spread = abre
	pm.initial_velocity_min = vel0
	pm.initial_velocity_max = vel1
	pm.gravity = grav
	pm.scale_min = 0.6
	pm.scale_max = 1.2
	var cv := Curve.new()
	cv.max_value = 3.0
	for q in ([[0.0, 0.5], [0.5, 2.0], [1.0, 0.0]] if cresce else [[0.0, 1.0], [0.6, 0.9], [1.0, 0.0]]):
		cv.add_point(Vector2(q[0], q[1]))
	var ct := CurveTexture.new()
	ct.curve = cv
	pm.scale_curve = ct
	var bola := SphereMesh.new()
	bola.radius = raio
	bola.height = raio * 2.0
	bola.radial_segments = 8
	bola.rings = 4
	bola.material = mat
	var g := GPUParticles3D.new()
	g.amount = quantas
	g.lifetime = vida
	g.preprocess = vida
	g.process_material = pm
	g.draw_pass_1 = bola
	g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return g


## Ponto de um móvel (medido no Blender: x, y, z) no salão.
static func _no_movel(em: Vector3, giro: float, b: Vector3) -> Vector3:
	return em + Basis(Vector3.UP, giro) * Vector3(b.x, b.z, -b.y)


func _laco(pai: Node3D, nome: String, em: Vector3, db: float) -> AudioStreamPlayer3D:
	var a := AudioStreamPlayer3D.new()
	a.stream = Sfx.get_loop(nome)
	a.bus = "SFX"
	a.unit_size = 2.0
	a.max_distance = 9.0
	a.volume_db = db
	a.position = em
	a.add_to_group("abafa")
	pai.add_child(a)
	return a


func _tela_tv(tv: Node3D, rack: Node3D) -> void:
	var t := tv.find_child("Tela*", true, false) as MeshInstance3D
	if t == null:
		return
	var sh := Shader.new()
	sh.code = """shader_type spatial;
render_mode unshaded;
uniform int canal = 0;
uniform sampler2D clipe : source_color, filter_linear;
float r(vec2 p) { return fract(sin(dot(p, vec2(12.98, 78.23))) * 43758.5); }
void fragment() {
	vec2 u = UV; vec3 c = vec3(0.03, 0.04, 0.05) + 0.05 * smoothstep(0.5, 0.0, distance(u, vec2(0.3, 0.25)));
	float t = TIME;
	if (canal == 1) { c = vec3(r(floor(u * vec2(90.0, 70.0)) + floor(t * 24.0))); }
	if (canal == 2) {
		vec2 q = u - 0.5; q.x *= 1.3;
		c = mix(vec3(1.0, 0.62, 0.25), vec3(0.95, 0.3, 0.35), u.y);
		c = mix(c, vec3(1.0, 0.92, 0.5), smoothstep(0.17, 0.165, length(q + vec2(0.0, 0.02))));
		float d = 0.62 + 0.05 * sin(u.x * 9.0 + t * 0.6); c = mix(c, vec3(0.6, 0.25, 0.12), step(d, u.y));
		vec2 k = vec2(fract(u.x * 2.0 - t * 0.25) - 0.5, u.y - 0.6); c = mix(c, vec3(0.15, 0.4, 0.2), step(abs(k.x), 0.035) * step(abs(k.y), 0.13));
	}
	if (canal == 3) {
		vec2 g = u * vec2(5.0, 4.0); vec2 f = fract(g) - 0.5; float n = floor(t * 2.0);
		c = 0.55 + 0.45 * cos(6.28 * (r(floor(g) + n) + vec3(0.0, 0.33, 0.67))); c *= smoothstep(0.5, 0.44, max(abs(f.x), abs(f.y)));
	}
	if (canal == 4) {
		c = vec3(0.1, 0.42, 0.22); vec2 q = u - vec2(0.5 + 0.36 * sin(t * 1.9), 0.5 + 0.36 * sin(t * 2.7));
		c = mix(c, vec3(1.0), step(abs(u.x - 0.5), 0.006)); c = mix(c, vec3(1.0), smoothstep(0.012, 0.0, abs(length((u - 0.5) * vec2(1.3, 1.0)) - 0.16)));
		c = mix(c, vec3(1.0, 0.95, 0.9), step(length(q * vec2(1.3, 1.0)), 0.035));
	}
	if (canal == 5) { c = texture(clipe, u).rgb; }
	if (canal > 0 && canal < 5) { c *= 0.85 + 0.15 * sin(u.y * 240.0); }
	ALBEDO = c;
}"""
	_tv_mat = ShaderMaterial.new()
	_tv_mat.shader = sh
	t.material_override = _tv_mat
	_luzes["tv"] = _luzinha(salas["musica"], Vector3(15.3, 1.0, 1.3), Color(0.6, 0.8, 1.0), 0.0, 3.6)
	tv_clipes = preload("res://scripts/tv_clipes.gd").new()
	add_child(tv_clipes)
	tv_clipes.setup(lobby, self, t, Vector3(15.2, 1.0, 0.7), rack)
	tv_canais = preload("res://scripts/tv_canais.gd").new()
	add_child(tv_canais)
	tv_canais.setup(lobby, self, Vector3(15.2, 1.0, 0.7))
	controle = preload("res://scripts/controle.gd").new()
	add_child(controle)


var controle: Node                   # o controle remoto na mão (controle.gd)
var _controle_mesa: Node3D
var tv_clipes: Node
var tv_canais: Node                  # os canais de filme (estado "tv" 5, 6 e 7)
var balancos: Node


## O clipe da filmadora toma a tela; quando acaba, volta o canal que estava.
func clipe_na_tv(on: bool) -> void:
	var c := clampi(int(estado.get("tv", 0)), 0, 7)
	_tv_mat.set_shader_parameter("clipe", tv_clipes.vp.get_texture() if on else tv_canais.vp.get_texture())
	_tv_mat.set_shader_parameter("canal", 5 if on else mini(c, 5))
	_luzes["tv"].light_energy = 1.0 if on or int(estado.get("tv", 0)) > 0 else 0.0


func _corredor() -> void:
	var s := "corredor"
	_tapete(s, Vector3(19.5, 0, -1), Vector2(13.4, 1.0), Color(0.46, 0.1, 0.12), Color(0.8, 0.62, 0.3))
	movel(s, "casa_criado_mudo", Vector3(26.6, 0, -1), -PI / 2, 1.2)
	_abajur(s, "abajur0", Vector3(26.6, 0.5, -1))
	for k in 3:
		_quadro(s, [2, 3, 1][k], Vector3([15.5, 21.6, 17.0][k], 1.32, -0.14 if k < 2 else -1.86), PI if k < 2 else 0.0, 0.7)


func _quartos() -> void:
	for q in 2:
		var s := "quarto%d" % (q + 1)
		var x0 := 12.0 + 5.0 * q
		var camas: Array = [x0 + 1.2] if q == 0 else [x0 + 1.0, x0 + 4.0]
		_tapete(s, Vector3(x0 + 2.5, 0, -5.0), Vector2(2.6, 2.0), [Color(0.2, 0.36, 0.62), Color(0.92, 0.62, 0.75)][q], Color(0.96, 0.92, 0.84))
		for cx in camas:
			movel(s, "casa_cama" if q == 0 else "casa_cama_rosa", Vector3(cx, 0, -7.46), 0.0, 1.12)
			# deitado: os pés ficam no pé da cama e a cabeça no travesseiro
			lobby.seats.append({"pos": Vector3(cx, 0.785, -6.7), "yaw": PI, "out": Vector3(cx + (1.0 if cx < x0 + 2.5 else -1.0), 0.05, -7.0), "table": false, "who": null, "deita": true})
		movel(s, "casa_criado_mudo", Vector3(x0 + 2.25 + 0.25 * q, 0, -8.39), 0.0, 1.15)
		_abajur(s, "abajur%d" % (q + 1), Vector3(x0 + 2.25 + 0.25 * q, Medidas.sobre("casa_criado_mudo", 0.5, 0.5) * 1.15, -8.39))
		var wx := x0 + (4.585 if q == 0 else 0.415)
		movel(s, "casa_guarda_roupa", Vector3(wx, 0, -4.6), -PI / 2 if q == 0 else PI / 2, 1.12)
		ponto(s, Vector3(wx, 0, -4.6), 1.2, "[F] Trocar de roupa", lobby.abre_armario)
		programa(s, Vector3(wx + (-0.8 if q == 0 else 0.8), 0, -4.6), Vector3(wx, 0, -4.6), "roupa")
		_janela(s, Vector3(x0 + 3.6 if q == 0 else x0 + 2.5, 1.42, -8.66), 0.0)
		_quadro(s, 3 - q, Vector3(x0 + 0.14, 1.32, -4.0) if q == 0 else Vector3(x0 + 4.86, 1.32, -4.2), PI / 2 if q == 0 else -PI / 2, 0.8)
	movel("quarto1", "casa_cadeira", Vector3(12.6, 0, -2.7), PI / 2 + 0.4)
	assento(Vector3(12.6, 0, -2.7), PI / 2 + 0.4, Medidas.ASSENTO, {}, "casa_cadeira")


## Água correndo: fio (ou chuveirada) com respingo embaixo e o barulho, ligados pelo estado.
func _agua(sala: String, nome: String, em: Vector3, alt: float, raio: float, som: String) -> void:
	var g := Node3D.new()
	g.position = em
	salas[sala].add_child(g)
	var agua := _cor(Color(0.72, 0.9, 1.0, 0.75), 0.15, 0.1)
	var vapor := _cor(Color(1, 1, 1, 0.13), 0.0, 1.0)
	if raio < 0.05:
		var c := CylinderMesh.new()
		c.top_radius = 0.0105
		c.bottom_radius = 0.0105
		c.height = alt
		c.radial_segments = 12
		c.rings = 14
		c.cap_top = false
		c.cap_bottom = false
		var mi := MeshInstance3D.new()
		mi.mesh = c
		var m := ShaderMaterial.new()
		m.shader = FIO
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position.y = -alt / 2
		g.add_child(mi)
	else:   # chuveirada: gotas compridas saindo da ducha
		var cai := _gotas(260, alt / 3.1, Vector3(raio * 0.55, 0.0, raio * 0.55), Vector3.DOWN, 2.6, 3.0, Vector3(0, -1.5, 0), 0.006, agua, 4.0)
		(cai.draw_pass_1 as SphereMesh).height = 0.09
		g.add_child(cai)
		var sobe := _gotas(16, 2.6, Vector3(0.3, 0.1, 0.3), Vector3.UP, 0.12, 0.3, Vector3(0, 0.05, 0), 0.07, vapor, 40.0, true)
		sobe.position.y = -alt * 0.75
		g.add_child(sobe)
	var pinga := _gotas(8 if raio < 0.05 else 40, 0.28, Vector3(maxf(raio, 0.006), 0, maxf(raio, 0.006)), Vector3.UP, 0.3, 0.75, Vector3(0, -5.5, 0), 0.0045, agua, 62.0)
	pinga.position.y = -alt
	g.add_child(pinga)
	g.visible = false
	_aguas[nome] = [g, _laco(salas[sala], som, em, -4.0)]


func _torneira(sala: String, nome: String, onde: Vector3, bico: Vector3, alt: float, coisa: String, raio := 0.0, som := "torneira") -> void:
	_agua(sala, nome, bico, alt, raio, som)
	ponto(sala, onde, 0.95, func() -> String: return "[F] %s %s" % ["Fechar" if estado.get(nome, 0) == 1 else "Abrir", coisa], func(): muda(nome, 1 - int(estado.get(nome, 0))))


func _banheiro() -> void:
	var s := "banheiro"
	for k in 2:
		var z := -4.2 - k * 1.5
		movel(s, "casa_pia", Vector3(22.41, 0, z), PI / 2, 1.04)
		_torneira(s, "pia%d" % k, Vector3(22.5, 0, z), _no_movel(Vector3(22.41, 0, z), PI / 2, Vector3(0.25, 0.085, 0.748) * 1.04), 0.14, "a torneira")
		programa(s, Vector3(23.2, 0, z), Vector3(22.2, 0, z), "pia%d" % k)
	movel(s, "casa_privada", Vector3(26.44, 0, -3.3), -PI / 2)
	assento(Vector3(26.4, 0, -3.3), -PI / 2, Medidas.ASSENTO, {}, "casa_privada")
	ponto(s, Vector3(26.4, 0, -3.3), 1.0, "[F] Dar descarga", func(): muda("descarga", 1))
	programa(s, Vector3(25.7, 0, -3.3), Vector3(26.4, 0, -3.3), "descarga")
	caixa(salas[s], Vector3(1.3, 1.7, 0.06), Vector3(26.2, 0.95, -4.3), _cor(Color(0.35, 0.62, 0.58)), true)
	movel(s, "casa_banheira", Vector3(23.6, 0, -8.12), 0.0, 1.2)
	_torneira(s, "banheira", Vector3(24.2, 0, -7.6), Vector3(24.416, 0.798, -8.12), 0.3, "a água da banheira")
	movel(s, "casa_chuveiro", Vector3(26.22, 0, -8.07), 0.0, 1.15, false)
	_torneira(s, "chuveiro", Vector3(26.22, 0, -7.8), Vector3(26.22, 1.863, -8.22), 1.77, "o chuveiro", 0.13, "chuveiro")
	programa(s, Vector3(26.3, 0, -8.0), Vector3(26.3, 0, -6.0), "chuveiro")
	_tapete(s, Vector3(26.2, 0, -7.0), Vector2(1.0, 0.7), Color(0.95, 0.95, 0.9), Color(0.3, 0.7, 0.65))
	# espelho de verdade: outra câmera filma do outro lado da parede
	caixa(salas[s], Vector3(0.05, 1.12, 2.72), Vector3(22.145, ESPELHO_Y, -4.95), Mat.wood(Color(0.85, 0.8, 0.7)))
	_espelho = SubViewport.new()
	_espelho.size = Vector2i(768, 294)
	_espelho.render_target_update_mode = SubViewport.UPDATE_DISABLED
	_espelho.msaa_3d = lobby.get_viewport().msaa_3d   # igual à tela: outra suavização obriga a placa a compilar tudo de novo (travava ao entrar)
	add_child(_espelho)
	_esp_cam = Camera3D.new()
	_espelho.add_child(_esp_cam)
	var q := QuadMesh.new()
	q.size = Vector2(2.6, 0.995)
	var mi := MeshInstance3D.new()
	mi.mesh = q
	var m := StandardMaterial3D.new()
	m.albedo_texture = _espelho.get_texture()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.uv1_scale.x = -1.0
	m.uv1_offset.x = 1.0
	m.albedo_color = Color(0.94, 0.97, 0.97)
	mi.material_override = m
	mi.position = Vector3(22.175, ESPELHO_Y, -4.95)
	mi.rotation.y = PI / 2
	salas[s].add_child(mi)


func _reflexo(cam: Vector3) -> void:
	if _espelho == null:
		return
	var perto: bool = _onde == "banheiro" and cam.x > 22.3 and cam.z > -8.0
	_espelho.render_target_update_mode = SubViewport.UPDATE_ALWAYS if perto else SubViewport.UPDATE_DISABLED
	if not perto:
		return
	var m := Vector3(22.175, ESPELHO_Y, -4.95)
	var d := cam.x - m.x
	_esp_cam.global_transform = Transform3D(Basis(Vector3(0, 0, 1), Vector3.UP, Vector3(-1, 0, 0)), Vector3(m.x - d, cam.y, cam.z))   # olha para +X
	_esp_cam.set_frustum(0.995, Vector2(m.z - cam.z, m.y - cam.y), d, 14.0)


func _cozinha() -> void:
	var s := "cozinha"
	_gel = movel(s, "casa_geladeira", Vector3(26.59, 0, 1.0), -PI / 2, 1.08)
	ponto(s, Vector3(26.4, 0, 1.0), 1.15, "[F] Pegar algo na geladeira", _abre_geladeira)
	programa(s, Vector3(25.7, 0, 1.0), Vector3(26.6, 0, 1.0), "geladeira")
	movel(s, "casa_bancada", Vector3(26.615, 0, 2.33), -PI / 2, 1.0)
	movel(s, "casa_fogao", Vector3(26.61, 0, 3.6), -PI / 2, 1.0)
	movel(s, "casa_bancada", Vector3(26.615, 0, 4.87), -PI / 2, 1.0)
	for z in [2.33, 4.87]:
		movel(s, "casa_armario", Vector3(26.71, 1.42, z), -PI / 2, 1.0, false)
	_torneira(s, "pia_coz", Vector3(26.4, 0, 2.33), _no_movel(Vector3(26.615, 0, 2.33), -PI / 2, Vector3(0.45, 0.06, 0.918)), 0.19, "a torneira")
	var fogo := Node3D.new()
	fogo.position = Vector3(26.61, 0.0, 3.6)
	salas[s].add_child(fogo)
	for b in [Vector3(-0.15, 0.12, 0.742), Vector3(0.15, -0.12, 0.742)]:   # as bocas que têm panela
		var c := CylinderMesh.new()
		c.bottom_radius = 0.05
		c.top_radius = 0.15 if b.x < 0.0 else 0.125
		c.height = 0.055
		c.cap_top = false
		c.cap_bottom = false
		c.radial_segments = 24
		var m := ShaderMaterial.new()
		m.shader = CHAMA
		for q in [["fora", Color(0.08, 0.28, 1.0)], ["meio", Color(0.2, 0.55, 1.0)], ["dentro", Color(0.75, 0.93, 1.0)], ["anel", 16.0], ["semente", b.x]]:
			m.set_shader_parameter(q[0], q[1])
		var mi := MeshInstance3D.new()
		mi.mesh = c
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.position = _no_movel(Vector3.ZERO, -PI / 2, b) + Vector3(0, 0.0225, 0)
		fogo.add_child(mi)
		var v := _gotas(8, 2.0, Vector3(0.03, 0, 0.03), Vector3.UP, 0.12, 0.22, Vector3(0, 0.08, 0), 0.028, _cor(Color(1, 1, 1, 0.16), 0.0, 1.0), 12.0, true)
		v.position = _no_movel(Vector3.ZERO, -PI / 2, Vector3(b.x, b.y, 0.92) if b.x < 0.0 else Vector3(0.0, -0.12, 0.9))
		fogo.add_child(v)
	var azul := _luzinha(fogo, Vector3(-0.1, 0.95, 0), Color(0.35, 0.6, 1.0), 0.08, 0.8)
	azul.shadow_enabled = false
	fogo.visible = false
	_aguas["fogao"] = [fogo, _laco(salas[s], "fritura", fogo.position + Vector3(0, 0.9, 0), -6.0)]
	ponto(s, Vector3(26.4, 0, 3.6), 0.85, func() -> String: return "[F] Desligar o fogão" if estado.get("fogao", 0) == 1 else "[F] Acender o fogão", func(): muda("fogao", 1 - int(estado.get("fogao", 0))))
	programa(s, Vector3(25.8, 0, 3.6), Vector3(26.6, 0, 3.6), "fogao")
	movel(s, "casa_mesa_jantar", Vector3(23.6, 0, 4.0), PI / 2)
	for k in 4:
		var lado := -1.0 if k < 2 else 1.0
		var p := Vector3(23.6 + lado * 0.86, 0, 4.0 + (0.4 if k % 2 == 0 else -0.4))
		var g := PI / 2 * (1.0 if lado < 0 else -1.0)
		movel(s, "casa_cadeira", p, g)
		assento(p, g, Medidas.ASSENTO, {}, "casa_cadeira")
		lobby.seats[-1].out = p + Vector3(lado * 0.5, 0.05, 0)
	_quadro(s, 0, Vector3(23.6, 1.32, 8.66), PI, 1.0)
	_janela(s, Vector3(26.86, 1.42, 7.2), -PI / 2)


func _abre_geladeira() -> void:
	if lobby.held != null:
		return
	muda("geladeira", 1)
	lobby._hold(Bebida.garrafa([1, 2, 3, 4].pick_random()))


func _tarde() -> ShaderMaterial:
	return preload("res://scripts/ceu.gd").fixo({"alto": Color(0.24, 0.36, 0.68), "meio": Color(0.86, 0.6, 0.55), "baixo": Color(1.0, 0.68, 0.38), "sol": Color(1.0, 0.62, 0.3),
		"sol_em": Vector3(-0.8, 0.22, -0.5), "nuvem": Color(0.62, 0.36, 0.46), "nuvem2": Color(1.0, 0.72, 0.5), "estrelas": 0.0}, "deserto")


func _faroeste() -> void:
	var s := "faroeste"
	var m := _tarde()
	var mad := Mat.wood(Color(0.5, 0.33, 0.2))
	for k in 4:   # horizonte em volta; dos lados e na entrada, cerca de tábuas na frente
		var fundo := QuadMesh.new()
		fundo.size = Vector2([12.0, 13.2, 13.2, 12.0][k], 5)
		var mi := MeshInstance3D.new()
		mi.mesh = fundo
		mi.material_override = m
		mi.position = [Vector3(-6, 2.5, 21.86), Vector3(-11.87, 2.5, 15.4), Vector3(-0.13, 2.5, 15.4), Vector3(-6, 4.6, 9.03)][k]
		mi.rotation.y = [PI, PI / 2, -PI / 2, 0.0][k]
		salas[s].add_child(mi)
	for x in [-11.8, -0.2]:
		for y in [0.35, 0.75, 1.15]:
			caixa(salas[s], Vector3(0.05, 0.16, 13.0), Vector3(x, y, 15.4), mad)
		for k in 12:
			caixa(salas[s], Vector3(0.12, 1.45, 0.14), Vector3(x, 0.72, 9.4 + k * 1.1), mad)
	_peca(salas[s], "casa_saloon", Vector3(-6, 0, 19.4), PI)
	parede_fis(salas[s], Vector3(10.1, 3, 0.2), Vector3(-6, 1.5, 19.5))
	for c in [Vector3(-11.0, 0, 16.4), Vector3(-0.9, 0, 17.4), Vector3(-10.6, 0, 20.6), Vector3(-1.2, 0, 13.6)]:
		movel(s, "casa_cacto", c, randf() * TAU, randf_range(0.9, 1.25))
	for c in [Vector3(-11.3, 0, 9.8), Vector3(-0.6, 0, 9.6), Vector3(-0.6, 0, 10.2)]:
		movel(s, "casa_barril", c)
	for c in [[Vector3(-11.2, 0, 10.9), 0.4], [Vector3(-0.7, 0, 11.2), 1.4], [Vector3(-3.4, 0, 9.5), 0.05]]:
		movel(s, "casa_feno", c[0], c[1])
	assento(Vector3(-3.4, 0, 9.5), 0.05, 0.45, {}, "casa_feno")


## O estande de faroeste no fim da tarde: sol baixo e laranja entrando de lado, sombra comprida na areia e penumbra arroxeada.
func _por_do_sol() -> void:
	var r: Rect2 = SALAS.faroeste[0]
	Luz.sonda(salas.faroeste, Vector3(r.get_center().x, 2.5, r.get_center().y), Vector3(r.size.x + 0.1, 5.4, r.size.y + 0.1), Color(0.86, 0.62, 0.78), 0.75)
	_luzes.faroeste.light_energy *= 0.5
	var sol := SpotLight3D.new()
	sol.light_color = Color(1.0, 0.62, 0.3)
	sol.light_energy = 7.5
	sol.spot_range = 24.0
	sol.spot_attenuation = 0.15
	sol.spot_angle = 52.0
	sol.spot_angle_attenuation = 0.5
	sol.light_specular = 0.2
	sol.light_size = 0.15
	sol.light_volumetric_fog_energy = 0.0
	sol.shadow_enabled = true
	sol.shadow_blur = 1.2
	salas.faroeste.add_child(sol)
	sol.look_at_from_position(Vector3(-11.6, 4.7, 9.4), Vector3(-3.6, 0.0, 17.0))


func _fundos() -> void:
	var s := "fundos"
	for c in [[Vector3(1.7, 0, 16.3), 0.2], [Vector3(2.4, 0, 16.5), -0.1], [Vector3(1.9, 0.58, 16.4), 0.5], [Vector3(10.3, 0, 9.6), 0.3]]:
		movel(s, "casa_caixote", c[0], c[1])
	for c in [Vector3(10.4, 0, 16.4), Vector3(9.8, 0, 16.5), Vector3(1.6, 0, 9.4)]:
		movel(s, "casa_barril", c)
	_quadro(s, 2, Vector3(10.86, 1.32, 14.9), -PI / 2, 1.1)


# ---------------------------------------------------------------- estados (torneira, luz, televisão...)

func muda(nome: String, v: int) -> void:
	_aplica(nome, v)
	Net.lobby_event_send("casa", [nome, v])


func evento(data: Array) -> void:
	if data.size() == 2 and str(data[0]).length() < 16:
		_aplica(str(data[0]), int(data[1]))


## O que vai para quem chega: tudo como está, e o ponto do filme na televisão.
func pacote() -> Dictionary:
	var e := estado.duplicate()
	if tv_canais != null and tv_canais.canal > 0:
		e["tv_t"] = tv_canais.segundos()
	return e


## Quem chega no meio recebe como tudo está.
func recebe(e: Dictionary) -> void:
	for k in e:
		if k == "tv_t":   # em que segundo do ciclo está o canal de filme
			continue
		if int(estado.get(k, -1)) != int(e[k]):
			_aplica(str(k), int(e[k]), true)
	if e.has("tv_t"):
		tv_canais.acerta(float(e.tv_t))


func _aplica(nome: String, v: int, calado := false) -> void:
	if nome == "descarga":
		if not calado:
			lobby._play_at(Sfx.get_sound("descarga", 1.03), Vector3(26.4, 0.5, -3.3), 0.0, 0.0)
		return
	if nome == "geladeira":
		if calado or _gel == null:
			return
		lobby._play_at(Sfx.get_sound("geladeira"), _gel.global_position + Vector3(0, 0.8, 0), 0.0, -3.0)
		for p in ["PortaBaixo", "PortaCima"]:
			var n := _gel.find_child(p, true, false) as Node3D
			if n != null:
				if not n.has_meta("x"):
					n.set_meta("x", n.transform)
				var t0: Transform3D = n.get_meta("x")
				var tw := n.create_tween()   # a dobradiça fica no lado esquerdo
				var gira := func(a: float):
					var piv := Vector3(-0.36, 0, 0.23)
					n.transform = Transform3D(Basis.IDENTITY, piv) * Transform3D(Basis(Vector3.UP, -a), Vector3.ZERO) * Transform3D(Basis.IDENTITY, -piv) * t0
				tw.tween_method(gira, 0.0, 1.7, 0.35).set_trans(Tween.TRANS_BACK).set_ease(Tween.EASE_OUT)
				tw.tween_interval(0.9)
				tw.tween_method(gira, 1.7, 0.0, 0.3)
		return
	if nome == "disco_f":   # fumaça: acontece e passa
		discoteca.aplica(nome, v, calado)
		return
	estado[nome] = v
	if nome.begins_with("disco_") and discoteca != null:
		discoteca.aplica(nome, v, calado)
	if nome == "tv" and _tv_mat != null:
		tv_canais.liga(v)
		if not tv_clipes.ocupada():
			clipe_na_tv(false)
		if not calado:
			lobby._play_at(Sfx.get_sound("tv"), Vector3(15.2, 1.0, 0.7), 0.0, -13.0)
			controle.avisa({0: "", 1: "CANAL 5", 4: "CANAL 6", 5: "CANAL 2", 6: "CANAL 3", 7: "CANAL 4"}.get(v, ""))
	elif nome == "tv_v" and controle != null:
		controle.volume(v, calado)
	elif nome.begins_with("luz_") and _lampadas.has(nome.substr(4)):
		var sl := nome.substr(4)
		_acende(sl, v == 1, calado)
		if not calado:
			lobby._play_at(Sfx.get_sound("clique"), Vector3(INTERRUPTOR[sl][0].x, 0.92, INTERRUPTOR[sl][0].y), 0.0, -4.0)
	elif nome.begins_with("abajur") and _luzes.has(nome):
		_luzes[nome].visible = v == 1
		if not calado:
			lobby._play_at(Sfx.get_sound("clique"), _luzes[nome].global_position, 0.0, -6.0)
	elif _aguas.has(nome):
		_aguas[nome][0].visible = v == 1
		if v == 1:
			_aguas[nome][1].play()
			if nome == "fogao" and not calado:
				lobby._play_at(Sfx.get_sound("chama"), Vector3(26.6, 1, 3.65), 0.0, -4.0)
		else:
			_aguas[nome][1].stop()


## O que a tecla F faz aqui (a coisa mais perto na frente da câmera).
func opcao(p: Vector3) -> Dictionary:
	var melhor := {}
	var md := 9.0
	var f: Vector3 = -lobby.camera.global_basis.z
	for q in pontos:
		var d := Vector2(p.x - q.p.x, p.z - q.p.z)
		if d.length() > q.r or sala_de(p) != q.sala or d.length() > 0.45 and not lobby.de_frente(q.p):   # de costas não vale
			continue
		var k := d.length() - 0.7 * Vector2(f.x, f.z).normalized().dot(-d.normalized())
		if k < md:
			md = k
			melhor = q
	if melhor.is_empty():
		return {}
	return {"hint": melhor.txt.call() if melhor.txt is Callable else melhor.txt, "act": melhor.faz}


# ---------------------------------------------------------------- caminho dos bichos

const CEL := 0.3
const ORIGEM := Vector2(-38, -39)
const TAM := Vector2i(217, 204)
var _grade: AStarGrid2D
var _vao: Node3D                 # escada e alçapão: aparecem do depósito e do porão


## Mapa do chão livre: testa célula por célula um pouquinho por quadro, para não engasgar.
func _mapa() -> void:
	var g := AStarGrid2D.new()
	g.region = Rect2i(Vector2i.ZERO, TAM)
	g.cell_size = Vector2(CEL, CEL)
	g.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	g.update()
	var q := PhysicsShapeQueryParameters3D.new()
	var cap := CylinderShape3D.new()
	cap.radius = 0.27
	cap.height = 1.1
	q.shape = cap
	var esp := get_world_3d().direct_space_state
	var feitas := 0
	for y in TAM.y:
		for x in TAM.x:
			var p := _ponto(Vector2i(x, y))
			var livre := sala_de(p) != "" and not _beira(p)
			if livre:
				q.transform.origin = p + Vector3(0, 0.75 if not ESCADA.has_point(Vector2(p.x, p.z)) and not DESCIDA.has_point(Vector2(p.x, p.z)) else 1.0, 0)
				for h in esp.intersect_shape(q, 6):
					if h.collider is StaticBody3D:
						livre = false
						break
			if not livre:
				g.set_point_solid(Vector2i(x, y))
		feitas += 1
		if feitas % 3 == 0:
			await get_tree().physics_frame
			if not is_inside_tree():
				return
			esp = get_world_3d().direct_space_state
	_grade = g
	var usados := {}   # os bichos nascem em qualquer canto: quem nasceu dentro de um móvel ou em cima de outro vai para o chão livre
	for n in lobby.npcs:
		if not is_instance_valid(n) or n.puppet or n.toon.sitting:
			continue
		var c := _solta(_celula(n.global_position))
		while usados.has(c) or usados.has(c + Vector2i.LEFT) or usados.has(c + Vector2i.UP) or _grade.is_point_solid(c):
			c = _solta((c + Vector2i(randi_range(-3, 3), randi_range(-3, 3))).clamp(Vector2i.ZERO, TAM - Vector2i.ONE))
		usados[c] = true
		if c != _celula(n.global_position):
			n.global_position = _ponto(c) + Vector3(0, 0.05, 0)


## O corpo está encostado num móvel (célula ocupada)?
func apertado(p: Vector3) -> bool:
	return _grade != null and _grade.is_point_solid(_celula(p))


func _ponto(c: Vector2i) -> Vector3:
	var p := Vector3(ORIGEM.x + (c.x + 0.5) * CEL, 0, ORIGEM.y + (c.y + 0.5) * CEL)
	p.y = chao(p)
	return p


## A beira do buraco e da escada: no mapa plano as células são vizinhas, mas ali tem um degrau de metros.
func _beira(p: Vector3) -> bool:
	return p.z < ESCADA.end.y and p.z > ESCADA.position.y - 0.1 and absf(absf(p.x - ESCADA.get_center().x) - ESCADA.size.x / 2) < 0.24


func _celula(p: Vector3) -> Vector2i:
	return Vector2i(((Vector2(p.x, p.z) - ORIGEM) / CEL).floor()).clamp(Vector2i.ZERO, TAM - Vector2i.ONE)


func _solta(c: Vector2i) -> Vector2i:   # célula livre mais perto
	if not _grade.is_point_solid(c):
		return c
	for r in range(1, 7):
		for dy in range(-r, r + 1):
			for dx in range(-r, r + 1):
				var n := c + Vector2i(dx, dy)
				if maxi(absi(dx), absi(dy)) == r and _grade.is_in_boundsv(n) and not _grade.is_point_solid(n):
					return n
	return c


func _reto(a: Vector3, b: Vector3) -> bool:
	var n := int(a.distance_to(b) / 0.15) + 1
	for k in n + 1:
		if _grade.is_point_solid(_celula(a.lerp(b, float(k) / n))):
			return false
	return true


## Pontos por onde passar até chegar em "b" (só as quinas).
func rota(a: Vector3, b: Vector3) -> Array:
	if _grade == null:
		return [b]
	var ids := _grade.get_id_path(_solta(_celula(a)), _solta(_celula(b)))
	if ids.is_empty():
		return [b]
	var out: Array = []
	var de := a
	var i := 0
	while i < ids.size():   # pula tudo o que dá para ver em linha reta
		var j := i
		while j + 1 < ids.size() and _reto(de, _ponto(ids[j + 1])):
			j += 1
		de = _ponto(ids[j])
		out.append(de)
		i = j + 1
	if out.size() > 0 and (out[-1] as Vector3).distance_to(b) < 0.5:
		out[-1] = b
	else:
		out.append(b)
	return out


## O chão livre mais perto de um ponto.
func solto(p: Vector3) -> Vector3:
	if _grade == null:
		return Vector3(p.x, chao(p) + 0.05, p.z)
	var q := _ponto(_solta(_celula(p)))
	q.y += 0.05
	return q


## Um lugar livre qualquer dentro de uma sala.
func lugar(sala: String) -> Vector3:
	var r: Rect2 = SALAS[sala][0]
	for _k in 12:
		var p := Vector3(randf_range(r.position.x + 0.6, r.end.x - 0.6), 0, randf_range(r.position.y + 0.6, r.end.y - 0.6))
		if sala == "faroeste" and p.z > 11.6:
			continue
		if _grade != null and not _grade.is_point_solid(_celula(p)):
			p.y = chao(p)
			return p
	return Vector3(r.get_center().x, chao(Vector3(r.get_center().x, 0, r.position.y + 1.0)), r.position.y + 1.0)
