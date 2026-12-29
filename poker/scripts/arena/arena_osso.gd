## Um esqueleto das ondas: o corpo que leva tiro, as juntas (tudo calculado, sem animação gravada) e, no host, a cabeça dele.
## Quem desenha é o arena_ossada.gd, todos juntos. No cliente ele só segue o que chega.
extends CharacterBody3D

const OR := preload("res://scripts/arena/ondas_regras.gd")
const Jogador := preload("res://scripts/arena/arena_jogador.gd")
const PECAS := ["cranio", "queixo", "tronco", "bacia", "braco", "braco", "antebraco", "antebraco", "coxa", "coxa", "canela", "canela"]
const COXA := 0.22
const CANELA := 0.215
const QUADRIL := 0.475            # altura do quadril em pé
const SAI := 1.5                  # segundos saindo da terra
const GOLPE := 0.7
const TREPA := 1.15               # segundos pulando a janela

var id := 0
var tipo := "osso"
var d: Dictionary = OR.TIPOS.osso
var vida := 1.0
var vivo := true
var veloc := 1.5
var esc := 1.0
var olhar := Vector2.ZERO
var andar := Vector3.ZERO
var semente := 0.0
var chapeu: Node3D
var local := false                # host
var alvo: Node3D
var alvo_id := 0
var caminho := Callable()
var sai := SAI                    # ainda saindo da terra
var bate := 0.0                   # tempo do golpe
var bateu := false
var janela := -1                  # host: chegando por esta janela (-1 = já está dentro)
var puxa_cd := 0.0                # host: folga até a próxima tábua
var trepa := 0.0                  # pulando a janela
var joga_cd := 3.0
var aceso := -1.0                 # pavio: quanto falta para estourar
var tranco := 0.0                 # levou tiro: o tronco joga para trás
var quente := 0.0                 # clarão de acerto
var pecas: Array[Transform3D] = []
var _rota := PackedVector3Array()
var _passo := 0
var _rota_t := 0.0
var _preso := 0.0
var _antes := Vector3.ZERO
var entalado := 0.0              # host: há quanto tempo não sai do lugar querendo andar
var _marco := Vector3.INF
var _fase := 0.0
var _anda := 0.0                  # velocidade que as pernas mostram
var _estava := Vector3.INF
var net_p := Vector3.INF
var net_giro := 0.0
var _t := 0.0


func prepara(qual: int, que: String, onde: Vector3, giro: float) -> void:
	id = qual
	tipo = que
	d = OR.TIPOS[que]
	esc = d.esc
	semente = float(absi(id) % 97) / 97.0
	position = onde
	net_p = onde
	net_giro = giro
	olhar = Vector2(giro, 0)
	_fase = semente * TAU
	collision_layer = 8
	collision_mask = 1
	floor_snap_length = 0.3
	floor_max_angle = deg_to_rad(50)
	set_meta("osso", id)
	var a := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.24 * minf(esc, 1.15)
	cap.height = 1.0 * esc if tipo != "rasteja" else 0.5
	a.shape = cap
	a.position.y = cap.height / 2.0
	add_child(a)
	var b := CollisionShape3D.new()
	var s := SphereShape3D.new()
	s.radius = 0.25 * esc
	b.shape = s
	b.position = Vector3(0, 1.2 * esc, 0) if tipo != "rasteja" else Vector3(0, 0.42, -0.34)
	add_child(b)
	pecas.resize(PECAS.size())


func olho() -> Vector3:
	return global_position + Vector3(0, 1.2 * esc, 0)


# ---------------------------------------------------------------- pensar (host)

