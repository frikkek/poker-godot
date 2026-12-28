## Maquininhas de parque do salão: rampa de bolinhas, toupeiras, garra e martelo da força. Dão tíquetes, que viram prêmio no balcão.
## Quem joga fica parado na frente da máquina e joga com a própria mão, olhando com o mouse. Quem joga decide o resultado e avisa
## os outros, que veem a mesma jogada.
extends Node3D

const Sfx := preload("res://scripts/sfx.gd")
const Brinquedos := preload("res://scripts/brinquedos.gd")
const Coisas := preload("res://scripts/coisas.gd")
const UITema := preload("res://scripts/ui/ui_theme.gd")
const Teclas := preload("res://scripts/teclas.gd")
const E := 0.8                  # o salão inteiro é 0,8
const W := 1.19
const PRECO := {"bolas": 20, "toupeira": 20, "garra": 30, "forca": 10}
const NOME := {"bolas": "Bolinhas", "toupeira": "Toupeiras", "garra": "Garra", "forca": "Martelo da Força"}
## onde o jogador fica, no espaço da máquina (metros)
const PE := {"bolas": 1.52, "toupeira": 0.74, "garra": 0.86, "forca": 1.35}
## buraco: [u, w, raio do anel, pontos]
const ANEIS := [[-0.25, 1.05, 0.072, 100], [0.25, 1.05, 0.072, 100], [0.0, 0.92, 0.085, 50], [0.0, 0.7, 0.1, 40], [0.0, 0.47, 0.115, 30], [0.0, 0.47, 0.28, 20]]
const BURACO := {100: Vector2(0.25, 1.04), 50: Vector2(0, 0.895), 40: Vector2(0, 0.67), 30: Vector2(0, 0.43), 20: Vector2(0, 0.25)}
const FUROS := [Vector2(-0.29, -0.13), Vector2(0, -0.13), Vector2(0.29, -0.13), Vector2(-0.155, 0.13), Vector2(0.155, 0.13)]
const BICHOS := ["pelucia_urso", "pelucia_sapo", "pelucia_coelho", "pelucia_polvo", "pelucia_abacaxi"]
## balcão: [coisa, tíquetes, nome]
const PREMIOS := [["pelucia_urso", 60, "Ursinho"], ["pelucia_sapo", 60, "Sapinho"], ["pelucia_coelho", 60, "Coelhinho"], ["pelucia_polvo", 80, "Polvinho"],
	["pelucia_abacaxi", 100, "Abacaxi de óculos"], ["algodao_doce", 12, "Algodão-doce"], ["pipoca", 10, "Pipoca"], ["fichas", 50, "100 fichas"]]
const T_TOUPEIRA := 25.0
const T_GARRA := 25.0
const BALCAO := Vector3(0, 0, 8.02)

var lobby: Node3D
var maqs := {}                  # nome → {tipo, no, dono (id de quem joga, 0 = livre), placar, ...}
var minha := ""                 # a máquina em que estou jogando
var pontos := 0
var restam := 0                 # bolas ou tempo
var _forca := -1.0              # segurando o clique (0..1)
var _t := 0.0
var _cd := 0.0
var _hud: Control
var _lbl: Label
var _tiq: Label
var _alvo_premio := -1
var _expostos: Array = []       # [nó, índice em PREMIOS]


func setup(l: Node3D) -> void:
	lobby = l
	for q in [["bolas0", -5.75, 7.2], ["bolas1", -4.85, 7.2], ["garra0", -3.45, 8.05], ["garra1", -2.35, 8.05],
			["toupeira0", 2.2, 8.05], ["forca0", 3.5, 8.0], ["toupeira1", 4.8, 8.05]]:
		_maquina(q[0], Vector3(q[1], 0, q[2]))
	_balcao()


static func modelo(nome: String) -> Node3D:
	var n := Brinquedos.model("parque_" + nome)
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var me := (mi as MeshInstance3D).mesh
		for i in me.get_surface_count():
			var s := me.surface_get_material(i) as BaseMaterial3D
			if s == null:
				continue
			if s.resource_name == "vidro":
				s.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
				s.albedo_color.a = 0.05
				s.roughness = 0.04
				s.cull_mode = BaseMaterial3D.CULL_DISABLED
			elif s.resource_name.begins_with("luz") or s.resource_name == "farol":
				s.emission_enabled = true
				s.emission = s.albedo_color
	return n


func _texto(pai: Node3D, t: String, em: Vector3, tam: int, c: Color) -> Label3D:
	var l := Label3D.new()
	l.text = t
	l.font = UITema.title_font()
	l.font_size = tam
	l.pixel_size = 0.0016
	l.outline_size = 10
	l.outline_modulate = Color(0.12, 0.02, 0.03)
	l.modulate = c
	l.position = em
	pai.add_child(l)
	return l


