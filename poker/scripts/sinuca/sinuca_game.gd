## Sinuca (bola 8): física das bolas em 2D (x, z da mesa) e as regras. Sem cena.
## O host recebe a tacada (ângulo e força), todos simulam igual e o host manda o resultado final.
## Times: jogadores 0 e 2 = time A, 1 e 3 = time B (1x1 usa só 0 e 1).
## Regras (bola 8, estilo mundial): na abertura ninguém ganha grupo, e a 8 que cair volta para a mesa;
## depois, a primeira bola encaçapada sem falta define os grupos. Falta = o outro time joga com a branca
## na mão (põe onde quiser). A 8 só no fim: antes da hora, ou junto com falta, perde.
## Bolas: 0 = branca, 1-7 lisas, 8 = preta, 9-15 listradas.
##
## Física (modelo usual de simuladores: cada bola tem velocidade E giro):
## - a tacada fora do centro dá giro; a bola DESLIZA no pano até o giro casar com a velocidade, e aí ROLA (freia bem menos);
## - na batida entre bolas o giro fica: puxada faz a branca voltar, corrida faz seguir, no centro ela para;
## - no corte, o atrito entre as bolas puxa um pouco a bola acertada para o lado (mais forte devagar) e passa efeito para ela;
## - a tabela devolve menos quando a pancada é forte e, com efeito de lado, muda o ângulo da volta.
extends RefCounted

const W := 2.24          # comprimento da área de jogo (x)
const H := 1.12          # largura (z)
const R := 0.028         # raio da bola
const DT := 1.0 / 240.0
const G := 9.81
const MU_SLIDE := 0.2    # atrito da bola deslizando no pano
const MU_ROLL := 0.016   # atrito da bola rolando (entre o pano de bar e o de torneio)
const MU_CUSHION := 0.18 # atrito da bola na borracha (o que faz o efeito de lado pegar)
const SPIN_LOSS := 0.55  # quanto o giro de lado perde por segundo (m/s na borda da bola)
const CUSHION := 0.82    # quanto a tabela devolve numa batida fraca (forte devolve menos)
const BALL_E := 0.95     # quanto a batida entre bolas devolve
const MAX_SPEED := 6.5   # abertura forte
const MAX_TIP := 0.5     # até onde o taco acerta fora do centro (fração do raio; mais que isso ele escorrega)
const POCKET_R := 0.05
const FUNDO_C := 0.03     # o centro da caçapa do canto fica para fora do canto do pano
const FUNDO_S := 0.045    # e o da caçapa do meio, para fora da tabela
const JAW_C := 0.07       # a tabela acaba a esta distância do canto (boca da caçapa)
const JAW_S := 0.052      # e a esta distância do meio, nas caçapas do meio
const HEAD := Vector2(-W / 4, 0)     # onde a branca volta
const FOOT := Vector2(W / 4, 0)      # ponta do triângulo

var pos: Array = []        # Vector2 de cada bola (16)
var vel: Array = []
var roll: Array = []       # giro "para a frente" (velocidade que a bola teria se já rolasse sem deslizar)
var side: Array = []       # efeito de lado: giro em pé (m/s na borda da bola)
var potted: Array = []     # bool
var names: Array = []
var teams: Array = []      # 0 ou 1 para cada jogador
var group := ["", ""]      # grupo de cada time: "lisas" / "listradas"
var turn := 0              # jogador da vez
var next_of := [0, 0]      # próximo atirador de cada time (2x2)
var phase := "aim"         # "aim" → "moving" → "aim" ... → "over"
var winner_team := -1
var shot_id := 0
var log_lines: Array = []
var ball_in_hand := false  # depois de falta: quem joga põe a branca onde quiser (place)
var breaking := true       # a próxima tacada é a abertura
var clacks := 0            # contadores para a cena tocar sons
var drops := 0
var last_angle := 0.0
var last_power := 0.0
var last_tip := Vector2.ZERO   # onde o taco pegou na branca: x = lado (direita +), y = altura (cima +), de -1 a 1
var hits: Array = []           # batidas ainda não ouvidas: [tipo, velocidade, Vector2] ("bola", "tabela", "cacapa")
# acompanhamento da tacada em andamento
var _first_hit := -1
var _potted_now: Array = []
var _rail_after_hit := false
var _legal: Array = []     # bolas que o time podia acertar primeiro, ANTES da tacada