func pensa(delta: float, gente: Array, turma: Array) -> void:
	joga_cd -= delta
	if sai > 0.0:
		velocity = Vector3.ZERO
		return
	alvo = null
	var perto := INF
	for g in gente:   # [id, corpo]
		var l := global_position.distance_to((g[1] as Node3D).global_position)
		if l < perto:
			perto = l
			alvo = g[1]
			alvo_id = g[0]
	var quero := Vector3.ZERO
	if alvo != null:
		var para := alvo.global_position - global_position
		var reto := Vector3(para.x, 0, para.z)
		_rota_t -= delta
		if bate > 0.0:
			_vira(reto, delta, 6.0)
		elif tipo == "cozinheiro" and perto < 13.0 and perto > 3.5 and _livre(alvo) and joga_cd < 1.0:
			_vira(reto, delta, 6.0)
		else:
			if perto < 2.2 and absf(para.y) < 0.8:
				quero = reto.normalized()
			else:
				if _rota_t <= 0.0:
					_rota_t = randf_range(0.5, 0.9) + minf(perto * 0.03, 0.8)
					_rota = caminho.call(global_position, alvo.global_position)
					_passo = 0
				while _passo < _rota.size():
					var q := _rota[_passo] - global_position
					if Vector2(q.x, q.z).length() < 0.4 and absf(q.y) < 1.2:
						_passo += 1
						continue
					quero = Vector3(q.x, 0, q.z).normalized()
					break
			if perto < _alcance() * 0.85:
				quero = Vector3.ZERO
			_vira(quero if quero != Vector3.ZERO else reto, delta, 7.0)
		quero *= veloc * (1.0 if tranco < 0.3 else 0.35)
	for o in turma:   # não se empilham
		if o != self and o.vivo:
			var q: Vector3 = global_position - o.global_position
			q.y = 0.0
			var folga: float = 0.27 * (esc + o.esc)
			if q.length() < folga and q.length() > 0.01:
				quero += q.normalized() * (folga - q.length()) * 5.0
	var h := Vector3(velocity.x, 0, velocity.z).move_toward(quero, 14.0 * delta)
	velocity.x = h.x
	velocity.z = h.z
	velocity.y = maxf(velocity.y - Jogador.GRAV * delta, -25.0) if not is_on_floor() else minf(velocity.y, 0.0) * 0.0
	_preso = _preso + delta if quero.length() > 0.5 and global_position.distance_to(_antes) < quero.length() * delta * 0.25 else maxf(0.0, _preso - delta * 2.0)
	_antes = global_position
	if _preso > 0.6 and is_on_floor():
		_preso = 0.0
		_rota_t = 0.0
		velocity.y = 4.2
	Jogador.move_subindo(self, delta)
	if global_position.distance_to(_marco) > 0.7 or perto < 3.0 or (tipo == "cozinheiro" and perto < 13.0):
		_marco = global_position
		entalado = 0.0
	else:
		entalado += delta


## Afundou e saiu da terra em outro canto.
func muda(p: Vector3) -> void:
	global_position = p
	net_p = p
	velocity = Vector3.ZERO
	_estava = p
	_rota = PackedVector3Array()
	_rota_t = 0.0
	_marco = p
	entalado = 0.0
	bate = 0.0
	sai = SAI


## Acabou de entrar pela janela: caminho novo.
func muda_rumo() -> void:
	velocity = Vector3.ZERO
	net_p = global_position
	_rota = PackedVector3Array()
	_rota_t = 0.0
	_marco = global_position
	_antes = global_position
	entalado = 0.0


func _alcance() -> float:
	return 0.85 + 0.35 * esc


func quer_bater() -> bool:
	return alvo != null and sai <= 0.0 and bate <= 0.0 and tipo != "pavio" and Vector2(alvo.global_position.x - global_position.x, alvo.global_position.z - global_position.z).length() < _alcance() and absf(alvo.global_position.y - global_position.y) < 1.2 and _livre(alvo)


## O golpe pega? (a mão desce no meio do movimento: dá para escapar andando para trás)
func pegou() -> bool:
	return alvo != null and alvo.get("vivo") == true and global_position.distance_to(alvo.global_position) < _alcance() + 0.45


func _livre(a: Node3D) -> bool:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 0.8, 0), a.global_position + Vector3(0, 0.9, 0), 1)).is_empty()


func _vira(para: Vector3, delta: float, v: float) -> void:
	if para.length() > 0.05:
		olhar.x = rotate_toward(olhar.x, atan2(-para.x, -para.z), delta * v)


# ---------------------------------------------------------------- juntas

func _process(delta: float) -> void:
	_t += delta
	if not local:   # cliente: segue o que chega, sem tranco
		global_position = global_position.lerp(net_p, clampf(delta * 9.0, 0.0, 1.0)) if global_position.distance_to(net_p) < 5.0 else net_p
		olhar.x = lerp_angle(olhar.x, net_giro, clampf(delta * 10.0, 0.0, 1.0))
	sai = maxf(0.0, sai - delta)
	trepa = maxf(0.0, trepa - delta)
	tranco = maxf(0.0, tranco - delta * 3.0)
	quente = maxf(0.0, quente - delta * 6.0)
	if bate > 0.0:
		bate = maxf(0.0, bate - delta)
	if aceso > 0.0:
		aceso = maxf(0.0, aceso - delta)
	var v := Vector3.ZERO
	if _estava != Vector3.INF and delta > 0.0:
		v = (global_position - _estava) / delta
	_estava = global_position
	andar = Vector3(v.x, 0, v.z).limit_length(6.0)
	_anda = lerpf(_anda, andar.length(), clampf(delta * 10.0, 0.0, 1.0))
	junta(delta)


