## Câmera em terceira pessoa: gira em volta da mesa.
## Botão direito (ou do meio) + arrastar = girar; roda do mouse = aproximar/afastar; setas ← → ou Q/E também giram.
extends Node3D

var camera: Camera3D
var yaw := 0.0
var pitch := -0.75
var dist := 3.6
var min_dist := 1.6
var max_dist := 6.0
var auto_spin := false   # gira sozinha devagar (fica bonito parado)


func _ready() -> void:
	camera = Camera3D.new()
	camera.fov = 60
	camera.near = 0.05
	add_child(camera)
	_apply()


## Girar: arrastar com o botão direito ou do meio (pega antes da interface, então funciona em cima do HUD).
func _input(event: InputEvent) -> void:
	if camera == null or not camera.current or not (event is InputEventMouseMotion):
		return
	if Input.is_mouse_button_pressed(MOUSE_BUTTON_RIGHT) or Input.is_mouse_button_pressed(MOUSE_BUTTON_MIDDLE):
		var k := 0.002 + Settings.mouse_sensitivity * 0.008
		var dy: float = event.relative.y * (-1.0 if Settings.invert_y else 1.0)
		yaw -= event.relative.x * k
		pitch = clampf(pitch - dy * k, -1.45, -0.15)
		auto_spin = false
		get_viewport().set_input_as_handled()


func handle(event: InputEvent) -> bool:
	if event is InputEventMouseButton and event.pressed:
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
	if Input.is_key_pressed(KEY_LEFT) or Input.is_key_pressed(KEY_Q):
		yaw += delta * 1.5
	if Input.is_key_pressed(KEY_RIGHT) or Input.is_key_pressed(KEY_E):
		yaw -= delta * 1.5
	if auto_spin:
		yaw += delta * 0.15
	_apply()


func _apply() -> void:
	rotation = Vector3(pitch, yaw, 0)
	camera.position = Vector3(0, 0, dist)
