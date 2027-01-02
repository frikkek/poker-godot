## Eu na arena: corpo, câmera nos olhos, andar, correr, agachar, pular, subir degrau, mirar e atirar.
## O tiro acerta na minha tela (sai do centro exato da câmera) e o arena_main manda para o host conferir.
extends CharacterBody3D

const Arma := preload("res://scripts/arena/arena_arma.gd")
const Outro := preload("res://scripts/arena/arena_outro.gd")
const Regras := preload("res://scripts/arena/arena_regras.gd")
const Dados := preload("res://scripts/arena/arena_armas.gd")
const Chars := preload("res://scripts/characters.gd")
const Teclas := preload("res://scripts/teclas.gd")
const ANDA := 3.7
const CORRE := 5.9
const AGACHA := 1.9
const RASTEJA := 0.85
static var RECUA := 0.28
const PULO := 5.0
const GRAV := 13.0
const DEGRAU := 0.38
const FOV := 74.0
const OLHO := 1.1
const DERRAPA := 8.3           # velocidade no começo da derrapada
const DERRAPA_T := 0.75
const MIRA_T := 0.12           # segundos para a mira chegar no olho

signal atirou(tipo: String, de: Vector3, dir: Vector3, resta: int)
signal recarregou(tipo: String, truque: int)
signal jogou(de: Vector3, vel: Vector3)

var toon: Node3D
var arma: Node3D
var camera: Camera3D
var _pivo: Node3D
var yaw := 0.0
var pitch := 0.0
var vivo := false
var principal := "fuzil"
var atual := ""
var antes := "pistola"
var pente := {}
var reserva := {}
var abacaxis := 0
var mirando := 0.0
var agachado := 0.0
var deitado := 0.0
var quer_deitar := false       # Alt liga e desliga
var _alt := false
var correndo := false
var pende := 0.0                # espiando na quina: -1 esquerda, 1 direita
var e_ocupado := false          # tem algo para usar com o E aqui perto: ele não inclina
var derrapa := 0.0              # segundos que faltam da derrapada
var derrapada := 0.0            # 0..1, macio, para a câmera e o corpo
var _derrapa_dir := Vector3.ZERO
var _derrapa_cd := 0.0
var _ctrl := false
var _tranco := 0.0              # apanhei: a cabeça vira para longe do golpe
var travado := false            # menu aberto: não obedece
var disfarce: Node3D = null     # objeto que eu virei (esconde-esconde): câmera de fora e sem arma
var meio := 0.78
var giro_objeto := 0.0
var _casco: StaticBody3D
var _anda_t := 0.0
var turbo := 1.0                # café coado: corre mais
var rec_k := 1.0                # pimenta: recarrega mais rápido
var teste := {}                 # testes: {anda: Vector2, corre, agacha, mira, atira, pula}
var _cd := 0.0
var _rec := -1.0
var _coice := Vector2.ZERO      # quanto o recuo já levou a câmera (graus: lado, altura)
var _coice_q := Vector2.ZERO    # até onde ele quer levar (o caminho de cada arma está em arena_armas.gd)
var _rajada := 0.0              # tiros seguidos: diz em que ponto do caminho estou
var _firma := 0.0               # soltei o gatilho: quanto falta para a mira começar a voltar
var _abre := 0.0
var _segurando := false
var _volta_para := ""           # depois da frigideira rápida
var _volta_t := 0.0
var _golpe_t := -1.0
var _solta_t := -1.0
var _treme := 0.0
var _soco := Vector2.ZERO         # recarga: a vista leva um tranquinho em cada batida (altura, tombo), numa mola
var _soco_v := Vector2.ZERO
var _passo := 0.0
var _caindo := 0.0
var _desvio_y := 0.0            # degrau: a câmera sobe macio
var _corpo: CollisionShape3D
var _cabeca: CollisionShape3D


