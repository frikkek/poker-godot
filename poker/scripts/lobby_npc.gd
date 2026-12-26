## Bicho do salão. Tem uma "intenção" de cada vez (decidida no host):
##  - passear: anda até um ponto qualquer;
##  - mesa: vai assistir um jogo, em pé em volta da mesa, olhando o meio (bate palmas, pensa);
##  - bar: encosta no balcão um tempo;
##  - sentar: senta numa cadeira livre da mesa (assistindo), numa banqueta do bar ou no sofá/poltrona;
##  - conversa: chama outro bicho livre, os dois se encontram e ficam frente a frente
##    revezando a fala (boca mexendo, cabeça balançando, risada de vez em quando);
##  - acenar: quando você chega perto pela primeira vez em um tempo, para e acena.
## Cabeça sempre procura quem está perto (a câmera). Garrafada = ragdoll, como antes.
## No cliente (puppet) só segue posição, giro, passo, emote e fala que o host manda.
extends CharacterBody3D

const Toon := preload("res://scripts/toon.gd")
const Chars := preload("res://scripts/characters.gd")
const Fala := preload("res://scripts/fala.gd")
## Papo de salão (falado em voz alta só quando você está perto).
const CHAT_LINES := [
	"Ontem eu blefei com um sete e dois. Ganhei. Não me pergunte como.",
	"Você viu a Madame Felina? Ela conta as cartas até dormindo.",
	"Esse lustre ainda vai cair na cabeça de alguém.",
	"Eu não perco, eu só ganho devagar.",
	"Quem pediu suco de cevadinha sem cevadinha?",
	"Minha estratégia é simples: all in e reza.",
	"A sinuca tá torta, juro que a bola fez curva!",
	"Já te contei da vez que eu fiz um royal flush? Foi num sonho.",
	"Shhh, ninguém pode saber que eu tô sem ficha.",
	"Esse tapete é novo? Combina com o meu chapéu.",
	"Dizem que o Jubisco aposta até o sapato.",
	"Bora uma partidinha? Prometo não chorar dessa vez.",
	"Nossa, que calor. Deve ser a minha sorte esquentando.",
	"Eu aprendi poker vendo pombo jogar dominó.",
	"Hoje eu tô com cara de quem vai ganhar. Ou de fome.",
	"Alguém viu meu baralho da sorte? É o que tem uma carta faltando.",
]
const SEAT_LINES := ["Ahh, que cadeira gostosa.", "Daqui eu vejo todo mundo perdendo.", "Só vou descansar um minutinho.", "Ai minhas costas."]

## Papo do salão: metade com o sotaque do bicho, metade conversa geral.
func _chat_line() -> String:
	if toon.bebado > 0.35 and randf() < 0.6:
		return _papo(BEBADO_LINES + Falas.BEBADO)
	if randf() < 0.55:
		var l := Chars.line(look, ["idle", "greet", "taunt", "idle"].pick_random())
		if l != "":
			return l
	return _papo(CHAT_LINES + Falas.CONVERSA)


const Falas := preload("res://scripts/falas.gd")


func _papo(lista: Array) -> String:
	var id := str(look).split("#")[0]
	return Chars._nova(id, Falas.parte(id, lista))


const BEBADO_LINES := ["Eu... hic... eu te amo, cara.", "Quem tá girando esse salão?", "Mais uma! Hic! Quer dizer... meia.", "Eu não tô bêbado, o chão é que tá torto.",
	"Essa garrafa piscou pra mim.", "Garçom, me vê um chão mais firme!", "Hic! Desculpa, foi o tapete.", "Eu consigo andar em linha reta. As duas linhas."]
const BAR_LINES := ["Desce mais um chope!", "Põe na conta do Jubisco.", "À nossa, que a deles já foi!", "Esse coquetel tem mais abacaxi que álcool.", "Cachaça da Vó Cida? Essa é braba.", "Brinde a quem ainda tem ficha!"]
const CANECA := 10
const SPEED := 1.5
const CHAT_GAP := 0.9            # distância entre os dois na conversa