func _init(player_names: Array) -> void:
	names = player_names.duplicate()
	for i in names.size():
		teams.append(i % 2)
	rack()


static func pockets() -> Array:
	var x := W / 2 + FUNDO_C
	var y := H / 2 + FUNDO_C
	var m := H / 2 + FUNDO_S
	return [Vector2(-x, -y), Vector2(0, -m), Vector2(x, -y), Vector2(-x, y), Vector2(0, m), Vector2(x, y)]


## Onde mirar para cair: o meio da boca, um pouco para dentro da mesa.
static func bocas() -> Array:
	return pockets().map(func(p): return Vector2(p.x * (1.0 - 0.02 / absf(p.x)) if absf(p.x) > 0.1 else 0.0, p.y - signf(p.y) * 0.02))


## Bordas das bocas: pontas das tabelas, abrindo para dentro da caçapa. Lista de [a, b].
static var _jaws: Array = []


static func jaws() -> Array:
	if _jaws.is_empty():
		for sx in [-1.0, 1.0]:
			for sy in [-1.0, 1.0]:
				_jaws.append([Vector2(sx * (W / 2 - JAW_C), sy * H / 2), Vector2(sx * (W / 2 - JAW_C + 0.046), sy * (H / 2 + 0.05))])
				_jaws.append([Vector2(sx * W / 2, sy * (H / 2 - JAW_C)), Vector2(sx * (W / 2 + 0.05), sy * (H / 2 - JAW_C + 0.046))])
				_jaws.append([Vector2(sx * JAW_S, sy * H / 2), Vector2(sx * (JAW_S - 0.006), sy * (H / 2 + 0.055))])
	return _jaws


static func group_of(ball: int) -> String:
	if ball >= 1 and ball <= 7:
		return "lisas"
	if ball >= 9:
		return "listradas"
	return ""


func rack() -> void:
	pos.clear()
	vel.clear()
	roll.clear()
	side.clear()
	potted.clear()
	for k in 16:
		pos.append(Vector2.ZERO)
		vel.append(Vector2.ZERO)
		roll.append(Vector2.ZERO)
		side.append(0.0)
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
	next_of = [0, 0]
	next_of[team_of(turn)] = turn / 2 + 1   # quem abre já tacou: depois é a vez do parceiro
	phase = "aim"
	winner_team = -1
	ball_in_hand = false
	breaking = true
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

## Começa a tacada: "angle" em radianos (0 = para +x), "power" de 0 a 1, "tip" = ponto da branca onde o taco pega.
func shoot(i: int, angle: float, power: float, tip := Vector2.ZERO) -> String:
	if phase != "aim":
		return "espere as bolas pararem"
	if i != turn:
		return "não é sua vez"
	if not is_finite(angle) or not is_finite(power) or not tip.is_finite():
		return "tacada inválida"
	replay_shot(angle, power, tip)
	shot_id += 1
	return ""


## Branca na mão: escolhe onde ela fica (dentro da mesa e sem encostar em outra bola).
func place(i: int, p: Vector2) -> String:
	if phase != "aim" or i != turn or not ball_in_hand:
		return "a branca não está na sua mão"
	if not p.is_finite():
		return "lugar inválido"
	p = clamp_spot(p)
	if not spot_free(p):
		return "não cabe aí"
	pos[0] = p
	return ""


static func clamp_spot(p: Vector2) -> Vector2:
	return Vector2(clampf(p.x, -W / 2 + R * 1.05, W / 2 - R * 1.05), clampf(p.y, -H / 2 + R * 1.05, H / 2 - R * 1.05))


func spot_free(p: Vector2) -> bool:
	for b in range(1, 16):
		if not potted[b] and pos[b].distance_to(p) < 2.04 * R:
			return false
	for pk in pockets():
		if p.distance_to(pk) < POCKET_R * 1.3:
			return false
	return true