func _maquina(nome: String, em: Vector3) -> void:
	var tipo := nome.left(-1)
	var no := Node3D.new()
	add_child(no)
	no.transform = Transform3D(Basis(Vector3.UP, PI).scaled(Vector3.ONE * E), em)
	no.add_child(modelo(tipo))
	var m := {"tipo": tipo, "no": no, "dono": 0, "nome": nome, "bolas": []}
	maqs[nome] = m
	var tam: Vector3 = {"bolas": Vector3(0.86, 1.7, 3.0), "toupeira": Vector3(1.04, 1.9, 0.9), "garra": Vector3(0.97, 1.9, 0.97), "forca": Vector3(0.9, 0.12, 0.95)}[tipo]
	lobby.casa.parede_fis(self, tam * E, em + Vector3(0, tam.y * E / 2, 0))
	match tipo:
		"bolas":
			_texto(no, "BOLINHAS", Vector3(0, 2.2, -1.36), 84, Color(1, 0.9, 0.55))
			m["placar"] = _texto(no, "0", Vector3(0, 1.82, -1.412), 80, Color(1, 0.35, 0.2))
			for a in [[0.0, 0.25, "20"], [0.0, 0.52, "30"], [0.0, 0.745, "40"], [0.0, 0.97, "50"], [-0.25, 1.15, "100"], [0.25, 1.15, "100"]]:
				var l := _texto(no, a[2], plano(a[0] + (0.1 if a[2] == "20" else 0.0), a[1] - 0.02, 0.006), 30, Color(0.95, 0.2, 0.15))
				l.basis = Basis(Vector3.RIGHT, -deg_to_rad(47.7))
				l.outline_modulate = Color(1, 0.97, 0.85)
		"toupeira":
			_texto(no, "TOUPEIRAS", Vector3(0, 1.93, -0.3), 84, Color(1, 0.9, 0.55))
			m["placar"] = _texto(no, "0", Vector3(0, 1.62, -0.352), 80, Color(1, 0.35, 0.2))
			m["top"] = []
			for f in FUROS:
				var t := modelo("toupeirinha")
				no.add_child(t)
				t.position = Vector3(f.x, 0.72, f.y)
				t.visible = false
				m.top.append(t)
			m["agenda"] = []
			m["t"] = 99.0
		"garra":
			_texto(no, "GARRA", Vector3(0, 2.0, 0.5), 84, Color(1, 0.9, 0.55))
			m["garra"] = modelo("garra_mao")
			no.add_child(m.garra)
			m["cabo"] = _cilindro(no, 0.006, Color(0.75, 0.78, 0.8))
			m["trave"] = _cilindro(no, 0.012, Color(0.8, 0.82, 0.85))
			m.trave.rotation.z = PI / 2
			m.trave.scale.y = 0.84
			m["g"] = Vector3(0.1, 1.52, 0.0)
			m["abre"] = 1.0
			m["fase"] = 0.0
			m["bichos"] = []
			for k in 9:
				var z := -0.3 + (k / 3) * 0.24
				var x := -0.3 + (k % 3) * 0.29 + (0.04 if k / 3 == 1 else 0.0)
				if x < -0.1 and z > 0.1:
					x = 0.02
					z = 0.36
				_bicho(m, k, Vector3(x, 0.945, z))
			_monta_garra(m)
		"forca":
			_texto(no, "FORÇA", Vector3(0, 2.985, -0.255), 60, Color(1, 0.9, 0.55))
			m["disco"] = _cilindro(no, 0.05, Color(0.95, 0.75, 0.2), 0.05)
			m.disco.rotation.x = PI / 2
			m.disco.position = Vector3(0, 0.3, -0.3)
			m["placar"] = null
	# bichos também jogam nas bolinhas; nas outras ficam olhando
	lobby.casa.programa("cassino", no.transform * Vector3(0, 0, float(PE[tipo]) + 0.35), em, "parque:" + nome if tipo == "bolas" else "olhar")