func prepara(look: String) -> void:
	collision_layer = 0
	collision_mask = 1 | 32     # 32 = as barracas das ondas
	floor_snap_length = 0.3
	floor_max_angle = deg_to_rad(50)
	safe_margin = 0.02
	var f: Array = Outro.formas(self)
	_corpo = f[0]
	_cabeca = f[1]
	toon = Outro.Boneco.new()
	toon.standing = true
	toon.rig_arena = true
	toon.setup(Chars.by_id(look), 1)
	toon.scale = Vector3.ONE * Outro.ESCALA
	toon.pose_idle = false
	add_child(toon)
	if toon.face_quad != null:
		toon.face_quad.material_override = Settings.rosto_mat(Settings.load_face().save_png_to_buffer())
	_pivo = Node3D.new()
	_pivo.position.y = OLHO
	add_child(_pivo)
	camera = Camera3D.new()
	camera.fov = FOV
	camera.near = 0.03
	camera.cull_mask = 0xFFFFF & ~2
	_pivo.add_child(camera)
	arma = Arma.nova(toon, "pistola", camera)
	arma.tranquinho.connect(func(q: float):   # as do fim (encaixou, fechou) batem mais forte
		var forte := 0.35 if q < 0.55 else 0.75
		_soco_v += Vector2(-forte, forte * (0.6 if q < 0.55 else -0.6)))
	arma.olhos = true
	process_priority = -10
	visible = false


func nasce(p: Vector3, giro: float, qual: String) -> void:
	despe()
	vivo = true
	visible = true
	collision_layer = Outro.CAMADA
	global_position = p
	velocity = Vector3.ZERO
	yaw = giro
	pitch = 0.0
	principal = qual
	_coice = Vector2.ZERO
	_coice_q = Vector2.ZERO
	_rajada = 0.0
	_rec = -1.0
	_cd = 0.25
	_volta_para = ""
	_golpe_t = -1.0
	_solta_t = -1.0
	agachado = 0.0
	deitado = 0.0
	quer_deitar = false
	pende = 0.0
	derrapa = 0.0
	derrapada = 0.0
	mirando = 0.0
	if toon.mole != null:
		toon.levanta()
		toon._volta = 0.0
		toon._poe_pose(toon._limpa)
	toon.rotation = Vector3(0, giro, 0)
	toon.pega_fps = true
	toon.olho = camera
	toon.olhos(true)
	for n in [principal, "pistola"]:
		pente[n] = Dados.capacidade(n, arma.pares)
		reserva[n] = int(Dados.ARMAS[n].reserva)
	abacaxis = 1
	antes = "pistola"
	atual = ""
	pega(principal)
	camera.make_current()


func morre(golpe: Vector3, onde: Vector3) -> void:
	vivo = false
	despe()
	collision_layer = 0
	velocity = Vector3.ZERO
	correndo = false
	mirando = 0.0
	camera.fov = FOV
	arma.luneta(false)
	toon.visible = true
	arma.some()
	toon.olhos(false)
	toon.agacha = 0.0
	toon.deita = 0.0
	toon.inclina = 0.0
	toon.derrapa = 0.0
	toon.walk_speed = 0.0
	var fora: Array[RID] = [get_rid()]
	toon.amolece(golpe, Outro.chao_embaixo(self), Callable(), fora, onde)


func pega(qual: String) -> void:
	if qual == atual or not vivo or disfarce != null or not (qual == principal or qual in ["pistola", "frigideira"]):
		return
	if atual != "" and atual != "frigideira":
		antes = atual
	atual = qual
	_rec = -1.0
	_volta_para = ""
	_golpe_t = -1.0
	_cd = maxf(_cd, 0.0) if atual == "frigideira" else 0.28
	arma.troca(qual)
	arma.sem = clampi(2 - int(pente.get(qual, 2)), 0, 2)
	arma.doura()
	Arma.toca(get_parent(), "sacar", global_position + Vector3(0, 1, 0), -12.0, 1.1, 3.0)


func roda(passo: int) -> void:
	var l := [principal, "pistola", "frigideira"]
	pega(l[posmod(l.find(atual) + passo, 3)])


func recarrega() -> void:
	if not vivo or _rec >= 0.0 or atual == "frigideira" or arma.ocupada() or int(pente[atual]) >= Dados.capacidade(atual, arma.pares) or int(reserva[atual]) <= 0:
		return
	_rec = 0.0
	var truque: int = int(teste.get("rara", arma.sorteia_rara(atual)))
	arma.recarrega(_dura_rec(), truque, int(pente[atual]), int(reserva[atual]))
	recarregou.emit(atual, truque)


