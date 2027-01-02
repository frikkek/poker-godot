## Quem eu vejo na arena: um amigo (segue o que chega pela rede, um tiquinho atrás, sem tranco) ou o corpo de um bicho.
## Leva tiro em duas formas: 0 = corpo, 1 = cabeça. O host usa o mesmo corpo para os bichos dele (arena_bicho.gd manda).
extends CharacterBody3D

const Arma := preload("res://scripts/arena/arena_arma.gd")
const Regras := preload("res://scripts/arena/arena_regras.gd")
const Chars := preload("res://scripts/characters.gd")
const ESCALA := 1.25
const Ritmo := preload("res://scripts/relogio_rede.gd")
const CAMADA := 8
const OBJETO := 64
const PENDE := 0.34          # quanto a cabeça vai para o lado ao espiar (Q/E)


## O boneco de sempre, que também agacha: o quadril desce, os joelhos dobram e os pés ficam no chão.
class Boneco extends "res://scripts/toon.gd":
	var agacha := 0.0
	var inclina := 0.0      # -1 esquerda, 1 direita: só o tronco, os pés ficam
	var derrapa := 0.0      # 1 = deslizando sentado, perna esticada
	var deita := 0.0        # 1 = de bruços, apoiado nos cotovelos
	var olha_x := 0.0       # para cima e para baixo, deitado (o pescoço dobra para trás para ver a frente)
	var _recuou := 0.0
	var _rasteja := 0.0
	var _desceu := 0.0
	var _foi := 0.0
	var _girou := Basis.IDENTITY

	func _animate_standing(delta: float) -> void:
		body.position.y += _desceu
		body.position.x -= _foi
		body.position.z -= _recuou
		_recuou = 0.0
		body.basis = _girou.inverse() * body.basis
		super(delta)
		_desceu = 0.0
		_foi = 0.0
		_girou = Basis.IDENTITY
		head.rotation.z = lerpf(head.rotation.z, 0.36 * inclina, clampf(delta * 12.0, 0.0, 1.0))   # os olhos ficam quase nivelados
		if deita > 0.01 and leg_pivots.size() >= 2:
			_de_brucos(delta)
			return
		if agacha < 0.01 and absf(inclina) < 0.01 and derrapa < 0.01 or leg_pivots.size() < 2:
			return
		# espiar de lado: os pés ficam plantados, o quadril desliza para cima da perna de fora (que dobra) e a coluna faz a curva aos poucos
		var quanto := absf(inclina) * (1.0 - derrapa)
		_desceu = lerpf(0.13 * agacha, 0.2, derrapa) + 0.03 * quanto * (1.0 - agacha)
		_girou = Basis.from_euler(Vector3(0.62 * derrapa, -0.42 * derrapa, -0.1 * inclina))
		body.position.y -= _desceu
		_foi = 0.115 * inclina * (1.0 - derrapa)
		body.position.x += _foi
		body.basis = _girou * body.basis
		_peito_alvo.x += -0.32 * agacha * (1.0 - derrapa) - 0.12 * derrapa
		_peito_alvo.y += 0.4 * derrapa   # quadril de lado, peito e arma de frente
		_peito_alvo.z -= 0.36 * inclina
		for i in 2:
			var lado := -1.0 if i == 0 else 1.0
			var leg := leg_pivots[i]
			var larga := lerpf(1.06, 1.35, agacha)
			if derrapa > 0.02:   # uma perna esticada na frente, a outra dobrada embaixo
				var la: Vector3 = body.transform.affine_inverse() * (Vector3(leg.position.x * 0.8, body_y - 0.238, -0.43) if i == 0 else Vector3(leg.position.x * 1.0 + 0.03, body_y - 0.235, 0.02))
				_reach(leg, knee_pivots[i], knee_pivots[i].position, Vector3(0, -PERNA, 0), la, Vector3(-0.1, 1, -0.3) if i == 0 else Vector3(1.0, 0.25, -0.75), derrapa)
				_pe_rola[i] = lerpf(_pe_rola[i], 0.5 if i == 0 else -0.5, derrapa)
				continue
			if walk_speed > 0.1:
				if agacha < 0.01:
					continue
				_pisa(i, clampf(walk_speed / 3.0, 0.0, 1.0) * 0.8, 1.0)
				continue
			var pe: Vector3 = body.transform.affine_inverse() * Vector3(leg.position.x * larga + (0.085 * inclina if inclina * lado > 0.0 else 0.0), body_y - TORNOZELO, (-0.07 if i == 0 else 0.07) * agacha)
			_reach(leg, knee_pivots[i], knee_pivots[i].position, Vector3(0, -PERNA, 0), pe, Vector3(0.45 * lado, 0, -1), 1.0)


	## De bruços: barriga no chão, peito erguido nos cotovelos, pernas abertas para trás. Rastejando, um joelho de cada vez vem para o lado.
	func _tornozelo(i: int, kb: Basis, canela: Vector3, ft: Vector3) -> Basis:
		var base := super(i, kb, canela, ft)
		if deita <= 0.01:
			return base
		# De bruços, estende o pé para trás em vez de apontar os dedos para o piso.
		var alvo := body.basis.orthonormalized().inverse() * Basis(Vector3.RIGHT, -2.28)
		return base.slerp(alvo, smoothstep(0.3, 1.0, deita))

	func _de_brucos(delta: float) -> void:
		var d := smoothstep(0.0, 1.0, deita)
		_rasteja += walk_speed * delta * 5.0
		_desceu = (body_y - 0.125) * d
		_recuou = 0.16 * d
		_girou = Basis.from_euler(Vector3(-1.22 * d, 0.0, (sin(_rasteja) * 0.07 if walk_speed > 0.1 else 0.0) * d))
		body.position.y -= _desceu
		body.position.z += _recuou
		body.basis = _girou * body.basis
		_peito_alvo = _peito_alvo.lerp(Vector3(0.62, 0, 0), d)
		head.rotation.x = lerpf(head.rotation.x, olha_x + 0.72 * d, clampf(delta * 14.0, 0.0, 1.0))
		for i in 2:
			var lado := -1.0 if i == 0 else 1.0
			var leg := leg_pivots[i]
			var puxa := maxf(0.0, sin(_rasteja + PI * i)) if walk_speed > 0.1 else 0.0
			var reto: Vector3 = body.transform.affine_inverse() * Vector3(leg.position.x * lerpf(1.7, 2.8, puxa), 0.095, _recuou + TORNOZELO * lerpf(0.98, 0.66, puxa))
			var pe: Vector3 = (body.transform.affine_inverse() * Vector3(leg.position.x, body_y - TORNOZELO, 0)).lerp(reto, d)
			_reach(leg, knee_pivots[i], knee_pivots[i].position, Vector3(0, -PERNA, 0), pe, Vector3(1.0 * lado, 0, -0.25), 1.0)