func _cilindro(pai: Node3D, r: float, c: Color, h := 1.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cy := CylinderMesh.new()
	cy.top_radius = r
	cy.bottom_radius = r
	cy.height = h
	mi.mesh = cy
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = 0.6
	m.roughness = 0.3
	mi.material_override = m
	pai.add_child(mi)
	return mi


func _bicho(m: Dictionary, k: int, em: Vector3) -> void:
	var tipo: String = BICHOS[(k * 2 + int(m.nome.right(1))) % BICHOS.size()]
	var n := Coisas.modelo(tipo)
	(m.no as Node3D).add_child(n)
	n.position = em
	n.scale = Vector3.ONE * 0.95
	n.rotation = Vector3(0, sin(k * 2.3) * 0.9, 0)
	m.bichos.append({"no": n, "tipo": tipo, "casa": n.transform, "volta": 0.0})


func _balcao() -> void:
	var no := Node3D.new()
	add_child(no)
	no.transform = Transform3D(Basis(Vector3.UP, PI).scaled(Vector3.ONE * E), BALCAO)
	no.add_child(modelo("balcao"))
	lobby.casa.parede_fis(self, Vector3(2.0, 1.9, 1.0) * E, BALCAO + Vector3(0, 0.76, 0))
	_texto(no, "PRÊMIOS", Vector3(0, 2.28, 0.32), 110, Color(1, 0.9, 0.55)).rotation.x = -0.35
	for k in 10:
		var i: int = [0, 1, 2, 3, 4, 5, 6, 7, 5, 6][k]
		var em := Vector3(-0.72 + (k % 5) * 0.36, 1.575 if k < 5 else 1.17, -0.34)
		if PREMIOS[i][0] == "fichas":
			var pilha := Node3D.new()
			no.add_child(pilha)
			pilha.position = em - Vector3(0, 0.15, 0)
			for j in 10:
				var c := _cilindro(pilha, 0.045, [Color(0.8, 0.1, 0.12), Color(0.95, 0.92, 0.85)][j % 2], 0.012)
				c.position = Vector3(sin(j * 2.0) * 0.003, 0.006 + j * 0.0125, 0)
			_expostos.append([pilha, i])
			continue
		var n := Coisas.modelo(PREMIOS[i][0])
		no.add_child(n)
		n.position = em
		if PREMIOS[i][0] == "pipoca":
			n.position.y = 1.0175 + 0.077
		elif PREMIOS[i][0] == "algodao_doce":
			n.position.y = 1.0175 + 0.155
		_expostos.append([n, i])


# ---------------------------------------------------------------- medidas

## Ponto no painel dos furos (u = lado, w = subindo o painel, h = para fora), no espaço da máquina.
static func plano(u: float, w: float, h := 0.0) -> Vector3:
	return Vector3(u, 0.72 + 0.88 * w / W + 0.672 * h, -(0.6 + 0.8 * w / W - 0.74 * h))


## Onde a bolinha cai: ângulo e força → [u, w, pontos].
static func cai_em(ang: float, f: float) -> Array:
	var u := tan(ang) * 2.5
	var k := 0
	while absf(u) > 0.33 and k < 6:   # tabela da lateral
		u = signf(u) * 0.66 - u
		k += 1
	var w := lerpf(-0.12, 1.34, clampf(f, 0.0, 1.0))
	if w > 1.17:   # forte demais: bate no fundo e volta
		w = 1.17 - (w - 1.17) * 4.0
	for a in ANEIS:
		if Vector2(u - a[0], w - a[1]).length() < float(a[2]):
			return [u, w, a[3]]
	return [u, w, 10]


## O mesmo sorteio em todos os PCs: [quando, furo, quanto fica de fora].
static func agenda(seme: int) -> Array:
	var r := RandomNumberGenerator.new()
	r.seed = seme
	var o: Array = []
	var t := 1.2
	var ult := -1
	while t < T_TOUPEIRA - 1.0:
		var f := r.randi() % 5
		if f == ult:
			f = (f + 1 + r.randi() % 4) % 5
		ult = f
		o.append([t, f, lerpf(1.25, 0.72, t / T_TOUPEIRA)])
		t += lerpf(0.95, 0.5, t / T_TOUPEIRA) * r.randf_range(0.75, 1.2)
	return o


# ---------------------------------------------------------------- jogar

func _perto() -> String:
	var p: Vector3 = lobby.player.global_position
	for n in maqs:
		var m: Dictionary = maqs[n]
		var pe: Vector3 = (m.no as Node3D).global_transform * Vector3(0, 0, PE[m.tipo])
		if Vector2(p.x - pe.x, p.z - pe.z).length() < 0.62:
			return n
	return ""


func opcao() -> Dictionary:
	if minha != "":
		return {"hint": _dica(), "act": sai}
	if not lobby.my_seat.is_empty() or lobby.held != null:
		return {}
	var p: Vector3 = lobby.player.global_position
	if absf(p.x - BALCAO.x) < 1.1 and p.z > 6.3 and p.z < BALCAO.z:
		var k := _mira_premio()
		if k >= 0:
			return {"hint": _monta("[F] %s: %d tíquetes", [tr(PREMIOS[k][2]), PREMIOS[k][1]]), "act": troca.bind(k)}
		return {}
	var n := _perto()
	if n == "":
		return {}
	if int(maqs[n].dono) != 0:
		return {"hint": "Ocupada", "act": func(): pass}
	return {"hint": _monta("[F] Jogar %s: %d fichas", [tr(NOME[maqs[n].tipo]), PRECO[maqs[n].tipo]]), "act": entra.bind(n)}


func _monta(f: String, v: Array) -> String:
	return tr(f) % v


func _dica() -> String:
	match str(maqs[minha].tipo):
		"bolas": return "Segure o clique e solte   [F] Sair"
		"toupeira": return "Clique: bater   [F] Sair"
		"garra": return "[W][A][S][D] Mover   Clique: descer   [F] Sair"
	return "Clique: bater   [F] Sair"


func jogando() -> bool:
	return minha != ""


func eu() -> int:
	return 1 if Net.mode == Net.Mode.SOLO else multiplayer.get_unique_id()


func entra(n: String) -> void:
	var m: Dictionary = maqs[n]
	if minha != "" or int(m.dono) != 0:
		return
	if Settings.fichas < int(PRECO[m.tipo]):
		lobby.toys.popup(tr("Faltam fichas"), lobby.player.global_position + Vector3(0, 1.5, 0), Color(1, 0.6, 0.5))
		return
	Settings.set_fichas(Settings.fichas - int(PRECO[m.tipo]))
	lobby._equip("")
	if lobby.third:
		lobby._toggle_view()
	minha = n
	m.dono = eu()
	pontos = 0
	_forca = -1.0
	_cd = 0.4
	_som("moedas", m)
	lobby.player.global_position = _pe(m) + Vector3(0, lobby.player.global_position.y, 0)
	lobby.player.velocity = Vector3.ZERO
	lobby.yaw = 0.0 + PI   # as máquinas ficam na parede sul
	match str(m.tipo):
		"bolas":
			restam = 9
			lobby.pitch = -0.1
			_mao("bola")
		"toupeira":
			var s := randi() % 1000000
			_comeca_toupeira(m, s)
			_avisa(["seme", n, s])
			lobby.pitch = -0.5
			_mao("marreta")
		"garra":
			_t = T_GARRA
			lobby.pitch = -0.05
		"forca":
			restam = 1
			_t = 0.0
			lobby.pitch = -0.1
			_mao("marretona")
	_avisa(["entra", n])
	_placar(m, 0)


func _pe(m: Dictionary) -> Vector3:
	var p: Vector3 = (m.no as Node3D).global_transform * Vector3(0, 0, PE[m.tipo])
	return Vector3(p.x, 0, p.z)


func sai() -> void:
	if minha == "":
		return
	var n := minha
	minha = ""
	maqs[n].dono = 0
	if lobby.held != null and lobby.held.has_meta("parque"):
		lobby.held.queue_free()
		lobby.held = null
		lobby.toon.carry = null
	lobby.toon.carry_vira = 0.0
	_avisa(["sai", n])


## Acabou o jogo: tíquetes na mão.
func _ganha(v: int) -> void:
	var m: Dictionary = maqs[minha]
	sai()
	if v > 0:
		Settings.set_tiquetes(Settings.tiquetes + v)
		_som("sino", m)
		lobby.toys.popup("+%d %s" % [v, tr("tíquetes")], (m.no as Node3D).global_transform * Vector3(0, 1.55, 0.6), Color(1, 0.88, 0.4))
		if v >= 20:
			lobby.crowd((m.no as Node3D).global_position, ["palmas"], 5.0)
	else:
		lobby.toys.popup(tr("Quase!"), (m.no as Node3D).global_transform * Vector3(0, 1.55, 0.6), Color(1, 0.7, 0.6))


## O que fica na mão enquanto joga: bola ou martelo (a pegada de cada um está em pegada.gd).
static func na_mao(q: String) -> Node3D:
	var n: Node3D
	if q == "bola":
		var mi := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 0.036
		s.height = 0.072
		mi.mesh = s
		mi.material_override = _mat_bola()
		n = mi
	else:
		n = modelo(q)
	n.set_meta("coisa_parque", q)
	n.set_meta("parque", true)
	n.set_meta("pega", {"formas": [[Vector3.ZERO, Vector3.ZERO, 0.036]], "jeito": "bola"} if q == "bola"
		else {"formas": [[Vector3(0, -0.04, 0), Vector3(0, 0.05, 0), 0.0135 if q == "marreta" else 0.017]], "jeito": "lado"})
	return n


static func _mat_bola() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.62, 0.36, 0.17)
	m.roughness = 0.35
	return m