func recarregando() -> float:
	return clampf(_rec / _dura_rec(), 0.0, 1.0) if _rec >= 0.0 else 0.0


func _dura_rec() -> float:
	return Dados.tempo_recarga(atual, int(pente[atual]), int(reserva[atual]), arma.pares) * rec_k


## Nas ondas: comprou ou ganhou outra arma principal no meio do jogo (a munição certa vem do host).
func arma_nova(qual: String) -> void:
	principal = qual
	pente[qual] = Dados.capacidade(qual, arma.pares)
	reserva[qual] = int(Dados.ARMAS[qual].reserva)
	atual = "frigideira"
	antes = "pistola"
	pega(qual)


## O host corrigiu a minha conta (caixa de munição, tiro recusado).
func municao(qual: String, p: int, r: int, ab: int) -> void:
	if pente.has(qual):
		pente[qual] = p
		reserva[qual] = r
	abacaxis = ab


func frigideira() -> void:
	if not vivo or arma.ocupada() and _rec < 0.0 or _cd > 0.0 and atual == "frigideira":
		return
	if atual != "frigideira":
		var de := atual
		pega("frigideira")
		arma._saque = 1.0
		_volta_para = de
		_volta_t = 0.6
	_cd = 0.0
	_atira()


func joga() -> void:
	if not vivo or disfarce != null or abacaxis <= 0 or arma.ocupada() and _rec < 0.0 or _golpe_t >= 0.0:
		return
	_rec = -1.0
	abacaxis -= 1
	arma.joga()
	_solta_t = 0.25
	_cd = maxf(_cd, 0.45)


func _tecla(k: int) -> bool:
	return not travado and Teclas.segura(k)


func entrada(e: InputEvent) -> void:
	if travado or not vivo:
		return
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var s := 0.0044 * (0.25 + Settings.mouse_sensitivity) * tan(deg_to_rad(camera.fov * 0.5)) / tan(deg_to_rad(FOV * 0.5))
		var g := _segura_recuo(Vector2(-e.relative.x, -e.relative.y) * s)
		yaw = wrapf(yaw + g.x, -PI, PI)
		pitch = clampf(pitch + g.y, -1.45, 1.45)
		arma.tremida = (arma.tremida + e.relative * 0.001 * (1.0 - mirando * 0.7)).limit_length(0.1)
	elif disfarce != null:
		if e is InputEventMouseButton and e.pressed and e.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			giro_objeto += deg_to_rad(15.0) * (1.0 if e.button_index == MOUSE_BUTTON_WHEEL_UP else -1.0)
	elif e is InputEventMouseButton and e.pressed:
		match e.button_index:
			MOUSE_BUTTON_WHEEL_UP: roda(-1)
			MOUSE_BUTTON_WHEEL_DOWN: roda(1)
	elif e is InputEventKey and e.pressed and not e.echo:
		match Teclas.de(e):
			KEY_1: pega(principal)
			KEY_2: pega("pistola")
			KEY_3: pega("frigideira")
			KEY_G: joga()
			KEY_V, KEY_F: frigideira()
			KEY_R: recarrega()
			KEY_X: pega(antes)


func abertura() -> float:
	var a: Array = Dados.ARMAS[atual].abre
	var g := lerpf(float(a[0]), float(a[1]), smoothstep(0.5, 1.0, mirando))
	var v := Vector2(velocity.x, velocity.z).length()
	var mexe := (v / ANDA * 0.45 + (1.6 if not is_on_floor() else 0.0)) * lerpf(1.0, 0.35, mirando)
	return (g * (1.0 + mexe) + _abre * lerpf(1.0, 0.4, mirando)) * lerpf(1.0, 0.75, agachado) * lerpf(1.0, 0.45, deitado)   # deitado, a arma apoiada quase não abre


## Desvio em graus → pixels na tela, para a mira desenhada mostrar a verdade.
func abre_px() -> float:
	var alto := get_viewport().get_visible_rect().size.y
	return tan(deg_to_rad(abertura())) / tan(deg_to_rad(camera.fov * 0.5)) * alto * 0.5