var id := 0
var nome := ""
var visual := ""
var toon: Boneco
var arma: Node3D
var voz: Node3D
var rotulo: Label3D
var vivo := false
var local := false          # corpo de bicho no host: ninguém interpola, quem anda é o arena_bicho
var olhar := Vector2.ZERO   # giro e altura
var andar := Vector3.ZERO   # velocidade (só para as pernas e o balanço)
var agachado := 0.0
var quer_agachar := false
var quer_deitar := false
var deitado := 0.0
var mirando := 0.0
var correndo := false
var pende := 0.0            # inclinado: -1 esquerda, 1 direita
var quer_pender := 0.0
var derrapando := false
var derrapada := 0.0
var protegido := false
var disfarce: Node3D = null    # objeto que eu virei
var meio := 0.78               # altura em que miram
var sem_nome := false
var _casco: StaticBody3D
var _anda_t := 0.0
var alvo_pos := Vector3.ZERO   # último lugar que chegou (o host confere tiro com ele)
var _fila: Array = []       # [hora, pos, giro, altura, andar, agachado, mirando]
var _relogio := Time.get_ticks_msec() / 1000.0
var _ritmo := Ritmo.new()
var _corpo: CollisionShape3D
var _cabeca: CollisionShape3D
var _passo := 0.0
var _brilha: Node3D
var _estava := Vector3.INF