func _mao(q: String) -> void:
	lobby._hold(na_mao(q))


func estado() -> String:
	return "m:" + str(lobby.held.get_meta("coisa_parque")) if lobby.held != null and lobby.held.has_meta("coisa_parque") else ""


static func do_estado(it: String) -> Node3D:
	return na_mao(it.substr(2)) if it.substr(2) in ["bola", "marreta", "marretona"] else null


## Botão do mouse (true = era para a máquina).
func clica(ev: InputEventMouseButton) -> bool:
	if minha == "":
		return false
	if ev.button_index != MOUSE_BUTTON_LEFT:
		return true
	var m: Dictionary = maqs[minha]
	match str(m.tipo):
		"bolas":
			if ev.pressed and restam > 0 and _cd <= 0.0:
				_forca = 0.0
			elif not ev.pressed and _forca >= 0.0:
				var olha := -(m.no as Node3D).global_basis.z.normalized()
				var d: Vector3 = -lobby.camera.global_basis.z
				d.y = 0.0
				var ang := clampf(olha.signed_angle_to(d.normalized(), Vector3.DOWN) + randfn(0.0, 0.003), -0.3, 0.3)
				var f := clampf(_vai_vem() + randfn(0.0, 0.006), 0.0, 1.0)
				_forca = -1.0
				_cd = 0.75
				restam -= 1
				lobby._throw_anim()
				if lobby.held != null:
					lobby.held.visible = false
				_bola(m, ang, f, true)
				_avisa(["bola", minha, ang, f])
		"toupeira":
			if ev.pressed and _cd <= 0.0:
				_bate()
		"garra":
			if ev.pressed and float(m.fase) == 0.0:
				_desce(m)
		"forca":
			if ev.pressed and restam > 0 and _cd <= 0.0:
				restam = 0
				var f := _agulha()
				_cd = 3.0
				lobby.toon.carry_vira = 1.4
				Net.after(self, 0.32, func():
					lobby.toon.carry_vira = -2.2
					_avisa(["bate", m.nome, 9]))
				Net.after(self, 0.46, func():
					_sobe(m, f, true)
					_avisa(["forca", m.nome, f]))
	return true


## A força sobe e desce enquanto segura.
func _vai_vem() -> float:
	return 1.0 - absf(fmod(_forca, 2.0) - 1.0)


func _agulha() -> float:
	return pow(0.5 - 0.5 * cos(_t * 4.6), 1.4)


# ---------------------------------------------------------------- bolinhas

func _bola(m: Dictionary, ang: float, f: float, meu: bool, de := 0.55) -> void:
	var mi := MeshInstance3D.new()
	var s := SphereMesh.new()
	s.radius = 0.036
	s.height = 0.072
	mi.mesh = s
	mi.material_override = _mat_bola()
	(m.no as Node3D).add_child(mi)
	mi.position = Vector3(0, 0.74, 1.3)
	m.bolas.append({"no": mi, "ang": ang, "f": f, "t": 0.0, "r": cai_em(ang, f), "meu": meu, "fase": 0})
	_som("bola", m, -6.0)


