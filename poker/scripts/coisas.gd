## Coisas pequenas do cenário: dá para pegar, arremessar, comer e beber. Banana comida deixa a casca: quem pisa escorrega.
## Cada uma tem um número; cada PC simula a queda e quem jogou diz onde parou. O que foi comido ou quebrado volta depois.
extends Node3D

const Sfx := preload("res://scripts/sfx.gd")
const Bebida := preload("res://scripts/bebida.gd")
const Brinquedos := preload("res://scripts/brinquedos.gd")
const Casa := preload("res://scripts/casa.gd")
const Chars := preload("res://scripts/characters.gd")
## nome, raio, comida (mordidas), bebida (tipo do bebida.gd, -1 = não), vidro, formato
const TIPOS := {
	"maca": ["Maçã", 0.045, 3, -1, false], "maca_verde": ["Maçã verde", 0.045, 3, -1, false], "laranja": ["Laranja", 0.045, 3, -1, false],
	"banana": ["Banana", 0.04, 3, -1, false], "pao": ["Pão", 0.04, 3, -1, false], "rosquinha": ["Rosquinha", 0.03, 3, -1, false],
	"algodao_doce": ["Algodão-doce", 0.06, 3, -1, false], "pipoca": ["Pipoca", 0.06, 4, -1, false], "amendoim": ["Amendoim", 0.035, 4, -1, false],
	"copo_uisque": ["Uísque", 0.04, 0, 3, true], "copo_limonada": ["Limonada", 0.045, 0, 7, true], "jarra": ["Jarra de limonada", 0.08, 0, 7, true],
	"xicara": ["Café", 0.035, 0, 8, true],
	"chope": ["Chope", 0.045, 0, 10, true], "taca_vinho": ["Vinho", 0.04, 0, 0, true], "coquetel": ["Coquetel", 0.04, 0, 9, true],
	"hamburguer": ["Hambúrguer", 0.05, 3, -1, false], "batata_frita": ["Batata frita", 0.045, 3, -1, false], "pizza": ["Pizza", 0.05, 3, -1, false],
	"coxinha": ["Coxinha", 0.04, 3, -1, false], "pudim": ["Pudim", 0.05, 3, -1, false], "casca_banana": ["Casca de banana", 0.03, 0, -1, false],
	"pelucia_urso": ["Ursinho", 0.1, 0, -1, false], "pelucia_sapo": ["Sapinho", 0.1, 0, -1, false], "pelucia_coelho": ["Coelhinho", 0.1, 0, -1, false],
	"pelucia_polvo": ["Polvinho", 0.1, 0, -1, false], "pelucia_abacaxi": ["Abacaxi de óculos", 0.1, 0, -1, false]}
const VOLTA := 40.0
const MAX_SOLTAS := 40          # cascas e pelúcias espalhadas

var lobby: Node3D
var lista := {}                 # id → {tipo, casa (Transform3D ou null), corpo, estado: "casa"|"mao"|"solta"|"some", dono, volta, passo}
var minha := ""                 # o que está na minha mão
var _n := 0
var _t := 0.0
var _cd := 0.0


