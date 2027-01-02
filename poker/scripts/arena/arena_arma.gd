## Arma da arena na mão de um boneco: a minha (nos olhos, com mira, coice, passo e recarga) ou a dos outros, vista de fora.
## O boneco segura de verdade: gatilho na direita, telha na esquerda, e é a mão esquerda que troca o pente.
## Aqui também ficam os efeitos soltos (tiro, faísca, marca, cápsula, som) e o abacaxi. Regra e dano: arena_regras.gd.
extends Node3D

const Sfx := preload("res://scripts/sfx.gd")
const Pistola := preload("res://scripts/pistola.gd")
const Dados := preload("res://scripts/arena/arena_armas.gd")
const PAN := 1.39
const CABO := [0.0, 1.5, 1.15, 1.45, 1.2, 1.5, -0.1, 0.1, -0.9]   # polegar deitado na lateral: em pé ele tapava a mira
const MODELO := {"costureira": "arma_costureira", "fuzil": "arma_fuzil", "olheiro": "arma_olheiro", "torradeira": "arma_torradeira", "grampeador": "arma_grampeador", "batedeira": "arma_batedeira", "grampo": "arma_grampo", "frigideira": "arma_frigideira", "abacaxi": "arma_abacaxi", "capsula": "arma_capsula", "pocao": "arma_pocao", "caixa": "arma_caixa_municao"}
## quadril = onde a arma fica na tela; esc = tamanho nos olhos; gat = frente do gatilho; lado = meia largura ali; olho = distância da alça ao olho;
## fora = a partir do ombro direito, visto pelos outros; pesa = quanto demora para a mão acompanhar
const POSE := {
	"pistola": {"quadril": Vector3(0.17, -0.19, -0.5), "esc": 1.12, "gat": Vector3(0, -0.05, 0.021), "lado": 0.04, "cai": -0.46, "dedos": [0.0, 1.5, 0.72, 1.51, 0.79, 1.37, 1.19, 0.08, -0.17], "mira": Vector3(0, 0.083, 0), "olho": 0.4, "fora": Vector3(0, -0.01, -0.38)},
	"escopeta": {"quadril": Vector3(0.13, -0.22, -0.34), "esc": 1.0, "gat": Vector3(0, -0.042, 0.041), "lado": 0.047, "dedos": [0.0, 1.5, 1.03, 1.4, 1.08, 1.38, 1.28, 0.21, -0.18], "mira": Vector3(0, 0.094, 0), "olho": 0.24, "fora": Vector3(0.045, -0.15, -0.13), "mao": Vector3(-0.004, 0, -0.183)},
	"costureira": {"quadril": Vector3(0.14, -0.2, -0.36), "esc": 1.0, "gat": Vector3(0, 0.0292, -0.0447), "lado": 0.0495, "cai": -0.48, "dedos": [0.0, 1.5, 1.19, 1.5, 0.97, 1.27, 1.3, 0.18, -0.19],
		"dmao": Vector3(0.005, 0.002, 0.047), "telha": [1.28, 0.68, 1.03, 0.68, 1.3, 0.75, 0.54, 0.39, -0.02],
		"dpente": Vector3(0.0215, -0.0088, 0.0044), "pega": [0.81, 0.46, 0.47, 1.02, 0.6, 1.08, 0.6, 0.84, -0.22], "olho": 0.0, "fora": Vector3(0.055, -0.13, -0.19)},
	"fuzil": {"quadril": Vector3(0.13, -0.2, -0.33), "esc": 1.0, "gat": Vector3(0, 0.0259, -0.056), "lado": 0.044, "cai": -0.43, "dedos": [0.0, 1.5, 0.81, 1.48, 0.95, 1.4, 1.19, 0.08, -0.16],
		"dmao": Vector3(0.013, 0.029, 0.044), "telha": [1.05, 0.85, 1.15, 0.85, 1.19, 1.1, 0.05, 0.45, 0.24],
		"dpente": Vector3(0.018, 0.0162, 0.017), "pega": [0.45, 1.1, 0.7, 1.2, 0.6, 1.0, 0.7, 0.74, -0.26], "olho": 0.0, "fora": Vector3(0.04, -0.14, -0.13)},
	"olheiro": {"quadril": Vector3(0.13, -0.21, -0.32), "esc": 1.0, "gat": Vector3(0, 0.0133, -0.0399), "lado": 0.0447, "cai": -0.57, "dedos": [0.0, 1.5, 1.08, 0.97, 0.9, 1.3, 1.31, 0.2, -0.16],
		"dmao": Vector3(0.0135, 0.041, -0.01), "telha": [0.53, 1.0, 1.2, 0.65, 1.4, 0.93, -0.05, 0.54, 0.15],
		"dpente": Vector3(0.022, -0.003, 0.012), "pega": [0.7, 0.95, 0.75, 1.1, 0.78, 1.15, 0.75, 0.55, -0.1], "olho": 0.0, "fora": Vector3(0.04, -0.14, -0.13)},
	"torradeira": {"quadril": Vector3(0.14, -0.27, -0.34), "esc": 1.0, "gat": Vector3(0, 0.0259, -0.056), "lado": 0.044, "cai": -0.43, "dedos": [0.0, 1.5, 0.81, 1.48, 0.95, 1.4, 1.19, 0.08, -0.16],
		"dmao": Vector3(0.0, -0.012, 0.0), "telha": [1.05, 0.85, 1.1, 0.85, 1.15, 1.0, 0.05, 0.45, 0.24], "olho": 0.06, "fora": Vector3(0.06, -0.21, -0.23)},
	"grampeador": {"quadril": Vector3(0.14, -0.22, -0.34), "esc": 1.0, "gat": Vector3(0, 0.0259, -0.056), "lado": 0.044, "cai": -0.43, "dedos": [0.0, 1.5, 0.81, 1.48, 0.95, 1.4, 1.19, 0.08, -0.16],
		"dmao": Vector3(0.0, -0.024, 0.0), "telha": [1.05, 0.85, 1.1, 0.85, 1.15, 1.0, 0.05, 0.45, 0.24], "dpente": Vector3(0.012, 0.035, 0.0), "olho": 0.05, "fora": Vector3(0.05, -0.15, -0.17)},
	"batedeira": {"quadril": Vector3(0.14, -0.23, -0.3), "esc": 1.0, "gat": Vector3(0, 0.0259, -0.056), "lado": 0.044, "cai": -0.43, "dedos": [0.0, 1.5, 0.81, 1.48, 0.95, 1.4, 1.19, 0.08, -0.16],
		"dmao": Vector3(0.0, -0.012, 0.0), "telha": [1.05, 0.85, 1.1, 0.85, 1.15, 1.0, 0.05, 0.45, 0.24], "dpente": Vector3(-0.004, 0.0, -0.035), "pega": "segura", "olho": 0.05, "fora": Vector3(0.05, -0.17, -0.17)},
	"frigideira": {"quadril": Vector3(0.24, -0.24, -0.46), "esc": 1.0, "cabo": Vector3(-0.0055, -0.004, 0.0294), "dedos": [1.33, 1.17, 1.4, 1.11, 1.18, 1.1, 1.28, 0.39, -0.12], "olho": 0.0, "fora": Vector3(0.05, -0.12, -0.3)}}
## Abacaxi na mão esquerda: onde fica o meio dele a partir da palma e os dedos em volta
const ABACAXI := {"dab": Vector3(-0.0157, -0.0366, -0.0353), "pab": [1.2, 0.56, 0.45, 0.58, 0.85, 0.9, 0.67, 0.37, 0.38]}
## [som, tom, dB, até onde se ouve]
const SONS := {"pistola": ["tiro", 1.0, 0.0, 12.0], "costureira": ["tiro_costureira", 1.0, -4.0, 9.0], "escopeta": ["escopeta", 1.0, 3.0, 15.0], "fuzil": ["tiro_fuzil", 1.0, -1.0, 13.0], "olheiro": ["tiro_olheiro", 1.0, 3.0, 20.0], "torradeira": ["tiro_torradeira", 1.0, 1.0, 10.0], "grampeador": ["tiro_grampeador", 1.0, -2.0, 9.0], "batedeira": ["tiro_batedeira", 1.0, -4.0, 9.0], "frigideira": ["ar", 0.9, 2.0, 4.0]}
## Armas de cozinha e escritório: por onde o "pente" sai e entra (na medida da arma) e os sons [sai, entra, fecha]
const DA_CASA := ["torradeira", "grampeador", "batedeira"]   # gordas: ao correr vão menos atravessadas
const ENTRA_POR := {"grampeador": Vector3(0, 0.085, 0.02), "batedeira": Vector3(0, 0, -0.1)}
const SONS_REC := {"grampeador": ["abre_grampeador", "grampos_entram", "fecha_grampeador"], "batedeira": ["solta_batedor", "encaixa_batedor", "encaixa_batedor"]}
const PASSOS := {"terra": ["passo_areia", 0.95, -3.0], "madeira": ["passo_madeira", 1.0, -2.0], "pedra": ["passo_pedra", 1.0, -3.0], "metal": ["passo_piso", 1.15, -2.0]}

signal tranquinho(quando: float)      # cada pancada da recarga (abre, sai, entra, fecha): a câmera sente

var t: Node3D
var tipo := ""
var ajuste := {}                  # testes: troca números de POSE sem mexer no arquivo
var cam: Camera3D
var olhos := false
var mira := Vector3.ZERO          # para onde aponta, no mundo
var tremida := Vector2.ZERO
var mirando := 0.0
var correndo := 0.0
var veloc := 0.0
var encosta := 0.0                # parede na cara: recolhe a arma em vez de enfiar nela
var voo := 0.0                    # caindo ou pulando: a arma atrasa
var modelo: Node3D
var boca_no: Node3D
var rec := -1.0                   # 0 a 1 na recarga
var rec_dura := 1.0
var _mantem_cartucho := false
var _ultimo_cartucho := false
var sem := 0                      # torradeira: quantas fendas estão vazias
var _alavanca := 0.0              # 0 em cima, 1 abaixada
var rara := 0                     # recarga rara: 0 = a de sempre; 1 e 2 = truques do revólver; nas outras armas só o 1
var _coice := 0.0
var _saque := 0.0
var pende := 0.0                 # nos olhos: quanto o corpo inclinou e quanto está derrapando
var desliza := 0.0
var _sai := Vector3.ZERO          # empurrão para a arma não entrar no corpo
var _pontos := PackedVector3Array()
static var _nuvens := {}
var _anda := 0.0
var _t := 0.0
var _golpe := -1.0
var _joga := -1.0
var _fora := 0.0                  # luneta no olho: some a arma
var _marcos := 0
var _ferrolho_t := -1.0
var _pecas := {}                  # nome → [nó, posição de descanso]
var _luz: OmniLight3D
var _luz_t := 0.0
var _na_mao: Node3D               # pente novo ou abacaxi na mão esquerda
var _ultimo_cart := 0


static func nova(boneco: Node3D, qual: String, camera: Camera3D = null) -> Node3D:
	var a: Node3D = load("res://scripts/arena/arena_arma.gd").new()
	a.t = boneco
	a.cam = camera
	boneco.add_child(a)
	a.troca(qual)
	return a


func _init() -> void:
	top_level = true
	process_priority = -9


func _ready() -> void:
	_luz = OmniLight3D.new()
	_luz.light_color = Color(1, 0.75, 0.35)
	_luz.light_energy = 1.5
	_luz.omni_range = 3.5
	_luz.visible = false
	add_child(_luz)
	if t != null:
		t.na_ultima_hora = func():
			if not olhos:
				_poe()


func _exit_tree() -> void:
	if is_instance_valid(t):
		t.armado = false
		t.na_ultima_hora = Callable()


var pares: Array = []
var _par: Node3D
var _boca_par: Node3D
var _esquerda := false


func define_pares(lista: Array) -> void:
	if pares != lista:
		pares = lista.duplicate()
		_monta_par()


func _monta_par() -> void:
	if is_instance_valid(_par):
		remove_child(_par)
		_par.queue_free()
	_par = null
	_boca_par = null
	_esquerda = false
	if tipo in Dados.DUPLAS and tipo in pares and modelo != null:
		_par = modelo.duplicate() as Node3D
		add_child(_par)
		_boca_par = _par.find_child("Boca", true, false)
		doura()


