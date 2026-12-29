## Arma da arena na mão de um boneco: a minha (nos olhos, com mira, coice, passo e recarga) ou a dos outros, vista de fora.
## O boneco segura de verdade: gatilho na direita, telha na esquerda, e é a mão esquerda que troca o pente.
## Aqui também ficam os efeitos soltos (tiro, faísca, marca, cápsula, som) e o abacaxi. Regra e dano: arena_regras.gd.
extends Node3D

const Sfx := preload("res://scripts/sfx.gd")
const Pistola := preload("res://scripts/pistola.gd")
const Dados := preload("res://scripts/arena/arena_armas.gd")
const PAN := 0.95
const CABO := [0.0, 1.5, 1.15, 1.45, 1.2, 1.5, -0.12, 0.1, 0.2]
const MODELO := {"costureira": "arma_costureira", "fuzil": "arma_fuzil", "olheiro": "arma_olheiro", "frigideira": "arma_frigideira", "abacaxi": "arma_abacaxi", "capsula": "arma_capsula", "caixa": "arma_caixa_municao"}
## quadril = onde a arma fica na tela; esc = tamanho nos olhos; gat = frente do gatilho; lado = meia largura ali; olho = distância da alça ao olho;
## fora = a partir do ombro direito, visto pelos outros; pesa = quanto demora para a mão acompanhar
const POSE := {
	"pistola": {"quadril": Vector3(0.17, -0.19, -0.5), "esc": 1.12, "gat": Vector3(0, -0.047, 0.029), "lado": 0.031, "mira": Vector3(0, 0.083, 0), "olho": 0.4, "fora": Vector3(0, -0.01, -0.38)},
	"escopeta": {"quadril": Vector3(0.13, -0.22, -0.34), "esc": 1.0, "gat": Vector3(0, -0.042, 0.041), "lado": 0.047, "mira": Vector3(0, 0.094, 0), "olho": 0.24, "fora": Vector3(0.045, -0.15, -0.13), "mao": Vector3(-0.004, 0, -0.183)},
	"costureira": {"quadril": Vector3(0.14, -0.2, -0.36), "esc": 1.0, "gat": Vector3(0, 0.0292, -0.0447), "lado": 0.0495, "cai": -0.48, "dedos": [0.0, 1.5, 1.19, 1.5, 0.97, 1.27, -0.25, 0.17, 0.12],
		"dmao": Vector3(0.005, 0.002, 0.029), "telha": [1.28, 0.68, 1.03, 0.68, 1.3, 0.75, 0.35, 0.53, -0.19],
		"dpente": Vector3(0.0215, -0.0088, 0.0044), "pega": [0.81, 0.46, 0.47, 1.02, 0.6, 1.08, 0.6, 0.84, -0.22], "olho": 0.0, "fora": Vector3(0.055, -0.13, -0.19)},
	"fuzil": {"quadril": Vector3(0.13, -0.2, -0.33), "esc": 1.0, "gat": Vector3(0, 0.0259, -0.056), "lado": 0.05, "cai": -0.56, "dedos": [0.0, 1.5, 1.12, 1.45, 1.33, 1.42, -0.27, 0.1, 0.16],
		"dmao": Vector3(0.013, 0.029, 0.044), "telha": [1.05, 0.85, 1.15, 0.85, 1.19, 1.1, 0.05, 0.45, 0.24],
		"dpente": Vector3(0.018, 0.0162, 0.017), "pega": [0.45, 1.1, 0.7, 1.2, 0.6, 1.0, 0.7, 0.74, -0.26], "olho": 0.0, "fora": Vector3(0.04, -0.14, -0.13)},
	"olheiro": {"quadril": Vector3(0.13, -0.21, -0.32), "esc": 1.0, "gat": Vector3(0, 0.0133, -0.0399), "lado": 0.0447, "cai": -0.57, "dedos": [0.0, 1.5, 1.08, 0.97, 0.9, 1.3, -0.3, -0.13, 0.44],
		"dmao": Vector3(0.0135, 0.041, -0.01), "telha": [0.53, 1.0, 1.2, 0.65, 1.4, 0.93, -0.05, 0.54, 0.15],
		"dpente": Vector3(0.022, -0.003, 0.012), "pega": [0.7, 0.95, 0.75, 1.1, 0.78, 1.15, 0.75, 0.55, -0.1], "olho": 0.0, "fora": Vector3(0.04, -0.14, -0.13)},
	"frigideira": {"quadril": Vector3(0.24, -0.24, -0.46), "esc": 1.0, "cabo": Vector3(-0.0055, -0.004, 0.0294), "dedos": [1.33, 1.17, 1.4, 1.11, 1.18, 1.1, 0.77, 0.96, -0.24], "olho": 0.0, "fora": Vector3(0.05, -0.12, -0.3)}}