func prepara(qual: int, como: String, look: String) -> void:
	id = qual
	nome = como
	visual = look
	collision_layer = 0
	collision_mask = 1
	floor_snap_length = 0.3
	safe_margin = 0.02
	var f := formas(self)
	_corpo = f[0]
	_cabeca = f[1]
	toon = Boneco.new()
	toon.standing = true
	toon.rig_arena = true
	toon.setup(Chars.by_id(look), 1)
	toon.scale = Vector3.ONE * ESCALA
	toon.pose_idle = false
	add_child(toon)
	arma = Arma.nova(toon, "pistola")
	rotulo = Label3D.new()
	rotulo.text = nome
	rotulo.font_size = 38
	rotulo.pixel_size = 0.0028
	rotulo.outline_size = 9
	rotulo.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	rotulo.position = Vector3(0, 1.72, 0)
	rotulo.add_to_group("rotulo")
	add_child(rotulo)
	voz = preload("res://scripts/voice_out.gd").new()
	voz.position = Vector3(0, 1.2, 0)
	add_child(voz)
	process_priority = -10
	visible = false


## Corpo e cabeça que levam tiro (servem também para o meu corpo).
static func formas(dono: CollisionObject3D) -> Array:
	var a := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.25
	cap.height = 1.0
	a.shape = cap
	a.position.y = 0.5
	dono.add_child(a)
	var b := CollisionShape3D.new()
	var s := SphereShape3D.new()
	s.radius = 0.28
	b.shape = s
	b.position.y = 1.14
	dono.add_child(b)
	return [a, b]


## agacha passa de 1 quando derrapa (fica mais baixo ainda). lado = para onde a cabeça foi ao espiar.
static func molda(corpo: CollisionShape3D, cabeca: CollisionShape3D, agacha: float, lado := Vector3.ZERO, deita := 0.0) -> void:
	if deita > 0.0:
		(corpo.shape as CapsuleShape3D).height = lerpf(0.76, 0.5, deita)
		corpo.position.y = lerpf(0.38, 0.25, deita)
		cabeca.position = lado + Vector3(0, lerpf(0.92, 0.42, deita), 0)
		return
	(corpo.shape as CapsuleShape3D).height = lerpf(1.0, 0.76, agacha)
	corpo.position.y = lerpf(0.5, 0.38, agacha)
	cabeca.position = lado + Vector3(0, lerpf(1.14, 0.92, agacha), 0)


## Quanto dá para inclinar sem a cabeça entrar na parede (0 a 1, com o sinal do lado).
static func cabe(no: Node3D, giro: float, quer: float, alto: float) -> float:
	if quer == 0.0:
		return 0.0
	var q := PhysicsShapeQueryParameters3D.new()
	var s := SphereShape3D.new()
	s.radius = 0.2
	q.shape = s
	q.collision_mask = 1
	q.transform.origin = no.global_position + Vector3(0, alto, 0)
	q.motion = Basis(Vector3.UP, giro) * Vector3(PENDE * quer, 0, 0)
	return quer * no.get_world_3d().direct_space_state.cast_motion(q)[0]


## Som e poeira de quem derrapa.
static func arrasta(host: Node, em: Vector3) -> void:
	if DisplayServer.get_name() == "headless" or Arma.longe(host, em, 22.0):
		return
	Arma.toca(host, "derrapa", em, -9.0, 1.0, 4.0)
	for k in 5:
		Net.after(host, 0.09 * k, func():
			if is_instance_valid(host):
				Arma.Pistola.fumaca(host, em + Vector3(randf_range(-0.15, 0.15), 0.06, randf_range(-0.15, 0.15)), 0.09, Color(0.75, 0.66, 0.54, 0.3), Vector3(0, 0.25, 0), 0.6))