## Põe a branca em movimento (cliente usa para animar a tacada que o host mandou).
func replay_shot(angle: float, power: float, tip := Vector2.ZERO) -> void:
	last_angle = angle
	last_power = power
	last_tip = tip.limit_length(1.0)
	var v := speed_of(power)
	for b in 16:
		vel[b] = Vector2.ZERO
		roll[b] = Vector2.ZERO
		side[b] = 0.0
	vel[0] = Vector2(cos(angle), sin(angle)) * v
	roll[0] = vel[0] * 2.5 * last_tip.y * MAX_TIP   # 2/5 = inércia da esfera: bater a 40% do raio já sai rolando
	side[0] = -v * 2.5 * last_tip.x * MAX_TIP
	_legal = targets(team_of(turn))
	_first_hit = -1
	_potted_now = []
	_rail_after_hit = false
	ball_in_hand = false
	phase = "moving"


## Velocidade da branca para uma força de 0 a 1 (curva: o começo da barra é bem fino).
static func speed_of(power: float) -> float:
	return MAX_SPEED * pow(clampf(power, 0.03, 1.0), 1.5)


static func power_for(speed: float) -> float:
	return clampf(pow(maxf(speed, 0.0) / MAX_SPEED, 1.0 / 1.5), 0.05, 1.0)


## Atrito do pano numa bola: deslizando (velocidade e giro não casam) ou rolando.
func _cloth(b: int) -> void:
	var v: Vector2 = vel[b]
	var u: Vector2 = roll[b]
	var slip := v - u
	var sl := slip.length()
	var push := MU_SLIDE * G * DT
	if sl > push * 3.5:   # desliza: o atrito freia (ou empurra) a bola e muda o giro 5/2 mais rápido
		var dir := slip / sl
		v -= dir * push
		u += dir * push * 2.5
	else:                 # casou: rola
		v = v - slip * (2.0 / 7.0)
		var sp := v.length()
		v = v / sp * maxf(0.0, sp - MU_ROLL * G * DT) if sp > 0.0001 else Vector2.ZERO
		u = v
	vel[b] = v
	roll[b] = u
	side[b] = move_toward(side[b], 0.0, SPIN_LOSS * DT)


## Atrito entre duas bolas: agarra mais quando elas escorregam devagar (medidas de resina: 0,1 parado, 0,01 rápido).
static func mu_bolas(slip: float) -> float:
	return 0.01 + 0.09 * exp(-1.1 * absf(slip))


## Para onde a bola acertada sai de verdade. "d" = direção da branca, "n" = linha entre os centros,
## "v" = velocidade na batida, "lado" = efeito de lado da branca (m/s).
static func saida(d: Vector2, n: Vector2, v: float, lado := 0.0) -> Vector2:
	var t := Vector2(-n.y, n.x)
	var j := maxf(d.dot(n), 0.0) * v * (1.0 + BALL_E) * 0.5
	var slip := d.dot(t) * v + lado
	var m := mu_bolas(slip) * j
	return (n * j + t * clampf(slip / 7.0, -m, m)).normalized()


## Velocidade da branca depois de andar "dist" (desliza um pouco e depois rola).
static func velocidade_em(v0: float, dist: float) -> float:
	var desliza := (v0 * v0 * 24.0 / 49.0) / (2.0 * MU_SLIDE * G)   # até perder 2/7 da velocidade
	if dist < desliza:
		return sqrt(v0 * v0 - 2.0 * MU_SLIDE * G * dist)
	return sqrt(maxf(0.04, v0 * v0 * 25.0 / 49.0 - 2.0 * MU_ROLL * G * (dist - desliza)))