func setup(l: Node3D) -> void:
	lobby = l
	# cantos de conversa: copo, copo e amendoim em cada mesinha (0,8 do tamanho)
	var k := 0
	for c in [Vector3(-4.9, 0, -5.3), Vector3(4.9, 0, -5.3), Vector3(-5.0, 0, 0.2), Vector3(4.9, 0, 0.2), Vector3(-4.6, 0, 4.2), Vector3(4.6, 0, 4.2)]:
		if absf(c.z) > 2.0:   # mesa do restaurante: quem põe a mesa é o garçom
			continue
		_poe("copo_uisque", c + Vector3(0.16, 0.467 - 0.128, -0.08))
		_poe(["xicara", "copo_uisque", "copo_limonada"][k % 3], c + Vector3(-0.12, [0.455, 0.467, 0.477][k % 3] - 0.128, -0.16))
		_poe(["amendoim", "rosquinha", "pipoca"][k % 3], c + Vector3(-0.22, [0.445, 0.447, 0.497][k % 3] - 0.128, 0.03))
		k += 1
	# fruteira da cozinha
	var m := Vector3(23.6, 0, 4.0)
	for q in [["maca", 0.06, 0.03, 0.7], ["maca_verde", -0.03, -0.075, 0.695], ["laranja", -0.08, 0.035, 0.7], ["laranja", 0.0, 0.09, 0.7],
			["maca", -0.01, 0.0, 0.762], ["banana", 0.1, -0.05, 0.73], ["banana", 0.11, -0.01, 0.745]]:
		_poe(q[0], m + Vector3(-float(q[2]), float(q[3]) * 0.72 + 0.012, -float(q[1])), 1.2)
	_poe("rosquinha", m + Vector3(0.1, 0.63 - 0.174, 0.48))
	_poe("xicara", m + Vector3(-0.12, 0.637 - 0.174, 0.45))
	_poe("xicara", m + Vector3(0.12, 0.637 - 0.174, -0.45))
	# piquenique
	var p := Vector3(-24.2, 0, -16.6)
	for q in [["pao", -0.16, 0.0, 0.79, 0.3], ["pao", -0.08, 0.02, 0.79, -0.3], ["pao", -0.12, -0.03, 0.835, 1.0], ["jarra", 0.14, 0.03, 0.797, 0.0],
			["copo_limonada", 0.08, -0.1, 0.757, 0.0], ["copo_limonada", 0.24, -0.1, 0.757, 0.0], ["banana", 0.42, 0.1, 0.725, 0.5], ["maca", 0.45, -0.12, 0.745, 0.0]]:
		_poe(q[0], p + Vector3(q[1], float(q[3]) - 0.272, -float(q[2])), q[4])


## Vidro que quase some de frente e aparece nas bordas: a cor da bebida passa.
static var _vidro_m: ShaderMaterial
static func _vidro() -> ShaderMaterial:
	if _vidro_m == null:
		var s := Shader.new()
		s.code = """shader_type spatial;
render_mode cull_back, depth_draw_never;
void fragment() {
	float b = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.2);
	ALBEDO = vec3(0.86, 0.93, 1.0); ROUGHNESS = 0.05; SPECULAR = 0.7;
	ALPHA = mix(0.045, 0.6, b);
}"""
		_vidro_m = ShaderMaterial.new()
		_vidro_m.shader = s
		_vidro_m.render_priority = 1
	return _vidro_m


static func modelo(tipo: String, mordida := 0) -> Node3D:
	var f := "res://assets/models/coisa_%s%s.glb" % [tipo, "_%d" % mordida if mordida > 0 else ""]
	var n := Brinquedos.model(("coisa_" + tipo) + ("_%d" % mordida if mordida > 0 and ResourceLoader.exists(f) else ""))
	for mi in n.find_children("*", "MeshInstance3D", true, false):
		var me := (mi as MeshInstance3D).mesh
		for i in me.get_surface_count():
			var s := me.surface_get_material(i) as BaseMaterial3D
			if s != null and s.resource_name == "vidro":
				me.surface_set_material(i, _vidro())
	return n


func _poe(tipo: String, em: Vector3, giro := 0.0) -> void:
	var id := "c%d" % lista.size()
	_nova(id, tipo, Transform3D(Basis(Vector3.UP, giro), em))
	lista[id].casa = Transform3D(Basis(Vector3.UP, giro), em)


func _nova(id: String, tipo: String, onde: Transform3D) -> Dictionary:
	var b := RigidBody3D.new()
	b.mass = 0.25
	b.collision_layer = 0
	b.collision_mask = 1 | 8
	b.continuous_cd = true
	b.contact_monitor = true
	b.max_contacts_reported = 2
	b.linear_damp = 0.2
	b.angular_damp = 2.5
	var pm := PhysicsMaterial.new()
	pm.bounce = 0.35 if tipo.begins_with("pelucia") else 0.15
	pm.friction = 0.9
	b.physics_material_override = pm
	var cs := CollisionShape3D.new()
	var r: float = TIPOS[tipo][1]
	if tipo == "casca_banana":
		var cx := BoxShape3D.new()
		cx.size = Vector3(0.16, 0.02, 0.16)
		cs.shape = cx
		cs.position.y = 0.012
	elif tipo in ["banana", "pao"]:
		var cap := CapsuleShape3D.new()
		cap.radius = 0.028
		cap.height = 0.17
		cs.shape = cap
		cs.rotation.z = PI / 2
	elif TIPOS[tipo][4] or tipo in ["pipoca", "amendoim"]:
		var cil := CylinderShape3D.new()
		cil.radius = 0.04
		cil.height = {"jarra": 0.18, "chope": 0.12, "taca_vinho": 0.164, "coquetel": 0.126, "copo_limonada": 0.1, "copo_uisque": 0.08, "pipoca": 0.14, "amendoim": 0.036}.get(tipo, 0.056)
		cs.shape = cil
	else:
		var s := SphereShape3D.new()
		s.radius = r * (0.75 if tipo.begins_with("pelucia") else 1.0)
		cs.shape = s
	b.add_child(cs)
	b.add_child(modelo(tipo))
	add_child(b)
	b.global_transform = onde
	b.freeze = true
	var d := {"tipo": tipo, "casa": null, "corpo": b, "estado": "casa", "dono": 0, "volta": 0.0, "t": 0.0, "meu": false, "mordida": 0}
	lista[id] = d
	b.body_entered.connect(func(o: Node): _bateu(id, o))
	return d


