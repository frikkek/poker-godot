## Sinuca (bola 8): física das bolas em 2D (x, z da mesa) e as regras. Sem cena.
## O host recebe a tacada (ângulo e força), todos simulam igual e o host manda o resultado final.
## Times: jogadores 0 e 2 = time A, 1 e 3 = time B (1x1 usa só 0 e 1).
## Bolas: 0 = branca, 1-7 lisas, 8 = preta, 9-15 listradas.
extends RefCounted

const W := 2.24          # comprimento da área de jogo (x)
const H := 1.12          # largura (z)
const R := 0.028         # raio da bola
const DT := 1.0 / 240.0
const DECEL := 0.55      # atrito de rolamento (m/s²)
const DAMP := 0.12       # atrito proporcional à velocidade
const CUSHION := 0.78    # quanto a tabela devolve
const BALL_E := 0.94     # quanto a batida entre bolas devolve
const MAX_SPEED := 4.2
const POCKET_R := 0.062
const HEAD := Vector2(-W / 4, 0)     # onde a branca volta
const FOOT := Vector2(W / 4, 0)      # ponta do triângulo

var pos: Array = []        # Vector2 de cada bola (16)
var vel: Array = []
var potted: Array = []     # bool
var names: Array = []
var teams: Array = []      # 0 ou 1 para cada jogador
var group := ["", ""]      # grupo de cada time: "lisas" / "listradas"
var turn := 0              # jogador da vez
var next_of := [0, 1]      # próximo atirador de cada time (2x2)
var phase := "aim"         # "aim" → "moving" → "aim" ... → "over"
var winner_team := -1
var shot_id := 0
var log_lines: Array = []
var ball_in_hand := false  # depois de falta: a branca volta para a cabeceira
var clacks := 0            # contadores para a cena tocar sons
var drops := 0
var last_angle := 0.0
var last_power := 0.0
# acompanhamento da tacada em andamento
var _first_hit := -1
var _potted_now: Array = []
var _rail_after_hit := false


func _init(player_names: Array) -> void:
	names = player_names.duplicate()
	for i in names.size():
		teams.append(i % 2)
	rack()


static func pockets() -> Array:
	return [Vector2(-W / 2, -H / 2), Vector2(0, -H / 2 - 0.02), Vector2(W / 2, -H / 2),
		Vector2(-W / 2, H / 2), Vector2(0, H / 2 + 0.02), Vector2(W / 2, H / 2)]


static func group_of(ball: int) -> String:
	if ball >= 1 and ball <= 7:
		return "lisas"
	if ball >= 9:
		return "listradas"
	return ""


func rack() -> void:
	pos.clear()
	vel.clear()
	potted.clear()
	for k in 16:
		pos.append(Vector2.ZERO)
		vel.append(Vector2.ZERO)
		potted.append(false)
	pos[0] = HEAD
	# triângulo: 8 no meio da 3ª fileira, uma lisa e uma listrada nos cantos de trás
	var order := [1, 9, 2, 10, 8, 3, 11, 4, 12, 5, 13, 6, 14, 7, 15]
	var rest := [2, 10, 3, 11, 4, 12, 5, 13, 6, 14, 7]
	rest.shuffle()
	order = [1, rest[0], rest[1], rest[2], 8, rest[3], rest[4], rest[5], rest[6], rest[7], 9, rest[8], rest[9], rest[10], 15]
	var k := 0
	for row in 5:
		for c in row + 1:
			var p := FOOT + Vector2(row * R * 1.75, (c - row / 2.0) * R * 2.02)
			pos[order[k]] = p
			k += 1
	group = ["", ""]
	phase = "aim"
	winner_team = -1
	ball_in_hand = false
	_log("Bolas arrumadas. %s abre." % names[turn])


func _log(s: String) -> void:
	log_lines.push_front(s)
	if log_lines.size() > 7:
		log_lines.resize(7)


func team_of(i: int) -> int:
	return teams[i]


## Bolas que o time ainda precisa encaçapar (o 8 quando já limpou o grupo).
func targets(team: int) -> Array:
	var g: String = group[team]
	var out: Array = []
	for b in range(1, 16):
		if b == 8 or potted[b]:
			continue
		if g == "" or group_of(b) == g:
			out.append(b)
	if g != "" and out.is_empty():
		out.append(8)
	return out


# ---------------------------------------------------------------- física

## Começa a tacada: "angle" em radianos (0 = para +x), "power" de 0 a 1.
func shoot(i: int, angle: float, power: float) -> String:
	if phase != "aim":
		return "espere as bolas pararem"
	if i != turn:
		return "não é sua vez"
	replay_shot(angle, power)
	shot_id += 1
	return ""