func na_luneta() -> bool:
	return vivo and atual == "olheiro" and mirando > 0.92 and _rec < 0.0


func olho() -> Vector3:
	return global_position + Vector3(0, lerpf(lerpf(1.13, 0.91, agachado) - derrapada * 0.1, 0.45, deitado), 0) + _para_o_lado()


func _para_o_lado() -> Vector3:
	return Basis(Vector3.UP, yaw) * Vector3(Outro.PENDE * pende, 0, 0)


func _atira() -> void:
	if _cd > 0.0 or not vivo or (arma._joga >= 0.0 or arma._bebe >= 0.0):
		return
	var a: Dictionary = Dados.ARMAS[atual]
	if atual == "frigideira":
		_cd = float(a.cad)
		arma.dispara()
		Arma.toca(get_parent(), "ar", global_position + Vector3(0, 1, 0), 1.0, 0.9, 3.0)
		_golpe_t = 0.13
		return
	if int(pente[atual]) <= 0:
		if not _segurando:
			Arma.toca(get_parent(), "sem_bala", arma.boca(), -3.0, 1.0, 3.0)
		recarrega()
		return
	_rec = -1.0
	_cd = Dados.intervalo(atual, arma.pares) + clampf(_cd, -0.017, 0.0)   # o resto do quadro conta: a rajada sai na velocidade certa
	pente[atual] -= 1
	arma.dispara(int(pente[atual]))
	atirou.emit(atual, camera.global_position, -camera.global_basis.z, int(pente[atual]))
	var c := float(a.coice) * lerpf(1.0, 0.72, mirando) * lerpf(1.0, 0.8, agachado) * lerpf(1.0, 0.6, deitado)
	var anda := Dados.recuo(atual, int(_rajada)) * lerpf(1.0, 0.85, mirando) * lerpf(1.0, 0.8, agachado) * lerpf(1.0, 0.6, deitado)
	_coice_q += anda + Vector2(randf_range(-1, 1), randf_range(-1, 1)) * anda.length() * 0.06
	_rajada = floorf(_rajada) + 1.0
	_firma = float(a.cad) * 0.5 + float(Dados.RECUO[atual].firma)
	_abre = minf(_abre + c * 0.14, 1.6)
	_treme = maxf(_treme, c * 0.12)
	if int(pente[atual]) <= 0 and int(reserva[atual]) > 0:   # acabou: recarrega sozinho, depois do coice
		Net.after(self, 0.3 if atual != "olheiro" else 0.95, func():
			if vivo and int(pente.get(atual, 1)) <= 0:
				recarrega())


## Puxar o mouse contra o recuo gasta o recuo antes de mexer no olhar: soltando o gatilho, a mira não desce além de onde estava.
func _segura_recuo(g: Vector2) -> Vector2:
	for k in 2:
		var tem := deg_to_rad(_coice[k])
		if g[k] * tem < 0.0:
			var come := signf(g[k]) * minf(absf(g[k]), absf(tem))
			_coice[k] += rad_to_deg(come)
			_coice_q[k] += rad_to_deg(come)
			g[k] -= come
	return g


## Estrondo perto: a câmera sacode.
func treme(quanto: float) -> void:
	_treme = maxf(_treme, quanto)


## Levei um golpe daquele lado (ângulo na tela, 0 = na frente): a cabeça pende para o outro.
func tranco(ang: float, dano: float) -> void:
	_tranco = clampf(_tranco - sin(ang) * dano * 0.0035, -0.16, 0.16)