## Cor do time: contorno do boneco e nome. Time -1 = sem time (contorno escuro de sempre).
func pinta(time: int, amigo: bool) -> void:
	var c: Color = Regras.CORES[time] if time >= 0 else Color(0.05, 0.03, 0.04)
	var tinta: Color = c.darkened(0.12) if time >= 0 else c
	toon._outline.set_shader_parameter("cor", tinta)
	for o in toon._contornos:
		o.set_shader_parameter("cor", tinta)
	rotulo.modulate = Regras.CORES[time].lightened(0.35) if time >= 0 else Color(0.95, 0.92, 0.85)
	rotulo.no_depth_test = amigo      # o amigo a gente acha até atrás da parede
	rotulo.set_meta("amigo", amigo)


func nasce(p: Vector3, giro: float, qual: String) -> void:
	despe()
	vivo = true
	visible = true
	collision_layer = CAMADA
	global_position = p
	alvo_pos = p
	velocity = Vector3.ZERO
	olhar = Vector2(giro, 0)
	_fila.clear()
	_estava = p
	agachado = 0.0
	quer_agachar = false
	quer_deitar = false
	deitado = 0.0
	pende = 0.0
	quer_pender = 0.0
	derrapando = false
	derrapada = 0.0
	if toon.mole != null:
		toon.levanta()
		toon._volta = 0.0
		toon._poe_pose(toon._limpa)
	toon.rotation = Vector3(0, giro, 0)
	toon.scale = Vector3.ONE * ESCALA
	toon.stop_emote()
	arma.tipo = ""
	arma.troca(qual)


func morre(golpe: Vector3, onde: Vector3) -> void:
	vivo = false
	despe()
	collision_layer = 0
	velocity = Vector3.ZERO
	arma.some()
	toon.agacha = 0.0
	toon.deita = 0.0
	toon.inclina = 0.0
	toon.derrapa = 0.0
	var fora: Array[RID] = [get_rid()]
	toon.amolece(golpe, chao_embaixo(self), Callable(), fora, onde)
	toon.humor("susto", 3.0)


static func chao_embaixo(no: Node3D) -> float:
	var h := no.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(no.global_position + Vector3(0, 0.3, 0), no.global_position + Vector3(0, -8, 0), 1))
	return minf(0.0, h.position.y) if not h.is_empty() else 0.0


## Estado que chegou da rede: [x, y, z, giro, andar, nasc, sinais, emote, agachado, arma, mirando, (altura, vx, vz), ...]
func recebe(st: Array) -> void:
	var p := Vector3(st[0], st[1], st[2])
	var v: Vector3 = st[11] if st[11] is Vector3 else Vector3.ZERO
	alvo_pos = p
	if not _fila.is_empty() and (_fila[-1][1] as Vector3).distance_to(p) > 4.0:
		_fila.clear()
		global_position = p
	# a hora é a de quando ele estava lá: pacote atrasado ou embolado não vira tranco
	var hora := _ritmo.hora(int(st[14]) if st.size() > 14 else Ritmo.agora_ms(), _relogio)
	if hora < 0.0:
		return
	_fila.append([hora, p, float(st[3]), clampf(v.x, -1.5, 1.5), Vector3(v.y, 0, v.z), 1.0 if bool(st[8]) else 0.0, clampf(float(st[10]), 0.0, 1.0)])
	if _fila.size() > 20:
		_fila.pop_front()
	var sinais := int(st[6])
	correndo = sinais & 1 == 1
	quer_pender = (1.0 if sinais & 4 else 0.0) - (1.0 if sinais & 2 else 0.0)
	if sinais & 8 and not derrapando and vivo:
		arrasta(get_parent(), global_position)
	derrapando = sinais & 8 == 8
	quer_deitar = sinais & 16 == 16
	if vivo and disfarce == null:
		var n := str(st[9])
		if n.is_valid_int() and int(n) >= 0 and int(n) < Regras.NOMES.size() and arma.tipo != Regras.NOMES[int(n)]:
			arma.troca(Regras.NOMES[int(n)])