## Batida na tabela; "n" aponta para fora da mesa.
func _cushion_hit(b: int, n: Vector2) -> void:
	var v: Vector2 = vel[b]
	var into := v.dot(n)
	var e := CUSHION - 0.045 * minf(into, 5.0)
	v -= n * into * (1.0 + e)
	# atrito na borracha: o efeito de lado empurra a bola ao longo da tabela
	var t := Vector2(-n.y, n.x)
	var slip: float = v.dot(t) + side[b]
	var j := clampf(slip * 2.0 / 7.0, -MU_CUSHION * (1.0 + e) * into, MU_CUSHION * (1.0 + e) * into)
	v -= t * j
	side[b] -= j * 2.5
	vel[b] = v
	var u: Vector2 = roll[b]   # a borracha pega acima do centro e mata quase todo o giro para dentro dela
	roll[b] = u - n * u.dot(n) * 0.85
	if into > 0.08:
		hits.append(["tabela", into, pos[b]])
	_rail(b)


func _pot(b: int) -> void:
	potted[b] = true
	hits.append(["cacapa", vel[b].length(), pos[b]])
	vel[b] = Vector2.ZERO
	roll[b] = Vector2.ZERO
	side[b] = 0.0
	_potted_now.append(b)
	drops += 1


## Um passo de física. Devolve true enquanto alguma bola anda.
func step() -> bool:
	var moving := false
	var live: Array = []
	for b in 16:
		if potted[b]:
			continue
		live.append(b)
		if vel[b].length_squared() < 0.000036 and (vel[b] - roll[b]).length_squared() < 0.0004:
			vel[b] = Vector2.ZERO
			roll[b] = Vector2.ZERO
			side[b] = 0.0
			continue
		moving = true
		_cloth(b)
		pos[b] += vel[b] * DT
	# batidas entre bolas
	var two_r := 2.0 * R
	for ia in live.size():
		var a: int = live[ia]
		for ib in range(ia + 1, live.size()):
			var b: int = live[ib]
			var d: Vector2 = pos[b] - pos[a]
			if absf(d.x) >= two_r or absf(d.y) >= two_r:
				continue
			var d2 := d.length_squared()
			if d2 >= two_r * two_r or d2 < 0.0000000001:
				continue
			# volta até o instante exato do toque (rápida, a bola entra na outra e o ângulo sairia errado)
			var rv: Vector2 = vel[a] - vel[b]
			var back := 0.0
			var qa := rv.length_squared()
			var qb := d.dot(rv)
			if qa > 0.0001 and qb > 0.0:
				back = minf((-qb + sqrt(maxf(qb * qb + qa * (two_r * two_r - d2), 0.0))) / qa, DT)
				pos[a] -= vel[a] * back
				pos[b] -= vel[b] * back
				d = pos[b] - pos[a]
			var n := d.normalized()
			var rel := rv.dot(n)
			if rel > 0.0:
				var j := rel * (1.0 + BALL_E) * 0.5
				vel[a] -= n * j
				vel[b] += n * j
				# atrito entre as duas: puxa a bola acertada para o lado e passa efeito para ela
				var t := Vector2(-n.y, n.x)
				var slip: float = rv.dot(t) + side[a] + side[b]
				var jt := clampf(slip / 7.0, -mu_bolas(slip) * j, mu_bolas(slip) * j)
				vel[a] -= t * jt
				vel[b] += t * jt
				side[a] -= 2.5 * jt
				side[b] -= 2.5 * jt
				if rel > 0.05:
					clacks += 1
					hits.append(["bola", rel, pos[b]])
				if _first_hit == -1:
					if a == 0:
						_first_hit = b
					elif b == 0:
						_first_hit = a
			pos[a] += vel[a] * back
			pos[b] += vel[b] * back
			d = pos[b] - pos[a]
			var overlap := two_r - d.length()
			if overlap > 0.0:   # ainda encavaladas (bolo da abertura): separa
				pos[a] -= n * overlap * 0.5
				pos[b] += n * overlap * 0.5
	if moving:
		_desencavala(live)
	# caçapas e tabelas
	for b: int in live:
		if vel[b] == Vector2.ZERO:
			continue
		var p: Vector2 = pos[b]
		var in_pocket := false
		for pk in pockets():
			if p.distance_squared_to(pk) < POCKET_R * POCKET_R:
				in_pocket = true
				break
		if in_pocket or absf(p.x) > W / 2 + 0.12 or absf(p.y) > H / 2 + 0.12:   # caiu (ou passou da boca)
			_pot(b)
			continue
		var on_side: bool = absf(p.y) <= H / 2 - JAW_C                                # tem tabela à esquerda/direita aqui?
		var on_long: bool = absf(p.x) <= W / 2 - JAW_C and absf(p.x) >= JAW_S         # e em cima/embaixo?
		if on_side and absf(p.x) > W / 2 - R and vel[b].x * p.x > 0.0:
			var sx := signf(p.x)
			pos[b].x = sx * (W / 2 - R)
			_cushion_hit(b, Vector2(sx, 0))
		if on_long and absf(p.y) > H / 2 - R and vel[b].y * p.y > 0.0:
			var sy := signf(p.y)
			pos[b].y = sy * (H / 2 - R)
			_cushion_hit(b, Vector2(0, sy))
		if not (on_side and on_long):   # perto de uma boca: pode bater no bico da tabela e cuspir a bola
			for j in jaws():
				p = pos[b]
				var ab: Vector2 = j[1] - j[0]
				var q: Vector2 = j[0] + ab * clampf((p - j[0]).dot(ab) / ab.length_squared(), 0.0, 1.0)
				var out := p - q
				var dist := out.length()
				if dist < R and dist > 0.00001:
					var n := out / dist
					pos[b] = q + n * R
					if vel[b].dot(n) < 0.0:
						_cushion_hit(b, -n)
	return moving