func _eu() -> int:
	return 1 if Net.mode == Net.Mode.SOLO else multiplayer.get_unique_id()


# ---------------------------------------------------------------- pegar, largar, jogar, comer

## O que está na mira, ao alcance da mão.
func opcao() -> Dictionary:
	if lobby.held != null:
		return {"hint": "", "act": func(): _solta(false)} if minha != "" else {}
	if lobby.toys.holding >= 0 or lobby.stunned:
		return {}
	var o: Vector3 = lobby.camera.global_position
	var f: Vector3 = -lobby.camera.global_basis.z
	var melhor := ""
	var ma := 0.13
	for id in lista:
		var d: Dictionary = lista[id]
		if d.estado in ["mao", "some"]:
			continue
		var c: Vector3 = d.corpo.global_position
		if c.distance_to(lobby.player.global_position + Vector3(0, 0.8, 0)) > 1.9:
			continue
		var a := f.angle_to(c - o)
		if a < ma:
			ma = a
			melhor = id
	return {} if melhor == "" else {"hint": "[F] %s" % TIPOS[lista[melhor].tipo][0], "act": pega.bind(melhor)}


func pega(id: String) -> void:
	if not lista.has(id) or lista[id].estado in ["mao", "some"]:
		return
	var d: Dictionary = lista[id]
	lobby._hold(_na_mao(d))
	lobby.toon.carry_grip = 0.0
	minha = id
	_guarda(d, _eu())
	_avisa(["pega", id])
	lobby._play_at(Sfx.get_sound("tinido") if TIPOS[d.tipo][4] else Sfx.cartoon("guardar"), d.corpo.global_position, 0.3, -10.0)


func _na_mao(d: Dictionary) -> Node3D:
	var n := modelo(d.tipo, d.mordida)
	n.set_meta("coisa", str(d.tipo))
	n.set_meta("mordida", int(d.mordida))
	return n


func _guarda(d: Dictionary, dono: int) -> void:
	d.estado = "mao"
	d.dono = dono
	d.corpo.freeze = true
	d.corpo.collision_layer = 0
	d.corpo.visible = false


func dica() -> String:
	if minha == "":
		return ""
	var t: Array = TIPOS[lista[minha].tipo]
	if int(t[2]) > 0:
		return "Direito: comer   Clique: jogar"
	return "Direito: beber   Clique: jogar" if int(t[3]) >= 0 and lista[minha].mordida < 4 else "Clique: jogar"


## Clique: arremessa. F: larga devagar na frente.
func joga() -> void:
	_solta(true)


func _solta(forte: bool) -> void:
	if minha == "" or not lista.has(minha):
		return
	var id := minha
	var d: Dictionary = lista[id]
	var fwd: Vector3 = -lobby.camera.global_basis.z
	var olho: Vector3 = lobby.player.global_position + Vector3(0, lobby.EYE + 0.05, 0)
	var de: Vector3 = olho + fwd * 0.45
	var v: Vector3 = fwd * (9.5 if forte else 1.2) + Vector3(0, 1.8 if forte else 0.2, 0) + lobby.player.velocity * 0.5
	if not forte and lobby.held != null:
		de = lobby.held.global_position + fwd * 0.12
	_vazia_mao()
	if forte:
		lobby._throw_anim()
	_lanca(id, d.tipo, de, v, d.mordida, true)
	_avisa(["joga", id, d.tipo, de.x, de.y, de.z, v.x, v.y, v.z, d.mordida])


