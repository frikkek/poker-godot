## Sinuca: quem está esperando a vez passeia pela sala com a pistola de pólvora (WASD, mouse, clique).
## É só brincadeira visual: mexe nos bonecos e nunca na mira, no taco, nas bolas ou na vez.
## Posições vão pelo canal das cabeças (com yaw + 100 para não se confundir com a mira); tiros, por lobby_event "bala".
extends Node3D
const Teclas := preload("res://scripts/teclas.gd")

const SG := preload("res://scripts/sinuca/sinuca_game.gd")
const Pistola := preload("res://scripts/pistola.gd")
const ArmaMao := preload("res://scripts/arma_mao.gd")
const Chars := preload("res://scripts/characters.gd")
const Sfx := preload("res://scripts/sfx.gd")

const MARCA := 100.0             # terceiro número do pacote: MARCA + yaw = é passeio, não mira
const ANDA := 2.4
const CORRE := 4.2
const MESA := Vector2(SG.W / 2 + 0.42, SG.H / 2 + 0.42)   # daqui para dentro bate na mesa
const SALA := Vector2(3.3, 2.95)                          # daqui para fora tem parede e móvel
const CAIDO_MS := 2900

var m: Node                      # a cena da sinuca
var ativo := false
var terceira := false
var pos := Vector3.ZERO
var yaw := 0.0
var pitch := 0.0
var vel := 0.0
var cam: Camera3D
var mira: Control
var dica: Label
var outros := {}                 # {cadeira: [posição, yaw, hora em ms]} de quem está passeando em outro computador
var armas := {}                  # {cadeira: arma na mão do boneco (arma_mao.gd)}
var _caido := {}                 # {cadeira: até quando fica no chão, em ms}
var _ult_tiro := {}
var _cd := 0.0
var _env := 0.0


func setup(cena: Node, layer: CanvasLayer) -> void:
	m = cena
	cam = Camera3D.new()
	cam.fov = 72
	add_child(cam)
	mira = Control.new()
	mira.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	mira.mouse_filter = Control.MOUSE_FILTER_IGNORE
	mira.draw.connect(func():
		mira.draw_circle(Vector2.ZERO, 4.0, Color(0, 0, 0, 0.55))
		mira.draw_circle(Vector2.ZERO, 2.4, Color(1, 0.96, 0.85)))
	mira.visible = false
	layer.add_child(mira)
	dica = preload("res://scripts/ui/hud.gd").texto("WASD: andar  •  Shift: correr  •  Clique: atirar  •  V: câmera", 13)
	dica.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	dica.grow_vertical = Control.GROW_DIRECTION_BEGIN
	dica.offset_left = 16
	dica.offset_bottom = -14
	dica.mouse_filter = Control.MOUSE_FILTER_IGNORE
	dica.visible = false
	layer.add_child(dica)
	Net.hook(self, Net.lobby_event, _on_event)


func caido(s: int) -> bool:
	return Time.get_ticks_msec() < int(_caido.get(s, 0))


## Ligado quando a partida corre e o taco não é meu.
func _pode() -> bool:
	if m.game == null or m.state.get("lobby", true) or m.game.phase == "over" or not m.order.has(m.my_seat):
		return false
	return m.order[m.game.turn] != m.my_seat


func tick(delta: float) -> void:
	var quer := _pode()
	if quer and not ativo:
		var h: Node3D = m.holders[m.my_seat]
		pos = livre(Vector3(h.position.x, 0, h.position.z))
		yaw = atan2(pos.x, pos.z)   # de frente para a mesa
		pitch = -0.15
	ativo = quer
	_cd -= delta
	if ativo:
		_anda(delta)
	_camera(delta)
	for s in m.SEATS:   # pistola na mão de quem passeia
		var t: Node3D = m.toons[s]
		var tem: bool = t != null and (ativo if s == m.my_seat else remoto(s))
		if armas.has(s) and (not is_instance_valid(armas[s]) or not tem):
			if is_instance_valid(armas[s]):
				armas[s].queue_free()
			armas.erase(s)
			if t != null:
				t.arm_pose[1] = 0
		if tem:
			if not armas.has(s):
				armas[s] = ArmaMao.nova(t, "pistola", cam if s == m.my_seat else null)
	var eu: Node3D = m.toons[m.my_seat]
	if eu != null:
		var de_dentro: bool = ativo and not m.use_top and not m.use_orbit and not terceira and not caido(m.my_seat)
		eu.olhos(de_dentro)
		if armas.has(m.my_seat):
			var g: Node3D = armas[m.my_seat]
			g.olhos = de_dentro
			g.veloc = vel
			if not de_dentro:
				g.mira = -cam.global_basis.z
				g._mira_t = 0.2
			g.passo(delta)
	_env += delta
	if ativo and _env > 0.08 and Net.mode != Net.Mode.SOLO:
		_env = 0.0
		if Net.is_client():
			Net.send_head(pos.x, pos.z, MARCA + yaw)
		else:
			Net.broadcast_heads({m.my_seat: [pos.x, pos.z, MARCA + yaw]})