func _rola(m: Dictionary, delta: float) -> void:
	for i in range(m.bolas.size() - 1, -1, -1):
		var b: Dictionary = m.bolas[i]
		b.t += delta
		var no: MeshInstance3D = b.no
		var v := lerpf(1.7, 4.2, b.f)
		var t1 := 1.75 / v
		var t2 := lerpf(0.34, 0.5, b.f)
		if b.t < t1:   # pista
			var d: float = b.t * v
			var x := tan(float(b.ang)) * d
			if absf(x) > 0.324:
				x = signf(x) * 0.648 - x
			var z := 1.3 - d
			var y := 0.70 + (1.35 - z) / 1.6 * 0.05 if z > -0.25 else 0.75 + 0.18 * pow((-0.25 - z) / 0.2, 1.7)
			no.position = Vector3(clampf(x, -0.324, 0.324), y + 0.036, z)
			no.rotate_object_local(Vector3.RIGHT, -v * delta / 0.036)
		elif b.t < t1 + t2:   # pulo
			var k: float = (b.t - t1) / t2
			var x0 := clampf(tan(float(b.ang)) * 1.75, -0.324, 0.324)
			var a := Vector3(x0, 0.968, -0.45)
			no.position = a.lerp(plano(b.r[0], b.r[1], 0.036), k) + Vector3(0, sin(k * PI) * lerpf(0.08, 0.3, b.f), 0)
		else:
			if b.fase == 0:
				b.fase = 1
				_som("quique", m, -8.0)
			var k: float = clampf((b.t - t1 - t2) / 0.5, 0.0, 1.0)
			var pt := int(b.r[2])
			var h: Vector2 = Vector2(b.r[0] * 0.3, 0.01) if pt == 10 else BURACO[pt]
			if pt == 100:
				h.x *= signf(b.r[0])
			var some := smoothstep(0.75, 1.0, k)
			no.position = plano(lerpf(b.r[0], h.x, smoothstep(0.0, 0.8, k)), lerpf(b.r[1], h.y, k * k), 0.036 - some * 0.1)
			if k >= 1.0:
				no.queue_free()
				m.bolas.remove_at(i)
				_som("cacapa" if pt < 50 else "sino", m, -4.0)
				_placar(m, int(m.get("pts", 0)) + pt)
				lobby.toys.popup(str(pt), (m.no as Node3D).global_transform * plano(h.x, h.y + 0.1, 0.12), Color(1, 0.9, 0.4))
				if b.meu:
					pontos += pt
					if restam <= 0 and m.bolas.is_empty() and minha == m.nome:
						_ganha(pontos / 20)


# ---------------------------------------------------------------- toupeiras

func _comeca_toupeira(m: Dictionary, s: int) -> void:
	m.agenda = agenda(s)
	for a in m.agenda:
		a.append(-1.0)   # quando apanhou
	m.t = 0.0


func _bate() -> void:
	var m: Dictionary = maqs[minha]
	_cd = 0.24
	var f := _furo_na_mira(m)
	lobby.toon.carry_vira = -1.9
	m["golpe"] = f
	m["golpe_t"] = 0.2
	_avisa(["bate", minha, f])
	Net.after(self, 0.09, func():
		if minha != m.nome:
			return
		for i in m.agenda.size():
			var a: Array = m.agenda[i]
			if a[1] == f and a[3] < 0.0 and m.t > a[0] and m.t < a[0] + a[2] + 0.12:
				_acerta(m, i)
				pontos += 1
				_avisa(["acerta", m.nome, i])
				return
		_som("madeira", m, -10.0))


func _furo_na_mira(m: Dictionary) -> int:
	var t: Transform3D = (m.no as Node3D).global_transform.affine_inverse()
	var o: Vector3 = t * (lobby.camera.global_position as Vector3)
	var d: Vector3 = t.basis * (-lobby.camera.global_basis.z as Vector3)
	var p := o + d * maxf(0.0, (0.95 - o.y) / minf(d.y, -0.05))
	var melhor := 0
	for i in 5:
		if Vector2(p.x, p.z).distance_to(FUROS[i]) < Vector2(p.x, p.z).distance_to(FUROS[melhor]):
			melhor = i
	return melhor


func _acerta(m: Dictionary, i: int) -> void:
	m.agenda[i][3] = m.t
	_placar(m, int(m.get("pts", 0)) + 1)
	_som("bonk", m, -4.0)
	lobby.toys.popup("+1", (m.no as Node3D).global_transform * Vector3(FUROS[m.agenda[i][1]].x, 1.5, -0.25), Color(1, 0.9, 0.4))


func _toupeiras(m: Dictionary, delta: float) -> void:
	if m.t > T_TOUPEIRA + 1.0:
		return
	m.t += delta
	var sobe := [0.0, 0.0, 0.0, 0.0, 0.0]
	var amassa := [0.0, 0.0, 0.0, 0.0, 0.0]
	for a in m.agenda:
		var k: float = m.t - a[0]
		if k < 0.0 or k > a[2] + 0.3:
			continue
		var y := smoothstep(0.0, 0.12, k) * (1.0 - smoothstep(a[2] - 0.12, a[2] + 0.08, k))
		if a[3] >= 0.0:
			var q: float = m.t - a[3]
			y = maxf(0.0, y) if q < 0.0 else (1.0 - smoothstep(0.08, 0.22, q))
			amassa[a[1]] = 1.0 - smoothstep(0.1, 0.25, q)
		sobe[a[1]] = maxf(sobe[a[1]], y)
	for i in 5:
		var t: Node3D = m.top[i]
		t.visible = sobe[i] > 0.01
		t.position.y = 0.72 + 0.215 * sobe[i]
		t.scale = Vector3(1.0 + 0.18 * amassa[i], 1.0 - 0.4 * amassa[i], 1.0 + 0.18 * amassa[i])
	if m.t > T_TOUPEIRA and minha == m.nome:
		_ganha(pontos / 2)