func _process(delta: float) -> void:
	if not vivo or toon == null:
		return
	delta = minf(delta, 0.1)
	if disfarce != null:
		_de_fora(delta)
		return
	_cd -= delta
	var solto := Input.mouse_mode == Input.MOUSE_MODE_CAPTURED and not travado
	var quer_mira: bool = bool(teste.get("mira", solto and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT))) and atual != "frigideira" and _rec < 0.0 and arma._joga < 0.0 and arma._bebe < 0.0 and _solta_t < 0.0 and not (atual == "olheiro" and arma._ferrolho_t >= 0.3)
	mirando = move_toward(mirando, 1.0 if quer_mira else 0.0, delta / MIRA_T)
	var quer: bool = bool(teste.get("atira", solto and Input.is_mouse_button_pressed(MOUSE_BUTTON_LEFT)))
	if quer and (bool(Dados.ARMAS[atual].auto) or not _segurando):
		_atira()
	_segurando = quer
	if _rec >= 0.0:
		_rec += delta
		if _rec >= _dura_rec():
			_rec = -1.0
			var poe := mini(Dados.capacidade(atual, arma.pares) - int(pente[atual]), int(reserva[atual]))
			pente[atual] += poe
			reserva[atual] -= poe
	if _golpe_t >= 0.0:
		_golpe_t -= delta
		if _golpe_t < 0.0:
			atirou.emit("frigideira", camera.global_position, -camera.global_basis.z, 1)
	if _volta_para != "":
		_volta_t -= delta
		if _volta_t <= 0.0:
			var v := _volta_para
			_volta_para = ""
			pega(v)
	if _solta_t >= 0.0:
		_solta_t -= delta
		if _solta_t < 0.0:
			var d := -camera.global_basis.z
			var de := camera.global_position + d * 0.35 - camera.global_basis.x * 0.08
			jogou.emit(de, d * 10.5 + Vector3(0, 2.6, 0) + velocity * 0.5)
	# recuo: sobe num pulo a cada tiro; parou de atirar, a mira volta para onde estava
	_firma -= delta
	if _firma <= 0.0:
		_coice_q = _coice_q.lerp(Vector2.ZERO, clampf(delta * 7.0, 0.0, 1.0)).move_toward(Vector2.ZERO, delta * 1.5)
		_rajada = move_toward(lerpf(_rajada, 0.0, clampf(delta * 5.0, 0.0, 1.0)), 0.0, delta * 4.0)
	_coice = _coice.lerp(_coice_q, clampf(delta * 28.0, 0.0, 1.0))
	_abre = move_toward(_abre, 0.0, delta * 7.0)
	_treme = move_toward(_treme, 0.0, delta * 2.2)
	_camera(delta)


func _camera(delta: float) -> void:
	_desvio_y = lerpf(_desvio_y, 0.0, clampf(delta * 14.0, 0.0, 1.0))
	# os olhos ficam na frente do rosto; olhando para baixo, mais ainda (dá para ver a barriga e os pés)
	var f := lerpf(0.13, 0.25, smoothstep(-0.25, -1.05, pitch))
	_pivo.position = Vector3(0, lerpf(lerpf(OLHO, OLHO - 0.24, agachado), 0.44, smoothstep(0.0, 1.0, deitado)) - derrapada * 0.13 - absf(pende) * 0.05 + _desvio_y - _caindo, 0) + Basis(Vector3.UP, yaw) * Vector3(Outro.PENDE * pende, 0, -f)
	_caindo = lerpf(_caindo, 0.0, clampf(delta * 9.0, 0.0, 1.0))
	var tr := Vector3(randf_range(-1, 1), randf_range(-1, 1), 0) * _treme * 0.006
	_pivo.rotation = Vector3(clampf(pitch + deg_to_rad(_coice.y), -1.5, 1.5), yaw + deg_to_rad(_coice.x), -pende * 0.17 + derrapada * 0.05 + _tranco) + tr
	var passo_ := minf(delta, 0.02)
	_soco_v += (-_soco * 260.0 - _soco_v * 19.0) * passo_
	_soco += _soco_v * passo_
	var olha: float = arma._inclina()   # a cabeça pende de leve para a arma enquanto recarrega
	_pivo.rotation += Vector3(_soco.x - 0.022 * olha + 0.2 * arma.gole, 0.0, _soco.y - 0.02 * olha)
	_tranco = lerpf(_tranco, 0.0, clampf(delta * 7.0, 0.0, 1.0))
	var k := smoothstep(0.0, 1.0, mirando)
	var aberto := FOV + (4.0 if correndo else 0.0) + 8.0 * derrapada
	camera.fov = lerpf(aberto, float(Dados.ARMAS[atual].zoom), k) if k > 0.0 else lerpf(camera.fov, aberto, clampf(delta * 8.0, 0.0, 1.0))
	var l := na_luneta()
	arma.luneta(l)
	toon.visible = not l
	toon.rotation.y = yaw
	toon.position.y = _desvio_y   # no degrau o corpo sobe junto com a câmera (subia antes e aparecia na cara)
	toon.agacha = agachado
	toon.deita = deitado
	toon.olha_x = pitch * 0.55
	var atras := Basis(Vector3.UP, yaw) * Vector3(0, -0.02, RECUA) * smoothstep(0.0, 1.0, deitado)   # deitado, o pescoço entrava na câmera
	toon.position = Vector3(atras.x, _desvio_y + atras.y, atras.z)
	toon.set_meta("recuo", atras)
	toon.inclina = pende
	toon.derrapa = derrapada
	toon.walk_speed = Vector2(velocity.x, velocity.z).length() if is_on_floor() else 0.0
	toon.voando = not is_on_floor() and absf(velocity.y) > 1.2
	toon.mira_olhos(camera.global_position, -camera.global_basis.z)
	arma.mirando = k
	arma.veloc = toon.walk_speed
	arma.pende = pende
	arma.desliza = derrapada
	arma.voo = clampf(velocity.y, -6.0, 6.0) if not is_on_floor() else 0.0
	arma.correndo = move_toward(arma.correndo, 1.0 if correndo and _cd <= 0.0 and _rec < 0.0 and arma._joga < 0.0 and arma._bebe < 0.0 else 0.0, delta * 7.0)
	arma.passo(delta)


