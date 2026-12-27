## Cabeça da 1ª pessoa nos jogos de mesa: olhar para os lados e ver a cara dos outros.
## Botão direito + arrastar, Q/E ou ← →, ou encostar o mouse na lateral da tela. Botão do meio volta para a frente.
## Virando para o lado, o olhar sobe sozinho da mesa para o rosto de quem está ali.
extends Node

const MAX := 1.75
const ROSTO := -0.1      # altura de quem está sentado do lado
const ALTO := 0.1         # um pouco acima dos olhos
const RECUO := 0.11      # atrás do pescoço, olhando para a frente
const FRENTE := -0.1     # na frente do pescoço, olhando para baixo
var _dono: Node3D        # o seu boneco
var cam: Camera3D        # câmera da 1ª pessoa (só obedece quando ela é a atual)
var yaw := 0.0
var pitch := -0.55       # o que vai para a câmera (já suavizado)
var frente := -0.55      # inclinação de quem olha para a mesa
var pausado := false     # menu aberto: não vira
var _alvo := 0.0
var _incl := -0.55       # inclinação pedida com o mouse
var _borda := 0.0


static func novo(host: Node, camera: Camera3D, inclinacao: float) -> Node:
	inclinacao += 0.14   # dos olhos a mesa fica mais de lado: olha um pouco mais para cima e vê o rosto dos outros
	camera.fov += 3.0
	var o: Node = load("res://scripts/olhar.gd").new()
	o.cam = camera
	o.frente = inclinacao
	o.pitch = inclinacao
	o._incl = inclinacao
	host.add_child(o)
	var a := OS.get_cmdline_user_args()   # teste: "--olha 0.9"
	if a.has("--olha"):
		o._alvo = float(a[a.find("--olha") + 1])
	return o


## Câmera perto dos olhos do seu boneco (cada bicho tem a sua altura). Usa a pose de descanso, então não balança com a respiração.
## Ilusão da 1ª pessoa: olhando para a frente ela fica recuada (vista ampla, braços aparecendo); olhando para baixo ela
## desliza para a frente do pescoço, e aparece o peito em vez do buraco da gola.
func _nos_olhos() -> void:
	if not is_instance_valid(_dono) or _dono.is_queued_for_deletion():
		_dono = null
		for b in get_tree().get_nodes_in_group("boneco"):
			if b.layer == 2 and get_parent().is_ancestor_of(b) and b.head != null and not b.is_queued_for_deletion():
				_dono = b
	if _dono == null or cam == null:
		return
	var pivo := cam.get_parent() as Node3D
	var h: Vector3 = _dono.descanso_olhos()
	pivo.global_position = _dono.head.get_parent().global_transform * (_dono.descanso_cabeca() as Vector3)
	pivo.rotation = Vector3(pitch, yaw, 0)
	var baixo := smoothstep(0.25, 1.0, -pitch)
	var lugar := Vector3(0, h.y + ALTO, lerpf(RECUO, FRENTE, baixo))
	cam.position = Basis.from_euler(Vector3(pitch, 0, 0)).inverse() * lugar


func _ativa() -> bool:
	return cam != null and cam.current and not pausado


## Pega antes da interface: arrastar funciona em cima dos painéis também.
func _input(event: InputEvent) -> void:
	if not _ativa():
		return
	if event is InputEventMouseMotion and Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT):
		var k := 0.002 + Settings.mouse_sensitivity * 0.008
		_alvo = clampf(_alvo - event.relative.x * k, -MAX, MAX)
		_incl = clampf(_incl - event.relative.y * (-1.0 if Settings.invert_y else 1.0) * k, -1.1, 0.5)
		get_viewport().set_input_as_handled()
	elif event is InputEventMouseButton and event.pressed and event.button_index == MOUSE_BUTTON_MIDDLE:
		_alvo = 0.0
		_incl = frente
		get_viewport().set_input_as_handled()


func _process(delta: float) -> void:
	if _ativa():
		var giro := 0.0
		var foco := get_viewport().gui_get_focus_owner()
		if not (foco is LineEdit or foco is TextEdit):
			var setas := not foco is Range
			if setas and Input.is_key_pressed(KEY_LEFT):   # Q e a roda de gestos ficaram com o gestos_mesa.gd
				giro += 1.0
			if setas and Input.is_key_pressed(KEY_RIGHT):
				giro -= 1.0
		# mouse encostado na lateral, longe dos cantos (onde ficam os botões)
		var tela := get_viewport().get_visible_rect().size
		var m := get_viewport().get_mouse_position()
		var lado := 0.0
		if get_window().has_focus() and m.y > tela.y * 0.22 and m.y < tela.y * 0.72:
			if m.x <= tela.x * 0.012:
				lado = 1.0
			elif m.x >= tela.x * 0.988 - 1.0:
				lado = -1.0
		_borda = move_toward(_borda, lado, delta * 4.0) if lado != 0.0 else 0.0
		_alvo = clampf(_alvo + (giro * 2.2 + _borda * 1.5) * delta, -MAX, MAX)
	yaw = lerpf(yaw, _alvo, 1.0 - exp(-delta * 12.0))
	var sobe := smoothstep(0.3, 0.95, absf(yaw))
	pitch = lerpf(pitch, _incl if _incl > ROSTO else lerpf(_incl, maxf(_incl, ROSTO + (_incl - frente)), sobe), 1.0 - exp(-delta * 10.0))
	_nos_olhos()


## Cabeça de um bicho sentado: olha para o lance, mas de vez em quando espia alguém (muitas vezes, você).
## rostos = posições das cabeças que ele pode espiar.
static func vira(t: Node3D, cadeira: Node3D, alvo: Vector3, rostos: Array, delta: float, vel := 5.0) -> void:
	var agora := Time.get_ticks_msec() / 1000.0
	if not t.has_meta("espia_em"):
		t.set_meta("espia_em", agora + randf_range(2.0, 7.0))
	if agora > float(t.get_meta("espia_em")):
		t.set_meta("espia_ate", agora + randf_range(0.9, 2.0))
		t.set_meta("espia_em", agora + randf_range(4.0, 10.0))
		t.set_meta("espia_quem", 0 if randf() < 0.45 else randi())
	if agora < float(t.get_meta("espia_ate", 0.0)) and not rostos.is_empty():
		var r: Vector3 = rostos[int(t.get_meta("espia_quem", 0)) % rostos.size()]
		if r.distance_to(t.head.global_position) > 0.4:
			alvo = r
	else:   # o lance é de alguém: olha no olho dele, não para a cadeira
		for r: Vector3 in rostos:
			if r.distance_to(alvo) < 0.6 and r.distance_to(t.head.global_position) > 0.4:
				alvo = r
				break
	t.olhar_para(alvo)
	var l: Vector3 = cadeira.to_local(alvo) - cadeira.to_local(t.head.global_position + Vector3(0, 0.24, 0))
	t.head.rotation.y = lerp_angle(t.head.rotation.y, clampf(atan2(-l.x, -l.z), -1.3, 1.3), minf(1.0, delta * vel))
	t.head.rotation.x = lerp_angle(t.head.rotation.x, clampf(atan2(l.y, Vector2(l.x, l.z).length()), -0.8, 0.4), minf(1.0, delta * vel))