func remoto(s: int) -> bool:
	return s != m.my_seat and m.kinds[s] != "bot" and outros.has(s) and Time.get_ticks_msec() - int(outros[s][2]) < 2500 and m.game != null and m.order[m.game.turn] != s


## Chegou a posição de alguém que está passeando.
func recebe(s: int, x: float, z: float, y: float) -> void:
	if s < 0 or s >= m.SEATS or s == m.my_seat or not (is_finite(x) and is_finite(z) and is_finite(y)):
		return
	outros[s] = [livre(Vector3(x, 0, z)), y, Time.get_ticks_msec()]


## Tira o ponto de dentro da mesa e das paredes.
static func livre(p: Vector3) -> Vector3:
	p = Vector3(clampf(p.x, -SALA.x, SALA.x), 0, clampf(p.z, -SALA.y, SALA.y))
	var dx := MESA.x - absf(p.x)
	var dz := MESA.y - absf(p.z)
	if dx > 0.0 and dz > 0.0:   # sai pelo lado mais perto
		if dx < dz:
			p.x = MESA.x * (1.0 if p.x >= 0.0 else -1.0)
		else:
			p.z = MESA.y * (1.0 if p.z >= 0.0 else -1.0)
	return p


static func _na_mesa(p: Vector3, folga: float) -> bool:
	return absf(p.x) < SG.W / 2 + folga and absf(p.z) < SG.H / 2 + folga


static func cruza(a: Vector3, b: Vector3) -> bool:
	for k in 25:
		if _na_mesa(a.lerp(b, k / 24.0), 0.2):
			return true
	return false


## Próximo passo de um boneco até o alvo dando a volta na mesa (nunca por dentro dela).
static func passo(de: Vector3, ate: Vector3, delta: float) -> Vector3:
	var rumo := ate
	var falta := de.distance_to(ate)
	if cruza(de, ate):
		var melhor := INF
		for sx in [-1.0, 1.0]:
			for sz in [-1.0, 1.0]:
				var c := Vector3(sx * (SG.W / 2 + 0.45), 0, sz * (SG.H / 2 + 0.45))
				if de.distance_to(c) < 0.12 or cruza(de, c):
					continue
				var d := de.distance_to(c) + c.distance_to(ate) + (2.0 if cruza(c, ate) else 0.0)
				if d < melhor:
					melhor = d
					rumo = c
					falta = maxf(d, 0.7)
	return de.move_toward(rumo, clampf(falta * 5.0, 0.25, 6.5) * delta)


func _anda(delta: float) -> void:
	var dir := Vector2.ZERO
	if not caido(m.my_seat) and not m.options.visible and not preload("res://scripts/ui/chat.gd").aberto:
		dir = Input.get_vector("ui_left", "ui_right", "ui_up", "ui_down")
		for k in [[KEY_A, Vector2.LEFT], [KEY_D, Vector2.RIGHT], [KEY_W, Vector2.UP], [KEY_S, Vector2.DOWN]]:
			if Input.is_physical_key_pressed(k[0]):
				dir += k[1]
	move(dir.limit_length(1.0), Teclas.segura(KEY_SHIFT), delta)


func move(dir: Vector2, corre: bool, delta: float) -> void:
	var antes := pos
	var v := Basis(Vector3.UP, yaw) * Vector3(dir.x, 0, dir.y) * (CORRE if corre else ANDA)
	pos += v * delta
	for s in m.SEATS:   # não entra nos outros bonecos
		if s != m.my_seat and m.toons[s] != null and m.kinds[s] != "empty":
			var d: Vector3 = pos - m.holders[s].position
			d.y = 0
			if d.length() < 0.6:
				pos += (d.normalized() if d.length() > 0.01 else Vector3.RIGHT) * (0.6 - d.length()) * minf(1.0, delta * 12.0)
	pos = livre(pos)
	vel = lerpf(vel, pos.distance_to(antes) / maxf(delta, 0.001) if dir != Vector2.ZERO else 0.0, clampf(delta * 14.0, 0.0, 1.0))