func troca(qual: String) -> void:
	if qual == tipo or not POSE.has(qual):
		return
	tipo = qual
	if modelo != null:
		remove_child(modelo)
		modelo.queue_free()
	cancela()
	modelo = Pistola.make(qual, true) if qual in ["pistola", "escopeta"] else faz(qual)
	add_child(modelo)
	_pecas.clear()
	_balas.clear()
	if qual == "pistola":
		_carregador = modelo.find_child("Carregador", true, false)
		_carregador.visible = false
		var bala := modelo.find_child("Municao", true, false) as Node3D
		bala.visible = false
		_balas.append(bala)
		for i in range(1, 6):
			var copia := bala.duplicate() as Node3D
			bala.get_parent().add_child(copia)
			_balas.append(copia)
	for n in ["Boca", "Mao", "Mira", "Janela", "Pente", "Ferrolho", "Gatilho", "Canos", "Cart0", "Cart1", "Tambor", "Balancim", "CaoE", "CaoD", "Cao", "Volante", "Carretel", "Tampa", "Par", "Botao"]:
		var no := modelo.find_child(n, true, false) as Node3D
		if no != null:
			_pecas[n] = [no, no.position]
	for n in ["CaoE", "CaoD"]:
		if _pecas.has(n):
			_pecas[n][0].rotation.x = 0.75
	if qual == "frigideira":   # segura em pé, pronta para o golpe
		modelo.rotation.x = PAN
	if not _nuvens.has(qual):
		_nuvens[qual] = preload("res://scripts/toon.gd").pontos_da_arma(modelo)
	_pontos = _nuvens[qual]
	boca_no = _pecas.Boca[0] if _pecas.has("Boca") else modelo
	_monta_par()
	_saque = 0.0
	_coice = 0.0
	_golpe = -1.0
	_ferrolho_t = -1.0
	if t != null:
		t.hold[0] = null


static var _cenas := {}


## Modelo pronto; enquanto não existe, umas caixas com os mesmos nós.
static func faz(qual: String) -> Node3D:
	var nome: String = MODELO.get(qual, qual)
	if not _cenas.has(nome):
		var c := "res://assets/models/%s.glb" % nome
		_cenas[nome] = load(c) if ResourceLoader.exists(c) else null
	if _cenas[nome] != null:
		return (_cenas[nome] as PackedScene).instantiate() as Node3D
	var g := Node3D.new()
	var ferro := Color(0.2, 0.2, 0.23)
	match qual:
		"capsula": _caixa(g, Vector3(0.012, 0.012, 0.03), Vector3.ZERO, Color(0.9, 0.7, 0.25))
		"abacaxi": _caixa(g, Vector3(0.09, 0.12, 0.09), Vector3.ZERO, Color(0.85, 0.65, 0.15))
		"caixa": _caixa(g, Vector3(0.5, 0.3, 0.35), Vector3(0, 0.15, 0), Color(0.35, 0.45, 0.25))
		"frigideira":
			_caixa(g, Vector3(0.03, 0.03, 0.2), Vector3(0, 0, -0.05), Color(0.3, 0.2, 0.12))
			_caixa(g, Vector3(0.24, 0.04, 0.24), Vector3(0, 0, -0.27), ferro)
		_:
			var longo := 0.62 if qual == "olheiro" else 0.42
			_caixa(g, Vector3(0.05, 0.08, longo), Vector3(0, 0.05, -longo / 2 + 0.1), ferro)
			_caixa(g, Vector3(0.04, 0.1, 0.05), Vector3(0, -0.03, 0.01), Color(0.4, 0.25, 0.14))
			for p in [["Boca", Vector3(0, 0.05, -longo + 0.08)], ["Mao", Vector3(0, 0.01, -0.26)], ["Mira", Vector3(0, 0.12, 0)], ["Janela", Vector3(0.03, 0.06, -0.05)], ["Ferrolho", Vector3(-0.03, 0.07, -0.05)]]:
				var n := Node3D.new()
				n.name = p[0]
				n.position = p[1]
				g.add_child(n)
			var pen := Node3D.new()
			pen.name = "Pente"
			pen.position = Vector3(0, 0.01, -0.13)
			g.add_child(pen)
			_caixa(pen, Vector3(0.03, 0.14, 0.05), Vector3(0, -0.07, 0), Color(0.3, 0.3, 0.33))
	return g


static func _caixa(p: Node3D, tam: Vector3, em: Vector3, cor: Color) -> void:
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	b.size = tam
	mi.mesh = b
	var m := StandardMaterial3D.new()
	m.albedo_color = cor
	mi.material_override = m
	mi.position = em
	p.add_child(mi)


func boca() -> Vector3:
	if _esquerda and is_instance_valid(_boca_par):
		return _boca_par.global_position
	return boca_no.global_position if boca_no != null and boca_no.is_inside_tree() else global_position


## Um tiro (ou a frigideirada): coice, clarão, cápsula. "resta" = balas que sobraram (só importa na escopeta).
func dispara(resta := 1) -> void:
	cancela()
	if tipo == "frigideira":
		_golpe = 0.0
		return
	_coice = 1.0
	_luz_t = 0.05
	_esquerda = not _esquerda if _par != null else false
	match tipo:
		"pistola":
			Pistola.fire_anim(_par if _esquerda else modelo)
		"escopeta":
			var k := 1 if resta <= 0 else 0
			for n in ["CaoE", "CaoD"]:
				_pecas[n][0].rotation.x = 0.75
			_pecas[["CaoE", "CaoD"][k]][0].rotation.x = 0.0
			boca_no.position.x = [-0.0215, 0.0215][k]
		"torradeira":
			sem = clampi(2 - resta, 0, 2)
			_alavanca = 0.0   # pula para cima com a mola
		"olheiro":
			_ferrolho_t = 0.0
		"grampeador":
			_tampa_t = 1.0
		"batedeira":
			_giro_v = 52.0
		_:
			_ferrolho_t = 0.0
			_solta_capsula()
			for n in ["Volante", "Carretel"]:   # a costureira costura
				if _pecas.has(n):
					(_pecas[n][0] as Node3D).rotation.z -= 0.9   # no próprio plano, no sentido do relógio para quem segura


const CHANCE_RARA := 0.04        # uma em cada 25


## Sorteia o truque desta recarga (0 = normal). Dura o mesmo tempo: é só graça, sem vantagem.
static func sorteia_rara(qual: String) -> int:
	if randf() >= CHANCE_RARA or qual == "frigideira":
		return 0
	return randi_range(1, 2) if qual == "pistola" else 1


func recarrega(secs: float, truque := 0, carregados := 0, reserva := 6) -> void:
	if rec >= 0.0 or tipo == "frigideira":
		return
	rec = 0.0
	if tipo == "pistola":
		_guardadas = clampi(carregados, 0, 6)
		_novas = clampi(reserva, 0, 6 - _guardadas)
	# Com um tiro restante, o cano direito ainda está carregado.
	_mantem_cartucho = tipo == "escopeta" and carregados == 1
	_ultimo_cartucho = tipo == "escopeta" and carregados == 0 and reserva == 1
	rara = 0 if _par != null or _mantem_cartucho or _ultimo_cartucho or (tipo == "pistola" and _novas < 6) else truque
	rec_dura = secs
	_marcos = 0


var _forjadas: Array = []


## Armas que passaram na forja: ficam douradas.
func forja(quais: Array) -> void:
	_forjadas = quais.duplicate()
	doura()


func doura() -> void:
	if modelo == null:
		return
	var m: StandardMaterial3D = null
	if tipo in _forjadas:
		m = StandardMaterial3D.new()
		m.albedo_color = Color(1, 0.72, 0.2, 0.38)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.metallic = 0.9
		m.roughness = 0.25
		m.emission_enabled = true
		m.emission = Color(1, 0.55, 0.1)
		m.emission_energy_multiplier = 0.35
	for mi: MeshInstance3D in modelo.find_children("*", "MeshInstance3D", true, false):
		mi.material_overlay = m
	if _par != null:
		for mi: MeshInstance3D in _par.find_children("*", "MeshInstance3D", true, false):
			mi.material_overlay = m


func cancela() -> void:
	_para_de_beber()
	rec = -1.0
	rara = 0
	_marcos = 0
	_larga_da_mao()
	for q in _voando:
		if is_instance_valid(q):
			q.queue_free()
	_voando.clear()
	if modelo != null and is_instance_valid(modelo):
		modelo.visible = true
		modelo.position = Vector3.ZERO
		if tipo != "frigideira":
			modelo.rotation = Vector3.ZERO
	for n in ["Pente", "Ferrolho", "Cart0", "Cart1"]:
		if _pecas.has(n) and is_instance_valid(_pecas[n][0]):
			_pecas[n][0].visible = true
			_pecas[n][0].position = _pecas[n][1]
	if _pecas.has("Tambor") and is_instance_valid(_pecas.Tambor[0]):
		_pecas.Tambor[0].position = _pecas.Tambor[1]
		_pecas.Balancim[0].rotation.z = 0.0
		_carregador.visible = false
		for bala in _balas:
			bala.visible = false
	if _pecas.has("Canos") and is_instance_valid(_pecas.Canos[0]):
		_pecas.Canos[0].rotation.x = 0.0
	if tipo in ENTRA_POR:
		_utensilios(0.0)


## A mão esquerda some da arma, volta com o abacaxi e joga.
func joga() -> void:
	cancela()
	_joga = 0.0
	_na_mao = faz("abacaxi")
	add_child(_na_mao)
	_na_mao.top_level = true


# ---------------------------------------------------------------- beber a poção
## Referência: as bebidas dos jogos de zumbi. A garrafa sobe na direita, a esquerda passa e arranca a tampa num tapa, vira de uma vez
## com a cabeça para trás, e o casco voa para o lado. Uns 2,3 s, sem atirar.
const BEBE_DURA := 2.3
var _bebe := -1.0
var _garrafa: Node3D
var _alto_g := 0.28               # altura da garrafa
var gole := 0.0                   # quanto a cabeça está para trás (a câmera usa)


## A garrafinha da poção, com o vidro da cor dela (a tampa é uma peça solta).
static func pocao(cor: Color) -> Node3D:
	var g := faz("pocao")
	for mi: MeshInstance3D in g.find_children("*", "MeshInstance3D", true, false):
		for k in mi.mesh.get_surface_count():
			var m := mi.mesh.surface_get_material(k) as StandardMaterial3D
			var n := str(m.resource_name) if m != null else ""
			if n.begins_with("vidro") or n.begins_with("rotulo"):
				m = m.duplicate()
				m.albedo_color = cor.darkened(0.12) if n.begins_with("vidro") else cor.darkened(0.55)
				mi.set_surface_override_material(k, m)
	return g


func bebe(cor: Color) -> void:
	cancela()
	_garrafa = pocao(cor)
	add_child(_garrafa)
	_garrafa.top_level = true
	_garrafa.visible = false
	var c := AABB()
	for mi: MeshInstance3D in _garrafa.find_children("*", "MeshInstance3D", true, false):
		c = mi.transform * mi.get_aabb() if c.size == Vector3.ZERO else c.merge(mi.transform * mi.get_aabb())
	_alto_g = c.end.y
	_bebe = 0.0
	_marcos = 0


func _para_de_beber() -> void:
	if _bebe >= 0.0 and modelo != null and is_instance_valid(modelo):
		modelo.visible = true
		_saque = 0.0
	_bebe = -1.0
	gole = 0.0
	if _garrafa != null and is_instance_valid(_garrafa):
		_garrafa.queue_free()
	_garrafa = null


## A garrafa agora: [pé da garrafa, rumo do gargalo], no espaço do palco.
func _onde_garrafa() -> Array:
	var u := _bebe
	var labio := Vector3(0.0, -0.085, -0.13)
	if not olhos:   # visto de fora, vai na boca de verdade deste bicho
		labio = _palco().affine_inverse() * (t.mouth.global_position - t.global_basis.orthonormalized().z * 0.012)
	var baixo := [Vector3(0.2, -0.62, -0.36), Vector3(-0.1, 1, 0)]
	var mostra := [Vector3(0.13, -0.27, -0.44), Vector3(-0.32, 1, 0.12)]
	var vira := smoothstep(0.52, 0.66, u)
	var rumo := Vector3(0.1, lerpf(0.55, -0.3, vira), 1.0).normalized()
	var bebendo := [labio - rumo * _alto_g + Vector3(0, sin(u * 62.0) * 0.004 * vira, 0), rumo]
	var lado := [Vector3(0.3, -0.24, -0.42), Vector3(0.5, 1, -0.2)]
	var a := _mist2(baixo, mostra, smoothstep(0.0, 0.16, u))
	a = _mist2(a, bebendo, smoothstep(0.36, 0.52, u))
	return _mist2(a, lado, smoothstep(0.76, 0.86, u))


