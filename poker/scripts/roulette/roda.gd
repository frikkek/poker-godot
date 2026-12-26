## Roda da roleta: cuba parada, disco girando sem parar e a bolinha.
## A bolinha corre na pista ao contrário do disco, perde velocidade, desce a rampa, quica nas casas e
## cai na casa certa. Tudo é uma conta em cima do tempo (ball_at), então ela NUNCA termina na casa errada.
extends Node3D

const RG := preload("res://scripts/roulette/roulette_game.gd")
const Moveis := preload("res://scripts/moveis.gd")
const Sfx := preload("res://scripts/sfx.gd")

signal landed

const STEP := TAU / 37.0
const BALL := 0.0135          # raio da bolinha
const TRACK_R := 0.4425       # medidas iguais às do modelo (tools/blender_roleta.py)
const TRACK_Y := 0.0925
const POCKET_R := 0.237
const POCKET_Y := 0.0345
const RIM_R := 0.327          # onde a rampa acaba
const RIM_Y := 0.058
const FRET_Y := 0.0525        # topo das divisórias

const T_THROW := 0.45         # a crupiê pega a bolinha e põe na pista
const T_TRACK := 3.7          # até aqui ela corre na pista
const T_RAMP := 4.55          # até aqui ela desce a rampa
## Pulos dentro do disco: [duração, quantas casas anda, altura do pulo]
const HOPS := [[0.42, 8, 0.055], [0.32, 5, 0.034], [0.24, 2, 0.02], [0.18, 1, 0.012], [0.14, 0, 0.005]]
const SPIN_TIME := 6.2        # tempo total até parar de vez
const V0 := 15.0              # velocidade no começo (rad/s, vista de cima do disco)
const IDLE_SPEED := 0.32
const SPIN_SPEED := 1.5

var disc: Node3D
var ball: MeshInstance3D
var number := -1              # número onde ela está (ou vai cair)
var spinning := false
var t := 0.0
var speed := IDLE_SPEED
var _from := Vector3.ZERO     # de onde a crupiê pegou a bolinha
var _hop := -1
var _last_pocket := 0
var _roll: AudioStreamPlayer
var _hit: AudioStreamPlayer


func _ready() -> void:
	add_child(Moveis.model("roleta_cuba"))
	disc = Moveis.model("roleta_disco")
	add_child(disc)
	for k in 37:
		var n: int = RG.WHEEL[k]
		var a := k * STEP
		var l := Label3D.new()
		l.text = str(n)
		l.font = preload("res://scripts/ui/ui_theme.gd").body_font()
		l.font_size = 64
		l.pixel_size = 0.00052
		l.outline_size = 0
		l.modulate = Color(1, 0.97, 0.88)
		l.shaded = true
		l.position = Vector3(cos(a) * 0.2975, 0.0555, -sin(a) * 0.2975)
		l.rotation = Vector3(-PI / 2, a - PI / 2, 0)
		disc.add_child(l)
	var bs := SphereMesh.new()
	bs.radius = BALL
	bs.height = BALL * 2.0
	bs.radial_segments = 24
	bs.rings = 12
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.98, 0.97, 0.93)
	m.roughness = 0.18
	m.emission_enabled = true     # aparece bem mesmo na sombra da cuba
	m.emission = Color(1, 0.97, 0.9)
	m.emission_energy_multiplier = 0.25
	bs.material = m
	ball = MeshInstance3D.new()
	ball.mesh = bs
	ball.visible = false          # só entra na roda no primeiro giro
	add_child(ball)
	_roll = _player(Sfx.get_loop("roleta_rolando"), -80.0)
	_hit = _player(Sfx.get_sound("roleta_casa"), -6.0)


func _player(s: AudioStream, db: float) -> AudioStreamPlayer:
	var p := AudioStreamPlayer.new()
	p.stream = s
	p.bus = "SFX"
	p.volume_db = db
	add_child(p)
	return p


func spin_to(n: int) -> void:
	_from = ball.position if ball.visible else Vector3(0.0, 0.3, -0.62)
	number = n
	t = 0.0
	_hop = -1
	spinning = true
	ball.visible = true


## Quantas casas os pulos ainda andam a partir do pulo "from".
static func _hop_pockets(from: int) -> int:
	var s := 0
	for k in range(from, HOPS.size()):
		s += int(HOPS[k][1])
	return s