func _vazia_mao() -> void:
	minha = ""
	if lobby.held != null and is_instance_valid(lobby.held):
		lobby.held.queue_free()
	lobby.held = null
	lobby.toon.carry = null


func _lanca(id: String, tipo: String, de: Vector3, v: Vector3, mordida: int, meu: bool) -> void:
	if not lista.has(id):
		if lista.size() > 400:
			return
		_nova(id, tipo, Transform3D(Basis.IDENTITY, de))
	var d: Dictionary = lista[id]
	_veste(d, mordida)
	d.estado = "solta"
	d.dono = 0
	d.meu = meu
	d.t = 0.0
	d.volta = 0.0
	d["vivo"] = true
	d["vel"] = v.length()   # parede bem na frente: a batida vem antes do primeiro quadro
	d["vel0"] = v.length()
	var b: RigidBody3D = d.corpo
	b.visible = true
	b.global_transform = Transform3D(Basis.IDENTITY, de)
	b.collision_layer = 0
	b.freeze = false
	b.linear_velocity = v.limit_length(16.0)
	b.angular_velocity = Vector3(randf_range(-5, 5), randf_range(-5, 5), randf_range(-5, 5)) if v.length() > 3.0 else Vector3.ZERO
	if meu:
		b.add_collision_exception_with(lobby.player)
		Net.after(b, 0.5, func(): b.remove_collision_exception_with(lobby.player))


func _veste(d: Dictionary, mordida: int) -> void:
	if int(d.mordida) == mordida:
		return
	d.mordida = mordida
	if int(TIPOS[d.tipo][2]) == 3 and mordida < 3:
		d.corpo.get_child(1).queue_free()
		d.corpo.add_child(modelo(d.tipo, mordida))
		d.corpo.move_child(d.corpo.get_child(-1), 1)


## Botão direito: uma mordida ou um gole.
func usa() -> void:
	if minha == "" or _cd > 0.0 or lobby.stunned:
		return
	var id := minha
	var d: Dictionary = lista[id]
	var t: Array = TIPOS[d.tipo]
	if int(t[2]) == 0 and (int(t[3]) < 0 or d.mordida >= 4):
		return
	_cd = 1.25
	d.mordida += 1
	_avisa(["usa", id, d.mordida])
	if int(t[2]) == 0:
		lobby._sip(lobby.toon, int(t[3]))
		var k := int(t[3])
		Net.after(self, 0.8, func(): Bebida.beber(k))
		return
	_come(lobby.toon, d.tipo)
	Net.after(self, 0.55, func():
		if minha != id or lobby.held == null:
			return
		if d.mordida >= int(t[2]):
			var tipo: String = d.tipo
			_vazia_mao()
			_some(d)
			_avisa(["fim", id])
			if tipo == "banana":   # sobrou a casca
				_n += 1
				var novo := "p%d_%d" % [_eu(), _n]
				_nova(novo, "casca_banana", lobby.player.global_transform)
				_limpa_soltas()
				pega(novo)
				_avisa(["nova", novo, "casca_banana"])
		else:
			lobby._hold(_na_mao(d))
			lobby.toon.carry_grip = 0.0)


## Mordida de alguém: gesto, som e migalhas.
func _come(t: Node3D, tipo: String) -> void:
	t.gesto("beber", 0.95)
	Net.after(t, 0.5, func():
		var em: Vector3 = t.head.global_position - t.global_basis.z * 0.2 + Vector3(0, 0.0, 0)
		lobby._play_at(Sfx.get_sound("mordida_maca" if tipo in ["maca", "maca_verde"] else "mordida", 1.12), em, 0.9, -4.0)
		_migalhas(em, {"maca": Color(1, 0.95, 0.75), "maca_verde": Color(0.95, 1, 0.75), "laranja": Color(1, 0.6, 0.1), "algodao_doce": Color(1, 0.7, 0.85), "rosquinha": Color(1, 0.5, 0.7)}.get(tipo, Color(0.95, 0.8, 0.5)))
		t.humor("feliz", 1.5))