static func _mist2(a: Array, b: Array, k: float) -> Array:
	return [(a[0] as Vector3).lerp(b[0], k), (a[1] as Vector3).normalized().slerp((b[1] as Vector3).normalized(), k)]


func _bebendo(delta: float) -> void:
	_bebe += delta / BEBE_DURA
	var em := global_position
	modelo.visible = false
	gole = smoothstep(0.5, 0.64, _bebe) * (1.0 - smoothstep(0.74, 0.84, _bebe))
	if _marca(0, 0.03): som("ar", em, -10.0, 1.2)
	if _marca(1, 0.265):   # tapa na tampa
		som("rolha", em, 1.0)
		var g := _onde_garrafa()
		var p := _palco()
		var boca_g: Vector3 = p * (g[0] + g[1] * _alto_g)
		if is_inside_tree() and DisplayServer.get_name() != "headless" and (olhos or not _longe(em, 14.0)):
			for _k in 4:
				Pistola.fumaca(_mundo(), boca_g, 0.02, Color(1, 1, 1, 0.4), Vector3(randf_range(-0.2, 0.2), 0.4, 0), 0.5)
			var tampa := _garrafa.find_child("Tampa", true, false) as Node3D
			tampa.visible = false
			cai(_mundo(), tampa.duplicate(0), Transform3D(p.basis, boca_g), p.basis.x.normalized() * 1.9 + Vector3.UP * 1.6, "cartucho")
	for k in 3:
		if _marca(2 + k, 0.55 + k * 0.075):
			som("gole", em, -3.0, 1.0 + 0.08 * k)
	if _marca(5, 0.875):
		som("ar", em, -3.0, 0.9)
		if _garrafa != null and is_inside_tree():
			var x := _garrafa.global_transform
			remove_child(_garrafa)
			var b := _palco().basis.orthonormalized()
			cai(_mundo(), _garrafa, x, b.x * 2.4 + Vector3.UP * 1.2 - b.z * 0.6, "vidro")
			_garrafa = null
	if _bebe >= 0.9:
		_para_de_beber()


func _maos_bebendo() -> void:
	var p := _palco()
	var pb := p.basis.orthonormalized()
	var e: float = p.basis.get_scale().x
	var g := _onde_garrafa()
	var rumo: Vector3 = (pb * (g[1] as Vector3)).normalized()
	var pe: Vector3 = p * (g[0] as Vector3)
	if _garrafa != null:
		var z := (pb.z - rumo * pb.z.dot(rumo))
		z = z.normalized() if z.length() > 0.2 else (pb.y - rumo * pb.y.dot(rumo)).normalized()
		_garrafa.visible = true
		_garrafa.global_transform = Transform3D(Basis(rumo.cross(z), rumo, z).scaled(Vector3.ONE * e), pe)
	# direita: abraça a barriga da garrafa pelo lado de fora
	var solta := smoothstep(0.86, 0.9, _bebe)
	var fora := (pb.x - rumo * pb.x.dot(rumo)).normalized()
	var meio := pe + rumo * _alto_g * 0.36 * e
	var frente := -rumo.cross(fora) if rumo.cross(fora).dot(pb.z) > 0.0 else rumo.cross(fora)
	if absf(rumo.dot(pb.z)) > 0.7:   # virada na boca: a mão vem por baixo, os dedos sobem pelo outro lado
		frente = (pb.y - rumo * pb.y.dot(rumo)).normalized()
	t.agarra(1, meio + fora * 0.034 * e, frente, -fora, "segura" if solta < 0.5 else "aberta")
	# esquerda: vem do lado, tapa a tampa e sai
	var topo := (pe + rumo * _alto_g * e)
	var longe_ := p * Vector3(-0.42, -0.3, -0.36)
	var passa := p * Vector3(-0.3, 0.03, -0.4)
	var ponto := longe_.lerp(topo + pb.x * -0.03 * e + pb.y * 0.02 * e, smoothstep(0.1, 0.26, _bebe)) if _bebe < 0.265 else (topo + pb.y * 0.02 * e).lerp(passa, smoothstep(0.265, 0.34, _bebe)).lerp(p * Vector3(-0.3, -0.6, -0.3), smoothstep(0.34, 0.5, _bebe))
	t.agarra(0, ponto, pb * Vector3(0.75, 0.35, -0.5), pb * Vector3(0.35, -1, -0.1), "aberta")


func ocupada() -> bool:
	return rec >= 0.0 or _joga >= 0.0 or _bebe >= 0.0


func _larga_da_mao() -> void:
	if _na_mao != null and is_instance_valid(_na_mao):
		_na_mao.queue_free()
	_na_mao = null


func some() -> void:
	visible = false
	if t != null:
		t.armado = false
		t.hold = [null, null]


func passo(delta: float) -> void:
	if t == null or not is_instance_valid(t) or modelo == null:
		return
	if t.mole != null:
		some()
		return
	visible = _fora < 0.5
	t.armado = true
	_t += delta
	var pesa: float = {"pistola": 0.26, "frigideira": 0.2}.get(tipo, 0.36)
	_saque = minf(1.0, _saque + delta / pesa)
	_coice = move_toward(_coice, 0.0, delta * maxf(2.6, 0.7 / float(Dados.ARMAS[tipo].cad)))
	tremida = tremida.lerp(Vector2.ZERO, clampf(delta * 9.0, 0.0, 1.0))
	_luz_t -= delta
	_luz.visible = _luz_t > 0.0
	if _luz.visible:
		_luz.global_position = boca()
	if rec >= 0.0:
		rec += delta / rec_dura
		_recarga()
		if rec >= 1.0:
			sem = 0
			cancela()
	if _bebe >= 0.0:
		_bebendo(delta)
	if _golpe >= 0.0:
		_golpe += delta / 0.42
		if _golpe >= 1.0:
			_golpe = -1.0
	if _joga >= 0.0:
		_joga += delta / 0.55
		if _joga >= 0.45:
			_larga_da_mao()
		if _joga >= 1.0:
			_joga = -1.0
	_anda_ferrolho(delta)
	if tipo == "torradeira":
		_torradas(delta)
	elif tipo in ENTRA_POR:
		_utensilios(delta)
	_poe(delta)


## Correndo ninguém aponta: a arma longa vai atravessada no peito, cano para o lado; a curta, baixa, junto do quadril.
## Ela balança com os passos (um oito deitado), e as mãos vão junto. Devolve [quanto anda, quanto gira].
func _corrida(meus_olhos: bool) -> Array:
	return corrida(tipo in ["pistola", "grampeador", "frigideira"], _anda * 0.5, smoothstep(0.0, 1.0, correndo) * (0.25 if tipo in DA_CASA and not meus_olhos else 1.0), meus_olhos)


static func corrida(curta: bool, fase: float, k: float, meus_olhos: bool) -> Array:
	var ba := Vector3(sin(fase), absf(cos(fase)), 0)
	var p := Vector3()
	var r := Vector3()
	if meus_olhos:
		p = (Vector3(-0.01, -0.03, 0.1) if curta else Vector3(-0.05, -0.05, 0.03)) + Vector3(ba.x * 0.034, -ba.y * 0.04, ba.x * 0.014)
		r = (Vector3(-0.55, 0.3, 0.1) if curta else Vector3(-0.12, 0.92, 0.3)) + Vector3(ba.y * 0.08, ba.x * 0.09, ba.x * 0.07)
	else:
		p = (Vector3(0.05, -0.16, 0.1) if curta else Vector3(-0.02, 0.005, -0.15)) + Vector3(ba.x * 0.014, ba.y * 0.02, 0)
		r = (Vector3(-0.75, 0.1, 0.0) if curta else Vector3(0.32, 0.78, 0.12)) + Vector3(ba.y * 0.07, ba.x * 0.08, ba.x * 0.05)
	return [p * k, r * k]