# ---------------------------------------------------------------- garra

func _desce(m: Dictionary) -> void:
	# onde a garra vai fechar: quanto mais no meio do bicho, maior a chance
	var pega := -1
	var perto := 0.13
	for i in m.bichos.size():
		var b: Dictionary = m.bichos[i]
		if b.volta > 0.0:
			continue
		var d := Vector2(b.no.position.x - m.g.x, b.no.position.z - m.g.z).length()
		if d < perto:
			perto = d
			pega = i
	var solta := 0.0   # 0 = chega; senão, em que altura escapa
	if pega >= 0 and randf() > lerpf(0.95, 0.2, clampf(perto / 0.13, 0.0, 1.0)):
		solta = randf_range(0.25, 0.8)
	_garra_vai(m, m.g, pega, solta)
	_avisa(["garra", m.nome, m.g.x, m.g.z, pega, solta])


func _garra_vai(m: Dictionary, g: Vector3, pega: int, solta: float) -> void:
	m.g = Vector3(g.x, 1.52, g.z)
	m["de"] = m.g
	m["pega"] = pega
	m["solta"] = solta
	m.fase = 0.001
	_som("porta_mola", m, -10.0)


func _garras(m: Dictionary, delta: float) -> void:
	for b in m.bichos:
		if b.volta > 0.0:
			b.volta -= delta
			if b.volta <= 0.0:
				b.no.transform = b.casa
				b.no.visible = true
	if m.nome == minha and m.fase == 0.0:
		var v := Vector2.ZERO
		if Teclas.segura(KEY_A): v.x -= 1
		if Teclas.segura(KEY_D): v.x += 1
		if Teclas.segura(KEY_W): v.y -= 1
		if Teclas.segura(KEY_S): v.y += 1
		m.g.x = clampf(m.g.x + v.x * delta * 0.3, -0.34, 0.34)
		m.g.z = clampf(m.g.z + v.y * delta * 0.3, -0.34, 0.34)
		_t -= delta
		if _t <= 0.0:
			_desce(m)
	if m.fase > 0.0:
		var t0: float = m.fase
		m.fase += delta
		var t: float = m.fase
		var fundo := 1.52 - 0.36
		if t < 1.3:
			m.g.y = lerpf(1.52, fundo, smoothstep(0.0, 1.3, t))
			m.abre = 1.0
		elif t < 1.8:
			m.abre = 1.0 - smoothstep(1.3, 1.75, t)
		elif t < 3.0:
			m.g.y = lerpf(fundo, 1.52, smoothstep(1.8, 3.0, t))
		elif t < 4.4:
			var k := smoothstep(3.0, 4.4, t)
			m.g.x = lerpf(m.de.x, -0.3, k)
			m.g.z = lerpf(m.de.z, 0.3, k)
		elif t < 4.8:
			m.abre = smoothstep(4.4, 4.6, t)
		if m.pega >= 0:
			var b: Dictionary = m.bichos[m.pega]
			var escapa: float = 1.8 + m.solta * 2.4
			if m.solta > 0.0 and t > escapa:
				if t0 <= escapa:
					_som("queda", m, -14.0)
				b.no.position.y = maxf(b.casa.origin.y, b.no.position.y - delta * 1.6)
				if b.no.position.x < -0.05 and b.no.position.z > 0.0:
					b.no.position = Vector3(-0.02, b.no.position.y, b.no.position.z)
			elif t > 1.6 and t < 4.5:
				b.no.position = Vector3(m.g.x, m.g.y - 0.24, m.g.z)
				b.no.rotation.z = sin(t * 7.0) * 0.06
			elif t >= 4.5 and b.volta <= 0.0 and m.solta == 0.0:
				b.no.position.y -= delta * 1.9
				if b.no.position.y < 0.7:
					b.no.visible = false
					b.volta = 45.0
					_som("cacapa", m)
					if minha == m.nome:   # o prêmio vem para a mão
						sai()
						lobby.coisas.na_mao(b.tipo)
						_som("sino", m)
						lobby.crowd((m.no as Node3D).global_position, ["palmas"], 5.0)
		if t > 5.4:
			m.fase = 0.0
			m.abre = 1.0
			m.g = Vector3(0.1, 1.52, 0.0)
			if m.pega >= 0 and m.bichos[m.pega].volta <= 0.0:
				var b: Dictionary = m.bichos[m.pega]
				create_tween().tween_property(b.no, "transform", b.casa, 0.6)
			if minha == m.nome:
				_ganha(2)   # não veio nada: consolo
	_monta_garra(m)


func _monta_garra(m: Dictionary) -> void:
	var g: Node3D = m.garra
	g.position = m.g
	m.cabo.position = Vector3(m.g.x, (m.g.y + 1.69) / 2, m.g.z)
	m.cabo.scale.y = maxf(0.01, 1.69 - m.g.y)
	m.trave.position = Vector3(0, 1.69, m.g.z)
	for k in 3:
		var d := g.find_child("Dedo%d" % k, true, false) as Node3D
		if d != null:
			var a := TAU * k / 3.0
			d.basis = Basis(Vector3(sin(a), 0, cos(a)), lerpf(-0.05, 0.42, m.abre))


# ---------------------------------------------------------------- martelo da força