## Bolas em pilha (abertura, montinho): separar um par empurra a bola para dentro da vizinha. Repete até ninguém ficar dentro de ninguém.
func _desencavala(live: Array) -> void:
	var two_r := 2.0 * R
	for _k in 12:
		var pior := 0.0
		for ia in live.size():
			var a: int = live[ia]
			for ib in range(ia + 1, live.size()):
				var b: int = live[ib]
				var d: Vector2 = pos[b] - pos[a]
				if absf(d.x) >= two_r or absf(d.y) >= two_r:
					continue
				var l := d.length()
				if l >= two_r or l < 0.00001:
					continue
				pior = maxf(pior, two_r - l)
				var e := d / l * ((two_r - l) * 0.5)
				pos[a] -= e
				pos[b] += e
		if pior < 0.0001:
			return


func _rail(_b: int) -> void:
	if _first_hit != -1:
		_rail_after_hit = true


## Roda a tacada inteira até tudo parar (host e testes).
func simulate(max_steps := 240 * 40) -> void:
	var n := 0
	while step() and n < max_steps:
		n += 1
	hits.clear()
	resolve()


# ---------------------------------------------------------------- regras

## Depois que as bolas param: decide falta, grupo, vitória e de quem é a vez.
func resolve() -> void:
	if phase != "moving":
		return
	for b in 16:
		vel[b] = Vector2.ZERO
		roll[b] = Vector2.ZERO
		side[b] = 0.0
	var team := team_of(turn)
	var other := 1 - team
	var was_break := breaking
	breaking = false
	var foul := ""
	if potted[0]:
		foul = "a branca caiu"
	elif _first_hit == -1:
		foul = "não acertou nenhuma bola"
	elif not was_break and not _legal.has(_first_hit):
		foul = "bateu primeiro na bola 8" if _first_hit == 8 else "bateu primeiro na bola do outro time"
	elif _potted_now.is_empty() and not _rail_after_hit:
		foul = "nenhuma bola tocou na tabela"
	var p_names: Array[String] = []
	for b in _potted_now:
		p_names.append("branca" if b == 0 else str(b))
	if not p_names.is_empty():
		_log("%s encaçapou: %s" % [names[turn], ", ".join(p_names)])
	# bola 8
	if _potted_now.has(8):
		if was_break:   # na abertura não vale: ela volta para a mesa
			potted[8] = false
			pos[8] = _free_spot(FOOT)
			_potted_now.erase(8)
			_log("A 8 caiu na abertura: volta para a mesa")
		elif _legal == [8] and foul == "":
			_end(team, "%s encaçapou a 8 e venceu!" % names[turn])
			return
		else:
			_end(other, ("%s derrubou a 8 com falta — perdeu!" if _legal == [8] else "%s derrubou a 8 antes da hora — perdeu!") % names[turn])
			return
	# grupos: a primeira bola encaçapada depois da abertura
	if group[team] == "" and foul == "" and not was_break:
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
	if foul != "":
		ball_in_hand = true
		_log("FALTA: %s. Branca na mão!" % foul)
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
			if not potted[b] and pos[b] != p and pos[b].distance_to(p) < 2.2 * R:
				ok = false
		if ok:
			return p
		p = want + Vector2(randf_range(-0.2, 0.05), randf_range(-0.3, 0.3))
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
	rack()