## Abacaxi na mão esquerda: onde fica o meio dele a partir da palma e os dedos em volta
const ABACAXI := {"dab": Vector3(-0.0157, -0.0366, -0.0353), "pab": [1.2, 0.56, 0.45, 0.58, 0.85, 0.9, 0.67, 0.37, 0.38]}
## [som, tom, dB, até onde se ouve]
const SONS := {"pistola": ["tiro", 1.0, 0.0, 12.0], "costureira": ["tiro_costureira", 1.0, -4.0, 9.0], "escopeta": ["escopeta", 1.0, 3.0, 15.0], "fuzil": ["tiro_fuzil", 1.0, -1.0, 13.0], "olheiro": ["tiro_olheiro", 1.0, 3.0, 20.0], "frigideira": ["ar", 0.9, 2.0, 4.0]}
const PASSOS := {"terra": ["passo_areia", 0.95, -3.0], "madeira": ["passo_madeira", 1.0, -2.0], "pedra": ["passo_pedra", 1.0, -3.0], "metal": ["passo_piso", 1.15, -2.0]}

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


func troca(qual: String) -> void:
	if qual == tipo or not POSE.has(qual):
		return
	tipo = qual
	if modelo != null:
		remove_child(modelo)
		modelo.queue_free()
	cancela()
	modelo = Pistola.make(qual) if qual in ["pistola", "escopeta"] else faz(qual)
	add_child(modelo)
	_pecas.clear()
	for n in ["Boca", "Mao", "Mira", "Janela", "Pente", "Ferrolho", "Gatilho", "Canos", "Cart0", "Cart1", "Tambor", "CaoE", "CaoD", "Cao", "Volante", "Carretel"]:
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
	return boca_no.global_position if boca_no != null and boca_no.is_inside_tree() else global_position


## Um tiro (ou a frigideirada): coice, clarão, cápsula. "resta" = balas que sobraram (só importa na escopeta).
func dispara(resta := 1) -> void:
	cancela()
	if tipo == "frigideira":
		_golpe = 0.0
		return
	_coice = 1.0
	_luz_t = 0.05
	match tipo:
		"pistola":
			Pistola.fire_anim(modelo)
		"escopeta":
			var k := 1 if resta <= 0 else 0
			for n in ["CaoE", "CaoD"]:
				_pecas[n][0].rotation.x = 0.75
			_pecas[["CaoE", "CaoD"][k]][0].rotation.x = 0.0
			boca_no.position.x = [-0.0215, 0.0215][k]
		"olheiro":
			_ferrolho_t = 0.0
		_:
			_ferrolho_t = 0.0
			_solta_capsula()
			for n in ["Volante", "Carretel"]:   # a costureira costura
				if _pecas.has(n):
					(_pecas[n][0] as Node3D).rotation.x -= 0.9


func recarrega(secs: float) -> void:
	if rec >= 0.0 or tipo == "frigideira":
		return
	rec = 0.0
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


func cancela() -> void:
	rec = -1.0
	_marcos = 0
	_larga_da_mao()
	for n in ["Pente", "Ferrolho", "Cart0", "Cart1"]:
		if _pecas.has(n) and is_instance_valid(_pecas[n][0]):
			_pecas[n][0].visible = true
			_pecas[n][0].position = _pecas[n][1]
	if _pecas.has("Canos") and is_instance_valid(_pecas.Canos[0]):
		_pecas.Canos[0].rotation.x = 0.0


## A mão esquerda some da arma, volta com o abacaxi e joga.
func joga() -> void:
	cancela()
	_joga = 0.0
	_na_mao = faz("abacaxi")
	add_child(_na_mao)
	_na_mao.top_level = true


func ocupada() -> bool:
	return rec >= 0.0 or _joga >= 0.0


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
			cancela()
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
	_poe(delta)