func _sobe(m: Dictionary, f: float, meu: bool) -> void:
	_som("bonk", m, 0.0)
	_som("queda", m, -6.0)
	var d: Node3D = m.disco
	var alto := lerpf(0.45, 2.74, f)
	var tw := create_tween()
	tw.tween_property(d, "position:y", alto, 0.25 + 0.45 * f).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_OUT)
	tw.tween_callback(func():
		if f >= 0.93:
			_som("gongo", m, 0.0)
			lobby.crowd((m.no as Node3D).global_position, ["palmas"], 6.0)
		if meu and minha == m.nome:
			_ganha(int(f * 7.0) + (13 if f >= 0.93 else 0)))
	tw.tween_property(d, "position:y", 0.3, 0.3 + 0.4 * f).set_trans(Tween.TRANS_QUAD).set_ease(Tween.EASE_IN)


# ---------------------------------------------------------------- balcão

func _mira_premio() -> int:
	var c: Camera3D = lobby.camera
	var melhor := -1
	var nota := 0.955
	for e in _expostos:
		var d := (((e[0] as Node3D).global_position - c.global_position).normalized()).dot(-c.global_basis.z)
		if d > nota:
			nota = d
			melhor = e[1]
	return melhor


func troca(k: int) -> void:
	var p: Array = PREMIOS[k]
	if Settings.tiquetes < int(p[1]):
		lobby.toys.popup(tr("Faltam tíquetes"), BALCAO + Vector3(0, 1.25, -0.6), Color(1, 0.6, 0.5))
		return
	Settings.set_tiquetes(Settings.tiquetes - int(p[1]))
	lobby._play_at(Sfx.get_sound("sino"), BALCAO + Vector3(0, 1, 0))
	if p[0] == "fichas":
		Settings.set_fichas(Settings.fichas + 100)
	else:
		lobby.coisas.na_mao(p[0])


# ---------------------------------------------------------------- quadro a quadro

func _process(delta: float) -> void:
	if lobby == null or lobby.player == null:
		return
	_cd -= delta
	for n in maqs:
		var m: Dictionary = maqs[n]
		match str(m.tipo):
			"bolas":
				if not m.bolas.is_empty():
					_rola(m, delta)
			"toupeira": _toupeiras(m, delta)
			"garra": _garras(m, delta)
	if minha != "":
		var m: Dictionary = maqs[minha]
		if lobby.stunned:
			sai()
		else:
			lobby.yaw = PI + clampf(wrapf(lobby.yaw - PI, -PI, PI), -0.9, 0.9)
			if _forca >= 0.0:
				_forca += delta * 0.85
			if m.tipo == "forca":
				_t += delta
				if restam > 0:
					lobby.toon.carry_vira = 0.0
			elif m.tipo == "bolas" and lobby.held != null and restam > 0 and _cd <= 0.15:
				lobby.held.visible = true
			elif m.tipo == "toupeira":
				m["golpe_t"] = float(m.get("golpe_t", 0.0)) - delta
				if m.golpe_t <= 0.0:
					lobby.toon.carry_vira = 0.35
	_tela()


## Onde a mão fica enquanto joga (mundo), ou INF.
func mao(i: int) -> Vector3:
	if minha == "":
		return Vector3.INF
	var m: Dictionary = maqs[minha]
	var t: Transform3D = (m.no as Node3D).global_transform
	match str(m.tipo):
		"toupeira":
			if i == 1:
				var f: Vector2 = FUROS[int(m.golpe) if float(m.get("golpe_t", 0.0)) > 0.0 else _furo_na_mira(m)]
				if float(m.get("golpe_t", 0.0)) > 0.0:   # a cabeça da marreta cai em cima do furo
					return t * Vector3(f.x, 1.06, f.y) + lobby.toon.global_basis.z.normalized() * 0.36
				return t * (Vector3(0.2 + f.x * 0.35, 1.04, 0.42 + f.y * 0.3))
		"garra":   # alavanca e botão
			return t * (Vector3(0.086, 0.905, 0.56) if i == 0 else Vector3(0.29, 0.83, 0.57))
		"forca":
			if i == 1:
				return t * (Vector3(0.24, 0.85, 1.0) if restam > 0 or _cd > 2.68 else Vector3(0.03, 0.6, 1.02))
			if lobby.toon.carry != null:
				return lobby.toon.carry.global_transform * Vector3(0, 0.16, 0)
	return Vector3.INF


func _placar(m: Dictionary, v: int) -> void:
	m["pts"] = v
	if m.get("placar") != null:
		m.placar.text = str(v)


func _som(s: String, m: Dictionary, vol := -2.0) -> void:
	lobby._play_at(Sfx.get_sound(s), (m.no as Node3D).global_transform * Vector3(0, 0.9, 0.2), 0.0, vol)


## Barra de força, bolas ou tempo e os tíquetes.
func monta_tela(layer: CanvasLayer) -> void:
	_hud = Control.new()
	_hud.set_anchors_preset(Control.PRESET_CENTER_BOTTOM)
	_hud.position = Vector2(-130, -190)
	_hud.mouse_filter = Control.MOUSE_FILTER_IGNORE
	layer.add_child(_hud)
	_hud.draw.connect(_desenha)
	_lbl = Label.new()
	_lbl.add_theme_font_override("font", UITema.title_font())
	_lbl.add_theme_font_size_override("font_size", 26)
	_lbl.add_theme_constant_override("outline_size", 8)
	_lbl.custom_minimum_size = Vector2(260, 0)
	_lbl.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_lbl.position.y = -40
	_hud.add_child(_lbl)


