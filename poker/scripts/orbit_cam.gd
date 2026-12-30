## Câmera em terceira pessoa: gira em volta da mesa. Apertando V de novo ela se solta e voa (W A S D, Q e E, botão direito olha).
## Botão direito (ou do meio) + arrastar = girar; roda do mouse = aproximar/afastar; setas ← → ou Q/E também giram.
extends Node3D

const VOO := [KEY_W, KEY_A, KEY_S, KEY_D, KEY_Q, KEY_E]
const LONGE := 3.0   # até onde ela se afasta da mesa

var camera: Camera3D
var _mesa := Vector3.ZERO
var yaw := 0.0
var pitch := -0.75
var dist := 3.6
var min_dist := 1.6
var max_dist := 6.0
var livre := false       # câmera livre: voa pela sala (V de novo volta)
var _at := Vector3.ZERO  # onde ela está (no espaço da sala)
var _vel := 1.6
var auto_spin := false   # gira sozinha devagar (fica bonito parado)


func _ready() -> void:
	_mesa = position
	camera = Camera3D.new()
	camera.fov = 60
	camera.near = 0.05
	add_child(camera)
	_apply()


## V: primeiro em volta da mesa, depois livre. Devolve false quando é hora de voltar para os olhos do boneco.
func passa() -> bool:
	livre = not livre
	if livre:
		_at = get_parent().to_local(camera.global_position)
		Net.toast("Câmera livre: W A S D anda, Q e E desce e sobe, botão direito olha, roda muda a velocidade, V sai", 7.0)
	else:
		pitch = clampf(pitch, -1.45, -0.15)
		position = _mesa
	_apply()
	return livre


func _escrevendo() -> bool:
	var f := get_viewport().gui_get_focus_owner()
	return f is LineEdit or f is TextEdit


## Girar: arrastar com o botão direito ou do meio (pega antes da interface, então funciona em cima do HUD).
func _input(event: InputEvent) -> void:
	if camera == null or not camera.current:
		return
	if livre and event is InputEventKey and event.physical_keycode in VOO and not _escrevendo():
		get_viewport().set_input_as_handled()   # voando, estas letras não jogam (o A não vira all-in)
		return
	if not (event is InputEventMouseMotion):
		return
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) or Input.is_mouse_button_pressed(MOUSE_BUTTON_MIDDLE):
		var k := 0.002 + Settings.mouse_sensitivity * 0.008
		var dy: float = event.relative.y * (-1.0 if Settings.invert_y else 1.0)
		yaw -= event.relative.x * k
		pitch = clampf(pitch - dy * k, -1.45, 1.45 if livre else -0.15)
		auto_spin = false
		get_viewport().set_input_as_handled()


func handle(event: InputEvent) -> bool:
	if event is InputEventMouseButton and event.pressed:
		if livre and event.button_index in [MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN]:
			_vel = clampf(_vel * (1.2 if event.button_index == MOUSE_BUTTON_WHEEL_UP else 0.83), 0.3, 5.0)
			return true
		if event.button_index == MOUSE_BUTTON_WHEEL_UP:
			dist = maxf(min_dist, dist - 0.25)
			return true
		if event.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			dist = minf(max_dist, dist + 0.25)
			return true
	return false


func _process(delta: float) -> void:
	if not camera.current:
		return
	if Input.is_key_pressed(KEY_LEFT):
		yaw += delta * 1.5
	if Input.is_key_pressed(KEY_RIGHT):
		yaw -= delta * 1.5
	if auto_spin:
		yaw += delta * 0.15
	if livre and not _escrevendo() and not preload("res://scripts/ui/chat.gd").aberto:
		var v := Vector3.ZERO
		for i in 6:
			if Input.is_physical_key_pressed(VOO[i]):
				v += [Vector3.FORWARD, Vector3.LEFT, Vector3.BACK, Vector3.RIGHT, Vector3.DOWN, Vector3.UP][i]
		if v != Vector3.ZERO:
			var anda := Basis.from_euler(Vector3(pitch, yaw, 0)) * Vector3(v.x, 0, v.z) + Vector3(0, v.y, 0)
			_at += anda.limit_length(1.0) * _vel * delta
			_at = _at.clamp(_mesa + Vector3(-LONGE, 0.15 - _mesa.y, -LONGE), _mesa + Vector3(LONGE, 2.7 - _mesa.y, LONGE))
	_apply()


func _apply() -> void:
	if livre:
		position = _at
		rotation = Vector3(pitch, yaw, 0)
		camera.position = Vector3.ZERO
		return
	rotation = Vector3(pitch, yaw, 0)
	camera.position = Vector3(0, 0, dist)