var toon: Node3D
var target := Vector3.ZERO
var wait := 0.0
var down := false
var bounds := Vector2(8, 6)
var pois := {}                   # {"tables": [Vector3 centro], "bar": Vector3} (no mundo)
var others: Array = []           # os outros bichos (para conversar)
var intent := "passear"
var partner: Node3D = null
var face_to := Vector3.INF       # para onde olhar quando parado
var _stay := 0.0                 # quanto tempo fica fazendo a intenção depois de chegar
var _arrived := false
var _stuck := 0.0
var _talk_t := 0.0               # próxima fala na conversa
var talking := false
var _greet_cd := 0.0
var _rag: RigidBody3D
var _tag: Label3D
var _shape: CollisionShape3D
var seat: Dictionary = {}        # assento escolhido (intenção sentar)
var look := ""                   # id do personagem (tom da voz)
var _say: Label3D                 # balãozinho de fala
var puppet := false              # cliente: só segue a posição que o host manda
var net_pos := Vector3.ZERO
var net_yaw := 0.0
var net_walk := 0.0
var net_emote := ""
var net_talk := false
var salao: Node3D                # o lobby.gd (gole, brindes)
var give_hand := 0.0             # segundos com a mão levantada (toca aqui)
var _sip_t := 0.0


func setup(look_id: String, area: Vector2) -> void:
	bounds = area
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.24
	cap.height = 1.45
	cs.shape = cap
	cs.position = Vector3(0, 0.725, 0)
	add_child(cs)
	_shape = cs
	toon = Toon.new()
	toon.standing = true
	toon.setup(Chars.by_id(look_id), 1)
	toon.scale = Vector3.ONE * 1.25
	add_child(toon)
	_tag = Label3D.new()
	_tag.text = str(Chars.by_id(look_id).get("name", ""))
	_tag.font_size = 36
	_tag.pixel_size = 0.0027
	_tag.outline_size = 8
	_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_tag.position = Vector3(0, 1.45, 0)
	_tag.add_to_group("rotulo")
	add_child(_tag)
	look = look_id
	_say = Label3D.new()
	_say.font_size = 30
	_say.pixel_size = 0.0029
	_say.outline_size = 10
	_say.modulate = Color(1, 0.95, 0.8)
	_say.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_say.width = 380
	_say.autowrap_mode = TextServer.AUTOWRAP_WORD_SMART
	_say.position = Vector3(0, 2.0, 0)
	_say.visible = false
	_say.add_to_group("rotulo")
	add_child(_say)
	_greet_cd = randf_range(0.0, 6.0)
	_choose_intent()


## Fala uma frase: balão em cima da cabeça e, se você estiver perto, voz falada.
func say(text: String, secs: float) -> void:
	toon.talk(secs)
	var cam := get_viewport().get_camera_3d()
	if cam == null or cam.global_position.distance_to(global_position) > 5.0 or Settings.talk_level == 0:
		return
	_say.text = text
	_say.visible = true
	var my := text
	Net.after(self, maxf(secs, 2.5), func():
		if _say.text == my:
			_say.visible = false)
	Fala.speak(self, text, float(Chars.by_id(look).get("pitch", 1.0)), secs, look, self)


## Caneca de chope na mão (ou guarda).
func mug(on: bool) -> void:
	if on == (toon.carry != null):
		return
	if on:
		var g: Node3D = preload("res://scripts/bebida.gd").garrafa(CANECA)
		add_child(g)
		g.top_level = true
		toon.carry = g
		toon.carry_grip = 0.07
	else:
		toon.carry.queue_free()
		toon.carry = null


## Botão vermelho: dança um tempo onde está.
func party(secs: float) -> void:
	_leave_seat()
	mug(false)
	intent = "acenar"
	target = global_position
	_arrived = true
	face_to = Vector3.INF
	_stay = secs
	toon.play_emote(Toon.DANCES.pick_random())


func busy() -> bool:
	return down or intent == "conversa" or intent == "acenar"


# ---------------------------------------------------------------- intenções (host)

