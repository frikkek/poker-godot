## Arma de pólvora na mão de um boneco: revólver (uma mão) ou escopeta de dois canos (duas mãos).
## O boneco segura de verdade (toon.agarra), nos olhos de quem joga (cam) ou visto de fora. A escopeta dá dois tiros,
## abre, cospe os cartuchos e recarrega sozinha.
extends Node3D

const Sfx := preload("res://scripts/sfx.gd")
const RECARGA := 1.55
## Por onde passa a linha da mira no modelo (x, y) e a que distância do olho a arma fica (z).
const MIRA_LINHA := {"pistola": Vector3(0, 0.083, -0.4), "escopeta": Vector3(0, 0.094, -0.24)}
const ARMADO := 0.9
const POSES := preload("res://scripts/arena/arena_arma.gd").POSE

var t: Node3D                     # o boneco que segura
var tipo := "pistola"
var cam: Camera3D                 # só na minha arma: nos meus olhos quando "olhos"
var olhos := false
var manual := false               # quem chama passo() é a cena (na mesma hora em que a câmera mexe)
var mira := Vector3.ZERO          # direção no mundo (ZERO = para a frente do boneco)
var tremida := Vector2.ZERO       # atraso atrás do mouse
var mirando := 0.0                # 0 a 1: mira no olho
var veloc := 0.0                  # velocidade de quem anda (balanço)
var modelo: Node3D
var tiros := 2
var _pp: GDScript = load("res://scripts/pistola.gd")
var correndo := 0.0               # 0 a 1: arma de lado, no jeito de correr
var _saque := 0.0
var _coice := 0.0
var _sai := Vector3.ZERO          # empurrão para a arma não entrar no corpo
var _pontos := PackedVector3Array()
var _anda := 0.0
var _t := 0.0
var _rec := -1.0                  # tempo da recarga (-1 = pronta)
var _passos := 0                  # sons e cartuchos já soltos nesta recarga
var _mira_t := 0.0
var _canos: Node3D
var _caes: Array = []
var _cart: Array = []
var _cart0: Array = []
var _novos: Array = []            # cartuchos na mão que recarrega


var inspecao := -1.0

func inspeciona() -> void:
	if olhos and visible and inspecao < 0.0:
		inspecao = 0.0

static func nova(boneco: Node3D, qual: String, camera: Camera3D = null) -> Node3D:
	var a: Node3D = load("res://scripts/arma_mao.gd").new()
	a.t = boneco
	a.tipo = qual
	a.cam = camera
	if camera != null:
		boneco.olho = camera
	a.manual = camera != null
	a.process_priority = -9
	boneco.add_child(a)
	return a


func _ready() -> void:
	top_level = true
	t.armado = true
	t.na_ultima_hora = func():
		if not olhos:
			_poe()
	modelo = _pp.make(tipo)
	add_child(modelo)
	if tipo == "escopeta":
		_canos = modelo.find_child("Canos", true, false)
		_caes = [modelo.find_child("CaoE", true, false), modelo.find_child("CaoD", true, false)]
		_cart = [_canos.get_node("Cart0"), _canos.get_node("Cart1")]
		_cart0 = [_cart[0].position, _cart[1].position]
		for c in _caes:
			c.rotation.x = 0.75
	passo(0.0)


func _exit_tree() -> void:
	if is_instance_valid(t):
		t.armado = false
		t.na_ultima_hora = Callable()


func boca() -> Vector3:
	return (modelo.get_node("Boca") as Node3D).global_position


func pronta() -> bool:
	return _rec < 0.0 and (tipo != "escopeta" or tiros > 0)


## Um tiro: coice, cão, tambor. para = onde bateu (os outros veem o cano apontar para lá).
func dispara(para := Vector3.INF) -> void:
	_coice = 1.0
	if para != Vector3.INF and not olhos:
		mira = (para - boca()).normalized()
		_mira_t = 0.8
	if tipo != "escopeta":
		_pp.fire_anim(modelo)
		return
	var k := 2 - tiros if tiros > 0 else 1
	tiros = maxi(0, tiros - 1)
	_caes[k].rotation.x = 0.0
	(modelo.get_node("Boca") as Node3D).position.x = [-0.0215, 0.0215][1 - k]
	if tiros == 0:
		recarrega(0.32)


func recarrega(espera := 0.0) -> void:
	if tipo != "escopeta" or _rec >= 0.0 or (tiros >= 2 and espera == 0.0):
		return
	_rec = 0.0
	_passos = 0
	_rec -= 0.0
	_t0 = espera