## Correndo ninguém aponta: a arma longa vai atravessada no peito, cano para o lado; a curta, baixa, junto do quadril.
## Ela balança com os passos (um oito deitado), e as mãos vão junto. Devolve [quanto anda, quanto gira].
func _corrida(meus_olhos: bool) -> Array:
	return corrida(tipo in ["pistola", "frigideira"], _anda * 0.5, smoothstep(0.0, 1.0, correndo), meus_olhos)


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
	var po := _po()
	var sobe := 1.0 - pow(1.0 - _saque, 3.0)
	var forca := clampf(float(Dados.ARMAS[tipo].coice) / 3.0, 0.22, 1.4)
	var coice := (sin(_coice * PI) * 0.35 + _coice * _coice) * forca
	var inclina := _inclina()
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
		if correndo > 0.0:
			var j := _corrida(true)
			p += j[0]
			r += j[1]
		if _golpe >= 0.0:
			var g := sin(PI * minf(1.0, _golpe * 1.35))
			p += Vector3(-0.26 * g, 0.1 * sin(TAU * _golpe), -0.14 * g)
			r += Vector3(0.5 * cos(PI * _golpe) - 0.3, 0.9 * g, 0.9 * g)
		elif mirando > 0.0:   # a alça e a massa ficam no centro exato da tela
			var esc: float = po.esc
			var linha: Vector3 = _pecas.Mira[1] if _pecas.has("Mira") else po.get("mira", Vector3(0, 0.1, 0))
			var solta := Vector3(-tremida.x * 0.04, tremida.y * 0.04 + sin(_t * 1.7) * 0.0006, _coice * 0.045 * forca)
			p = p.lerp(Vector3(-linha.x * esc, -linha.y * esc, -linha.z * esc - float(po.olho)) + solta, mirando)
			r = r.lerp(Vector3(coice * 0.07, 0, 0), mirando)
		p += Vector3(0.0, -0.06, 0.24) * encosta * (1.0 - mirando * 0.6)
		x = cam.global_transform.orthonormalized() * Transform3D(Basis.from_euler(r).scaled(Vector3.ONE * float(po.esc)), p)
	else:
		var b := t.global_basis.orthonormalized()
		var d := mira.normalized() if mira.length() > 0.05 else -b.z
		if correndo > 0.0:
			d = d.lerp(-b.z, smoothstep(0.0, 1.0, correndo)).normalized()
		d = Vector3(d.x, clampf(d.y, -0.95, 0.95), d.z).normalized()
		b = Basis.looking_at(d, Vector3.UP.lerp(t.alto_do_peito(), 0.75).normalized())   # tomba com o peito
		var o: Vector3 = t.ombro_mundo(1)
		var e: float = t.body.global_basis.get_scale().x
		var p: Vector3 = po.fora
		p.z += _coice * 0.06 * forca
		p.y -= (1.0 - sobe) * 0.2
		p.y += mirando * 0.03
		p += Vector3(0.03, -0.05, -0.07) * maxf(0.0, d.y)   # mirando alto, longe do queixo
		p += Vector3(0.05, -0.05, -0.09) * maxf(0.0, -float(t.get("inclina") if t.get("inclina") != null else 0.0))   # tombado para a esquerda, a arma desce: senão encosta no queixo
		var r := Vector3(coice * 0.25 - (1.0 - sobe) * 0.8 + inclina * 0.25, 0.0, inclina * 0.3)
		if correndo > 0.0:
			var j := _corrida(false)
			p += j[0]
			r += j[1]
		if _golpe >= 0.0:
			var g := sin(PI * _golpe)
			p += Vector3(-0.2 * g, 0.12 * g, -0.06 * g)
			r += Vector3(0.7 * cos(PI * _golpe), 0.9 * g, 0.7 * g)
		x = Transform3D(b * Basis.from_euler(r).scaled(Vector3.ONE * e * 0.95), o + b * p * e)
		if delta == 0.0:   # segunda passada: o corpo já está no lugar
			_sai = _sai.move_toward(t.tira_do_corpo(x * modelo.transform, _pontos, _sai), 0.004)   # aos poucos: a arma não treme
		x.origin += _sai
	global_transform = x
	if tipo == "pistola":
		modelo.rotation.x = (1.0 - sobe) * TAU if olhos else 0.0
		if _pecas.has("Cao") and _coice <= 0.0:
			_pecas.Cao[0].rotation.x = 0.9 * mirando
	_maos(x)
	if not olhos:   # braço curto: a arma vem para mais perto do corpo, em vez de a mão ficar no ar
		for k in 3:
			var f: Vector3 = t.falta_braco(1) + t.falta_braco(0) if rec < 0.0 else t.falta_braco(1)
			if f.length() < 0.002:
				break
			x.origin += f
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
	if tipo == "frigideira":
		t.agarra(1, x * modelo.transform * (po.cabo as Vector3), b * Vector3(0, -cos(PAN), -sin(PAN)), b * Vector3(-1, 0, 0), po.dedos)
	else:
		t.agarra_gatilho(1, x * (po.gat as Vector3), b * Vector3(0, float(po.get("cai", -0.65)), -1), b * Vector3(-1, 0, 0), float(po.lado) * e, po.get("dedos", CABO), _coice * 0.25)
	if _joga >= 0.0:
		_mao_joga(x, b)
		return
	if rec < 0.0 and tipo in ["pistola", "frigideira"]:
		t.hold[0] = null
		return
	var telha := _telha(x, b)
	if rec < 0.0:
		t.agarra(0, telha[0], telha[1], telha[2], po.get("telha", "telha"))
		return
	var bolso := [x * Vector3(-0.12, -0.36, 0.06), b * Vector3(0, -0.4, -1), b * Vector3(1, 0, 0)]
	var pente := _pega_pente(x, b)
	var rota: Array = [[0.0, telha], [0.14, pente], [0.3, pente], [0.46, bolso], [0.68, pente], [0.76, pente]]
	if tipo in ["pistola", "escopeta"]:
		rota = [[0.0, telha if tipo == "escopeta" else bolso], [0.22, telha if tipo == "escopeta" else pente], [0.4, bolso], [0.6, pente], [0.72, pente], [0.84, telha if tipo == "escopeta" else bolso], [1.0, telha if tipo == "escopeta" else bolso]]
	else:
		rota += [[0.92, telha], [1.0, telha]]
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