func _camera(delta: float) -> void:
	var usa: bool = ativo and not m.use_top and not m.use_orbit
	var longe: bool = terceira or caido(m.my_seat)
	mira.visible = usa and not caido(m.my_seat) and not m.options.visible
	dica.visible = usa and not m.options.visible
	if not usa:
		return
	var t: Node3D = m.toons[m.my_seat]
	var olho: float = clampf(t.olhos_mundo().y + 0.03, 0.7, 1.75) if t != null and t.mole == null else 1.15
	cam.cull_mask = 0xFFFFF if longe else (0xFFFFF & ~2)
	cam.rotation = Vector3(pitch, yaw, 0)
	var p := pos + Vector3(0, olho, 0)
	if longe:   # atrás do ombro, sem sair da sala
		p += cam.basis * Vector3(0.45, 0.2, 2.3)
		p = Vector3(clampf(p.x, -4.2, 4.2), clampf(p.y, 0.3, 2.9), clampf(p.z, -3.7, 3.7))
	cam.position = p


## Mouse durante o passeio. Devolve true se usou o evento.
func entrada(e: InputEvent) -> bool:
	if not ativo or m.use_top or m.use_orbit or m.options.visible:
		return false
	if e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var k: float = 0.002 + Settings.mouse_sensitivity * 0.008
		olha(-e.relative.x * k, -e.relative.y * k)
	elif e is InputEventKey and e.pressed and not e.echo and Teclas.de(e) == KEY_H:
		if is_instance_valid(armas.get(m.my_seat)): armas[m.my_seat].inspeciona()
	elif e is InputEventMouseButton and e.pressed and e.button_index == MOUSE_BUTTON_LEFT:
		atira()
	return true


func olha(dy: float, dp: float) -> void:
	yaw = wrapf(yaw + dy, -PI, PI)
	pitch = clampf(pitch + dp, -1.1, 0.8)


## Raio do meio da tela. Devolve [cadeira acertada ou -1, ponto].
func mirado() -> Array:
	var o := cam.global_position
	var d := -cam.global_basis.z
	var fim := 30.0
	var quem := -1
	var salas := AABB(Vector3(-4.45, 0, -3.95), Vector3(8.9, 3.15, 7.9))
	var mesa := AABB(Vector3(-SG.W / 2 - 0.12, 0, -SG.H / 2 - 0.12), Vector3(SG.W + 0.24, m.TABLE_Y + 0.05, SG.H + 0.24))
	var bate: Variant = mesa.intersects_ray(o, d)
	if bate != null:
		fim = o.distance_to(bate)
	for eixo in 3:   # paredes, chão e teto (de dentro para fora)
		if absf(d[eixo]) > 0.0001:
			fim = minf(fim, maxf(0.0, ((salas.end[eixo] if d[eixo] > 0.0 else salas.position[eixo]) - o[eixo]) / d[eixo]))
	for s in m.SEATS:
		if s == m.my_seat or m.toons[s] == null or m.kinds[s] == "empty":
			continue
		var pe: Vector3 = m.holders[s].global_position
		var c := Geometry3D.get_closest_points_between_segments(o, o + d * fim, pe + Vector3(0, 0.3, 0), pe + Vector3(0, 1.6, 0))
		if c[0].distance_to(c[1]) < 0.34:
			fim = maxf(0.1, o.distance_to(c[0]) - 0.25)
			quem = s
	return [quem, o + d * fim]


func atira() -> void:
	if _cd > 0.0 or caido(m.my_seat) or not ativo:
		return
	_cd = 0.9
	var r := mirado()
	var g: Node3D = armas.get(m.my_seat)
	var boca: Vector3 = g.boca() if g != null else pos + Vector3(0, 1.3, 0)
	_tiro(m.my_seat, r[0], boca, r[1], false)
	if Net.mode != Net.Mode.SOLO:
		var h: Vector3 = r[1]
		Net.lobby_event_send("bala", [m.my_seat, r[0], boca.x, boca.y, boca.z, h.x, h.y, h.z])