var _t0 := 0.0


func _process(delta: float) -> void:
	if not manual:
		passo(delta)


func passo(delta: float) -> void:
	if t == null or not is_instance_valid(t) or modelo == null:
		return
	t.armado = true
	_t += delta
	_saque = minf(1.0, _saque + delta / 0.45)
	_coice = move_toward(_coice, 0.0, delta * (3.2 if tipo == "pistola" else 2.3))
	tremida = tremida.lerp(Vector2.ZERO, clampf(delta * 8.0, 0.0, 1.0))
	_mira_t -= delta
	if _mira_t <= 0.0 and not olhos:
		mira = mira.lerp(Vector3.ZERO, clampf(delta * 5.0, 0.0, 1.0)) if mira.length() > 0.05 else Vector3.ZERO
	if tipo == "escopeta":
		_recarregando(delta)
	var some: bool = t.mole != null or (t.emote != "" and not olhos)
	visible = not some
	if some:
		return
	_poe(delta)


## Arma no lugar e mãos nela; vista de fora, o boneco chama de novo depois de mexer o corpo (toon.na_ultima_hora).
func _poe(delta := 0.0) -> void:
	if not visible or t.mole != null:
		return
	var dois := tipo == "escopeta"
	if delta > 0.0:   # correndo e sem mirar, atirar nem recarregar
		var corre: bool = float(t.walk_speed) > 4.0 and mirando < 0.1 and _coice <= 0.0 and _rec < 0.0 and (olhos or mira.length() < 0.05 or _mira_t <= 0.25)
		correndo = move_toward(correndo, 1.0 if corre else 0.0, delta * (6.0 if corre else 10.0))
	var j: Array = preload("res://scripts/arena/arena_arma.gd").corrida(not dois, _anda * 0.5, smoothstep(0.0, 1.0, correndo), olhos)
	var sobe := 1.0 - pow(1.0 - _saque, 3.0)
	var coice := sin(_coice * PI) * 0.4 + _coice * _coice
	var aberta := _abertura()
	_anda += delta * (4.0 + (veloc if olhos else float(t.walk_speed)) * 1.9)
	var x := Transform3D()
	if olhos and cam != null:
		var w := clampf(veloc / 5.0, 0.0, 1.0)
		var p := Vector3(0.13, -0.22, -0.34) if dois else Vector3(0.17, -0.19, -0.5)
		p += Vector3(cos(_anda * 0.5) * 0.012, -absf(sin(_anda * 0.5)) * 0.016, 0) * w * (1.0 - correndo) + j[0]
		p += Vector3(-tremida.x * 0.25, tremida.y * 0.25 + sin(_t * 1.7) * 0.003 - (1.0 - sobe) * 0.3, _coice * (0.12 if dois else 0.09))
		p += Vector3(-0.02, -0.035, -0.09) * aberta
		var r: Vector3 = Vector3(coice * (0.45 if dois else 0.7) + 0.02 + aberta * 0.3, -tremida.x * 0.8 + (0.13 if dois else 0.05), tremida.x * 0.6 - _coice * 0.15 + aberta * 0.35) + j[1]
		if mirando > 0.0:   # a linha da mira (alça e massa) fica no centro exato da tela
			var esc := 1.0 if dois else 1.12
			var linha: Vector3 = MIRA_LINHA[tipo]
			var solta := Vector3(-tremida.x * 0.05, tremida.y * 0.05 + sin(_t * 1.7) * 0.0008, _coice * 0.06)
			p = p.lerp(Vector3(-linha.x, -linha.y, 0) * esc + Vector3(0, 0, linha.z) + solta, mirando)
			r = r.lerp(Vector3(coice * 0.16, 0, 0), mirando)
		x = cam.global_transform.orthonormalized() * Transform3D(Basis.from_euler(r).scaled(Vector3.ONE * (1.0 if dois else 1.12)), p)
		if inspecao >= 0.0:
			inspecao += delta
			if inspecao >= 2.3 or not pronta() or mirando > 0.0 or _coice > 0.0 or correndo > 0.0 or _saque < 1.0:
				inspecao = -1.0
			else:
				var pose := preload("res://scripts/arena/arena_arma.gd").examina(p, r, inspecao)
				pose.basis = pose.basis.scaled(Vector3.ONE * (1.0 if dois else 1.12))
				x = cam.global_transform.orthonormalized() * pose
	else:
		var b := t.global_basis.orthonormalized()
		var d := (-b.z).lerp(mira, clampf(mira.length(), 0.0, 1.0)).normalized() if mira.length() > 0.05 else -b.z
		if correndo > 0.0:
			d = d.lerp(-b.z, smoothstep(0.0, 1.0, correndo)).normalized()
		if absf(d.y) > 0.98:
			d = -b.z
		b = Basis.looking_at(d, Vector3.UP.lerp(t.alto_do_peito(), 0.75).normalized())
		var o: Vector3 = t.ombro_mundo(1)
		var e: float = t.body.global_basis.get_scale().x
		var p := Vector3(-0.02, -0.05, -0.48)
		if dois:   # na altura das costelas, com a coronha debaixo do braço
			p = Vector3(0.045, -0.15, -0.13) + Vector3(0.06, 0.04, -0.1) * float(t.get("deita") if t.get("deita") != null else 0.0)
		p += j[0]
		p.z += _coice * 0.07
		p.y -= (1.0 - sobe) * 0.2
		x = Transform3D(b * Basis.from_euler(j[1]) * Basis(Vector3.RIGHT, coice * (0.35 if dois else 0.6) - (1.0 - sobe) * 0.8 + aberta * 0.25).scaled(Vector3.ONE * e * (0.95 if dois else 1.1)), o + b * p * e)
		if _pontos.is_empty():
			_pontos = t.pontos_da_arma(modelo)
		if delta == 0.0:
			_sai = t.acha_lugar(x, modelo.transform, _pontos, _sai, _maos, true)
		x.origin += t.body.global_basis * _sai
	global_transform = x
	if not dois and _coice <= 0.0:   # mirando, o polegar arma o cão: ele sai da frente da mira
		(modelo.find_child("Cao", true, false) as Node3D).rotation.x = ARMADO * mirando
	if not dois:   # giro de pistoleiro ao sacar
		modelo.rotation.x = (1.0 - sobe) * TAU
	_maos(x)
	if not (olhos and cam != null):   # braço curto: a arma vem para mais perto do corpo
		for k in 3:
			var f: Vector3 = t.falta_braco(1) + t.falta_braco(0)
			if f.length() < 0.002:
				break
			x.origin += f
			global_transform = x
			_maos(x)