func _segue() -> void:
	if _fila.is_empty():
		return
	var h := _relogio - _ritmo.atraso
	while _fila.size() > 2 and float(_fila[1][0]) <= h:
		_fila.pop_front()
	var a: Array = _fila[0]
	var b: Array = _fila[1] if _fila.size() > 1 else a
	var f := clampf((h - float(a[0])) / maxf(float(b[0]) - float(a[0]), 0.001), 0.0, 1.0) if b != a else 1.0
	global_position = (a[1] as Vector3).lerp(b[1], Ritmo.limita((h - float(a[0])) / maxf(float(b[0]) - float(a[0]), 0.001), a[0], b[0]) if b != a else 1.0)
	olhar = Vector2(lerp_angle(a[2], b[2], f), lerpf(a[3], b[3], f))
	andar = (a[4] as Vector3).lerp(b[4], f)
	quer_agachar = float(b[5]) > 0.5
	mirando = lerpf(a[6], b[6], f)


func _process(delta: float) -> void:
	_relogio = Time.get_ticks_msec() / 1000.0
	_ritmo.anda(delta)
	toon.mic_level = voz.level
	if not vivo:
		rotulo.visible = false
		return
	if not local:
		_segue()
	if disfarce != null:
		_anda_objeto(delta)
		return
	agachado = move_toward(agachado, 1.0 if quer_agachar else 0.0, delta * 7.0)
	derrapada = move_toward(derrapada, 1.0 if derrapando else 0.0, delta * 7.0)
	pende = move_toward(pende, cabe(self, olhar.x, quer_pender, lerpf(1.13, 0.91, agachado)), delta * 6.0)
	deitado = move_toward(deitado, 1.0 if quer_deitar else 0.0, delta * 3.2)
	molda(_corpo, _cabeca, agachado + derrapada * 0.35, _para_o_lado(), deitado)
	toon.agacha = agachado
	toon.deita = deitado
	toon.olha_x = olhar.y * 0.55
	toon.inclina = pende
	toon.derrapa = derrapada
	toon.rotation.y = lerp_angle(toon.rotation.y, olhar.x, clampf(delta * 20.0, 0.0, 1.0))
	var v := Vector2(andar.x, andar.z).length()
	toon.walk_speed = v
	var dir := Basis.from_euler(Vector3(olhar.y, olhar.x, 0)) * Vector3.FORWARD
	toon.head.rotation.x = lerpf(toon.head.rotation.x, olhar.y * 0.55 + 0.72 * smoothstep(0.0, 1.0, deitado), clampf(delta * 14.0, 0.0, 1.0))
	toon.olhar_para(toon.olhos_mundo() + dir * 6.0, 0.3)
	arma.mira = dir
	arma.mirando = mirando
	arma.correndo = move_toward(arma.correndo, 1.0 if correndo and v > 3.0 else 0.0, delta * 6.0)
	arma.passo(delta)
	_passa_som(v)
	_pisca_protegido()
	var c := get_viewport().get_camera_3d()
	rotulo.visible = bool(rotulo.get_meta("amigo", false)) and not sem_nome or (c != null and c.global_position.distance_to(global_position) < 9.0 and not Arma.longe(self, global_position, 9.0) and _na_mira(c))


## Nome de inimigo só aparece para quem está com a mira perto dele e sem parede no meio.
func _na_mira(c: Camera3D) -> bool:
	var d := global_position + Vector3(0, 0.9, 0) - c.global_position
	if (-c.global_basis.z).dot(d.normalized()) < 0.985:
		return false
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(c.global_position, global_position + Vector3(0, 0.9, 0), 1)).is_empty()


func _passa_som(v: float) -> void:
	if _estava != Vector3.INF:
		_passo += Vector2(global_position.x - _estava.x, global_position.z - _estava.z).length()
	_estava = global_position
	if _passo > (1.9 if correndo else 1.35):
		_passo = 0.0
		if v > 0.5 and not quer_deitar and quer_agachar == false and not derrapando and not Arma.longe(self, global_position, 16.0):
			var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 0.2, 0), global_position + Vector3(0, -0.4, 0), 1))
			if not h.is_empty():
				Arma.pisada(get_parent(), global_position, Arma.piso_de(h.collider), 1.3 if correndo else 0.7)


