## Cabeça de quem é do computador na arena. Roda só no host e manda num corpo (arena_outro.gd).
## Serve para dois tipos: com "arma" atira, se esconde, recarrega e joga abacaxi; sem arma ("") só acha, persegue e bate
## (esqueletos das ondas: ligar o sinal "golpeou" e, se quiser outro jeito, trocar _combate num script filho).
## Quem usa dá: corpo, vizinhos (func() -> [{id, no}] de inimigos vivos), caminho (func(de, ate) -> pontos) e ronda (pontos).
extends Node

const Jogador := preload("res://scripts/arena/arena_jogador.gd")
const Dados := preload("res://scripts/arena/arena_armas.gd")

signal quer_atirar(tipo: String, de: Vector3, dir: Vector3)
signal quer_recarregar(tipo: String)
signal quer_jogar(de: Vector3, vel: Vector3)
signal golpeou(alvo: int)

## por nível: atraso para reagir (s), erro da mira (m a 10 m), giro (rad/s), vista (m), quanto usa cobertura e abacaxi
const NIVEL := [{"reage": 0.75, "erro": 1.0, "giro": 3.4, "vista": 24.0, "esperto": 0.15, "pausa": 0.75},
	{"reage": 0.45, "erro": 0.58, "giro": 5.2, "vista": 32.0, "esperto": 0.5, "pausa": 0.42},
	{"reage": 0.27, "erro": 0.3, "giro": 8.0, "vista": 42.0, "esperto": 0.85, "pausa": 0.22}]
const CONE := 0.3                 # cosseno: enxerga uns 72° para cada lado

var corpo: CharacterBody3D
var arma := ""                    # arma principal ("" = corpo a corpo)
var nivel := 1
var vizinhos := Callable()
var caminho := Callable()
var ronda: Array = []
var ficha := {}                   # vida e munição (arena_regras); esqueleto pode deixar vazio
var veloc := 3.6
var alcance_golpe := 1.3
var parado := false
var foge := false                 # escondido no esconde-esconde: só vai para onde mandam e fica quieto

var alvo: Node3D                  # quem ele persegue
var alvo_id := 0
var vendo := false
var _visto_ha := 0.0              # há quanto tempo está vendo sem parar
var _sumiu_ha := 99.0             # há quanto tempo não vê
var _onde := Vector3.INF          # último lugar em que viu ou ouviu alguém
var _reage := 0.4
var _rota := PackedVector3Array()
var _passo := 0
var _rota_t := 0.0
var _fim := Vector3.INF
var _pensa := 0.0
var _erro := Vector3.ZERO
var _erro_quer := Vector3.ZERO
var _erro_t := 0.0
var _lado := 1.0
var _lado_t := 0.0
var _cd := 0.0
var tiros_seguidos := 0
var _rajada := 0
var _esconde := 0.0               # segundos que ainda fica na cobertura
var _preso := 0.0
var _antes := Vector3.ZERO
var _olha := Vector3.INF
var _espia := 0.0
var _bomba_cd := 6.0
var _rec_ate := 0.0


func _ready() -> void:
	_pensa = randf() * 0.15
	_reage = float(NIVEL[nivel].reage)
	_bomba_cd = randf_range(4.0, 10.0)


## Voltou para o jogo: esquece tudo.
func renasce() -> void:
	alvo = null
	vendo = false
	_onde = Vector3.INF
	_rota = PackedVector3Array()
	_passo = 0
	_fim = Vector3.INF
	_esconde = 0.0
	_sumiu_ha = 99.0
	_rec_ate = 0.0
	_cd = 0.5
	_rajada = 0


## Barulho (tiro, estouro): vai ver o que é se não estiver ocupado.
func escuta(em: Vector3, alcance: float) -> void:
	if vendo or corpo == null or not corpo.vivo or corpo.global_position.distance_to(em) > alcance:
		return
	if _onde == Vector3.INF or randf() < 0.3:
		_onde = em + Vector3(randf_range(-1.5, 1.5), 0, randf_range(-1.5, 1.5))
		_sumiu_ha = 4.0
		_fim = Vector3.INF


## Levou tiro: vira para quem atirou.
func levou(de: Vector3) -> void:
	if not vendo:
		_onde = de
		_olha = de
		_espia = 1.4
		_sumiu_ha = 0.6
		_fim = Vector3.INF
	if arma != "" and float(ficha.get("vida", 100.0)) < 40.0 and randf() < float(NIVEL[nivel].esperto) and _esconde <= 0.0:
		_procura_cobertura(de)