func _choose_intent() -> void:
	if puppet:   # no PC do amigo quem decide é o host (antes ele "reservava" cadeiras para sempre)
		return
	_leave_seat()
	mug(false)
	_arrived = false
	_stuck = 0.0
	face_to = Vector3.INF
	partner = null
	talking = false
	var r := randf()
	var tables: Array = pois.get("tables", [])
	if r < 0.22 and _pick_seat():
		return
	if r < 0.3 and not tables.is_empty():
		intent = "mesa"
		var c: Vector3 = tables.pick_random()
		var ang := randf() * TAU
		target = c + Vector3(cos(ang), 0, sin(ang)) * randf_range(1.55, 1.85)
		face_to = c
		_stay = randf_range(7.0, 15.0)
	elif r < 0.45 and pois.has("bar"):
		intent = "bar"
		var b: Vector3 = pois.bar
		target = b + Vector3(0, 0, randf_range(-1.8, 1.8))
		face_to = target + Vector3(-1, 0, 0)
		_stay = randf_range(9.0, 18.0)
		_sip_t = randf_range(1.5, 3.0)
	elif r < 0.57 and _start_chat():
		return
	else:
		intent = "passear"
		target = Vector3(randf_range(-bounds.x, bounds.x), 0, randf_range(-bounds.y, bounds.y))
		_stay = randf_range(0.5, 3.0)


## Escolhe um assento livre a até 9 m: vai até o lado de fora dele e senta.
func _pick_seat() -> bool:
	var free: Array = []
	for s in pois.get("seats", []):
		if s.who == null and not pois.taken.call(s) and (s.out as Vector3).distance_to(global_position) < 9.0:
			free.append(s)
	if free.is_empty():
		return false
	seat = free.pick_random()
	seat.who = self
	intent = "sentar"
	target = seat.out
	face_to = Vector3.INF
	_stay = randf_range(10.0, 25.0)
	return true


func _sit_down() -> void:
	_shape.disabled = true
	global_position = seat.pos
	toon.rotation.y = seat.yaw
	toon.sitting = true
	if randf() < 0.35:
		say(_papo(SEAT_LINES + Falas.CADEIRA), 2.0)


func _leave_seat() -> void:
	if seat.is_empty():
		return
	if toon.sitting:
		toon.sitting = false
		global_position = seat.out
		_shape.disabled = false
	seat.who = null
	seat = {}


## Chama um bicho livre para conversar: os dois vão para o ponto do meio.
func _start_chat() -> bool:
	var free: Array = []
	for o in others:
		if o != self and is_instance_valid(o) and not o.busy() and o.global_position.distance_to(global_position) < 7.0:
			free.append(o)
	if free.is_empty():
		return false
	var o: Node3D = free.pick_random()
	var mid := (global_position + o.global_position) / 2.0
	mid.y = 0
	var axis := (o.global_position - global_position)
	axis.y = 0
	axis = axis.normalized() if axis.length() > 0.01 else Vector3.RIGHT
	var stay := randf_range(7.0, 13.0)
	join_chat(o, mid - axis * CHAT_GAP / 2.0, mid, stay)
	o.join_chat(self, mid + axis * CHAT_GAP / 2.0, mid, stay)
	_talk_t = 0.0   # quem chamou fala primeiro
	return true


func join_chat(other: Node3D, spot: Vector3, mid: Vector3, stay: float) -> void:
	intent = "conversa"
	partner = other
	target = spot
	face_to = mid
	_stay = stay
	_arrived = false
	_stuck = 0.0
	_talk_t = randf_range(1.5, 2.5)


func _end_intent() -> void:
	_leave_seat()
	if intent == "conversa" and is_instance_valid(partner) and partner.partner == self:
		partner.partner = null
		partner._stay = minf(partner._stay, 0.3)
	_choose_intent()


# ---------------------------------------------------------------- quadro a quadro