func _tela() -> void:
	if _hud == null:
		return
	var p: Vector3 = lobby.player.global_position
	var balcao: bool = absf(p.x - BALCAO.x) < 1.3 and p.z > 6.1 and p.z < 8.8
	_hud.visible = minha != "" or balcao
	if not _hud.visible:
		return
	if minha == "":
		_lbl.text = "%s: %d" % [tr("Tíquetes"), Settings.tiquetes]
	else:
		var m: Dictionary = maqs[minha]
		match str(m.tipo):
			"bolas": _lbl.text = "%d   %s" % [pontos, "● ".repeat(restam)]
			"toupeira": _lbl.text = "%d   %d s" % [pontos, maxi(0, ceili(T_TOUPEIRA - m.t))]
			"garra": _lbl.text = "%d s" % maxi(0, ceili(_t)) if m.fase == 0.0 else ""
			"forca": _lbl.text = ""
	_hud.queue_redraw()


func _desenha() -> void:
	if minha == "":
		return
	var tipo := str(maqs[minha].tipo)
	var v := -1.0
	if tipo == "bolas" and _forca >= 0.0:
		v = _vai_vem()
	elif tipo == "forca" and restam > 0:
		v = _agulha()
	if v < 0.0:
		return
	_hud.draw_style_box(_caixa(Color(0.05, 0.03, 0.05, 0.75)), Rect2(0, 0, 260, 22))
	if tipo == "forca":
		_hud.draw_style_box(_caixa(Color(0.35, 0.85, 0.35, 0.9)), Rect2(260 * 0.93 - 4, 3, 260 * 0.07, 16))
	_hud.draw_style_box(_caixa(Color(1, 0.35, 0.2).lerp(Color(1, 0.85, 0.25), v)), Rect2(4, 5, maxf(12.0, 250 * v), 12))


func _caixa(c: Color) -> StyleBoxFlat:
	var s := StyleBoxFlat.new()
	s.bg_color = c
	s.set_corner_radius_all(8)
	return s


# ---------------------------------------------------------------- bichos (quem hospeda decide)

func bicho_joga(n: Node3D, nome: String) -> void:
	if not maqs.has(nome) or int(maqs[nome].dono) != 0 or Net.is_client():
		return
	var m: Dictionary = maqs[nome]
	m.dono = -1
	_placar(m, 0)
	_avisa(["entra", nome])
	for k in 5:
		await get_tree().create_timer(1.5).timeout
		if not is_instance_valid(n) or n.down or n.prog.get("tipo", "") != "parque:" + nome or int(m.dono) != -1:
			break
		n.toon.gesto("jogar", 0.35, (m.no as Node3D).global_transform * Vector3(0, 1.0, -0.4))
		var a := randfn(0.0, 0.05)
		var f := clampf(randfn(0.52, 0.14), 0.1, 0.95)
		_bola(m, a, f, false)
		_avisa(["bola", nome, a, f])
	if int(m.dono) == -1:
		m.dono = 0
		_avisa(["sai", nome])


# ---------------------------------------------------------------- rede

func _avisa(d: Array) -> void:
	Net.lobby_event_send("parque", d)


func evento(d: Array, de: int) -> void:
	if d.size() < 2 or not d[0] is String or not d[1] is String or not maqs.has(d[1]):
		return
	for i in range(2, d.size()):
		if not (d[i] is float or d[i] is int):
			return
	var m: Dictionary = maqs[d[1]]
	var t: Node3D = lobby.remotes[de].toon if lobby.remotes.has(de) else null
	match [d[0], m.tipo, d.size()]:
		["entra", _, 2]:
			if m.nome == minha:   # os dois ao mesmo tempo: fica quem tem o menor número
				if de > eu():
					return
				Settings.set_fichas(Settings.fichas + int(PRECO[m.tipo]))
				sai()
			m.dono = de
			_placar(m, 0)
		["sai", _, 2]:
			if int(m.dono) == de or int(m.dono) == -1:
				m.dono = 0
				if t != null:
					t.carry_vira = 0.0
		["bola", "bolas", 4]:
			if m.nome != minha and m.bolas.size() < 12:
				_bola(m, clampf(d[2], -0.3, 0.3), clampf(d[3], 0.0, 1.0), false)
				if t != null:
					t.gesto("jogar", 0.35, (m.no as Node3D).global_transform * Vector3(0, 1.0, -0.4))
		["seme", "toupeira", 3]:
			if m.nome != minha:
				_comeca_toupeira(m, int(d[2]))
		["acerta", "toupeira", 3]:
			if m.nome != minha and int(d[2]) >= 0 and int(d[2]) < m.agenda.size():
				_acerta(m, int(d[2]))
		["bate", _, 3]:
			if t != null:
				t.carry_vira = -1.9
				Net.after(t, 0.22 if m.tipo == "toupeira" else 1.2, func(): t.carry_vira = 0.0)
		["garra", "garra", 6]:
			if m.nome != minha:
				_garra_vai(m, Vector3(clampf(d[2], -0.34, 0.34), 1.52, clampf(d[3], -0.34, 0.34)), clampi(int(d[4]), -1, m.bichos.size() - 1), clampf(d[5], 0.0, 1.0))
		["forca", "forca", 3]:
			if m.nome != minha:
				_sobe(m, clampf(d[2], 0.0, 1.0), false)


## Alguém caiu da rede: a máquina dele fica livre.
func esquece(de: int) -> void:
	for n in maqs:
		if int(maqs[n].dono) == de:
			maqs[n].dono = 0