## Põe a branca em movimento (cliente usa para animar a tacada que o host mandou).
func replay_shot(angle: float, power: float) -> void:
	last_angle = angle
	last_power = power
	vel[0] = Vector2(cos(angle), sin(angle)) * clampf(power, 0.03, 1.0) * MAX_SPEED
	_first_hit = -1
	_potted_now = []
	_rail_after_hit = false
	ball_in_hand = false
	phase = "moving"


## Um passo de física. Devolve true enquanto alguma bola anda.
func step() -> bool:
	var moving := false
	for b in 16:
		if potted[b]:
			continue
		var v: Vector2 = vel[b]
		var sp := v.length()
		if sp < 0.004:
			vel[b] = Vector2.ZERO
			continue
		moving = true
		sp = maxf(0.0, sp - (DECEL + DAMP * sp) * DT)
		v = v.normalized() * sp
		vel[b] = v
		pos[b] += v * DT
	# batidas entre bolas
	for a in 16:
		if potted[a]:
			continue
		for b in range(a + 1, 16):
			if potted[b]:
				continue
			var d: Vector2 = pos[b] - pos[a]
			var dist := d.length()
			if dist >= 2.0 * R or dist < 0.00001:
				continue
			var n := d / dist
			var rel: float = (vel[a] - vel[b]).dot(n)
			var overlap := 2.0 * R - dist
			pos[a] -= n * overlap * 0.5
			pos[b] += n * overlap * 0.5
			if rel > 0.0:
				if rel > 0.05:
					clacks += 1
				var j := rel * (1.0 + BALL_E) * 0.5
				vel[a] -= n * j
				vel[b] += n * j
				if _first_hit == -1:
					if a == 0:
						_first_hit = b
					elif b == 0:
						_first_hit = a
	# caçapas e tabelas
	for b in 16:
		if potted[b]:
			continue
		var p: Vector2 = pos[b]
		var in_pocket := false
		for pk in pockets():
			if p.distance_to(pk) < POCKET_R:
				in_pocket = true
		if in_pocket:
			potted[b] = true
			vel[b] = Vector2.ZERO
			_potted_now.append(b)
			drops += 1
			continue
		var near_pocket := false
		for pk in pockets():
			if p.distance_to(pk) < POCKET_R * 1.9:
				near_pocket = true
		if near_pocket:   # na boca da caçapa não tem tabela
			continue
		var v: Vector2 = vel[b]
		if p.x > W / 2 - R and v.x > 0:
			p.x = W / 2 - R
			v.x = -v.x * CUSHION
			_rail(b)
		elif p.x < -W / 2 + R and v.x < 0:
			p.x = -W / 2 + R
			v.x = -v.x * CUSHION
			_rail(b)
		if p.y > H / 2 - R and v.y > 0:
			p.y = H / 2 - R
			v.y = -v.y * CUSHION
			_rail(b)
		elif p.y < -H / 2 + R and v.y < 0:
			p.y = -H / 2 + R
			v.y = -v.y * CUSHION
			_rail(b)
		pos[b] = p
		vel[b] = v
	return moving


func _rail(_b: int) -> void:
	if _first_hit != -1:
		_rail_after_hit = true


## Roda a tacada inteira até tudo parar (host e testes).
func simulate(max_steps := 240 * 25) -> void:
	var n := 0
	while step() and n < max_steps:
		n += 1
	resolve()


# ---------------------------------------------------------------- regras

## Depois que as bolas param: decide falta, grupo, vitória e de quem é a vez.
func resolve() -> void:
	if phase != "moving":
		return
	for b in 16:
		vel[b] = Vector2.ZERO
	var team := team_of(turn)
	var other := 1 - team
	var mine_before: Array = targets(team)
	var foul := ""
	if potted[0]:
		foul = "a branca caiu"
	elif _first_hit == -1:
		foul = "não acertou nenhuma bola"
	elif group[team] != "" and not mine_before.has(_first_hit):
		foul = "bateu primeiro na bola do outro time"
	elif group[team] == "" and _first_hit == 8:
		foul = "bateu primeiro na bola 8"
	elif _potted_now.is_empty() and not _rail_after_hit:
		foul = "nenhuma bola foi na tabela"
	var p_names: Array[String] = []
	for b in _potted_now:
		p_names.append("branca" if b == 0 else str(b))
	if not p_names.is_empty():
		_log("%s encaçapou: %s" % [names[turn], ", ".join(p_names)])
	# bola 8
	if _potted_now.has(8):
		var cleared: bool = group[team] != "" and mine_before == [8]
		if cleared and foul == "":
			_end(team, "%s encaçapou a 8 e venceu!" % names[turn])
		else:
			_end(other, "%s derrubou a 8 antes da hora — perdeu!" % names[turn])
		return
	# primeira bola define os grupos (mesa aberta)
	if group[team] == "" and foul == "":
		for b in _potted_now:
			if b != 0:
				group[team] = group_of(b)
				group[other] = "listradas" if group[team] == "lisas" else "lisas"
				_log("%s fica com as %s" % [names[turn], group[team]])
				break
	var keep := false
	if foul == "":
		for b in _potted_now:
			if b != 0 and (group[team] == "" or group_of(b) == group[team]):
				keep = true
	if potted[0]:
		potted[0] = false
		pos[0] = _free_spot(HEAD)
		ball_in_hand = true
	if foul != "":
		_log("Falta: " + foul)
	if keep:
		_log("%s joga de novo" % names[turn])
	else:
		_pass_turn()
	phase = "aim"