func _process(delta: float) -> void:
	# vira a cabeça para quem chega perto (a câmera do jogador) ou para quem está falando
	if down or toon == null:
		return
	var cam := get_viewport().get_camera_3d()
	var look_at_pos := Vector3.INF
	if intent == "conversa" and is_instance_valid(partner) and _arrived:
		look_at_pos = partner.toon.head.global_position
	if cam != null and cam.global_position.distance_to(global_position) < 4.5:
		look_at_pos = cam.global_position
	var yaw := 0.0
	var pitch := 0.0
	if look_at_pos != Vector3.INF:
		var local := toon.to_local(look_at_pos) - toon.to_local(toon.head.global_position)
		yaw = clampf(atan2(-local.x, -local.z), -1.2, 1.2)
		pitch = clampf(atan2(local.y, Vector2(local.x, local.z).length()), -0.5, 0.5)
	toon.head.rotation.y = lerp_angle(toon.head.rotation.y, yaw, delta * 5.0)
	toon.head.rotation.x = lerp_angle(toon.head.rotation.x, pitch, delta * 5.0)


func _physics_process(delta: float) -> void:
	if down:
		toon.walk_speed = 0.0
		return
	give_hand -= delta
	if give_hand <= 0.0:   # mão da caneca na frente do peito; sem caneca, solta
		toon.hold[1] = toon.global_transform * Vector3(0.17, 0.52, -0.27) if toon.carry != null else null
	if not puppet:
		toon.bebado = maxf(0.0, toon.bebado - delta * 0.006)
	if puppet:
		global_position = global_position.lerp(net_pos, clampf(delta * 10.0, 0.0, 1.0))
		toon.rotation.y = lerp_angle(toon.rotation.y, net_yaw, delta * 10.0)
		toon.walk_speed = net_walk
		if net_emote != toon.emote and net_emote != "":
			toon.play_emote(net_emote)
		elif net_emote == "" and toon.emote in Toon.DANCES:
			toon.stop_emote()
		if net_talk and not talking:
			if randf() < 0.5:
				say(_chat_line(), 2.5)
			else:
				toon.talk(0.5)
		talking = net_talk
		return
	_greet_cd -= delta
	_check_greet()
	var to := target - global_position
	to.y = 0
	if not _arrived:
		if to.length() < 0.25:
			_arrived = true
			if intent == "sentar":
				_sit_down()
		else:
			var dir := to.normalized().rotated(Vector3.UP, sin(Time.get_ticks_msec() / 600.0 + position.x) * 0.8 * toon.bebado)
			var pace: float = SPEED * (1.0 - 0.45 * toon.bebado)
			velocity = dir * pace
			toon.rotation.y = lerp_angle(toon.rotation.y, atan2(-dir.x, -dir.z), delta * 6.0)
			toon.walk_speed = pace
			if get_slide_collision_count() > 0:   # preso numa cadeira/mesa: desiste
				_stuck += delta
				if _stuck > 1.5:
					if intent == "conversa":
						_arrived = true   # conversa de onde parou mesmo
					else:
						_choose_intent()
	if _arrived:
		velocity = Vector3.ZERO
		toon.walk_speed = 0.0
		if face_to != Vector3.INF:
			var f := face_to - global_position
			if f.length() > 0.05:
				toon.rotation.y = lerp_angle(toon.rotation.y, atan2(-f.x, -f.z), delta * 4.0)
		_do_intent(delta)
	if toon.sitting:   # sentado: fica parado no assento (sem física)
		return
	velocity.y = -2.0
	move_and_slide()


func _do_intent(delta: float) -> void:
	_stay -= delta
	match intent:
		"mesa":
			if randf() < 0.003:
				toon.play_emote(["palmas", "pensar", "joinha"].pick_random())
		"bar":
			mug(true)
			_sip_t -= delta
			if _sip_t <= 0.0:
				_sip_t = randf_range(3.5, 6.0)
				if salao != null:
					salao._sip(toon, CANECA)
					Net.lobby_event_send("bicho_gole", [salao.npcs.find(self), CANECA])
				toon.bebado = minf(1.0, toon.bebado + 0.17)
				if randf() < 0.45:
					say(_papo(BEBADO_LINES + Falas.BEBADO if toon.bebado > 0.4 else BAR_LINES + Falas.BAR), 2.4)
		"sentar":
			if randf() < 0.002:
				toon.play_emote(["rir", "pensar", "palmas", "joinha"].pick_random())
		"conversa":
			if not is_instance_valid(partner) or partner.partner != self:
				_stay = minf(_stay, 0.0)
			elif partner._arrived:
				_talk_t -= delta
				if _talk_t <= 0.0:   # minha vez de falar; o outro escuta
					var secs := randf_range(1.2, 2.6)
					if randf() < 0.55:
						var line: String = _chat_line()
						secs = clampf(line.length() * 0.06, 1.5, 4.5)
						say(line, secs)
					else:
						toon.talk(secs)
					talking = true
					partner.talking = false
					partner._talk_t = secs + randf_range(0.3, 0.8)
					_talk_t = 999.0
					if randf() < 0.25:
						partner.toon.play_emote(["rir", "pensar"].pick_random())
					elif randf() < 0.3:
						partner.toon.react("call")   # balança a cabeça concordando
		"acenar":
			pass
		_:
			if randf() < 0.002:
				toon.play_emote(["acenar", Toon.DANCES.pick_random(), "rir", "pensar", "palmas"].pick_random())
	if _stay <= 0.0:
		_end_intent()