static func _liga(a: Vector3, b: Vector3, frente: Vector3) -> Transform3D:   # osso de a até b, o "de frente" virado para frente
	var y := (a - b).normalized()
	var z := (-frente - y * y.dot(-frente)).normalized()
	return Transform3D(Basis(y.cross(z), y, z), a)


## Duas peças de a até perto de "ate", com o cotovelo/joelho para o lado de "dobra".
static func _dobra(a: Vector3, ate: Vector3, l1: float, l2: float, dobra: Vector3) -> Array:
	var v := ate - a
	var c := clampf(v.length(), absf(l1 - l2) + 0.01, l1 + l2 - 0.004)
	var n := v.normalized()
	var k := acos(clampf((l1 * l1 + c * c - l2 * l2) / (2.0 * l1 * c), -1.0, 1.0))
	var lado := (dobra - n * n.dot(dobra)).normalized()
	var m := a + n * cos(k) * l1 + lado * sin(k) * l1
	return [m, a + n * c]


func junta(delta: float) -> void:
	var r := _anda / esc          # velocidade no tamanho dele
	var corre := smoothstep(1.9, 3.2, r)
	var apoio := lerpf(0.64, 0.34, smoothstep(0.8, 3.4, r))
	var larga := lerpf(0.05, 0.17, clampf(r / 2.4, 0.0, 1.0))
	_fase += delta * TAU * r * apoio / (2.0 * larga)
	var t := _t + semente * 20.0
	var nasce := 1.0 - sai / SAI
	var g := bate / GOLPE         # 1 → 0
	var golpe := sin(PI * clampf(1.0 - g, 0.0, 1.0)) if bate > 0.0 else 0.0
	var b := Basis(Vector3.UP, olhar.x) * Basis.from_scale(Vector3.ONE * esc)
	var tr := 0.0
	if aceso > 0.0:
		tr = 0.02
	var chao := Transform3D(b, global_position + Vector3(randf_range(-tr, tr), -1.35 * esc * (1.0 - smoothstep(0.0, 0.85, nasce)), randf_range(-tr, tr)))
	if tipo == "rasteja":
		_rasteja(chao, t, r, golpe, nasce)
		return
	var anda := clampf(r / 0.8, 0.0, 1.0)
	var bal := sin(_fase)
	var alto := QUADRIL + lerpf(-0.022 + 0.018 * cos(_fase * 2.0 - 0.4), -0.03 - 0.03 * cos(_fase * 2.0), corre) * anda - 0.02
	var pula := sin(PI * clampf(1.0 - trepa / TREPA, 0.0, 1.0)) if trepa > 0.0 else 0.0
	pula = smoothstep(0.0, 0.75, pula)
	var manca := (0.5 - semente) * 0.24
	var cintura := Vector3(bal * 0.02 * anda, alto + 0.06, 0)
	var bq := Basis.from_euler(Vector3(0.05 + 0.1 * corre, bal * 0.16 * anda, bal * 0.07 * anda + manca * 0.3))
	pecas[3] = chao * Transform3D(bq, cintura)
	var curva := 0.12 + 0.1 * sin(semente * 40.0) + 0.3 * corre + golpe * 0.35 - tranco * 0.75 + pula * 0.85
	var bt := Basis.from_euler(Vector3(-curva, -bal * 0.26 * anda, manca + sin(t * 1.3) * 0.03))
	var tronco := Transform3D(bt, cintura)
	pecas[2] = chao * tronco
	var pescoco := tronco * Vector3(0, 0.455, 0.045)
	var bc := Basis.from_euler(Vector3(curva * 0.75 + sin(t * 2.1) * 0.05 - tranco * 0.5, sin(t * 0.7) * 0.12, sin(t * 1.1 + 2.0) * 0.13 + manca))
	var cab := Transform3D(bc, pescoco)
	pecas[0] = chao * cab
	var boca := 0.12 + 0.12 * maxf(0.0, sin(t * 5.0 + sin(t * 1.7) * 3.0)) + golpe * 0.45
	pecas[1] = chao * cab * Transform3D(Basis(Vector3.RIGHT, -boca), Vector3(0, 0.13, -0.01))
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		# perna
		var a := pecas_local(cintura, bq, Vector3(s * 0.1, -0.06, 0))
		var u := fposmod(_fase / TAU + apoio * 0.5 + (0.0 if i == 0 else 0.5), 1.0)
		var pz := 0.0
		var py := 0.0
		if u < apoio:
			pz = lerpf(-larga, larga, u / apoio)
		else:
			var w := (u - apoio) / (1.0 - apoio)
			pz = lerpf(larga, -larga, smoothstep(0.0, 1.0, w))
			py = sin(PI * w) * lerpf(0.05, 0.16, corre) * (1.0 if i == 0 or semente < 0.6 else 0.35)   # alguns arrastam o pé
		var pe := Vector3(s * 0.1, 0.235 - 0.215 + py * anda, pz * anda + (0.03 * s if anda < 0.5 else 0.0))
		if pula > 0.0:   # joelhos no peito para passar o peitoril, uma perna antes da outra
			var w := smoothstep(0.0, 1.0, (1.0 - trepa / TREPA) * 1.5 - (0.0 if i == 0 else 0.5))
			pe = pe.lerp(Vector3(s * 0.12, 0.24, lerpf(0.22, -0.26, w)), pula)
		var m := _dobra(a, pe + Vector3(0, 0.0, 0), COXA, CANELA, Vector3(s * 0.12, 0, -1))
		pecas[8 + i] = chao * _liga(a, m[0], Vector3(s * 0.1, 0, -1))
		pecas[10 + i] = chao * _liga(m[0], m[1], Vector3(s * 0.12, 0, -1))
		# braço
		var o := tronco * Vector3(s * 0.185, 0.42, 0)
		var mao := o + Vector3(s * 0.03, -0.09 + 0.05 * sin(t * 1.9 + s), -0.31) + Vector3(0, s * bal * 0.05, s * bal * 0.05) * anda   # para a frente, procurando alguém
		if corre > 0.0:
			mao = mao.lerp(o + Vector3(s * 0.07, -0.24, -0.02 - s * bal * 0.26), corre * 0.8)
		if tipo == "cozinheiro" and s > 0.0 and joga_cd < 0.7 and local or aceso >= 0.0:
			mao = o + Vector3(s * 0.06, 0.33, 0.06)
		if pula > 0.0:   # mãos no peitoril
			mao = mao.lerp(o + Vector3(s * 0.09, -0.3, -0.12), pula)
		if golpe > 0.0:   # levanta e desce arranhando
			mao = o + Vector3(-s * 0.05, lerpf(0.3, -0.16, smoothstep(0.75, 0.35, g)), lerpf(0.0, -0.34, smoothstep(0.8, 0.4, g)))
		m = _dobra(o, mao, 0.2, 0.2, Vector3(s * 0.9, -0.6, 0.35))
		pecas[4 + i] = chao * _liga(o, m[0], Vector3(0, 0, -1))
		pecas[6 + i] = chao * _liga(m[0], m[1], Vector3(0, -1, -0.4))