## Põe a arma no lugar e fecha as mãos nela. Vista de fora, o boneco chama de novo depois de mexer o corpo (toon.na_ultima_hora).
func _poe(delta := 0.0) -> void:
	if modelo == null or not visible and _fora < 0.5 or t.mole != null:
		return
	_puxa = Vector3.ZERO
	var po := _po()
	var sobe := 1.0 - pow(1.0 - _saque, 3.0)
	var forca := clampf(float(Dados.ARMAS[tipo].coice) / 3.0, 0.22, 1.4)
	var coice := (sin(_coice * PI) * 0.35 + _coice * _coice) * forca
	var inclina := _inclina()
	if _par != null:
		inclina = 0.0
		if _esquerda:
			coice = 0.0
	if olhos and cam != null and is_inside_tree():
		var h := cam.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(cam.global_position, cam.global_position - cam.global_basis.z * 0.95, 1))
		encosta = lerpf(encosta, 0.0 if h.is_empty() else 1.0 - clampf((cam.global_position.distance_to(h.position) - 0.3) / 0.6, 0.0, 1.0), clampf(delta * 12.0, 0.0, 1.0))
	_anda += delta * (4.0 + (veloc if olhos else float(t.walk_speed)) * 1.9)
	var x := Transform3D()
	if olhos and cam != null:
		var w := clampf(veloc / 5.0, 0.0, 1.0)
		var p: Vector3 = po.quadril
		p += Vector3(cos(_anda * 0.5) * 0.013, -absf(sin(_anda * 0.5)) * 0.017, 0) * w * (1.0 - correndo)
		p += Vector3(-tremida.x * 0.25, tremida.y * 0.25 + sin(_t * 1.7) * 0.0025 - (1.0 - sobe) * 0.32 - voo * 0.012, _coice * 0.085 * forca)
		p += Vector3(-0.05, 0.05, -0.02) * inclina 
		p += Vector3(-0.035, 0.012, 0.03) * desliza + Vector3(-0.022 * pende, -0.012 * absf(pende), 0)   # o corpo leva a arma junto
		var r := Vector3(coice * 0.36 + 0.015 + inclina * 0.3 - (1.0 - sobe) * 0.6, -tremida.x * 0.8 + 0.08, tremida.x * 0.6 - _coice * 0.09 * forca + inclina * 0.4 + desliza * 0.38 - pende * 0.13)
		if tipo == "pistola" and rec >= 0.0 and rara == 0:
			# Mantém o cabo na linha do antebraço ao encaixar a munição.
			var ejeta := smoothstep(0.14, 0.28, rec) - smoothstep(0.31, 0.48, rec)
			var baixa := smoothstep(0.32, 0.49, rec) - smoothstep(0.72, 0.87, rec)
			r += Vector3(0.43 * ejeta - 0.24 * baixa, 0.16 * inclina, -0.17 * inclina)
			p += Vector3(-0.060, 0.054, 0.005) * inclina
		if tipo == "torradeira":   # boca para cima, tombada para o olho: aparecem as fendas
			p += Vector3(-0.06, -0.1, -0.08) * inclina
			r += Vector3(0.75, 0.0, -0.35) * inclina
		elif tipo == "grampeador":   # de lado, no meio da tela: dá para ver a bandeja aberta e a tira entrando
			p += Vector3(-0.045, -0.03, -0.135) * inclina
			r += Vector3(-0.32, 0.62, -0.19) * inclina
		elif tipo == "batedeira":   # focinho para a esquerda e para cima: os batedores soltam e encaixam à vista
			p += Vector3(-0.03, -0.02, -0.1) * inclina
			r += Vector3(0.05, 0.85, -0.3) * inclina
		if correndo > 0.0:
			var j := _corrida(true)
			p += j[0]
			r += j[1]
		if _golpe >= 0.0:
			var g := sin(PI * minf(1.0, _golpe * 1.35))
			p += Vector3(-0.26 * g, 0.1 * sin(TAU * _golpe), -0.14 * g)
			r += Vector3(0.5 * cos(PI * _golpe) - 0.3, 0.9 * g, 0.9 * g)
		elif mirando > 0.0 and _par == null:   # a alça e a massa ficam no centro exato da tela
			var esc: float = po.esc
			var linha: Vector3 = _pecas.Mira[1] if _pecas.has("Mira") else po.get("mira", Vector3(0, 0.1, 0))
			var solta := Vector3(-tremida.x * 0.04, tremida.y * 0.04 + sin(_t * 1.7) * 0.0006, _coice * 0.045 * forca)
			p = p.lerp(Vector3(-linha.x * esc, -linha.y * esc, -linha.z * esc - float(po.olho)) + solta, mirando)
			r = r.lerp(Vector3(coice * 0.07, 0, 0), mirando)
		if _par != null:
			p.x = lerpf(0.19, 0.135, mirando)
			p.y += 0.054 * mirando
			r.y = 0.06
			if rec >= 0.0:
				var baixa_d := smoothstep(0.0, 0.2, rec) - smoothstep(0.31, 0.51, rec)
				p.y -= baixa_d * 0.38
				r.x -= baixa_d * 0.75
		p += Vector3(0.0, -0.06, 0.24) * encosta * (1.0 - mirando * 0.6)
		x = cam.global_transform.orthonormalized() * Transform3D(Basis.from_euler(r).scaled(Vector3.ONE * float(po.esc)), p)
	else:
		var b := t.global_basis.orthonormalized()
		var d := mira.normalized() if mira.length() > 0.05 else -b.z
		var _bruco := float(t.get("deita")) if t.get("deita") != null else 0.0
		if correndo > 0.0:
			d = d.lerp(-b.z, smoothstep(0.0, 1.0, correndo)).normalized()
		d = Vector3(d.x, clampf(d.y, -0.95, 0.95), d.z).normalized()
		b = Basis.looking_at(d, Vector3.UP.lerp(t.alto_do_peito(), 0.75 * (1.0 - _bruco)).normalized())   # tomba com o peito (de bruços, não)
		var o: Vector3 = t.ombro_mundo(1)
		var e: float = t.body.global_basis.get_scale().x
		var p: Vector3 = po.fora
		if tipo == "fuzil":
			p.x += 0.075 * (1.0 - _bruco) * (1.0 - correndo)
		if tipo == "olheiro":
			p.x += 0.04 * _bruco
		p += Vector3(0.03, 0.15, -0.15) * _bruco   # deitado: na altura do queixo, na frente do rosto
		p.z += _coice * 0.06 * forca
		p.y -= (1.0 - sobe) * 0.2
		p.y += mirando * 0.03
		p += Vector3(0.03, -0.05, -0.07) * maxf(0.0, d.y)   # mirando alto, longe do queixo
		p += Vector3(0.05, -0.05, -0.09) * maxf(0.0, -float(t.get("inclina") if t.get("inclina") != null else 0.0))   # tombado para a esquerda, a arma desce: senão encosta no queixo
		var r := Vector3(coice * 0.25 - (1.0 - sobe) * 0.8 + inclina * 0.25, 0.0, inclina * 0.3)
		if tipo == "pistola" and rec >= 0.0 and rara == 0:
			p += Vector3(-0.12, -0.11, 0.01) * inclina
			r += Vector3(0.52 * (smoothstep(0.12, 0.27, rec) - smoothstep(0.3, 0.49, rec)) - 0.35 * inclina, -0.26 * inclina, -0.44 * inclina)
		if not tipo in ["pistola", "grampeador", "frigideira"]:   # apontando para baixo, "abaixo do ombro" virava "dentro da barriga"
			p += Vector3(0.05, 0.36, 0.0) * maxf(0.0, -d.y) * (1.0 - correndo)
			p += Vector3(0.02, 0.09, -0.02) * float(t.derrapa) + Vector3(0.02, 0.05, -0.02) * maxf(0.0, float(t.inclina))
		if tipo == "grampeador":
			p = p.lerp(Vector3(0.0, -0.045, -0.36), 1.0 - inclina)
		if tipo == "torradeira":
			p += Vector3(0.05, -0.05, 0.0) * maxf(0.0, d.y)
			r.x += 0.55 * inclina
		if correndo > 0.0:
			var j := _corrida(false)
			p += j[0]
			r += j[1]
			if tipo in ["costureira", "olheiro"]:
				r.x -= 0.25 * correndo
				p.y -= 0.12 * correndo
		if _golpe >= 0.0:
			var g := sin(PI * _golpe)
			p += Vector3(-0.2 * g, 0.12 * g, -0.06 * g)
			r += Vector3(0.7 * cos(PI * _golpe), 0.9 * g, 0.7 * g)
		x = Transform3D(b * Basis.from_euler(r).scaled(Vector3.ONE * e * 0.95), o + b * p * e)
		if _bruco > 0.0 and tipo in ["costureira", "escopeta", "fuzil", "olheiro"]:
			# Abre espaço para a coronha antes de calcular o alcance das duas mãos.
			x.origin += t.body.global_basis * (Vector3(0.08, -0.20 if tipo in ["olheiro", "costureira"] else -0.16, -0.13) * _bruco)
		if delta == 0.0 and rara == 0 and _bebe < 0.0:   # segunda passada: o corpo já está no lugar
			_sai = t.acha_lugar(x, modelo.transform, _pontos, _sai, _maos, rec < 0.0)
		x.origin += t.body.global_basis * _sai
	if rara > 0 and rec >= 0.0:
		x = _palco_arma(x)
	global_transform = x
	if tipo == "pistola" and rara == 0:
		modelo.rotation.x = (1.0 - sobe) * TAU if olhos else 0.0
		if _pecas.has("Cao") and _coice <= 0.0:
			_pecas.Cao[0].rotation.x = 0.9 * mirando
	_maos(x)
	if not olhos:   # braço curto: a arma vem para mais perto do corpo, em vez de a mão ficar no ar
		for k in 3:
			var f: Vector3 = t.falta_braco(1) + t.falta_braco(0) if rec < 0.0 or rara > 0 or _bebe >= 0.0 else t.falta_braco(1)
			if f.length() < 0.002:
				break
			x.origin += f
			_puxa += f
			global_transform = x
			_maos(x)


func _po() -> Dictionary:
	return POSE[tipo] if ajuste.is_empty() else (POSE[tipo] as Dictionary).merged(ajuste, true)


func luneta(sim: bool) -> void:
	_fora = 1.0 if sim else 0.0


func _inclina() -> float:
	if rec < 0.0:
		return 0.0
	return smoothstep(0.0, 0.14, rec) * (1.0 - smoothstep(0.86, 1.0, rec))


## Onde fica cada mão. A esquerda passeia: telha → pente → bolso → pente → ferrolho → telha.
func _maos(x: Transform3D) -> void:
	var b := x.basis.orthonormalized()
	var e := x.basis.get_scale().x
	var po := _po()
	if _bebe >= 0.0:
		_maos_bebendo()
		return
	if tipo == "frigideira":
		t.agarra(1, x * modelo.transform * (po.cabo as Vector3), b * Vector3(0, -cos(PAN), -sin(PAN)), b * Vector3(-1, 0, 0), po.dedos, true)
	else:
		t.agarra_gatilho(1, x * (po.gat as Vector3), b * Vector3(0, float(po.get("cai", -0.65)), -1), b * Vector3(-1, 0, 0), float(po.lado) * e, po.get("dedos", CABO), 0.0 if _esquerda else _coice * 0.25, true)
	if _joga >= 0.0:
		_mao_joga(x, b)
		return
	if rara > 0 and rec >= 0.0:
		_maos_raras(x, b)
		return
	if _par != null:
		var eixo: Basis = cam.global_basis.orthonormalized() if olhos else t.global_basis.orthonormalized()
		var centro: Vector3 = cam.global_position if olhos else (t.ombro_mundo(0) + t.ombro_mundo(1)) * 0.5
		var local := eixo.inverse() * (x.origin - centro)
		local.x = -maxf(0.13 * e, local.x)
		var rot := (eixo.inverse() * b).get_euler()
		rot.y = -rot.y
		rot.z = -rot.z
		if rec >= 0.0:
			var baixa_e := smoothstep(0.48, 0.68, rec) - smoothstep(0.8, 1.0, rec)
			var baixa_d := smoothstep(0.0, 0.2, rec) - smoothstep(0.31, 0.51, rec)
			local.y += (0.38 * (baixa_d - baixa_e) if olhos else -0.14 * baixa_e)
			rot.x += (0.75 * (baixa_d - baixa_e) if olhos else -0.6 * baixa_e)
		elif _esquerda:
			rot.x += _coice * 0.23
		var be := eixo * Basis.from_euler(rot)
		var xe := Transform3D(be.scaled(Vector3.ONE * e), centro + eixo * local)
		_par.transform = x.affine_inverse() * xe
		t.agarra_gatilho(0, xe * (po.gat as Vector3), be * Vector3(0, float(po.get("cai", -0.65)), -1), be.x, float(po.lado) * e, po.get("dedos", CABO), _coice * 0.25 if _esquerda else 0.0, tipo in ["pistola", "grampeador"])
		return
	if rec < 0.0 and tipo in ["pistola", "grampeador", "frigideira"]:
		t.hold[0] = null
		return
	var telha := _telha(x, b)
	if rec < 0.0:
		t.agarra(0, telha[0], telha[1], telha[2], po.get("telha", "telha"), true)
		return
	var bolso := [x * Vector3(-0.12, -0.36, 0.06), b * Vector3(0, -0.4, -1), b * Vector3(1, 0, 0)]
	var pente := _pega_pente(x, b)
	var rota: Array = [[0.0, telha], [0.14, pente], [0.3, pente], [0.46, bolso], [0.68, pente], [0.76, pente]]
	if tipo == "torradeira":
		var mt := x * modelo.transform
		var cima := [mt * Vector3(-0.05, 0.118, -0.33), b * Vector3(0.25, -0.1, 1), b * Vector3(1, 0, -0.25)]
		var ala: Vector3 = _pecas.Ferrolho[0].position + Vector3(-0.045, 0.0, -0.02)
		var empurra := [mt * ala, b * Vector3(1, -0.1, 0.3), b * Vector3(-0.2, 0, 1)]
		rota = [[0.0, telha], [0.08, telha], [0.34, bolso], [0.46, bolso], [0.64, cima], [0.7, cima], [0.78, empurra], [0.85, empurra], [0.96, telha], [1.0, telha]]
	elif tipo == "pistola":
		var frente: Basis = cam.global_basis.orthonormalized() if olhos else t.global_basis.orthonormalized()
		var palma := (frente.x + frente.y * 0.28).normalized()
		var aponta := (-frente.z + frente.x * 0.38).normalized()
		bolso = [x.origin + frente * Vector3(-0.28, -0.22, 0.06), aponta, palma]
		var abre := [x * Vector3(-0.105, 0.005, 0.0), aponta, palma]
		var pega := [x * (_carregador.position + Vector3(-0.038, -0.016, 0.035)), aponta, palma]
		pente = [x * Vector3(-0.058, 0.01, 0.0), aponta, palma]
		rota = [[0.0, bolso], [0.14, abre], [0.21, abre], [0.34, bolso], [0.45, pega], [0.77, pega], [0.82, abre], [0.88, pente], [1.0, bolso]]
	elif tipo == "escopeta":
		rota = [[0.0, telha], [0.22, telha], [0.4, bolso], [0.6, pente], [0.72, pente], [0.84, telha], [1.0, telha]]
	else:
		rota += [[0.92, telha], [1.0, telha]]
		if tipo in ENTRA_POR:
			var longe_: Vector3 = b * (ENTRA_POR[tipo] as Vector3) * e
			var antes := [(pente[0] as Vector3) + longe_, pente[1], pente[2]]
			var fecha := [x * modelo.transform * Vector3(-0.03, 0.17, -0.2), b * Vector3(0.5, 0, -1), b * Vector3(0.25, -1, 0)] if tipo == "grampeador" else pente
			rota = [[0.0, telha], [0.16, antes if tipo == "grampeador" else pente], [0.2, pente], [0.3, antes], [0.46, bolso], [0.6, antes], [0.68, pente], [0.72, pente], [0.8, fecha], [0.85, fecha], [0.93, telha], [1.0, telha]]
	if tipo == "grampeador":
		var antes := [(pente[0] as Vector3) + b * ENTRA_POR.grampeador * e, pente[1], pente[2]]
		var tampa: Node3D = _pecas.Tampa[0]
		var contato := [x * (tampa.transform * Vector3(-0.032, 0.04, -0.19)), b * Vector3(0.35, -0.12, -1), b * Vector3(0.4, -1, 0)]
		var livre := [x * Vector3(-0.24, -0.19, 0.08), -b.z, b.x]
		rota = [[0.0, livre], [0.16, antes], [0.2, pente], [0.3, antes], [0.46, livre], [0.6, antes], [0.68, pente], [0.71, pente], [0.79, contato], [0.85, contato], [1.0, livre]]
	for k in range(1, rota.size()):
		if rec <= float(rota[k][0]) or k == rota.size() - 1:
			var f := smoothstep(float(rota[k - 1][0]), float(rota[k][0]), rec)
			var de: Array = rota[k - 1][1]
			var ate: Array = rota[k][1]
			var pt := (de[0] as Vector3).lerp(ate[0], f)
			t.agarra(0, pt, (de[1] as Vector3).lerp(ate[1], f), (de[2] as Vector3).lerp(ate[2], f), po.get("telha", "telha") if tipo != "pistola" and ((k == 1 and f < 0.5) or (k == rota.size() - 2 and f > 0.5) or k == rota.size() - 1) else po.get("pega", "segura"))
			break
	if _na_mao != null and is_instance_valid(_na_mao):   # o pente novo vem na mão e entra no lugar
		var enc := x * modelo.transform * Transform3D((_pecas.Pente[0] as Node3D).basis if _pecas.has("Pente") else Basis.IDENTITY, _pecas.Pente[1] if _pecas.has("Pente") else Vector3.ZERO)
		var na := Transform3D(enc.basis, enc.origin + (t.centro_mao(0) - (pente[0] as Vector3)))
		_na_mao.global_transform = na