func _migalhas(em: Vector3, c: Color) -> void:
	var p := CPUParticles3D.new()
	p.amount = 9
	p.one_shot = true
	p.explosiveness = 1.0
	p.lifetime = 0.7
	p.direction = Vector3.UP
	p.spread = 70.0
	p.initial_velocity_min = 0.4
	p.initial_velocity_max = 1.1
	var m := SphereMesh.new()
	m.radius = 0.006
	m.height = 0.012
	m.radial_segments = 6
	m.rings = 3
	var mt := StandardMaterial3D.new()
	mt.albedo_color = c
	m.material = mt
	p.mesh = m
	add_child(p)
	p.global_position = em
	p.emitting = true
	Net.after(p, 1.5, p.queue_free)


func _some(d: Dictionary) -> void:
	d.estado = "some"
	d.dono = 0
	d.volta = VOLTA
	d.corpo.visible = false
	d.corpo.freeze = true


func _limpa_soltas() -> void:
	var velhas: Array = lista.keys().filter(func(k): return lista[k].casa == null and lista[k].estado == "solta")
	while velhas.size() > MAX_SOLTAS:
		var k: String = velhas.pop_front()
		lista[k].corpo.queue_free()
		lista.erase(k)


## Prêmio saindo de uma máquina: cai ali na frente.
func cria(tipo: String, de: Vector3, v: Vector3) -> void:
	_n += 1
	var id := "p%d_%d" % [_eu(), _n]
	_limpa_soltas()
	_lanca(id, tipo, de, v, 0, true)
	_avisa(["joga", id, tipo, de.x, de.y, de.z, v.x, v.y, v.z, 0])


## O garçom serviu: aparece parada na mesa. Devolve o id.
func serve(tipo: String, em: Vector3, giro: float) -> String:
	_n += 1
	var id := "s%d_%d" % [_eu(), _n]
	_limpa_soltas()
	_servida(id, tipo, em, giro)
	_avisa(["serve", id, tipo, em.x, em.y, em.z, giro])
	return id


func _servida(id: String, tipo: String, em: Vector3, giro: float) -> void:
	var d := _nova(id, tipo, Transform3D(Basis(Vector3.UP, giro), em))
	d.estado = "solta"
	lobby._play_at(Sfx.get_sound("tinido"), em, 0.3, -8.0)


func na_mao(tipo: String) -> void:
	_n += 1
	var id := "p%d_%d" % [_eu(), _n]
	_limpa_soltas()
	_nova(id, tipo, lobby.player.global_transform)
	_avisa(["nova", id, tipo])
	pega(id)


# ---------------------------------------------------------------- batidas e escorregões

func _bateu(id: String, o: Node) -> void:
	if not lista.has(id):
		return
	var d: Dictionary = lista[id]
	var b: RigidBody3D = d.corpo
	if d.estado != "solta" or not d.get("vivo", false):
		return
	d.vivo = false
	var forca: float = maxf(b.linear_velocity.length(), maxf(float(d.get("vel", 0.0)), float(d.get("vel0", 0.0))))   # a batida já freou (às vezes um quadro antes do aviso): vale a velocidade de antes
	var em := b.global_position
	if TIPOS[d.tipo][4] and (forca > 2.5 or d.t < 0.6 and forca > 1.6):   # vidro quebra
		lobby._play_at(Sfx.glass(), em, 0.5, -4.0)
		lobby._shatter.call_deferred(em, Bebida.caco(3))
		_some.call_deferred(d)
	elif o.has_method("knock"):   # acertou um bicho: susto, sem derrubar
		lobby._play_at(Sfx.get_sound("bonk"), em, 0.3, -6.0)
		if not o.down:
			o.toon.react("shock")
			if not Net.is_client() and randf() < 0.5:
				o.say(Chars.line(o.look, "tiro"), 1.6)
	else:
		lobby._play_at(Sfx.get_sound("quique"), em, 0.4, -14.0)