static func pecas_local(o: Vector3, b: Basis, p: Vector3) -> Vector3:
	return o + b * p


## Sem pernas: vai puxando com os braços.
func _rasteja(chao: Transform3D, t: float, r: float, golpe: float, _nasce: float) -> void:
	var bal := sin(_fase)
	var anda := clampf(r / 0.5, 0.0, 1.0)
	var cintura := Vector3(bal * 0.03 * anda, 0.1, 0.28)
	var bt := Basis.from_euler(Vector3(-1.12 + golpe * 0.35 + tranco * 0.4, bal * 0.2 * anda, 0))
	var tronco := Transform3D(bt, cintura)
	pecas[2] = chao * tronco
	pecas[3] = chao * Transform3D(Basis.from_euler(Vector3(-1.4, 0, bal * 0.2)), cintura)
	var cab := Transform3D(Basis.from_euler(Vector3(0.2 + sin(t * 2.0) * 0.08, 0, sin(t * 1.3) * 0.16)), tronco * Vector3(0, 0.46, 0.05))
	pecas[0] = chao * cab
	pecas[1] = chao * cab * Transform3D(Basis(Vector3.RIGHT, -0.15 - 0.2 * absf(sin(t * 3.0)) - golpe * 0.4), Vector3(0, 0.13, -0.01))
	for i in 2:
		var s := -1.0 if i == 0 else 1.0
		var o := tronco * Vector3(s * 0.185, 0.42, 0)
		var f := fposmod(_fase / TAU + (0.0 if i == 0 else 0.5), 1.0)
		var z := lerpf(-0.36, -0.06, f / 0.6) if f < 0.6 else lerpf(-0.06, -0.36, (f - 0.6) / 0.4)
		var y := 0.02 if f < 0.6 else 0.02 + sin(PI * (f - 0.6) / 0.4) * 0.14
		var mao := Vector3(s * 0.25, y + golpe * 0.3, o.z + lerpf(-0.2, z, anda))
		var m := _dobra(o, mao, 0.2, 0.2, Vector3(s, 0.7, 0.3))
		pecas[4 + i] = chao * _liga(o, m[0], Vector3(0, 0, -1))
		pecas[6 + i] = chao * _liga(m[0], m[1], Vector3(0, -1, -0.6))
		pecas[8 + i] = Transform3D(Basis.from_scale(Vector3.ONE * 0.0001), chao.origin)
		pecas[10 + i] = pecas[8 + i]