func _on_event(kind: String, data: Array, de: int) -> void:
	if kind != "bala" or data.size() != 8 or m.game == null:
		return
	for k in 8:
		if not (data[k] is int or data[k] is float) or not is_finite(float(data[k])):
			return
	var s := int(data[0])
	var agora := Time.get_ticks_msec()
	if s < 0 or s >= m.SEATS or s == m.my_seat or agora - int(_ult_tiro.get(s, -9999)) < 600:
		return
	if Net.is_host() and int(m.peer_seat.get(de, -1)) != s:   # só atira com o próprio boneco
		return
	_ult_tiro[s] = agora
	var boca := Vector3(data[2], data[3], data[4])
	if armas.has(s) and is_instance_valid(armas[s]):
		boca = armas[s].boca()
	_tiro(s, int(data[1]), boca, Vector3(data[5], data[6], data[7]), true)


func _tiro(s: int, alvo: int, boca: Vector3, ate: Vector3, remoto_: bool) -> void:
	var g: Variant = armas.get(s)
	Pistola.efeito(m, boca, ate, remoto_, cam, func() -> Variant:
		return g.boca() if g != null and is_instance_valid(g) and g.visible else null)
	if g != null and is_instance_valid(g):
		g.dispara(ate)
	if m.toons[s] != null:
		m.toons[s].arm_kick = 0.4
	if alvo >= 0 and alvo < m.SEATS and alvo != s and m.toons[alvo] != null and m.kinds[alvo] != "empty" and not caido(alvo):
		derruba(alvo, ate - boca, ate)
	else:
		Pistola.toca(m, Sfx.cartoon(["ricochete", "ricochete2"].pick_random()), ate, 1.0, -4.0)


## Paredes e mesa para o corpo mole (esta sala não tem colisão): encosta na lateral da mesa ou deita em cima dela.
func _cabe(p: Vector3, r: float) -> Vector3:
	var q := Vector3(clampf(p.x, -4.35 + r, 4.35 - r), p.y, clampf(p.z, -3.85 + r, 3.85 - r))
	if q.y < m.TABLE_Y + r and _na_mesa(q, 0.1 + r):
		if q.y > m.TABLE_Y - 0.12:
			q.y = m.TABLE_Y + r
		else:
			var fx: float = SG.W / 2 + 0.1 + r - absf(q.x)
			var fz: float = SG.H / 2 + 0.1 + r - absf(q.z)
			if fx < fz:
				q.x += fx * (1.0 if q.x > 0.0 else -1.0)
			else:
				q.z += fz * (1.0 if q.z > 0.0 else -1.0)
	return q


## Leva o tiro: fica preto de pólvora, cai para trás e levanta. O taco, a mira e as bolas não sabem de nada.
func derruba(s: int, dir: Vector3, onde := Vector3.INF) -> void:
	var t: Node3D = m.toons[s]
	var h: Node3D = m.holders[s]
	_caido[s] = Time.get_ticks_msec() + CAIDO_MS
	dir = Vector3(dir.x, 0, dir.z).normalized()
	if dir == Vector3.ZERO:
		dir = Vector3.FORWARD
	var at := h.global_position + Vector3(0, 1.0, 0)
	Pistola.toca(m, Sfx.cartoon("bonk"), at, 0.6)
	if randf() < 0.5:
		Pistola.toca(m, Sfx.cartoon("grito"), at, 1.6, -3.0)
	Net.after(self, 0.3, func(): Pistola.toca(m, Sfx.cartoon(["queda", "queda2"].pick_random()), at, 1.4, -2.0))
	Net.after(self, 2.4, func(): Pistola.toca(m, Sfx.cartoon("levanta"), at, 0.9, -6.0))
	t.scorch(3.4)
	t.hold = [null, null]
	var fora: Array[RID] = []
	t.amolece(dir * 2.6 + Vector3(0, 1.0, 0), h.global_position.y, _cabe, fora, onde)
	Net.after(t, 2.0, t.levanta)
	if m.kinds[s] == "bot" and not Net.is_client():
		Net.after(self, 0.6, func():
			if m.kinds[s] == "bot":
				var fala: String = Chars.line(str(m.looks[s]), "tiro")
				m._toon_event(s, "", fala)
				Net.broadcast_toon(s, "", fala))