func _physics_process(delta: float) -> void:
	if corpo == null or not corpo.vivo:
		return
	if parado:
		corpo.andar = Vector3.ZERO
		corpo.velocity = Vector3.ZERO
		return
	_pensa -= delta
	if _pensa <= 0.0:
		_pensa = 0.12
		_percebe(0.12)
	_cd -= delta
	_rota_t -= delta
	_espia -= delta
	_esconde -= delta
	_bomba_cd -= delta
	_rec_ate -= delta
	if foge:
		var p := _segue_rota()
		if p == Vector3.ZERO and corpo.is_on_floor():
			corpo.andar = Vector3.ZERO
			corpo.velocity = Vector3.ZERO
			return
		if p != Vector3.ZERO:
			corpo.olhar.x = lerp_angle(corpo.olhar.x, atan2(-p.x, -p.z), clampf(delta * 8.0, 0.0, 1.0))
		_anda(p * 4.6, delta)
		return
	var quero := _combate(delta) if vendo and _visto_ha > _reage else _procura(delta)
	_anda(quero, delta)


# ---------------------------------------------------------------- olhos e ouvidos

func linha_livre(de: Vector3, ate: Vector3) -> bool:
	return corpo.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(de, ate, 1)).is_empty()


func ve(no: Node3D) -> bool:
	var de: Vector3 = corpo.olho()
	var para := no.global_position + Vector3(0, 0.85, 0)
	var d := para - de
	var l := d.length()
	if l > float(NIVEL[nivel].vista):
		return false
	var frente := Basis(Vector3.UP, corpo.olhar.x) * Vector3.FORWARD
	if l > 2.6 and frente.dot(d / l) < CONE:
		return false
	return linha_livre(de, para) or linha_livre(de, no.olho() + Vector3(0, 0.12, 0))


func _percebe(passo: float) -> void:
	var melhor: Node3D = null
	var melhor_id := 0
	var nota := INF
	for q in vizinhos.call():
		var no: Node3D = q.no
		if not is_instance_valid(no):
			continue
		var d := corpo.global_position.distance_to(no.global_position) * (0.65 if no == alvo else 1.0)
		if d < nota and ve(no):
			nota = d
			melhor = no
			melhor_id = int(q.id)
	if melhor == null:
		if vendo:
			_rajada = 0
		vendo = false
		_visto_ha = 0.0
		_sumiu_ha += passo
		if not is_instance_valid(alvo):
			alvo = null
		elif not alvo.vivo:
			alvo = null
			_onde = Vector3.INF
		return
	if melhor != alvo or not vendo:
		if melhor != alvo or _sumiu_ha > 1.5:   # acabou de achar: leva um tempo para entender
			_visto_ha = 0.0
			_reage = float(NIVEL[nivel].reage) * randf_range(0.75, 1.4)
		_erro = _sorteia_erro() * 1.6
	alvo = melhor
	alvo_id = melhor_id
	vendo = true
	_visto_ha += passo
	_sumiu_ha = 0.0
	_onde = melhor.global_position


# ---------------------------------------------------------------- andar

func vai_para(p: Vector3) -> void:
	if _fim != Vector3.INF and _fim.distance_to(p) < 0.8:
		return
	if _rota_t > 0.0:
		return
	_fim = p
	_rota = caminho.call(corpo.global_position, p)
	_passo = 0
	_rota_t = randf_range(0.4, 0.7)


func chegou() -> bool:
	return _passo >= _rota.size()


## Direção para o próximo ponto da rota (0 = chegou).
func _segue_rota() -> Vector3:
	while _passo < _rota.size():
		var d := _rota[_passo] - corpo.global_position
		if Vector2(d.x, d.z).length() < 0.35 and absf(d.y) < 1.2:
			_passo += 1
			continue
		d.y = 0.0
		return d.normalized()
	return Vector3.ZERO