func _telha(x: Transform3D, b: Basis) -> Array:
	if tipo == "escopeta":
		var c: Transform3D = x * modelo.transform * (_pecas.Canos[0] as Node3D).transform
		var cb := c.basis.orthonormalized()
		return [c * Vector3(-0.004, -0.003, -0.075), cb * Vector3(1, 0.05, -0.35), cb * Vector3(0, 1, 0)]
	var m: Vector3 = _pecas.Mao[1] if _pecas.has("Mao") else Vector3(0, 0, -0.25)
	return [x * modelo.transform * (m + (_po().get("dmao", Vector3.ZERO) as Vector3)), b * Vector3(1, 0.05, -0.35), b * Vector3(0, 1, 0)]


func _pega_pente(x: Transform3D, b: Basis) -> Array:
	var p := Vector3(-0.034, 0.026, -0.002)   # tambor do revólver
	if tipo == "escopeta":
		var c: Transform3D = x * modelo.transform * (_pecas.Canos[0] as Node3D).transform
		return [c * Vector3(-0.03, 0.06, 0.09), b * Vector3(0.1, 0.1, -1), b * Vector3(1, -0.4, 0)]
	if _pecas.has("Pente"):
		var no: Node3D = _pecas.Pente[0]
		var cx := _tamanho(no)
		p = (_pecas.Pente[1] as Vector3) + no.basis * (Vector3(cx.position.x, cx.position.y + cx.size.y * 0.32, cx.get_center().z))
	return [x * modelo.transform * (p + (_po().get("dpente", Vector3.ZERO) as Vector3)), b * Vector3(0, 0.12, -1), b * Vector3(1, 0, 0)]


static func _tamanho(no: Node3D) -> AABB:
	if no is MeshInstance3D:
		return (no as MeshInstance3D).get_aabb()
	for c in no.get_children():
		if c is MeshInstance3D:
			return (c as MeshInstance3D).transform * (c as MeshInstance3D).get_aabb()
	return AABB(Vector3(-0.015, -0.14, -0.025), Vector3(0.03, 0.14, 0.05))


## Joga por cima do ombro, com a esquerda.
func _mao_joga(x: Transform3D, b: Basis) -> void:
	var base := cam.global_transform.orthonormalized() if olhos and cam != null else Transform3D(b, t.head.global_position)
	var u := _joga
	var de := Vector3(-0.2, -0.36, -0.2)
	var arma_ := Vector3(-0.26, 0.02, -0.26)
	var ate := Vector3(-0.08, -0.05, -0.56)
	var p := de.lerp(arma_, smoothstep(0.0, 0.3, u)).lerp(ate, smoothstep(0.32, 0.5, u)).lerp(de, smoothstep(0.55, 1.0, u))
	var em := base * p
	t.agarra(0, em, base.basis * Vector3(0, 1, -0.4), base.basis * Vector3(0, 0.1, -1), ajuste.get("pab", ABACAXI.pab))
	if _na_mao != null and is_instance_valid(_na_mao):
		_na_mao.global_transform = Transform3D(base.basis, em + base.basis * (ajuste.get("dab", ABACAXI.dab) as Vector3))


# ---------------------------------------------------------------- recargas raras
## Inspiradas nas recargas secretas dos jogos de tiro, com truques nossos: mágica (o revólver some e volta carregado), malabares
## (o tambor gira na palma e as balas caem dentro), pente que vem voando e cartuchos que caem do céu na escopeta.

var _puxa := Vector3.ZERO         # visto de fora: o palco vem para onde os braços alcançam
var _voando: Array = []           # balas, cartuchos ou pente no ar


## O "palco": na frente dos olhos (ou do rosto, para quem vê de fora). x para a direita, y para cima, z negativo para a frente.
func _palco() -> Transform3D:
	if olhos and cam != null:
		return cam.global_transform.orthonormalized()
	var b := t.global_basis.orthonormalized()
	var e: float = t.body.global_basis.get_scale().x
	return Transform3D(b.scaled(Vector3.ONE * e * 0.8), t.head.global_position + b * Vector3(0, -0.13, -0.02) * e + _puxa)


func _entra(a: float, z: float) -> float:   # 0 → 1 → 0 dentro da recarga
	return smoothstep(0.0, a, rec) * (1.0 - smoothstep(z, 1.0, rec))


func _palco_arma(x: Transform3D) -> Transform3D:
	var p := _palco()
	var alvo := Vector3(0.0, -0.13, -0.46)
	var giro := Vector3.ZERO
	if tipo == "pistola" and rara == 1:
		alvo = Vector3(0.02, -0.12, -0.42)
		giro = Vector3(0.25, 0.5, 0.0)
		if rec > 0.62:
			var u := smoothstep(0.66, 0.88, rec)
			alvo = Vector3(0.05, -0.09 + sin(u * PI) * 0.04, -0.42)
			giro = Vector3(-u * TAU * 2.0, 0.35 * (1.0 - u), 0.0)
	elif tipo == "pistola":
		alvo = Vector3(0.11, -0.1 + sin(rec * 19.0) * 0.006, -0.44)
		giro = Vector3(smoothstep(0.12, 0.86, rec) * TAU * 3.0, 1.15 * _entra(0.2, 0.84), 0.0)
	elif tipo == "torradeira":
		alvo = Vector3(0.1, -0.33, -0.42)
		giro = Vector3(1.05, 0.1, -0.1)
		if not olhos:   # longe do focinho
			alvo.y -= 0.1
			giro.x = 0.7
	elif tipo == "escopeta":
		alvo = Vector3(0.09, -0.2, -0.4)
		giro = Vector3(0.62, 0.12, 0.1)
	else:
		alvo = Vector3(0.12, -0.17, -0.36)
		giro = Vector3(0.42, 0.18, -0.3)
	var k := _entra(0.16, 0.84)
	var e := x.basis.get_scale().x
	var q := (p.basis.orthonormalized() * Basis.from_euler(giro)).orthonormalized()
	var b := q if k > 0.999 or tipo == "pistola" and k > 0.5 else x.basis.orthonormalized().slerp(q, k)
	return Transform3D(b.scaled(Vector3.ONE * e), x.origin.lerp(p * alvo, k))


func _peca_no_ar(k: int, molde: Node3D) -> Node3D:
	while _voando.size() <= k:
		_voando.append(null)
	if _voando[k] == null or not is_instance_valid(_voando[k]):
		var n := (molde.duplicate() if molde.is_inside_tree() else molde) as Node3D
		n.visible = true
		add_child(n)
		n.top_level = true
		_voando[k] = n
	return _voando[k]


func _guarda_no_ar(k: int) -> void:
	if k < _voando.size() and is_instance_valid(_voando[k]):
		_voando[k].queue_free()
		_voando[k] = null


const PETELECOS := [0.3, 0.45, 0.6]


func _recarga_rara(em: Vector3) -> void:
	var p := _palco()
	if tipo == "pistola" and rara == 1:
		modelo.visible = rec < 0.2 or rec > 0.62
		if _marca(0, 0.18):
			som("bate_metal", em, -14.0, 1.5)
			som("ar", em, -2.0, 1.3)
			_plim(p * Vector3(0.0, -0.1, -0.42))
		if _marca(1, 0.62):
			som("tambor", em, -3.0)
			_plim(p * Vector3(0.03, -0.09, -0.42))
		if _marca(2, 0.7): som("ar", em, -4.0, 1.5)
		if _marca(3, 0.86): som("fecha_arma", em, -5.0, 1.4)
		return
	if tipo == "pistola":
		if _marca(0, 0.14): som("tambor", em, -3.0)
		if _marca(1, 0.18):
			for _k in 6:
				_solta_capsula(true)
		for k in 3:
			var u := (rec - float(PETELECOS[k])) / 0.13
			if u > 0.0 and u < 1.0:
				var bala := _peca_no_ar(k, faz("capsula") if _voando.size() <= k or _voando[k] == null else _voando[k])
				var a := Vector3(-0.13, -0.09, -0.43).lerp(Vector3(0.1, -0.07, -0.44), u) + Vector3.UP * sin(u * PI) * 0.17
				bala.global_transform = Transform3D(p.basis.orthonormalized() * Basis.from_euler(Vector3(u * 11.0, 0.4, u * 5.0)).scaled(Vector3.ONE * 1.25), p * a)
			elif u >= 1.0:
				_guarda_no_ar(k)
			if _marcos == 2 + k and u >= 1.0:
				_marcos += 1
				som("clique", em, -3.0, 1.0 + 0.12 * k)
		if _marca(5, 0.84): som("fecha_arma", em, -4.0, 1.4)
		return
	if tipo == "escopeta" or _pecas.has("Cart0"):
		if _pecas.has("Canos"):
			_pecas.Canos[0].rotation.x = -0.75 * smoothstep(0.1, 0.2, rec) * (1.0 - smoothstep(0.78, 0.84, rec))
		if _marca(0, 0.12): som("abre_arma", em, -3.0)
		if _marca(1, 0.22):
			for k in 2:
				_pecas["Cart%d" % k][0].visible = false
				_cai(_pecas["Cart%d" % k][0], (_pecas["Cart%d" % k][0] as Node3D).global_transform, "cartucho")
		if _marca(2, 0.34): som("ar", em, -5.0, 1.2)
		for k in 2:
			var c: Node3D = _pecas["Cart%d" % k][0]
			var u := (rec - 0.34 - k * 0.07) / 0.32
			if u > 0.0 and u < 1.0:   # sobe junto, gira no alto e cai de pé, bem dentro do cano
				var n := _peca_no_ar(k, c)
				var fim: Transform3D = (c.get_parent() as Node3D).global_transform * Transform3D(Basis.IDENTITY, _pecas["Cart%d" % k][1])
				var de := p * Vector3(-0.16 + k * 0.03, -0.12, -0.42)
				var pos := de.lerp(fim.origin, smoothstep(0.0, 0.85, u)) + p.basis.y.normalized() * sin(PI * minf(1.0, u * 1.02)) * (0.24 if olhos else 0.12)
				n.global_transform = Transform3D((fim.basis.orthonormalized() * Basis.from_euler(Vector3((1.0 - u) * TAU * 2.0, 0, 0))).scaled(fim.basis.get_scale()), pos)
			elif u >= 1.0:
				_guarda_no_ar(k)
				c.visible = true
			if _marcos == 3 + k and u >= 1.0:
				_marcos += 1
				som("clique", em, -2.0, 1.0 + 0.15 * k)
		if _marca(5, 0.82):
			som("fecha_arma", em)
			for n in ["CaoE", "CaoD"]:
				if _pecas.has(n):
					_pecas[n][0].rotation.x = 0.75
		return
	# pente que vem voando quando a mão chama
	var no: Node3D = _pecas.Pente[0]
	var sons: Array = SONS_REC.get(tipo, ["pente_sai", "pente_entra", "ferrolho"])
	if _marca(0, 0.05 if tipo == "grampeador" else 0.18): som(sons[0], em, -3.0)
	if _marca(1, 0.22):
		_cai(no, no.global_transform, "lata")
		no.visible = false
	var no_ar := smoothstep(0.24, 0.4, rec)
	var vai := smoothstep(0.62, 0.72, rec)
	if rec > 0.24 and rec < 0.72:
		var n := _peca_no_ar(0, _voando[0] if not _voando.is_empty() and _voando[0] != null and is_instance_valid(_voando[0]) else _pente_solto())
		var fim: Transform3D = modelo.global_transform * Transform3D(no.basis, _pecas.Pente[1])
		var par := p * Vector3(-0.09, lerpf(-0.5, -0.05, no_ar) + sin(_t * 5.0) * 0.012, -0.46)
		var gira := p.basis.orthonormalized() * Basis.from_euler(Vector3(sin(_t * 3.1) * 0.2, _t * 2.6 * (1.0 - vai), sin(_t * 2.3) * 0.25))
		n.global_transform = Transform3D(gira.slerp(fim.basis.orthonormalized(), vai).scaled(fim.basis.get_scale()), par.lerp(fim.origin, vai * vai))
	if _marca(2, 0.3): som("ar", em, -9.0, 0.7)
	if _marca(3, 0.62): som("ar", em, -3.0, 1.4)
	if _marca(4, 0.72):
		_guarda_no_ar(0)
		no.visible = true
		som(sons[1], em, 0.0)
		_coice = 0.5
	if _pecas.has("Ferrolho"):
		(_pecas.Ferrolho[0] as Node3D).position = (_pecas.Ferrolho[1] as Vector3) + Vector3(0, 0, 0.045 * smoothstep(0.02, 0.08, rec) * (1.0 - smoothstep(0.86, 0.88, rec)))
	if _marca(5, 0.86): som(sons[2], em, -4.0)