## Acabou de voltar: uma bolha clara em volta avisa que ainda não leva dano.
func _pisca_protegido() -> void:
	if protegido and _brilha == null:
		var mi := MeshInstance3D.new()
		var s := SphereMesh.new()
		s.radius = 0.72
		s.height = 1.75
		mi.mesh = s
		var m := StandardMaterial3D.new()
		m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.albedo_color = Color(1, 0.95, 0.7, 0.16)
		m.rim_enabled = true
		mi.material_override = m
		mi.position.y = 0.78
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
		_brilha = mi
	if _brilha != null:
		_brilha.visible = protegido


func _para_o_lado() -> Vector3:
	return Basis(Vector3.UP, olhar.x) * Vector3(PENDE * pende, 0, 0)


## Olhos de verdade, para ver e atirar.
func olho() -> Vector3:
	return global_position + Vector3(0, lerpf(lerpf(1.13, 0.91, agachado) - derrapada * 0.1, 0.45, deitado), 0) + _para_o_lado()


## O estado que o host manda deste corpo (bichos).
func estado(nasc: int) -> Array:
	return [global_position.x, global_position.y, global_position.z, olhar.x, 0.0, nasc & 15, 1 if correndo else 0, "", quer_agachar, str(Regras.NOMES.find(arma.tipo)), mirando, Vector3(olhar.y, andar.x, andar.z), null]


# ---------------------------------------------------------------- disfarce (esconde-esconde)

## Vira um objeto: o boneco some e fica só o modelo, com a caixa dele para levar tiro.
func disfarca(no: Node3D, c: AABB, qual: int) -> void:
	despe()
	disfarce = no
	add_child(no)
	_casco = casco(c, qual)
	no.add_child(_casco)
	meio = c.size.y * 0.5
	toon.visible = false
	arma.some()
	collision_layer = 0
	_cabeca.disabled = true
	molda_objeto(_corpo, c)


## Cápsula de andar do tamanho do objeto (nunca mais larga que uma pessoa: passa em qualquer porta).
static func molda_objeto(corpo: CollisionShape3D, c: AABB) -> void:
	var s := corpo.shape as CapsuleShape3D
	s.radius = clampf(minf(c.size.x, c.size.z) * 0.5, 0.1, 0.28)
	s.height = clampf(c.size.y, s.radius * 2.0, 1.1)
	corpo.position.y = s.height * 0.5


## Objeto andando: vai de pulinho e balançando; parado, fica igual aos de verdade.
static func balanca(no: Node3D, t: float, v: float) -> void:
	var k := clampf(v / 2.5, 0.0, 1.0)
	no.position.y = absf(sin(t * 9.0)) * 0.07 * k
	no.rotation.z = sin(t * 9.0) * 0.1 * k


func _anda_objeto(delta: float) -> void:
	var v := Vector2(andar.x, andar.z).length()
	_anda_t = _anda_t + delta if v > 0.2 else 0.0
	disfarce.rotation.y = lerp_angle(disfarce.rotation.y, olhar.x, clampf(delta * 14.0, 0.0, 1.0))
	balanca(disfarce, _anda_t, v)
	var c := get_viewport().get_camera_3d()
	rotulo.visible = not sem_nome and c != null and c.global_position.distance_to(global_position) < 14.0
	if _brilha != null:
		_brilha.visible = false


## Volta a ser gente.
func despe() -> void:
	if disfarce == null:
		return
	disfarce.queue_free()
	disfarce = null
	_casco = null
	meio = 0.78
	toon.visible = true
	_cabeca.disabled = false
	(_corpo.shape as CapsuleShape3D).radius = 0.25
	if vivo:
		collision_layer = CAMADA


## Corpo que leva tiro e segura quem anda, com a forma da caixa.
static func casco(c: AABB, id := 0) -> StaticBody3D:
	var b := StaticBody3D.new()
	b.collision_layer = OBJETO
	b.collision_mask = 0
	var f := CollisionShape3D.new()
	var s := BoxShape3D.new()
	s.size = c.size
	f.shape = s
	f.position = c.get_center()
	b.add_child(f)
	b.set_meta("piso", "madeira")
	if id != 0:
		b.set_meta("quem", id)
	return b