## Sem ninguém à vista: vai onde viu ou ouviu, espia, e depois faz a ronda.
func _procura(delta: float) -> Vector3:
	corpo.mirando = move_toward(corpo.mirando, 0.0, delta * 5.0)
	corpo.quer_agachar = false
	_talvez_recarregue(false)
	if vendo and is_instance_valid(alvo):   # viu, mas ainda está entendendo: para e vira
		_vira(alvo.global_position + Vector3(0, 0.8, 0), delta, 0.6)
		return Vector3.ZERO
	if _esconde > 0.0:
		var c := _segue_rota()
		if c == Vector3.ZERO:
			corpo.quer_agachar = true
			if _onde != Vector3.INF:
				_vira(_onde + Vector3(0, 0.9, 0), delta)
		else:
			_vira(corpo.global_position + c * 3.0 + Vector3(0, 0.95, 0), delta)
		return c * veloc * 1.35
	if _onde != Vector3.INF:
		if arma != "" and _bomba_cd <= 0.0 and _sumiu_ha > 0.8 and _sumiu_ha < 4.0:
			_joga_abacaxi()
		vai_para(_onde)
		if (chegou() and _fim.distance_to(_onde) < 0.8) or _sumiu_ha > 14.0:
			_onde = Vector3.INF
			_espia = randf_range(0.8, 1.8)
			_olha = corpo.global_position + Vector3(randf_range(-1, 1), 0, randf_range(-1, 1)).normalized() * 5.0
		var d := _segue_rota()
		if _espia > 0.0 and _olha != Vector3.INF:
			_vira(_olha + Vector3(0, 0.9, 0), delta)
		elif d != Vector3.ZERO:
			_vira(corpo.global_position + d * 4.0 + Vector3(0, 0.95, 0), delta)
		return d * veloc * (1.3 if _sumiu_ha > 2.0 else 1.0)
	if _espia > 0.0 and _olha != Vector3.INF:
		_vira(_olha + Vector3(0, 0.9, 0), delta, 0.5)
		return Vector3.ZERO
	if chegou() and not ronda.is_empty():
		_rota_t = 0.0
		_fim = Vector3.INF
		vai_para(ronda.pick_random())
	var r := _segue_rota()
	if r != Vector3.ZERO:
		_vira(corpo.global_position + r * 4.0 + Vector3(0, 0.95 + sin(Time.get_ticks_msec() * 0.001) * 0.2, 0), delta, 0.7)
	return r * veloc


func _vira(p: Vector3, delta: float, k := 1.0) -> float:
	var d: Vector3 = p - corpo.olho()
	if d.length() < 0.05:
		return 0.0
	var gy := atan2(-d.x, -d.z)
	var gx := clampf(atan2(d.y, Vector2(d.x, d.z).length()), -1.3, 1.3)
	var v := float(NIVEL[nivel].giro) * k
	var falta := angle_difference(corpo.olhar.x, gy)
	corpo.olhar.x = wrapf(corpo.olhar.x + clampf(falta * minf(1.0, delta * 11.0), -v * delta, v * delta), -PI, PI)
	corpo.olhar.y += clampf((gx - corpo.olhar.y) * minf(1.0, delta * 11.0), -v * delta, v * delta)
	return absf(angle_difference(corpo.olhar.x, gy)) + absf(gx - corpo.olhar.y)


func _anda(quero: Vector3, delta: float) -> void:
	quero *= float(Dados.ARMAS[arma].peso) if arma != "" and not foge else 1.0
	if corpo.quer_agachar:
		quero *= 0.5
	for q in corpo.get_parent().get_children():   # não se empilham
		if q != corpo and q is CharacterBody3D and q.get("vivo") == true:
			var d: Vector3 = corpo.global_position - q.global_position
			d.y = 0.0
			if d.length() < 0.6 and d.length() > 0.01:
				quero += d.normalized() * (0.6 - d.length()) * 5.0
	var h := Vector3(corpo.velocity.x, 0, corpo.velocity.z).move_toward(quero, 26.0 * delta)
	corpo.velocity.x = h.x
	corpo.velocity.z = h.z
	if not corpo.is_on_floor():
		corpo.velocity.y = maxf(corpo.velocity.y - Jogador.GRAV * delta, -25.0)
	elif corpo.velocity.y < 0.0:
		corpo.velocity.y = 0.0
	_preso = _preso + delta if quero.length() > 1.0 and corpo.global_position.distance_to(_antes) < quero.length() * delta * 0.25 else maxf(0.0, _preso - delta * 2.0)
	_antes = corpo.global_position
	if _preso > 0.5 and corpo.is_on_floor():   # enroscou: pula e acha outro caminho
		_preso = 0.0
		corpo.velocity.y = Jogador.PULO
		_fim = Vector3.INF
		_rota_t = 0.0
		_rota = PackedVector3Array()
		_passo = 0
		_lado = -_lado
		if randf() < 0.4:
			_onde = Vector3.INF
	Jogador.move_subindo(corpo, delta)
	corpo.andar = Vector3(corpo.velocity.x, 0, corpo.velocity.z) if corpo.is_on_floor() else Vector3.ZERO
	corpo.correndo = corpo.andar.length() > veloc * 1.12 and not vendo


# ---------------------------------------------------------------- briga

func _sorteia_erro() -> Vector3:
	return Vector3(randfn(0.0, 0.6), randfn(-0.1, 0.4), randfn(0.0, 0.6)) * float(NIVEL[nivel].erro)