func _maos(x: Transform3D) -> void:
	var b := x.basis.orthonormalized()
	var e := x.basis.get_scale().x
	var pose: Dictionary = POSES.get(tipo, POSES.pistola)
	if tipo != "escopeta":
		t.agarra_gatilho(1, x * (pose.gat as Vector3), b * Vector3(0, pose.cai, -1), b * Vector3(-1, 0, 0), pose.lado * e, pose.dedos, _coice * 0.25)
		if not (olhos and cam != null):   # de fora: braço quase reto, cotovelo caído; quem inclina no cabo é o pulso
			t._agarra[1].polo = Vector3(0.45, -0.9, 0.1)
		return
	t.agarra_gatilho(1, x * (pose.gat as Vector3), b * Vector3(0, pose.cai, -1), b * Vector3(-1, 0, 0), pose.lado * e, pose.dedos, _coice * 0.25)
	var c := x * modelo.transform * _canos.transform   # a mão da telha acompanha os canos abrindo
	var cb := c.basis.orthonormalized()
	var telha := c * Vector3(-0.004, -0.003, -0.075)
	if _rec < 0.2 or _rec > 1.06:
		t.agarra(0, telha, cb * Vector3(1, 0.05, -0.35), cb * Vector3(0, 1, 0), pose.telha)
		_na_mao(false, c)
		return
	# recarga: a mão larga a telha, busca dois cartuchos no bolso, empurra para dentro dos canos e volta
	var bolso := x * Vector3(-0.1, -0.26, 0.1)
	var meio: Vector3 = (_cart0[0] + _cart0[1]) * 0.5
	var fora := c * (meio + Vector3(0, 0.035, 0.1))
	var dentro := c * (meio + Vector3(0, 0.012, 0.035))
	var onde := telha.lerp(bolso, smoothstep(0.2, 0.4, _rec))
	onde = onde.lerp(fora, smoothstep(0.42, 0.62, _rec)).lerp(dentro, smoothstep(0.64, 0.86, _rec))
	onde = onde.lerp(telha, smoothstep(0.92, 1.06, _rec))
	t.agarra(0, onde, cb * Vector3(0.6, 0.5, -1), cb * Vector3(1, -0.35, 0.3), "fino")   # vem de baixo e de lado: não tapa a tela
	_na_mao(_rec > 0.4 and _rec < 0.66, Transform3D(cb.scaled(Vector3.ONE * e), onde))