## Estrelinhas de mágica.
func _plim(em: Vector3) -> void:
	if is_inside_tree() and DisplayServer.get_name() != "headless" and (olhos or not _longe(em, 14.0)):
		for k in 7:
			Pistola.fumaca(_mundo(), em + Vector3(randf_range(-0.05, 0.05), randf_range(-0.05, 0.05), randf_range(-0.05, 0.05)), 0.02, Color(0.95, 0.92, 1.0, 0.5) if k % 2 == 0 else Color(1.0, 0.85, 0.35, 0.8), Vector3(randf_range(-0.3, 0.3), randf_range(0.0, 0.4), randf_range(-0.3, 0.3)), 0.5)


func _maos_raras(x: Transform3D, b: Basis) -> void:
	var p := _palco()
	var pb := p.basis.orthonormalized()
	var po := _po()
	var telha := _telha(x, b) if tipo != "pistola" else [p * Vector3(-0.2, -0.42, -0.3), pb * Vector3(0, 0.6, -1), pb * Vector3(1, 0, 0)]
	var de: Array = telha                    # onde a esquerda está
	var pose: Variant = "aberta"
	if tipo == "pistola" and rara == 1:
		var junta := [p * Vector3(-0.012, -0.11, -0.42), pb * Vector3(0.25, 0.8, -0.35), pb * Vector3(1, 0, 0)]
		var mostra := smoothstep(0.2, 0.28, rec) * (1.0 - smoothstep(0.55, 0.62, rec))
		var vira := smoothstep(0.38, 0.45, rec)   # mostra as costas e depois a palma: nada aqui, nada ali
		for i in 2:
			if i == 1 and modelo.visible:
				continue
			var s := -1.0 if i == 0 else 1.0
			var onde := (p * Vector3(0.02 * s, -0.11, -0.42)).lerp(p * Vector3(0.15 * s, -0.05 + sin(_t * 9.0 + i) * 0.004, -0.44), mostra)
			var palma := pb * Vector3(-s, 0, 0).slerp(Vector3(0, 0, lerpf(-1.0, 1.0, vira)).normalized() if absf(vira - 0.5) > 0.02 else Vector3(-s, 0, 0), mostra)
			t.agarra(i, onde, pb * Vector3(0.12 * s, 1, -0.12), palma, "aberta")
		if modelo.visible:
			var k := smoothstep(0.02, 0.15, rec) if rec < 0.4 else 1.0 - smoothstep(0.66, 0.8, rec)
			t.agarra(0, (telha[0] as Vector3).lerp(junta[0], k), junta[1], junta[2], "aberta")
		return
	if tipo == "pistola":   # revólver solto, girando na palma direita; a esquerda dá os petelecos
		var solto := _entra(0.16, 0.86)
		if solto > 0.5:
			t.agarra(1, p * Vector3(0.13, -0.19, -0.43), pb * Vector3(-0.5, 0.25, -1), pb * Vector3(-0.15, 1, 0.1), "aberta")
		var tranco := 0.0
		for q in PETELECOS:
			tranco = maxf(tranco, 1.0 - absf(rec - float(q)) / 0.03)
		var on := (telha[0] as Vector3).lerp(p * Vector3(-0.15, -0.15 + 0.03 * maxf(0.0, tranco), -0.42), _entra(0.2, 0.8))
		t.agarra(0, on, pb * Vector3(0.75, 0.1, -0.6), pb * Vector3(0.3, 0.2, 1), "joinha" if tranco > 0.0 else "punho")
		return
	if _pecas.has("Cart0"):
		var arremessa := smoothstep(0.26, 0.36, rec)
		var baixo := [p * Vector3(-0.14, -0.4, -0.36), pb * Vector3(0.2, 0.3, -1), pb * Vector3(0, 1, 0)]
		var alto := [p * Vector3(-0.17, -0.13, -0.42), pb * Vector3(0.2, 0.3, -1), pb * Vector3(0.1, 1, 0.1)]
		var ida := smoothstep(0.02, 0.18, rec)
		var volta := smoothstep(0.66, 0.8, rec)
		var a := _mistura(_mistura(_mistura(telha, baixo, ida), alto, arremessa), telha, volta)
		t.agarra(0, a[0], a[1], a[2], po.get("telha", "telha") if ida < 0.4 or volta > 0.6 else "aberta")
		return
	var chama := [p * Vector3(-0.24, -0.1 + sin(_t * 5.0) * 0.006, -0.44), pb * Vector3(0.25, 1, -0.3), pb * Vector3(1, -0.1, -0.2)]
	var ida := smoothstep(0.14, 0.3, rec)
	var puxa := smoothstep(0.6, 0.68, rec)
	var fora := [p * Vector3(-0.15, -0.2, -0.4), pb * Vector3(0.7, 0.5, -0.6), pb * Vector3(0.6, -0.6, 0)]
	var volta := smoothstep(0.76, 0.92, rec)
	var a := _mistura(_mistura(_mistura(telha, chama, ida), fora, puxa), telha, volta)
	t.agarra(0, a[0], a[1], a[2], po.get("telha", "telha") if ida < 0.4 or volta > 0.6 else "punho" if puxa > 0.6 else "aberta")


static func _mistura(a: Array, b: Array, k: float) -> Array:
	return [(a[0] as Vector3).lerp(b[0], k), (a[1] as Vector3).normalized().lerp((b[1] as Vector3).normalized(), k), (a[2] as Vector3).normalized().lerp((b[2] as Vector3).normalized(), k)]


# ---------------------------------------------------------------- recarga e peças

## As torradas nas fendas e a alavanca: abaixada enquanto tem pão, em cima quando acabou.
func _torradas(delta: float) -> void:
	if not _pecas.has("Ferrolho") or not _pecas.has("Cart1"):
		return
	var alvo := 0.0 if sem >= 2 else 1.0
	if rec >= 0.0:
		alvo = 0.0 if rec < 0.78 else smoothstep(0.78, 0.84, rec)
	_alavanca = move_toward(_alavanca, alvo, delta * 7.0)
	(_pecas.Ferrolho[0] as Node3D).position = (_pecas.Ferrolho[1] as Vector3) + Vector3(0, 0, 0.075 * _alavanca)
	if rara > 0:
		return
	for k in 2:
		var c: Node3D = _pecas["Cart%d" % k][0]
		c.position = (_pecas["Cart%d" % k][1] as Vector3) - Vector3(0, 0, 0.022 * (1.0 - _alavanca))
		c.visible = k >= sem
		if rec > 0.48 and k < sem:   # vêm na mão e caem na fenda
			c.visible = true
			if rec < 0.68:
				var de: Vector3 = t.centro_mao(0) - _em_cima_das_fendas()
				c.global_position = modelo.global_transform * ((_pecas["Cart%d" % k][1] as Vector3) - Vector3(0, 0, 0.1)) + de
			else:
				var u := smoothstep(0.68, 0.73, rec)
				c.position = (_pecas["Cart%d" % k][1] as Vector3) - Vector3(0, 0, lerpf(0.1, 0.022 * (1.0 - _alavanca), u * u))


var _tampa_t := 0.0               # grampeador: 1 = acabou de bater
var _giro := 0.0                  # batedeira: quanto os batedores já giraram e a que velocidade
var _giro_v := 0.0


## Grampeador: a tampa bate a cada tiro e abre inteira na recarga. Batedeira: os dois batedores giram um contra o outro e demoram a parar.
func _utensilios(delta: float) -> void:
	if tipo == "grampeador":
		if not _pecas.has("Tampa") or not is_instance_valid(_pecas.Tampa[0]):
			return
		_tampa_t = maxf(0.0, _tampa_t - delta * 11.0)
		var abre := 0.0
		if rec >= 0.0 and _par == null:
			abre = smoothstep(0.03, 0.13, rec) * (1.0 - pow(clampf((rec - 0.79) / 0.06, 0.0, 1.0), 2.0))
			abre += 0.05 * sin(clampf((rec - 0.13) / 0.08, 0.0, 1.0) * PI)   # passa do ponto e volta
		(_pecas.Tampa[0] as Node3D).rotation.x = 0.89 * abre - 0.055 * _tampa_t
		return
	if not _pecas.has("Pente") or not _pecas.has("Par") or not is_instance_valid(_pecas.Pente[0]):
		return
	if rec >= 0.0:
		_giro_v = 0.0
	_giro += _giro_v * delta
	_giro_v = move_toward(_giro_v, 0.0, delta * 60.0)
	var a: Node3D = _pecas.Pente[0]
	var b: Node3D = _pecas.Par[0]
	a.rotation.z = _giro
	b.rotation.z = -_giro
	b.visible = a.visible
	b.position = (_pecas.Par[1] as Vector3) + a.position - (_pecas.Pente[1] as Vector3)
	if _pecas.has("Botao"):
		(_pecas.Botao[0] as Node3D).position = (_pecas.Botao[1] as Vector3) - Vector3(0, 0.007 * _entra(0.14, 0.3) if rec >= 0.0 and rec < 0.3 else 0.0, 0)


## Cópia do pente para cair ou vir na mão (na batedeira são dois batedores).
func _pente_solto() -> Node3D:
	var a: Node3D = _pecas.Pente[0]
	var n := a.duplicate(0) as Node3D
	n.visible = true
	if _pecas.has("Par"):
		var b: Node3D = _pecas.Par[0]
		var c := b.duplicate(0) as Node3D
		c.visible = true
		c.transform = a.transform.affine_inverse() * b.transform
		n.add_child(c)
	return n


func _em_cima_das_fendas() -> Vector3:   # as fendas olham para a frente da arma
	return modelo.global_transform * Vector3(-0.05, 0.118, -0.33)


var _balas: Array[Node3D] = []
var _carregador: Node3D
var _guardadas := 0
var _novas := 6


func _recarga_revolver(em: Vector3) -> void:
	var tambor: Node3D = _pecas.Tambor[0]
	var abre := smoothstep(0.08, 0.19, rec) - smoothstep(0.79, 0.88, rec)
	var pivo: Node3D = _pecas.Balancim[0]
	pivo.rotation.z = 1.72 * abre
	tambor.position = pivo.position + pivo.basis * ((_pecas.Tambor[1] as Vector3) - pivo.position)
	var sede := tambor.position + Vector3(0, 0, 0.0285)
	var fora := Vector3(-0.12, -0.17, 0.08)
	var alinha := smoothstep(0.42, 0.59, rec) - smoothstep(0.75, 0.81, rec)
	var entra := smoothstep(0.59, 0.66, rec) - smoothstep(0.69, 0.75, rec)
	_carregador.position = sede + Vector3(0, 0, 0.003) + fora.lerp(Vector3(0, 0, 0.068), alinha) * (1.0 - entra)
	_carregador.visible = rec >= 0.42 and rec < 0.81
	var ejeta := smoothstep(0.22, 0.29, rec)
	var solta := _marca(0, 0.16)
	if solta: som("abre_arma", em, -5.0, 1.25)
	var cai_agora := _marca(1, 0.29)
	if cai_agora: som("tambor", em, -5.0, 1.15)
	for i in 6:
		var bala := _balas[i]
		var a := tambor.rotation.z + TAU * i / 6.0
		var furo := Vector3(cos(a), sin(a), 0) * 0.0225
		bala.position = sede + furo
		bala.visible = abre > 0.0
		if i < _guardadas:
			continue
		if rec < 0.29 or cai_agora:
			bala.position.z += 0.036 * ejeta
			if cai_agora:
				_cai(bala, bala.global_transform, "cartucho")
		bala.visible = abre > 0.0 and (rec < 0.29 or (rec >= 0.42 and i < _guardadas + _novas))
		if rec >= 0.42 and rec < 0.66:
			bala.position = _carregador.position + furo - Vector3(0, 0, 0.003)
	if _marca(2, 0.66): som("tambor", em, -2.0, 0.9)
	if _marca(3, 0.88): som("fecha_arma", em, -4.0, 1.25)


