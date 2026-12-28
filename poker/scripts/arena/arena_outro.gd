## Quem eu vejo na arena: um amigo (segue o que chega pela rede, 100 ms atrás, sem tranco) ou o corpo de um bicho.
## Leva tiro em duas formas: 0 = corpo, 1 = cabeça. O host usa o mesmo corpo para os bichos dele (arena_bicho.gd manda).
extends CharacterBody3D

const Arma := preload("res://scripts/arena/arena_arma.gd")
const Regras := preload("res://scripts/arena/arena_regras.gd")
const Chars := preload("res://scripts/characters.gd")
const ESCALA := 1.25
const ATRASO := 0.1
const CAMADA := 8
const OBJETO := 64


## O boneco de sempre, que também agacha: o quadril desce, os joelhos dobram e os pés ficam no chão.
class Boneco extends "res://scripts/toon.gd":
	var agacha := 0.0
	var _desceu := 0.0

	func _animate_standing(delta: float) -> void:
		body.position.y += _desceu
		super(delta)
		_desceu = 0.0
		if agacha < 0.01 or leg_pivots.size() < 2:
			return
		_desceu = 0.13 * agacha
		body.position.y -= _desceu
		_peito_alvo.x -= 0.32 * agacha
		for i in 2:
			var lado := -1.0 if i == 0 else 1.0
			var leg := leg_pivots[i]
			var larga := lerpf(1.06, 1.35, agacha)
			if walk_speed > 0.1:
				_pisa(i, clampf(walk_speed / 3.0, 0.0, 1.0) * 0.8, 1.0)
				continue
			var pe: Vector3 = body.transform.affine_inverse() * Vector3(leg.position.x * larga, body_y - 0.262, (-0.07 if i == 0 else 0.07) * agacha)
			_reach(leg, knee_pivots[i], knee_pivots[i].position, Vector3(0, -PERNA, 0), pe, Vector3(0.45 * lado, 0, -1), 1.0)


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
var mirando := 0.0
var correndo := false
var protegido := false
var disfarce: Node3D = null    # objeto que eu virei
var meio := 0.78               # altura em que miram
var sem_nome := false
var _casco: StaticBody3D
var _anda_t := 0.0
var alvo_pos := Vector3.ZERO   # último lugar que chegou (o host confere tiro com ele)
var _fila: Array = []       # [hora, pos, giro, altura, andar, agachado, mirando]
var _relogio := 0.0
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
	s.radius = 0.27
	b.shape = s
	b.position.y = 1.12
	dono.add_child(b)
	return [a, b]


static func molda(corpo: CollisionShape3D, cabeca: CollisionShape3D, agacha: float) -> void:
	(corpo.shape as CapsuleShape3D).height = lerpf(1.0, 0.76, agacha)
	corpo.position.y = lerpf(0.5, 0.38, agacha)
	cabeca.position.y = lerpf(1.12, 0.9, agacha)


## Cor do time: contorno do boneco e nome. Time -1 = sem time (contorno escuro de sempre).
func pinta(time: int, amigo: bool) -> void:
	var c: Color = Regras.CORES[time] if time >= 0 else Color(0.05, 0.03, 0.04)
	toon._outline.albedo_color = c.darkened(0.12) if time >= 0 else c
	for o in toon._contornos:
		o.albedo_color = toon._outline.albedo_color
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
	# a hora é a de chegada, mas espaçada certinho: pacote embolado não vira tranco
	var hora := _relogio
	if not _fila.is_empty():
		hora = clampf(_relogio, float(_fila[-1][0]) + 0.02, float(_fila[-1][0]) + 0.5)
	_fila.append([hora, p, float(st[3]), clampf(v.x, -1.5, 1.5), Vector3(v.y, 0, v.z), 1.0 if bool(st[8]) else 0.0, clampf(float(st[10]), 0.0, 1.0)])
	if _fila.size() > 20:
		_fila.pop_front()
	correndo = int(st[6]) & 1 == 1
	if vivo and disfarce == null:
		var n := str(st[9])
		if n.is_valid_int() and int(n) >= 0 and int(n) < Regras.NOMES.size() and arma.tipo != Regras.NOMES[int(n)]:
			arma.troca(Regras.NOMES[int(n)])


func _segue() -> void:
	if _fila.is_empty():
		return
	var h := _relogio - ATRASO
	while _fila.size() > 2 and float(_fila[1][0]) <= h:
		_fila.pop_front()
	var a: Array = _fila[0]
	var b: Array = _fila[1] if _fila.size() > 1 else a
	var f := clampf((h - float(a[0])) / maxf(float(b[0]) - float(a[0]), 0.001), 0.0, 1.0) if b != a else 1.0
	global_position = (a[1] as Vector3).lerp(b[1], f)
	olhar = Vector2(lerp_angle(a[2], b[2], f), lerpf(a[3], b[3], f))
	andar = (a[4] as Vector3).lerp(b[4], f)
	quer_agachar = float(b[5]) > 0.5
	mirando = lerpf(a[6], b[6], f)


func _process(delta: float) -> void:
	_relogio += delta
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
	molda(_corpo, _cabeca, agachado)
	toon.agacha = agachado
	toon.rotation.y = lerp_angle(toon.rotation.y, olhar.x, clampf(delta * 20.0, 0.0, 1.0))
	var v := Vector2(andar.x, andar.z).length()
	toon.walk_speed = v
	var dir := Basis.from_euler(Vector3(olhar.y, olhar.x, 0)) * Vector3.FORWARD
	toon.head.rotation.x = lerpf(toon.head.rotation.x, olhar.y * 0.55, clampf(delta * 14.0, 0.0, 1.0))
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
		if v > 0.5 and quer_agachar == false and not Arma.longe(self, global_position, 16.0):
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


## Olhos de verdade, para ver e atirar.
func olho() -> Vector3:
	return global_position + Vector3(0, lerpf(1.08, 0.86, agachado), 0)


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