func _free_spot(want: Vector2) -> Vector2:
	var p := want
	for tries in 40:
		var ok := true
		for b in range(1, 16):
			if not potted[b] and pos[b].distance_to(p) < 2.2 * R:
				ok = false
		if ok:
			return p
		p = want + Vector2(randf_range(-0.2, 0.0), randf_range(-0.3, 0.3))
	return p


func _pass_turn() -> void:
	var t := 1 - team_of(turn)
	var members: Array = []
	for i in names.size():
		if teams[i] == t:
			members.append(i)
	if members.is_empty():   # (não deve acontecer) time vazio: continua o mesmo
		return
	next_of[t] = next_of[t] % members.size()
	turn = members[next_of[t]]
	next_of[t] += 1
	_log("Vez de %s" % names[turn])


func _end(team: int, msg: String) -> void:
	winner_team = team
	phase = "over"
	_log(msg)


func new_game() -> void:
	turn = (shot_id + 1) % names.size()   # quem abre muda a cada partida
	next_of = [0, 1]
	rack()


# ---------------------------------------------------------------- bicho

## Escolhe uma tacada: mira na bola do grupo com o corte mais reto para alguma caçapa.
func bot_shot(i: int) -> Array:
	var team := team_of(i)
	var best := [randf() * TAU, 0.9]
	var best_score := -INF
	if group[team] == "" and potted.count(true) == 0:   # abertura: forte no triângulo
		var to: Vector2 = FOOT - pos[0]
		return [to.angle() + randf_range(-0.02, 0.02), 1.0]
	for b in targets(team):
		for pk in pockets():
			var to_pocket: Vector2 = (pk - pos[b])
			var ghost: Vector2 = pos[b] - to_pocket.normalized() * 2.0 * R
			var aim: Vector2 = ghost - pos[0]
			var cut := absf(aim.normalized().angle_to(to_pocket.normalized()))
			if cut > 1.2:
				continue
			var blocked := false
			for o in range(1, 16):
				if o == b or potted[o]:
					continue
				if _seg_dist(pos[0], ghost, pos[o]) < 2.0 * R or _seg_dist(pos[b], pk, pos[o]) < 2.0 * R:
					blocked = true
					break
			var score := -cut * 2.0 - aim.length() * 0.4 - to_pocket.length() * 0.5 - (3.0 if blocked else 0.0)
			if score > best_score:
				best_score = score
				var pw := clampf(0.25 + (aim.length() + to_pocket.length()) * 0.28 + cut * 0.2, 0.2, 0.95)
				best = [aim.angle() + randf_range(-0.012, 0.012), pw]
	return best


static func _seg_dist(a: Vector2, b: Vector2, p: Vector2) -> float:
	var ab := b - a
	var t := clampf((p - a).dot(ab) / maxf(ab.length_squared(), 0.000001), 0.0, 1.0)
	return p.distance_to(a + ab * t)


func snapshot() -> Dictionary:
	var ps: Array = []
	for b in 16:
		ps.append([pos[b].x, pos[b].y])
	return {"pos": ps, "potted": potted.duplicate(), "names": names.duplicate(), "teams": teams.duplicate(),
		"group": group.duplicate(), "turn": turn, "phase": phase, "winner_team": winner_team,
		"shot_id": shot_id, "log": log_lines.duplicate(), "ball_in_hand": ball_in_hand,
		"shot": [last_angle, last_power]}


## Cliente: copia o estado do host (posições inclusive).
func load_snapshot(s: Dictionary) -> void:
	for b in 16:
		pos[b] = Vector2(s.pos[b][0], s.pos[b][1])
		vel[b] = Vector2.ZERO
	potted = s.potted.duplicate()
	group = s.group.duplicate()
	turn = int(s.turn)
	phase = str(s.phase)
	winner_team = int(s.winner_team)
	shot_id = int(s.shot_id)
	log_lines = s.log.duplicate()
	ball_in_hand = bool(s.ball_in_hand)