## Onde a bolinha está no tempo "time", vista do disco:
## [quanto falta de ângulo até a casa certa, raio, altura do centro, número do pulo (-1 = ainda não caiu)]
static func ball_at(time: float) -> Array:
	var land := _hop_pockets(0) * STEP
	var v1: float = float(HOPS[0][1]) * STEP / float(HOPS[0][0])   # chega na rampa já na velocidade do 1º pulo
	if time < T_RAMP:
		# velocidade caindo suave de V0 até v1; aqui é a soma do que falta
		var left := T_RAMP - time
		var gap := land + v1 * left + (V0 - v1) * T_RAMP / 3.0 * pow(left / T_RAMP, 3.0)
		if time < T_TRACK:
			return [gap, TRACK_R, TRACK_Y + BALL, -1]
		var k := (time - T_TRACK) / (T_RAMP - T_TRACK)
		var r := lerpf(TRACK_R, RIM_R - 0.01, k * k * 0.7 + k * 0.3)
		var y := lerpf(TRACK_Y, RIM_Y, clampf((TRACK_R - 0.012 - r) / (TRACK_R - 0.012 - RIM_R), 0.0, 1.0)) + BALL
		if k > 0.45:   # bate num losango e dá um saltinho
			y += sin((k - 0.45) / 0.55 * PI) * 0.02
		return [gap, r, y, -1]
	var t0 := T_RAMP
	for h in HOPS.size():
		var dur: float = HOPS[h][0]
		if time < t0 + dur:
			var u := (time - t0) / dur
			var gap := (_hop_pockets(h + 1) + float(HOPS[h][1]) * (1.0 - u)) * STEP
			var r0: float = RIM_R - 0.01 if h == 0 else POCKET_R + 0.012 / h
			var r1: float = POCKET_R + 0.012 / (h + 1)
			var y0: float = RIM_Y if h == 0 else _floor_y(h)
			var y := lerpf(y0, _floor_y(h + 1), u) + BALL + 4.0 * float(HOPS[h][2]) * u * (1.0 - u)
			return [gap, lerpf(r0, r1, u), y, h]
		t0 += dur
	return [0.0, POCKET_R + 0.012 / HOPS.size(), POCKET_Y + BALL, HOPS.size()]


## Antes de um pulo que muda de casa ela bate no topo da divisória; no fim, no chão da casa.
static func _floor_y(h: int) -> float:
	return FRET_Y if h < HOPS.size() and int(HOPS[h][1]) > 0 else POCKET_Y


func _process(delta: float) -> void:
	speed = lerpf(speed, SPIN_SPEED if spinning and t < T_RAMP else IDLE_SPEED, 1.0 - exp(-delta * 0.9))
	disc.rotation.y = wrapf(disc.rotation.y + speed * delta, -PI, PI)
	if number < 0:
		return
	if spinning:
		t += delta
	var b := ball_at(t if spinning else SPIN_TIME)
	var a: float = disc.rotation.y + RG.WHEEL.find(number) * STEP + float(b[0])
	var pos := Vector3(cos(a) * float(b[1]), b[2], -sin(a) * float(b[1]))
	if spinning and t < T_THROW:   # vai da casa antiga (ou da mão da crupiê) até a pista
		var k := smoothstep(0.0, 1.0, t / T_THROW)
		pos = _from.lerp(pos, k) + Vector3(0, sin(k * PI) * 0.16, 0)
	ball.position = pos
	_sounds(b)
	if spinning and t >= SPIN_TIME:
		spinning = false
		landed.emit()


func _sounds(b: Array) -> void:
	var on_track := spinning and t > T_THROW and t < T_RAMP
	if on_track and not _roll.playing:
		_roll.play()
	elif not on_track and _roll.playing:
		_roll.stop()
	if on_track:
		var v := 1.0 - t / T_RAMP
		_roll.volume_db = lerpf(-20.0, -9.0, v)
		_roll.pitch_scale = 0.8 + 0.35 * v
	var h := int(b[3])
	if spinning and h != _hop:
		_hop = h
		if h >= 0:
			_hit.volume_db = -3.0 - h * 2.0
			if h == HOPS.size() - 1:
				_hit.stream = Sfx.get_sound("roleta_parou")
			elif h == 0:
				_hit.stream = Sfx.get_sound("roleta_casa")
			_hit.play()