## Vendo alguém e já reagiu. Devolve a velocidade que quer.
func _combate(delta: float) -> Vector3:
	if not is_instance_valid(alvo):
		vendo = false
		return Vector3.ZERO
	var d := alvo.global_position - corpo.global_position
	var longe := d.length()
	if arma == "":   # corpo a corpo: vai em cima e bate
		_vira(alvo.global_position + Vector3(0, 0.8, 0), delta)
		if longe < alcance_golpe:
			if _cd <= 0.0:
				_cd = 1.0
				golpeou.emit(alvo_id)
			return Vector3.ZERO
		vai_para(alvo.global_position)
		return _segue_rota() * veloc * 1.3
	var tipo := _escolhe_arma(longe)
	var ficha_arma: Dictionary = Dados.ARMAS[tipo]
	# mira: vai no peito, com um erro que passeia e diminui quanto mais tempo ele acompanha
	_erro_t -= delta
	if _erro_t <= 0.0:
		_erro_t = randf_range(0.35, 0.8)
		_erro_quer = _sorteia_erro()
	_erro = _erro.lerp(_erro_quer, clampf(delta * 4.0, 0.0, 1.0))
	var va: Vector3 = alvo.velocity if alvo.get("andar") == null else alvo.get("andar")
	var foco := lerpf(1.0, 0.45, clampf(_visto_ha / 3.0, 0.0, 1.0)) * clampf(longe / 10.0, 0.25, 2.2) * (1.0 + va.length() * 0.09)
	var falta := _vira(alvo.global_position + Vector3(0, float(alvo.get("meio")) if alvo.get("meio") != null else 0.78, 0) + _erro * foco, delta)
	corpo.mirando = move_toward(corpo.mirando, 1.0 if longe > 7.0 and tipo != "frigideira" and _rec_ate <= 0.0 else 0.0, delta * 6.0)
	_atira(tipo, ficha_arma, longe, falta)
	# pernas
	if _esconde > 0.0:
		var c := _segue_rota()
		corpo.quer_agachar = c == Vector3.ZERO
		return c * veloc * 1.25
	_lado_t -= delta
	if _lado_t <= 0.0:
		_lado_t = randf_range(0.6, 1.7)
		_lado = [-1.0, 1.0, 0.0 if nivel < 2 else 1.0].pick_random()
		corpo.quer_agachar = nivel > 0 and longe > 9.0 and randf() < 0.25
	if tipo == "frigideira" or (longe > float(ficha_arma.alcance) * 1.1 and tipo != "olheiro"):
		vai_para(alvo.global_position)
		return _segue_rota() * veloc
	var ideal: float = {"escopeta": 4.0, "costureira": 7.0, "olheiro": 20.0}.get(tipo, 11.0)
	var frente := Vector3(d.x, 0, d.z).normalized()
	var v := frente.cross(Vector3.UP) * _lado * 0.75 + frente * clampf((longe - ideal) / 4.0, -0.7, 0.8)
	v = v.limit_length(1.0) * veloc * lerpf(1.0, 0.6, corpo.mirando)
	if v.length() > 0.3 and not _tem_chao(v.normalized() * 0.7):   # não cai da varanda
		_lado = -_lado
		return Vector3.ZERO
	return v


func _tem_chao(p: Vector3) -> bool:
	var de := corpo.global_position + p + Vector3(0, 0.5, 0)
	return not linha_livre(de, de + Vector3(0, -1.4, 0))


func _escolhe_arma(longe: float) -> String:
	var atual: String = corpo.arma.tipo
	var quer := arma
	var pente: Dictionary = ficha.get("pente", {})
	if longe < 1.7:
		quer = "frigideira"
	elif int(pente.get(arma, 1)) <= 0 and int(pente.get("pistola", 0)) > 0 and longe < 14.0:
		quer = "pistola"
	elif arma == "olheiro" and longe < 5.0 and int(pente.get("pistola", 0)) > 0:
		quer = "pistola"
	if quer != atual and _rec_ate <= 0.0:
		corpo.arma.troca(quer)
		_cd = maxf(_cd, 0.35)
		return quer
	return atual if atual != "" else quer