## Os dois cartuchos novos entre os dedos, enquanto a mão vem do bolso.
func _na_mao(sim: bool, em: Transform3D) -> void:
	if not sim:
		for n in _novos:
			n.visible = false
		return
	if _novos.is_empty():
		for k in 2:
			var n := _cart[k].duplicate() as Node3D
			n.top_level = true
			add_child(n)
			_novos.append(n)
	for k in 2:
		_novos[k].visible = visible
		_novos[k].global_transform = em * Transform3D(_cart[k].basis, Vector3(_cart0[k].x - (_cart0[0].x + _cart0[1].x) * 0.5, -0.004, -0.03))


# ---------------------------------------------------------------- escopeta: abre, cospe, recarrega, fecha

func _abertura() -> float:
	if _rec < 0.0:
		return 0.0
	return smoothstep(0.0, 0.2, _rec) * (1.0 - smoothstep(1.08, 1.2, _rec))


func _recarregando(delta: float) -> void:
	if _rec < 0.0:
		return
	if _t0 > 0.0:
		_t0 -= delta
		return
	_rec += delta
	var a := _abertura()
	_canos.rotation.x = -0.62 * a
	(modelo.find_child("Alavanca", true, false) as Node3D).rotation.y = -0.5 * a
	var em := _canos.global_position
	if _passos == 0:
		_passos = 1
		_som("abre_arma", em, -3.0)
	if _passos == 1 and _rec > 0.2:
		_passos = 2
		for k in 2:
			_cart[k].visible = false
			_voa(_cart[k].global_transform)
	if _passos == 2 and _rec > 0.88:
		_passos = 3
		_som("clique", em, -8.0)
	if _rec > 0.62:
		for k in 2:   # os novos entram escorregando
			var u := smoothstep(0.62 + k * 0.12, 0.88 + k * 0.12, _rec)
			_cart[k].visible = u > 0.0
			_cart[k].position = _cart0[k] + Vector3(0, 0.03 * (1.0 - u), 0.09 * (1.0 - u * u))
	if _passos == 3 and _rec > 1.0:
		_passos = 4
		_som("clique", em, -10.0)
	if _passos == 4 and _rec > 1.07:
		_passos = 5
		_som("fecha_arma", em, 0.0)
	if _rec > 1.2:
		for c in _caes:
			c.rotation.x = 0.75 * smoothstep(1.2, 1.4, _rec)
	if _rec >= RECARGA:
		_rec = -1.0
		tiros = 2
		_canos.rotation.x = 0.0
		for c in _caes:
			c.rotation.x = 0.75


func _som(nome: String, em: Vector3, db: float) -> void:
	if is_inside_tree():
		_pp.toca(t.get_parent(), Sfx.get_sound(nome), em, 0.0, db)


## Cartucho vazio pula para trás por cima do ombro e quica no chão.
func _voa(de: Transform3D) -> void:
	if not is_inside_tree():
		return
	var c := _cart[0].duplicate() as Node3D
	c.visible = true
	c.top_level = true
	t.get_parent().add_child(c)
	c.global_transform = de
	var b := global_basis.orthonormalized()
	var v := b.z * randf_range(1.1, 1.6) + Vector3.UP * randf_range(1.5, 2.1) + b.x * randf_range(0.1, 0.8)
	var gira := Vector3(randf_range(-14, -8), randf_range(-3, 3), 0)
	var chao: float = t.global_position.y + 0.015
	var est := {"p": de.origin, "v": v, "q": 0}
	var tw := c.create_tween()
	tw.tween_method(func(_u: float):
		var dt := minf(c.get_process_delta_time(), 0.05)
		est.v.y -= 9.0 * dt
		est.p += est.v * dt
		if est.p.y < chao and est.v.y < 0.0:
			est.p.y = chao
			est.v = Vector3(est.v.x * 0.5, -est.v.y * 0.38, est.v.z * 0.5)
			est.q += 1
			if est.q == 1:
				_pp.toca(c.get_parent(), Sfx.get_sound("cartucho"), est.p, 0.0, -6.0)
		var g: Vector3 = gira * (0.35 if est.q > 0 else 1.0) * (0.0 if est.q > 3 else 1.0)
		c.global_position = est.p
		c.rotate_object_local(Vector3.RIGHT, g.x * dt), 0.0, 1.0, 2.2)
	tw.tween_property(c, "scale", Vector3.ONE * 0.001, 0.3)
	tw.tween_callback(c.queue_free)