# ---------------------------------------------------------------- recarga e peças

func _recarga() -> void:
	var em := global_position
	if tipo == "escopeta":
		var a := smoothstep(0.1, 0.24, rec) * (1.0 - smoothstep(0.82, 0.9, rec))
		_pecas.Canos[0].rotation.x = -0.62 * a
		if _marca(0, 0.1): som("abre_arma", em, -3.0)
		if _marca(1, 0.26):
			for k in 2:
				_pecas["Cart%d" % k][0].visible = false
				_cai(_pecas["Cart%d" % k][0], (_pecas["Cart%d" % k][0] as Node3D).global_transform, "cartucho")
		if _marca(2, 0.62): som("clique", em, -8.0)
		for k in 2:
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
		if _marca(0, 0.12): som("tambor", em, -4.0)
		if _marca(1, 0.3):
			for _k in 3:
				_solta_capsula(true)
		if _marca(2, 0.62): som("tambor", em, -5.0)
		if rec > 0.6 and rec < 0.8 and _pecas.has("Tambor"):
			_pecas.Tambor[0].rotation.z += 0.35
		if _marca(3, 0.84): som("fecha_arma", em, -6.0, 1.4)
		return
	if _marca(0, 0.2): som("pente_sai", em, -3.0)
	if _pecas.has("Pente"):
		var no: Node3D = _pecas.Pente[0]
		if rec > 0.2 and rec < 0.3:
			no.position = (_pecas.Pente[1] as Vector3) + Vector3(0, -0.05 * smoothstep(0.2, 0.3, rec), 0)
		if _marca(1, 0.3):
			no.visible = false
			_cai(no, no.global_transform, "lata")
			no.position = _pecas.Pente[1]
		if _marca(2, 0.48):
			_na_mao = no.duplicate() as Node3D
			_na_mao.visible = true
			add_child(_na_mao)
			_na_mao.top_level = true
		if _marca(3, 0.68):
			_larga_da_mao()
			no.visible = true
			som("pente_entra", em, -3.0)
	if _pecas.has("Ferrolho"):
		(_pecas.Ferrolho[0] as Node3D).position = (_pecas.Ferrolho[1] as Vector3) + Vector3(0, 0, 0.045 * smoothstep(0.02, 0.08, rec) * (1.0 - smoothstep(0.86, 0.88, rec)))   # fica aberto e bate quando o pente novo entra
	if _marca(4, 0.86): som("ferrolho", em, -4.0)


## Passou deste ponto da recarga agora? (cada marco vale uma vez, na ordem)
func _marca(k: int, em: float) -> bool:
	if _marcos == k and rec >= em:
		_marcos += 1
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
	var c := peca.duplicate() as Node3D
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
		Pistola.clarao(host, de, {"costureira": 0.26, "fuzil": 0.34, "escopeta": 0.7, "olheiro": 0.6}.get(tipo, 0.4) * (1.0 if meu else 1.4))
		if not tipo in ["costureira", "fuzil"] or randf() < 0.3:
			Pistola.fumaca(host, de, 0.03, Color(0.9, 0.9, 0.88, 0.35), Vector3(0, 0.3, 0), 0.6)
	risco(host, de, ate)
	if not bate.is_empty():
		batida(host, bate.position, bate.normal, piso_de(bate.get("collider")))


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