func _physics_process(delta: float) -> void:
	if not vivo:
		return
	var i := Vector2.ZERO
	if teste.has("anda"):
		i = teste.anda
	else:
		if _tecla(KEY_A): i.x -= 1
		if _tecla(KEY_D): i.x += 1
		if _tecla(KEY_W): i.y -= 1
		if _tecla(KEY_S): i.y += 1
	i = i.limit_length(1.0)
	var ctrl: bool = teste.get("agacha", not travado and Input.is_key_pressed(KEY_CTRL)) and disfarce == null
	_derrapa_cd -= delta
	# para a frente, na diagonal ou de lado (Shift + A/D + Ctrl); para trás não
	var de_lado: bool = absf(i.x) > 0.5 and i.y < 0.3 and bool(teste.get("corre", _tecla(KEY_SHIFT))) and mirando < 0.1 and not _segurando and _rec < 0.0
	var minimo := ANDA if correndo else ANDA * 0.7
	if ctrl and not _ctrl and (correndo or de_lado) and derrapa <= 0.0 and _derrapa_cd <= 0.0 and is_on_floor() and Vector2(velocity.x, velocity.z).length() > minimo:
		derrapa = DERRAPA_T
		_derrapa_dir = Vector3(velocity.x, 0, velocity.z).normalized()
		Outro.arrasta(get_parent(), global_position)
	_ctrl = ctrl
	var alt: bool = teste.get("deita", _tecla(KEY_ALT) and not Input.is_key_pressed(KEY_ENTER))
	if alt and not _alt and disfarce == null and is_on_floor() and derrapa <= 0.0:
		quer_deitar = not quer_deitar
	_alt = alt
	if quer_deitar and (disfarce != null or not is_on_floor() and velocity.y < -3.0 or bool(teste.get("pula", _tecla(KEY_SPACE))) or bool(teste.get("corre", _tecla(KEY_SHIFT))) and i.y < -0.3):
		quer_deitar = false   # pular, correr ou cair levanta
	var preso := deitado > 0.5 and not quer_deitar and _teto_baixo()
	deitado = move_toward(deitado, 1.0 if quer_deitar or preso else 0.0, delta * 3.2)
	var quer_baixo := ctrl or derrapa > 0.0 or deitado > 0.05
	if not quer_baixo and agachado > 0.3 and _teto():
		quer_baixo = true
	agachado = move_toward(agachado, 1.0 if quer_baixo else 0.0, delta * 7.0)
	if disfarce == null:
		var lado := 0.0
		if derrapa <= 0.0:
			lado = float(teste.get("inclina", (1.0 if _tecla(KEY_E) and not e_ocupado else 0.0) - (1.0 if _tecla(KEY_Q) else 0.0)))
		if deitado > 0.05:
			lado = 0.0
		pende = move_toward(pende, Outro.cabe(self, yaw, lado, lerpf(1.13, 0.91, agachado)), delta * 6.0)
		derrapada = move_toward(derrapada, 1.0 if derrapa > 0.0 else 0.0, delta * 7.0)
		Outro.molda(_corpo, _cabeca, agachado + derrapada * 0.35, _para_o_lado(), deitado)
	else:
		pende = 0.0
		derrapa = 0.0
		derrapada = 0.0
	correndo = bool(teste.get("corre", _tecla(KEY_SHIFT))) and absf(pende) < 0.1 and i.y < -0.3 and not quer_baixo and mirando < 0.1 and not _segurando and _rec < 0.0
	var v := (CORRE if correndo else (AGACHA if quer_baixo else ANDA)) * (float(Dados.ARMAS[atual].peso) if disfarce == null else 0.95) * turbo
	if deitado > 0.05:
		v = lerpf(v, RASTEJA * turbo, deitado)
	if mirando > 0.1:
		v *= 0.55
	elif absf(pende) > 0.3:
		v *= 0.7
	var quero := Basis(Vector3.UP, yaw) * Vector3(i.x, 0, i.y) * v
	var no_chao := is_on_floor()
	var acel := (48.0 if quero.length() > 0.1 else 38.0) if no_chao else 11.0
	var h := Vector3(velocity.x, 0, velocity.z).move_toward(quero, acel * delta)
	if derrapa > 0.0:   # deslizando: a força acaba aos poucos e dá para entortar um pouco o caminho
		derrapa -= delta
		if quero.length() > 0.5:
			_derrapa_dir = _derrapa_dir.slerp(quero.normalized(), clampf(delta * 1.6, 0.0, 1.0)) if _derrapa_dir.dot(quero.normalized()) > -0.9 else _derrapa_dir
		var bateu := derrapa < DERRAPA_T - 0.1 and h.length() < 2.0
		h = _derrapa_dir * lerpf(AGACHA, DERRAPA, clampf(derrapa / DERRAPA_T * 1.25, 0.0, 1.0)) * minf(turbo, 1.1)
		if derrapa <= 0.0 or bateu or not no_chao:
			derrapa = 0.0
			_derrapa_cd = 0.45
	velocity.x = h.x
	velocity.z = h.z
	if no_chao:
		if bool(teste.get("pula", _tecla(KEY_SPACE))) and deitado < 0.3:
			velocity.y = PULO
			if derrapa > 0.0:
				derrapa = 0.0
				_derrapa_cd = 0.45
			agachado = minf(agachado, 0.6)
	else:
		velocity.y = maxf(velocity.y - GRAV * delta, -25.0)
	var queda := velocity.y
	var y := global_position.y
	move_subindo(self, delta)
	if no_chao and is_on_floor() and absf(global_position.y - y) > 0.04:
		_desvio_y = clampf(_desvio_y + y - global_position.y, -0.4, 0.4)
	if not no_chao and is_on_floor() and queda < -3.0:
		_caindo = clampf(-queda * 0.018, 0.0, 0.2)
		_pisa(1.4)
	if disfarce != null and h.length() > 0.4:   # objeto só vira enquanto anda; parado, quem gira é a rodinha
		giro_objeto = lerp_angle(giro_objeto, yaw, clampf(delta * 8.0, 0.0, 1.0))
	if is_on_floor() and disfarce == null:
		_passo += h.length() * delta
		if _passo > (1.9 if correndo else 1.35):
			_passo = 0.0
			if not quer_baixo:
				_pisa(1.0 if correndo else 0.55)