## Jogador chegou perto: para, vira e acena (de vez em quando, não toda hora).
func _check_greet() -> void:
	if _greet_cd > 0.0 or intent == "conversa" or intent == "acenar":
		return
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var d := cam.global_position - global_position
	d.y = 0
	if d.length() < 2.6 and toon.sitting:   # sentado: acena de onde está
		_greet_cd = randf_range(25.0, 45.0)
		toon.play_emote("acenar")
		return
	if d.length() < 2.6:
		_greet_cd = randf_range(25.0, 45.0)
		intent = "acenar"
		target = global_position
		_arrived = true
		face_to = cam.global_position
		_stay = 2.2
		toon.play_emote("acenar")


## Levou uma pancada: ragdoll na direção do golpe.
func knock(impulse: Vector3) -> void:
	if down:
		return
	if intent == "conversa":
		_end_intent()
	_leave_seat()
	mug(false)
	if intent == "sentar":
		intent = "passear"
	down = true
	_tag.visible = false
	_shape.disabled = true
	_rag = RigidBody3D.new()
	_rag.mass = 3.0
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.32
	cap.height = 1.5
	cs.shape = cap
	cs.position = Vector3(0, 0.75, 0)
	_rag.add_child(cs)
	get_parent().add_child(_rag)
	_rag.global_transform = global_transform
	toon.reparent(_rag)
	_rag.apply_central_impulse(impulse + Vector3(0, 2.5, 0))
	_rag.apply_torque_impulse(Vector3(impulse.z, randf_range(-1, 1), -impulse.x) * 0.6)
	toon.react("shock")
	_flail()
	get_tree().create_timer(3.2).timeout.connect(_get_up)


## Se debate no chão: cabeça e corpo tremendo.
func _flail() -> void:
	var tw := create_tween().set_trans(Tween.TRANS_SINE)
	for k in 14:
		tw.tween_property(toon.head_fx, "rotation:z", 0.5 if k % 2 == 0 else -0.5, 0.09)
		tw.parallel().tween_property(toon.body, "scale", Vector3(1.1, 0.9, 1.1) if k % 2 == 0 else Vector3(0.92, 1.08, 0.92), 0.09)
	tw.tween_property(toon.head_fx, "rotation:z", 0.0, 0.2)
	tw.parallel().tween_property(toon.body, "scale", Vector3.ONE, 0.2)


## Levanta devagar e volta a andar.
func _get_up() -> void:
	if _rag == null:
		return
	_rag.freeze = true
	var spot := _rag.global_position
	spot.y = 0.05
	var flat_yaw := _rag.global_rotation.y
	var tw := create_tween().set_trans(Tween.TRANS_SINE).set_ease(Tween.EASE_IN_OUT)
	tw.tween_property(_rag, "global_position", spot, 0.6)
	tw.tween_property(_rag, "global_rotation", Vector3(0, flat_yaw, 0), 1.6)   # bem devagar
	tw.tween_callback(func():
		global_position = spot
		toon.reparent(self)
		toon.position = Vector3.ZERO
		toon.rotation = Vector3(0, flat_yaw, 0)
		_rag.queue_free()
		_rag = null
		net_pos = spot
		_shape.disabled = false
		_tag.visible = true
		down = false
		_choose_intent())