func _recarga() -> void:
	var em := global_position
	if _par != null:
		if _marca(0, 0.18): som("abre_arma", em, -4.0)
		if _marca(1, 0.32): som("fecha_arma", em, -4.0)
		if _marca(2, 0.66): som("abre_arma", em, -4.0)
		if _marca(3, 0.82): som("fecha_arma", em, -4.0)
		return
	if rara > 0:
		_recarga_rara(em)
		return
	if tipo == "torradeira":
		if _marca(0, 0.1): som("alavanca_torradeira", em, -8.0, 1.3)
		if _marca(1, 0.2) and is_inside_tree() and DisplayServer.get_name() != "headless":   # migalhas
			faiscas(_mundo(), modelo.global_transform * Vector3(0, 0.118, -0.24), -global_basis.z.normalized(), 6, Color(0.62, 0.36, 0.14))
		if _marca(2, 0.71): som("torrada", em, -8.0, 1.2)
		if _marca(3, 0.82): som("alavanca_torradeira", em, 0.0)
		return
	if tipo == "escopeta":
		var a := smoothstep(0.1, 0.24, rec) * (1.0 - smoothstep(0.82, 0.9, rec))
		_pecas.Canos[0].rotation.x = -0.62 * a
		if _marca(0, 0.1): som("abre_arma", em, -3.0)
		if _marca(1, 0.26):
			for k in range(1 if _mantem_cartucho else 2):
				_pecas["Cart%d" % k][0].visible = false
				_cai(_pecas["Cart%d" % k][0], (_pecas["Cart%d" % k][0] as Node3D).global_transform, "cartucho")
		if _marca(2, 0.62): som("clique", em, -8.0)
		for k in 2:
			if (_mantem_cartucho and k == 1) or (_ultimo_cartucho and k == 0):
				continue
			var u := clampf((rec - 0.6 - k * 0.05) / 0.1, 0.0, 1.0)
			if rec > 0.6:
				_pecas["Cart%d" % k][0].visible = true
				_pecas["Cart%d" % k][0].position = _pecas["Cart%d" % k][1] + Vector3(0, 0.03 * (1.0 - u), 0.09 * (1.0 - u * u))
		if _marca(3, 0.87):
			som("fecha_arma", em)
			for n in ["CaoE", "CaoD"]:
				_pecas[n][0].rotation.x = 0.75
		return
	if tipo == "pistola":
		_recarga_revolver(em)
		return
	var sons: Array = SONS_REC.get(tipo, ["pente_sai", "pente_entra", "ferrolho"])
	if _marca(0, 0.04 if tipo == "grampeador" else 0.2): som(sons[0], em, -3.0)
	if _pecas.has("Pente"):
		var no: Node3D = _pecas.Pente[0]
		if rec > 0.2 and rec < 0.3:
			no.position = (_pecas.Pente[1] as Vector3) + (ENTRA_POR.get(tipo, Vector3(0, -0.05, 0)) as Vector3) * smoothstep(0.2, 0.3, rec)
		if _marca(1, 0.3):
			no.visible = false
			_cai(no, no.global_transform, "lata")
			no.position = _pecas.Pente[1]
		if _marca(2, 0.48):
			_na_mao = _pente_solto()
			_na_mao.visible = true
			add_child(_na_mao)
			_na_mao.top_level = true
		if _marca(3, 0.68):
			_larga_da_mao()
			no.visible = true
			som(sons[1], em, -3.0)
	if _pecas.has("Ferrolho"):
		(_pecas.Ferrolho[0] as Node3D).position = (_pecas.Ferrolho[1] as Vector3) + Vector3(0, 0, 0.045 * smoothstep(0.02, 0.08, rec) * (1.0 - smoothstep(0.86, 0.88, rec)))   # fica aberto e bate quando o pente novo entra
	if _marca(4, 0.85 if tipo == "grampeador" else 0.86): som(sons[2], em, -4.0)


## Passou deste ponto da recarga agora? (cada marco vale uma vez, na ordem)
func _marca(k: int, em: float) -> bool:
	if _marcos == k and maxf(rec, _bebe) >= em:
		_marcos += 1
		tranquinho.emit(clampf(em, 0.0, 1.0))
		return true
	return false


func _anda_ferrolho(delta: float) -> void:
	if _ferrolho_t < 0.0 or not _pecas.has("Ferrolho") or rec >= 0.0:
		return
	var antes := _ferrolho_t
	_ferrolho_t += delta
	var no: Node3D = _pecas.Ferrolho[0]
	var k := 0.0
	if tipo == "olheiro":   # de ação: puxa e empurra depois do coice
		k = smoothstep(0.35, 0.5, _ferrolho_t) * (1.0 - smoothstep(0.65, 0.8, _ferrolho_t))
		if antes < 0.35 and _ferrolho_t >= 0.35:
			som("ferrolho_olheiro", global_position, -3.0)
		if antes < 0.5 and _ferrolho_t >= 0.5:
			_solta_capsula()
		if _ferrolho_t > 0.9:
			_ferrolho_t = -1.0
	else:
		k = maxf(0.0, 1.0 - _ferrolho_t / 0.07)
		if _ferrolho_t > 0.07:
			_ferrolho_t = -1.0
	no.position = (_pecas.Ferrolho[1] as Vector3) + Vector3(0, 0, 0.055 * k)


func _solta_capsula(pra_baixo := false) -> void:
	if not is_inside_tree() or (not olhos and _longe(global_position, 14.0)):
		return
	var j: Vector3 = modelo.global_transform * (_pecas.Janela[1] as Vector3) if _pecas.has("Janela") else global_position
	var c := faz("capsula")
	var b := global_basis.orthonormalized()
	cai(_mundo(), c, Transform3D(b, j), Vector3(randf_range(-0.2, 0.2), -0.4, 0) if pra_baixo else b.x * randf_range(1.3, 2.0) + Vector3.UP * randf_range(1.2, 1.9) + b.z * randf_range(0.0, 0.5), "cartucho")


func _cai(peca: Node3D, de: Transform3D, batida: String) -> void:
	if not is_inside_tree() or (not olhos and _longe(global_position, 14.0)):
		return
	var c := _pente_solto() if _pecas.has("Pente") and peca == _pecas.Pente[0] else peca.duplicate() as Node3D
	c.visible = true
	cai(_mundo(), c, de, Vector3(randf_range(-0.3, 0.3), 0.2, 0.2), batida)


func _longe(p: Vector3, m: float) -> bool:
	return longe(self, p, m)


func _mundo() -> Node:
	var a := get_tree().get_first_node_in_group("arena")
	return a if a != null else t.get_parent()


func som(nome: String, em: Vector3, db := 0.0, tom := 1.0) -> void:
	if is_inside_tree() and (olhos or not _longe(em, 18.0)):
		toca(_mundo(), nome, em, db - (0.0 if olhos else 3.0), tom, 4.0)


# ---------------------------------------------------------------- efeitos soltos

static func longe(no: Node, p: Vector3, m: float) -> bool:
	var c := no.get_viewport().get_camera_3d()
	return c == null or c.global_position.distance_to(p) > m


static func toca(host: Node, nome: String, em: Vector3, db := 0.0, tom := 1.0, alcance := 6.0) -> void:
	if DisplayServer.get_name() == "headless":
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = Sfx.get_sound(nome)
	p.volume_db = db
	p.pitch_scale = tom * randf_range(0.97, 1.03)
	p.unit_size = alcance
	p.max_distance = alcance * 9.0
	p.bus = "SFX"
	host.add_child(p)
	p.global_position = em
	p.finished.connect(p.queue_free)
	p.play()


static func piso_de(corpo: Variant) -> String:
	if corpo is Object and is_instance_valid(corpo) and (corpo as Object).has_meta("piso"):
		var s := str((corpo as Object).get_meta("piso"))
		return s if PASSOS.has(s) else "terra"
	return "terra"


static func pisada(host: Node, em: Vector3, piso: String, forca: float) -> void:
	if not preload("res://scripts/passos.gd").LIGADO:
		return
	var s: Array = PASSOS.get(piso, PASSOS.terra)
	toca(host, s[0], em, float(s[2]) - 11.0 + linear_to_db(clampf(forca, 0.1, 1.6)), float(s[1]) * randf_range(0.92, 1.08), 4.0)


## Tiro visto de fora: som, clarão, risco e o que aconteceu onde bateu. "bate" = resultado do raio no mundo ({} = no ar ou em alguém).
static func tiro_fx(host: Node, tipo: String, de: Vector3, ate: Vector3, bate: Dictionary, meu: bool, com_som := true) -> void:
	if DisplayServer.get_name() == "headless":
		return
	if com_som:
		var s: Array = SONS[tipo]
		toca(host, s[0], de, s[2], s[1], s[3])
		if tipo == "frigideira":
			return
		if tipo == "torradeira":
			_voa_torrada(host, de, ate, bate)
			return
		if tipo == "batedeira":
			_respinga(host, de, ate, bate)
			return
		if tipo == "grampeador" and not bate.is_empty():
			_espeta(host, ate, bate.normal)
		Pistola.clarao(host, de, {"costureira": 0.26, "fuzil": 0.34, "escopeta": 0.7, "olheiro": 0.6}.get(tipo, 0.4) * (1.0 if meu else 1.4))
		if not tipo in ["costureira", "fuzil"] or randf() < 0.3:
			Pistola.fumaca(host, de, 0.03, Color(0.9, 0.9, 0.88, 0.35), Vector3(0, 0.3, 0), 0.6)
	risco(host, de, ate)
	if not bate.is_empty():
		batida(host, bate.position, bate.normal, piso_de(bate.get("collider")))


## A torrada voa rodando, bate e vira migalha.
static func _voa_torrada(host: Node, de: Vector3, ate: Vector3, bate: Dictionary) -> void:
	Pistola.fumaca(host, de, 0.035, Color(0.95, 0.9, 0.82, 0.5), Vector3(0, 0.45, 0), 0.7)
	var g := faz("torradeira")
	var c := g.find_child("Cart0", true, false) as Node3D
	if c == null:
		g.free()
		return
	c.owner = null
	c.get_parent().remove_child(c)
	g.free()
	host.add_child(c)
	var d := (ate - de).normalized()
	var base := Basis.looking_at(d, Vector3.UP if absf(d.y) < 0.99 else Vector3.RIGHT)
	var dura := clampf(de.distance_to(ate) / 55.0, 0.05, 0.6)
	var tw := c.create_tween()
	tw.tween_method(func(u: float): c.global_transform = Transform3D(base * Basis(Vector3.RIGHT, u * dura * 26.0), de.lerp(ate, u)), 0.0, 1.0, dura)
	tw.tween_callback(func():
		if not longe(host, ate, 32.0):
			var n: Vector3 = bate.normal if not bate.is_empty() else -d
			toca(host, "torrada", ate, -4.0, randf_range(0.9, 1.1), 5.0)
			faiscas(host, ate, n, 9, Color(0.66, 0.38, 0.14))
			faiscas(host, ate, n, 5, Color(0.95, 0.78, 0.48))
		c.queue_free())


static var _espetados: Array = []


## O grampo fica espetado onde bateu.
static func _espeta(host: Node, em: Vector3, n: Vector3) -> void:
	if longe(host, em, 20.0):
		return
	var g := faz("grampo")
	host.add_child(g)
	var b := Basis.looking_at(-n, Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT) * Basis(Vector3.BACK, randf() * TAU) * Basis(Vector3.RIGHT, PI / 2.0)
	g.global_transform = Transform3D(b.scaled(Vector3.ONE * 1.4), em + n * 0.012)
	_espetados = _espetados.filter(func(f): return is_instance_valid(f))
	_espetados.append(g)
	if _espetados.size() > 40:
		_espetados.pop_front().queue_free()


static var _massa: SphereMesh