## Deitado debaixo de alguma coisa: não cabe nem agachado.
func _teto_baixo() -> bool:
	return not get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 0.3, 0), global_position + Vector3(0, 1.15, 0), 1)).is_empty()


func _teto() -> bool:
	return not get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(global_position + Vector3(0, 0.7, 0), global_position + Vector3(0, 1.42, 0), 1)).is_empty()


func _pisa(forca: float) -> void:
	for k in get_slide_collision_count():
		var c := get_slide_collision(k)
		if c.get_normal().y > 0.6:
			Arma.pisada(get_parent(), global_position, Arma.piso_de(c.get_collider()), forca)
			return
	Arma.pisada(get_parent(), global_position, "terra", forca)


## Anda e, se bater num degrau baixo, sobe nele sem parar. Vale para gente e bicho.
static func move_subindo(c: CharacterBody3D, delta: float) -> void:
	var passo := Vector3(c.velocity.x, 0, c.velocity.z) * delta
	if c.is_on_floor() and passo.length() > 0.001:
		var de := c.global_transform
		var bate := KinematicCollision3D.new()
		if c.test_move(de, passo, bate) and bate.get_normal().y < 0.6 and not c.test_move(de, Vector3(0, DEGRAU, 0)):
			var alto := de.translated(Vector3(0, DEGRAU, 0))
			var frente := passo.normalized() * maxf(passo.length(), 0.09)
			if not c.test_move(alto, frente):
				var desce := KinematicCollision3D.new()
				if c.test_move(alto.translated(frente), Vector3(0, -DEGRAU - 0.05, 0), desce) and desce.get_normal().y > 0.65:
					var sobe := DEGRAU + desce.get_travel().y
					if sobe > 0.015:
						c.global_position += Vector3(0, sobe + 0.01, 0) + frente * 0.5
	c.move_and_slide()