func _physics_process(delta: float) -> void:
	if lobby == null:
		return
	_cd -= delta
	_t -= delta
	if minha != "" and (lobby.held == null or not is_instance_valid(lobby.held) or not lobby.held.has_meta("coisa")):   # guardei outra coisa: ela volta ao lugar
		var id := minha
		minha = ""
		if lista.has(id):
			_some(lista[id])
			lista[id].volta = 3.0
			_avisa(["fim", id])
	for id in lista:
		var d: Dictionary = lista[id]
		if d.estado == "solta":
			var b: RigidBody3D = d.corpo
			if b.freeze:
				continue
			d.t += delta
			d["vel0"] = d.get("vel", 0.0)
			d["vel"] = b.linear_velocity.length()
			if b.global_position.y < Casa.chao(b.global_position) - 1.0 or Casa.sala_de(b.global_position) == "":
				_some(d)
			elif d.t > 0.5 and b.linear_velocity.length() < 0.06 or d.t > 6.0:
				b.freeze = true
				if d.tipo == "casca_banana":
					b.rotation = Vector3(0, b.rotation.y, 0)
				if d.meu:
					var q := b.global_basis.get_rotation_quaternion()
					var p := b.global_position
					_avisa(["para", id, p.x, p.y, p.z, q.x, q.y, q.z, q.w])
	_escorrega()
	if _t > 0.0:
		return
	_t = 0.3
	for id in lista.keys():
		var d: Dictionary = lista[id]
		if d.estado in ["casa", "solta"]:
			var s := Casa.sala_de(d.corpo.global_position)
			d.corpo.visible = not lobby.casa.salas.has(s) or lobby.casa.salas[s].visible
		if d.casa == null and d.estado == "some":
			d.corpo.queue_free()
			lista.erase(id)
		elif d.volta > 0.0:
			d.volta -= 0.3
			if d.volta <= 0.0:
				_veste(d, 0)
				d.mordida = 0
				d.estado = "casa"
				d.corpo.freeze = true
				d.corpo.global_transform = d.casa
		elif d.estado == "solta" and d.casa != null and d.corpo.freeze:   # largada por aí: um dia alguém arruma
			d.t += 0.3
			if d.t > 180.0 and d.corpo.global_position.distance_to(lobby.player.global_position) > 6.0:
				_some(d)
				d.volta = 0.1


func _escorrega() -> void:
	for id in lista.keys():
		var d: Dictionary = lista[id]
		if d.tipo != "casca_banana" or d.estado != "solta" or not d.corpo.freeze:
			continue
		var c: Vector3 = d.corpo.global_position
		var p: Vector3 = lobby.player.global_position
		if not lobby.stunned and Vector2(p.x - c.x, p.z - c.z).length() < 0.2 and absf(p.y - c.y) < 0.2 and lobby.player.velocity.length() > 0.8:
			var v: Vector3 = lobby.player.velocity.normalized()
			lobby._knock_me(v * 3.4 + Vector3(0, 3.0, 0), p + Vector3(0, 0.06, 0))
			_caiu(id, v)
			_avisa(["caiu", id, v.x, v.z])
			return
		if Net.is_client():
			continue
		for i in lobby.npcs.size():
			var n: Node3D = lobby.npcs[i]
			if n.down or n.toon.walk_speed < 0.3 or Vector2(n.global_position.x - c.x, n.global_position.z - c.z).length() > 0.2:
				continue
			var v: Vector3 = -n.toon.global_basis.z
			var imp := v * 3.4 + Vector3(0, 3.0, 0)
			n.knock(imp, n.global_position + Vector3(0, 0.06, 0))
			Net.lobby_event_send("knock", [i, imp.x, imp.y, imp.z, 0.0, 0.06, 0.0])
			_caiu(id, v)
			_avisa(["caiu", id, v.x, v.z])
			return


## A casca sai voando e some.
func _caiu(id: String, v: Vector3) -> void:
	var c: Vector3 = lista[id].corpo.global_position
	lobby._play_at(Sfx.get_sound("esquisito"), c, 0.6, -4.0)
	lobby._play_at(Sfx.cartoon("bonk"), c, 1.0, -6.0)
	lobby.crowd(c, ["win", "palmas"])
	var m := modelo("casca_banana")
	add_child(m)
	m.global_position = c
	var tw := m.create_tween().set_parallel()
	tw.tween_property(m, "global_position", c - v * 0.9 + Vector3(0, 1.4, 0), 0.4).set_ease(Tween.EASE_OUT).set_trans(Tween.TRANS_QUAD)
	tw.tween_property(m, "rotation", Vector3(9, 4, 7), 0.9)
	tw.tween_property(m, "global_position", c - v * 1.6, 0.5).set_delay(0.4).set_ease(Tween.EASE_IN).set_trans(Tween.TRANS_QUAD)
	tw.chain().tween_callback(m.queue_free)
	lista[id].corpo.queue_free()
	lista.erase(id)


# ---------------------------------------------------------------- rede