# ---------------------------------------------------------------- bicho

## Escolhe uma tacada: mira na bola do grupo com o corte mais reto para alguma caçapa.
func bot_shot(i: int) -> Array:
	var team := team_of(i)
	var best := [randf() * TAU, 0.9]
	var best_score := -INF
	if breaking:   # abertura: forte no triângulo
		var to: Vector2 = FOOT - pos[0]
		return [to.angle() + randf_range(-0.02, 0.02), 1.0]
	for b in targets(team):
		for pk in bocas():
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
			# desconta o puxão do atrito: mira um tiquinho mais fino para a bola sair reta para a caçapa
			var quer := to_pocket.normalized()
			var n := quer
			var pw := _bot_power(aim.length(), to_pocket.length(), cut)
			var vb := velocidade_em(speed_of(pw), aim.length())
			for k in 3:
				n = n.rotated(saida(aim.normalized(), n, vb).angle_to(quer))
				aim = pos[b] - n * 2.0 * R - pos[0]
			var score := -cut * 2.0 - aim.length() * 0.4 - to_pocket.length() * 0.5 - (3.0 if blocked else 0.0)
			if score > best_score:
				best_score = score
				best = [aim.angle() + randf_range(-0.011, 0.011), pw]
	if best_score == -INF:   # nenhum corte possível: pelo menos acerta uma bola dele
		for b in targets(team):
			best = [(pos[b] - pos[0]).angle(), 0.5]
	_bot_score = best_score
	return best


var _bot_score := 0.0


## Força para a bola chegar na caçapa com folga: conta de trás para a frente (rolamento, deslize e corte).
func _bot_power(to_ball: float, to_pocket: float, cut: float) -> float:
	var ar := 2.0 * MU_ROLL * G
	var v_obj := sqrt(0.9 * 0.9 + ar * to_pocket) * 1.3                       # sai deslizando: perde até 2/7
	var v_hit := v_obj / maxf(cos(cut) * (1.0 + BALL_E) * 0.5, 0.25)
	return power_for(sqrt(v_hit * v_hit + ar * to_ball) * 1.25)


## Bicho com a branca na mão: experimenta lugares e fica com o que dá a tacada mais fácil.
func bot_place(i: int) -> Vector2:
	var best: Vector2 = pos[0]
	bot_shot(i)
	var best_s := _bot_score
	var old: Vector2 = pos[0]
	for k in 40:
		var p := clamp_spot(Vector2(randf_range(-W / 2, W / 2), randf_range(-H / 2, H / 2)))
		if not spot_free(p):
			continue
		pos[0] = p
		bot_shot(i)
		if _bot_score > best_s:
			best_s = _bot_score
			best = p
	pos[0] = old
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
		"shot_id": shot_id, "log": log_lines.duplicate(), "ball_in_hand": ball_in_hand, "breaking": breaking,
		"shot": [last_angle, last_power, last_tip.x, last_tip.y]}


## Cliente: copia o estado do host (posições inclusive).
func load_snapshot(s: Dictionary) -> void:
	for b in 16:
		pos[b] = Vector2(s.pos[b][0], s.pos[b][1])
		vel[b] = Vector2.ZERO
		roll[b] = Vector2.ZERO
		side[b] = 0.0
	potted = s.potted.duplicate()
	group = s.group.duplicate()
	turn = int(s.turn)
	phase = str(s.phase)
	winner_team = int(s.winner_team)
	shot_id = int(s.shot_id)
	log_lines = s.log.duplicate()
	ball_in_hand = bool(s.ball_in_hand)
	breaking = bool(s.breaking)