## A massa voa em gotas e deixa uma mancha que escorre.
static func _respinga(host: Node, de: Vector3, ate: Vector3, bate: Dictionary) -> void:
	if _massa == null:
		_massa = SphereMesh.new()
		_massa.radius = 0.5
		_massa.height = 1.0
		_massa.radial_segments = 10
		_massa.rings = 5
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.98, 0.9, 0.7)
		m.roughness = 0.35
		_massa.material = m
	var gota := MeshInstance3D.new()
	gota.mesh = _massa
	gota.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(gota)
	var d := (ate - de).normalized()
	var base := Basis.looking_at(d, Vector3.UP if absf(d.y) < 0.99 else Vector3.RIGHT)
	var r := randf_range(0.035, 0.055)
	var dura := clampf(de.distance_to(ate) / 70.0, 0.03, 0.4)
	var tw := gota.create_tween()
	tw.tween_method(func(u: float): gota.global_transform = Transform3D(base.scaled_local(Vector3(r, r, r * 2.6)), de.lerp(ate, u)), 0.0, 1.0, dura)
	tw.tween_callback(func():
		if longe(host, ate, 26.0):
			gota.queue_free()
			return
		if randf() < 0.5:
			toca(host, "splat", ate, -9.0, randf_range(0.9, 1.25), 4.0)
		var n: Vector3 = bate.normal if not bate.is_empty() else -d
		faiscas(host, ate, n, 4, Color(0.98, 0.9, 0.7))
		if bate.is_empty():
			gota.queue_free()
			return
		_espetados = _espetados.filter(func(f): return is_instance_valid(f))
		_espetados.append(gota)
		if _espetados.size() > 40:
			_espetados.pop_front().queue_free()
		var b := Basis.looking_at(-n, Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT)
		var l := randf_range(0.09, 0.15)
		gota.global_transform = Transform3D(b.scaled_local(Vector3(l, l, 0.02)), ate + n * 0.004)
		var fim := gota.create_tween()
		if absf(n.y) < 0.5:   # na parede ela escorre
			fim.tween_property(gota, "scale", Vector3(l * 0.8, l * 1.9, 0.016), 2.6)
			fim.parallel().tween_property(gota, "global_position", gota.global_position - Vector3(0, l * 0.5, 0), 2.6)
		else:
			fim.tween_interval(2.6)
		fim.tween_interval(3.0)
		fim.tween_property(gota, "scale", Vector3.ONE * 0.001, 0.5)
		fim.tween_callback(gota.queue_free))


static var _mat_risco: StandardMaterial3D


static func risco(host: Node, de: Vector3, ate: Vector3) -> void:
	var d := ate - de
	var l := d.length()
	if l < 2.0:
		return
	if _mat_risco == null:
		_mat_risco = StandardMaterial3D.new()
		_mat_risco.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mat_risco.albedo_color = Color(1, 0.88, 0.5, 0.55)
		_mat_risco.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	var mi := MeshInstance3D.new()
	var b := BoxMesh.new()
	var tam := minf(3.0, l * 0.4)
	b.size = Vector3(0.012, 0.012, tam)
	mi.mesh = b
	mi.material_override = _mat_risco
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(mi)
	d /= l
	mi.global_transform = Transform3D(Basis.looking_at(d, Vector3.UP if absf(d.y) < 0.99 else Vector3.RIGHT), de + d * tam * 0.6)
	var tw := mi.create_tween()
	tw.tween_property(mi, "global_position", ate - d * tam * 0.5, clampf(l / 190.0, 0.03, 0.2))
	tw.tween_callback(mi.queue_free)


static var _furo: GradientTexture2D
static var _furos: Array = []


## Faísca, pó e a marca que fica na parede.
static func batida(host: Node, em: Vector3, n: Vector3, piso: String) -> void:
	if longe(host, em, 32.0):
		return
	var po: Color = {"terra": Color(0.5, 0.36, 0.22, 0.7), "madeira": Color(0.6, 0.42, 0.24, 0.7), "pedra": Color(0.72, 0.7, 0.66, 0.7), "metal": Color(0.4, 0.4, 0.42, 0.4)}.get(piso, Color(0.6, 0.5, 0.4, 0.7))
	Pistola.fumaca(host, em + n * 0.03, 0.045, po, n * 0.25 + Vector3(0, 0.08, 0), 0.5)
	if piso in ["metal", "pedra"]:
		faiscas(host, em, n, 5 if piso == "metal" else 3, Color(1, 0.8, 0.35))
	else:
		faiscas(host, em, n, 3, Color(po, 1.0))
	if randf() < (0.8 if piso == "metal" else 0.3):
		toca(host, "ricochete", em, -9.0, randf_range(0.9, 1.2), 5.0)
	else:
		toca(host, {"madeira": "bate_madeira", "metal": "bate_metal", "pedra": "bate_pedra"}.get(piso, "passo_areia"), em, -7.0, 1.0, 4.0)
	if _furo == null:
		_furo = GradientTexture2D.new()
		_furo.width = 32
		_furo.height = 32
		_furo.fill = GradientTexture2D.FILL_RADIAL
		_furo.fill_from = Vector2(0.5, 0.5)
		_furo.fill_to = Vector2(1.0, 0.5)
		var g := Gradient.new()
		g.colors = [Color(0.04, 0.03, 0.03, 0.95), Color(0.08, 0.06, 0.05, 0.75), Color(0.1, 0.08, 0.06, 0)]
		g.offsets = [0.0, 0.4, 1.0]
		_furo.gradient = g
	var mi := MeshInstance3D.new()
	var q := QuadMesh.new()
	q.size = Vector2.ONE * randf_range(0.07, 0.1)
	mi.mesh = q
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.albedo_texture = _furo
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	host.add_child(mi)
	mi.global_transform = Transform3D(Basis.looking_at(-n, Vector3.UP if absf(n.y) < 0.9 else Vector3.RIGHT), em + n * 0.006)
	_furos = _furos.filter(func(f): return is_instance_valid(f))
	_furos.append(mi)
	if _furos.size() > 70:
		_furos.pop_front().queue_free()


static func faiscas(host: Node, em: Vector3, n: Vector3, quantas: int, cor: Color) -> void:
	for _k in quantas:
		var mi := MeshInstance3D.new()
		var b := BoxMesh.new()
		b.size = Vector3.ONE * randf_range(0.012, 0.024)
		mi.mesh = b
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.albedo_color = cor
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		host.add_child(mi)
		mi.global_position = em
		var v := (n + Vector3(randf_range(-1, 1), randf_range(-0.4, 1), randf_range(-1, 1)) * 0.8).normalized() * randf_range(1.2, 2.8)
		var tw := mi.create_tween()
		tw.tween_method(func(u: float): mi.global_position = em + v * u + Vector3(0, -4.9 * u * u, 0), 0.0, 0.4, 0.4)
		tw.parallel().tween_property(mi, "scale", Vector3.ONE * 0.1, 0.4)
		tw.tween_callback(mi.queue_free)


## Estrelinhas de desenho: quem perdeu a vida toda solta um punhado.
static func estrelas(host: Node, em: Vector3, quantas := 9) -> void:
	if DisplayServer.get_name() == "headless":
		return
	for k in quantas:
		var l := Label3D.new()
		l.text = "★"
		l.font_size = 72
		l.pixel_size = 0.0028
		l.outline_size = 14
		l.modulate = Color(1, 0.86, 0.25)
		l.outline_modulate = Color(0.55, 0.25, 0.05)
		l.billboard = BaseMaterial3D.BILLBOARD_ENABLED
		host.add_child(l)
		l.global_position = em
		var a := TAU * k / quantas
		var v := Vector3(cos(a), randf_range(0.9, 1.8), sin(a)) * randf_range(0.9, 1.4)
		var tw := l.create_tween()
		tw.tween_method(func(u: float): l.global_position = em + v * u + Vector3(0, -1.8 * u * u, 0), 0.0, 1.1, 1.1)
		tw.parallel().tween_property(l, "modulate:a", 0.0, 0.4).set_delay(0.7)
		tw.parallel().tween_property(l, "outline_modulate:a", 0.0, 0.4).set_delay(0.7)
		tw.tween_callback(l.queue_free)


static var _soltas := 0


## Cápsula, cartucho ou pente vazio: pula, quica e some.
static func cai(host: Node, c: Node3D, de: Transform3D, v: Vector3, batida_som: String) -> void:
	if _soltas > 40 or DisplayServer.get_name() == "headless" or host == null:
		c.free()
		return
	_soltas += 1
	c.tree_exited.connect(func(): _soltas -= 1)
	host.add_child(c)
	c.top_level = true
	c.global_transform = de
	var h := (host as Node3D).get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(de.origin, de.origin + Vector3(0, -6, 0), 1)) if host is Node3D else {}
	var chao: float = (h.position.y if not h.is_empty() else de.origin.y - 1.0) + 0.012
	var est := {"p": de.origin, "v": v, "q": 0}
	var gira := Vector3(randf_range(-14, -6), randf_range(-4, 4), 0)
	var tw := c.create_tween()
	tw.tween_method(func(_u: float):
		var dt := minf(c.get_process_delta_time(), 0.05)
		est.v.y -= 9.8 * dt
		est.p += est.v * dt
		if est.p.y < chao and est.v.y < 0.0:
			est.p.y = chao
			est.v = Vector3(est.v.x * 0.45, -est.v.y * 0.35, est.v.z * 0.45)
			est.q += 1
			if est.q == 1:
				toca(host, batida_som, est.p, -14.0, 1.2, 3.0)
		c.global_position = est.p
		if est.q <= 3:
			c.rotate_object_local(Vector3.RIGHT, gira.x * dt * (0.35 if est.q > 0 else 1.0)), 0.0, 1.0, 3.0)
	tw.tween_property(c, "scale", Vector3.ONE * 0.001, 0.3)
	tw.tween_callback(c.queue_free)


## Abacaxi no ar: a mesma conta em todos os computadores; quem diz onde estourou é o host.
class Abacaxi extends Node3D:
	const PASSO := 1.0 / 60.0
	var id := 0
	var autor := 0
	var v := Vector3.ZERO
	var pavio := 2.4
	var acabou := false
	var _sobra := 0.0
	var _no: Node3D

	func _ready() -> void:
		_no = load("res://scripts/arena/arena_arma.gd").faz("abacaxi")
		add_child(_no)

	func anda(delta: float) -> void:
		_sobra += delta
		while _sobra >= PASSO and not acabou:
			_sobra -= PASSO
			pavio -= PASSO
			if pavio <= 0.0:
				acabou = true
				return
			v.y -= 9.8 * PASSO
			var de := global_position
			var ate := de + v * PASSO
			var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(de, ate + v.normalized() * 0.06, 1))
			if h.is_empty() or (h.normal as Vector3) == Vector3.ZERO:
				global_position = ate
			else:
				var n: Vector3 = h.normal
				var bate := absf(v.dot(n))
				global_position = (h.position as Vector3) + n * 0.065
				var vn := n * v.dot(n)
				v = (v - vn) * 0.72 - vn * 0.38
				if bate > 1.2:
					load("res://scripts/arena/arena_arma.gd").toca(get_parent(), "lata", global_position, -8.0, 1.1, 4.0)
				if v.length() < 0.35:
					v = Vector3.ZERO
			if _no != null:
				_no.rotate_x(-v.length() * PASSO * 2.2)


static func bum(host: Node, em: Vector3) -> void:
	if DisplayServer.get_name() == "headless":
		return
	toca(host, "explosao", em, 5.0, 1.0, 20.0)
	Pistola.clarao(host, em + Vector3(0, 0.3, 0), 3.4)
	var l := OmniLight3D.new()
	l.light_color = Color(1, 0.7, 0.3)
	l.light_energy = 5.0
	l.omni_range = 9.0
	host.add_child(l)
	l.global_position = em + Vector3(0, 0.6, 0)
	var tw := l.create_tween()
	tw.tween_property(l, "light_energy", 0.0, 0.35)
	tw.tween_callback(l.queue_free)
	for k in 14:
		var a := TAU * k / 14.0
		Pistola.fumaca(host, em + Vector3(0, 0.25, 0), randf_range(0.16, 0.3), [Color(1, 0.75, 0.3, 0.9), Color(0.9, 0.85, 0.75, 0.8), Color(0.35, 0.3, 0.28, 0.75)][k % 3], Vector3(cos(a) * 1.5, randf_range(0.3, 1.8), sin(a) * 1.5), randf_range(0.7, 1.3))
	faiscas(host, em + Vector3(0, 0.1, 0), Vector3.UP, 12, Color(0.95, 0.75, 0.2))