func _atira(tipo: String, a: Dictionary, longe: float, falta: float) -> void:
	if tipo != "frigideira" and int(ficha.get("pente", {}).get(tipo, 1)) <= 0:
		_talvez_recarregue(true)
		return
	if _cd > 0.0 or _rec_ate > 0.0:
		return
	if tipo == "frigideira":
		if longe < float(a.alcance) and falta < 0.6:
			_cd = float(a.cad) * 1.15
			quer_atirar.emit(tipo, corpo.olho(), _frente())
		return
	if falta > lerpf(0.2, 0.05, clampf(longe / 12.0, 0.0, 1.0)):
		return
	var de: Vector3 = corpo.olho()
	if not linha_livre(de, de + _frente() * minf(longe * 0.8, 3.0)):   # não gasta bala na quina da parede
		return
	var pausa := float(NIVEL[nivel].pausa)
	if bool(a.auto):
		if _rajada <= 0:
			_rajada = randi_range(3, 7) if longe < 14.0 else randi_range(2, 4)
			tiros_seguidos = 0
		else:
			tiros_seguidos += 1
		_rajada -= 1
		_cd = float(a.cad) if _rajada > 0 else pausa * randf_range(0.8, 1.6)
	else:
		_cd = float(a.cad) + pausa * randf_range(0.5, 1.2)
	var abre := deg_to_rad(lerpf(float(a.abre[0]), float(a.abre[1]), corpo.mirando)) * sqrt(randf())
	var dir := _frente()
	var giro := randf() * TAU
	var b := Basis.looking_at(dir, Vector3.UP)
	abre += deg_to_rad(0.35 + float(a.coice) * 0.12 * (tiros_seguidos if bool(a.auto) else 0)) * sqrt(randf())   # a mão do bicho e o recuo da rajada
	if tipo != "escopeta":   # os bagos dela já se espalham
		dir = (dir + (b.x * cos(giro) + b.y * sin(giro)) * abre).normalized()
	quer_atirar.emit(tipo, de, dir)


func _frente() -> Vector3:
	return Basis.from_euler(Vector3(corpo.olhar.y, corpo.olhar.x, 0)) * Vector3.FORWARD


func _talvez_recarregue(urgente: bool) -> void:
	if arma == "" or _rec_ate > 0.0 or ficha.is_empty():
		return
	var tipo: String = corpo.arma.tipo
	if not urgente and tipo != arma:
		corpo.arma.troca(arma)
		return
	if tipo == "frigideira" or int(ficha.reserva.get(tipo, 0)) <= 0:
		return
	var cheio := int(Dados.ARMAS[tipo].pente)
	if int(ficha.pente.get(tipo, 0)) < (1 if urgente else ceili(cheio * 0.6)):
		_rec_ate = Dados.tempo_recarga(tipo, int(ficha.pente[tipo]), int(ficha.reserva[tipo])) * float(ficha.get("rec_k", 1.0)) + 0.1
		quer_recarregar.emit(tipo)
		if urgente and vendo and is_instance_valid(alvo) and randf() < float(NIVEL[nivel].esperto):
			_procura_cobertura(alvo.global_position)


## Um canto perto que a pessoa não enxerga.
func _procura_cobertura(de: Vector3) -> void:
	var melhor := Vector3.INF
	var nota := INF
	for k in 12:
		var a := TAU * k / 12.0 + randf() * 0.4
		var p := corpo.global_position + Vector3(cos(a), 0, sin(a)) * randf_range(2.0, 6.5)
		if linha_livre(p + Vector3(0, 0.6, 0), de + Vector3(0, 1.05, 0)) or linha_livre(p + Vector3(0, 0.4, 0), p + Vector3(0, -0.8, 0)):
			continue
		var r: PackedVector3Array = caminho.call(corpo.global_position, p)
		var l := 0.0
		for i in range(1, r.size()):
			l += r[i].distance_to(r[i - 1])
		if not r.is_empty() and r[-1].distance_to(p) < 1.0 and l < nota and l < 10.0:
			nota = l
			melhor = p
	if melhor != Vector3.INF:
		_rota_t = 0.0
		_fim = Vector3.INF
		vai_para(melhor)
		_esconde = 1.2 + nota / veloc + randf()


func _joga_abacaxi() -> void:
	_bomba_cd = randf_range(7.0, 16.0)
	if int(ficha.get("abacaxis", 0)) <= 0 or randf() > float(NIVEL[nivel].esperto):
		return
	var de: Vector3 = corpo.olho() + Vector3(0, 0.15, 0)
	var d := _onde - de
	var h := Vector2(d.x, d.z).length()
	if h < 5.5 or h > 17.0:
		return
	var tempo := clampf(h / 9.0, 0.7, 1.5)
	var v := Vector3(d.x / tempo, d.y / tempo + 4.9 * tempo, d.z / tempo) * 0.92
	if linha_livre(de, de + v.normalized() * 2.0):
		quer_jogar.emit(de, v)