func _avisa(d: Array) -> void:
	Net.lobby_event_send("coisa", d)


## Como está para quem os outros veem: "k:<tipo>:<mordida>" (ver lobby._my_state).
func estado() -> String:
	return "k:%s:%d" % [lista[minha].tipo, lista[minha].mordida] if minha != "" and lista.has(minha) else ""


static func do_estado(it: String) -> Node3D:
	var p := it.split(":")
	return modelo(p[1], clampi(int(p[2]), 0, 2) if int(TIPOS[p[1]][2]) == 3 else 0) if p.size() == 3 and TIPOS.has(p[1]) else null


func evento(data: Array, de: int) -> void:
	if data.size() < 2 or not data[0] is String or not data[1] is String or str(data[1]).length() > 24:
		return
	var id: String = data[1]
	for i in range(2, data.size()):
		if not (data[i] is float or data[i] is int or data[i] is String and TIPOS.has(data[i])):
			return
	match str(data[0]):
		"nova":
			if data.size() == 3 and not lista.has(id) and lista.size() < 400 and data[2] is String:
				_guarda(_nova(id, data[2], Transform3D.IDENTITY), de)
		"serve":
			if data.size() == 7 and not lista.has(id) and lista.size() < 400 and data[2] is String and not data[3] is String:
				_servida(id, data[2], Vector3(data[3], data[4], data[5]), float(data[6]))
		"pega":
			if lista.has(id):
				if minha == id:   # os dois ao mesmo tempo: fica com quem tem o número menor
					if _eu() < de:
						return
					_vazia_mao()
				_guarda(lista[id], de)
		"joga":
			if data.size() == 10 and data[2] is String and not data[3] is String and (not lista.has(id) or lista[id].tipo == data[2]):
				_lanca(id, data[2], Vector3(data[3], data[4], data[5]), Vector3(data[6], data[7], data[8]), clampi(int(data[9]), 0, 9), false)
		"para":
			if data.size() == 9 and lista.has(id) and lista[id].estado == "solta":
				var q := Quaternion(data[5], data[6], data[7], data[8])
				if q.length() > 0.5:
					lista[id].corpo.freeze = true
					lista[id].corpo.global_transform = Transform3D(Basis(q.normalized()), Vector3(data[2], data[3], data[4]))
		"usa":
			if data.size() == 3 and lista.has(id) and lobby.remotes.has(de):
				var d: Dictionary = lista[id]
				d.mordida = clampi(int(data[2]), 0, 9)
				if int(TIPOS[d.tipo][2]) > 0:
					_come(lobby.remotes[de].toon, d.tipo)
				elif int(TIPOS[d.tipo][3]) >= 0:
					lobby._sip(lobby.remotes[de].toon, int(TIPOS[d.tipo][3]))
		"fim":
			if lista.has(id):
				_some(lista[id])
		"caiu":
			if data.size() == 4 and lista.has(id) and lista[id].tipo == "casca_banana":
				_caiu(id, Vector3(data[2], 0, data[3]).limit_length(1.0))


## Quem saiu com algo na mão.
func esquece(de: int) -> void:
	for id in lista:
		if lista[id].estado == "mao" and lista[id].dono == de:
			_some(lista[id])
			lista[id].volta = 3.0


## Para quem chega: o que não está no lugar.
func pacote() -> Dictionary:
	var r := {}
	for id in lista:
		var d: Dictionary = lista[id]
		if d.estado != "casa":
			var p: Vector3 = d.corpo.global_position
			r[id] = [d.tipo, d.estado, p.x, p.y, p.z, d.corpo.rotation.y, d.mordida, d.dono]
	return r


var _recebi := false


func recebe(r: Dictionary) -> void:
	if _recebi:
		return
	_recebi = true
	for id in r:
		var v: Array = r[id]
		if v.size() != 8 or not TIPOS.has(str(v[0])):
			continue
		if not lista.has(id):
			_nova(id, v[0], Transform3D.IDENTITY)
		var d: Dictionary = lista[id]
		_veste(d, int(v[6]))
		if v[1] == "solta":
			d.estado = "solta"
			d.corpo.global_transform = Transform3D(Basis(Vector3.UP, float(v[5])), Vector3(v[2], v[3], v[4]))
		elif v[1] == "mao":
			_guarda(d, int(v[7]))
		else:
			_some(d)