func estado(nasc: int) -> Array:
	return [global_position.x, global_position.y, global_position.z, yaw if disfarce == null else wrapf(giro_objeto, -PI, PI), 0.0, nasc & 15, (1 if correndo else 0) | (2 if pende < -0.3 else 0) | (4 if pende > 0.3 else 0) | (8 if derrapa > 0.0 else 0) | (16 if quer_deitar or deitado > 0.6 else 0), "", agachado > 0.5, str(Regras.NOMES.find(atual)), mirando, Vector3(pitch, velocity.x, velocity.z), null]


# ---------------------------------------------------------------- disfarce (esconde-esconde)

## Vira um objeto: o boneco some e fica só o modelo, com a caixa dele para levar tiro.
func disfarca(no: Node3D, c: AABB, qual: int) -> void:
	despe()
	disfarce = no
	add_child(no)
	_casco = Outro.casco(c, qual)
	no.add_child(_casco)
	meio = c.size.y * 0.5
	toon.visible = false
	arma.some()
	collision_layer = 0
	_cabeca.disabled = true
	Outro.molda_objeto(_corpo, c)
	giro_objeto = yaw if _anda_t <= 0.0 and giro_objeto == 0.0 else giro_objeto
	arma.luneta(false)
	mirando = 0.0
	agachado = 0.0
	deitado = 0.0
	quer_deitar = false
	velocity.y = 0.0


## Virei objeto: a câmera fica atrás, por cima, e não atravessa parede.
func _de_fora(delta: float) -> void:
	_anda_t = _anda_t + delta if Vector2(velocity.x, velocity.z).length() > 0.3 else 0.0
	disfarce.rotation.y = giro_objeto
	Outro.balanca(disfarce, _anda_t, Vector2(velocity.x, velocity.z).length())
	_pivo.position = Vector3(0, maxf(meio * 1.6, 0.55), 0)
	_pivo.rotation = Vector3(clampf(pitch, -1.35, 0.6), yaw, 0)
	var de := _pivo.global_position
	var dir := (_pivo.global_basis * Vector3(0.0, 0.12, 1.0)).normalized()
	var longe := 2.3 + meio
	var h := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(de, de + dir * longe, 1))
	if not h.is_empty():
		longe = maxf(0.25, de.distance_to(h.position) - 0.18)
	camera.global_position = de + dir * longe
	camera.fov = lerpf(camera.fov, FOV, clampf(delta * 8.0, 0.0, 1.0))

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
		collision_layer = Outro.CAMADA
	camera.position = Vector3.ZERO
	giro_objeto = 0.0
	if vivo:
		arma.tipo = ""
		atual = ""
		pega(principal)
