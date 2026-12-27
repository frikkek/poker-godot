## A câmera da mochila (tecla 0): visor na tela, rodinha dá zoom, clique tira a foto, R vira para a selfie.
extends Node

const Mat := preload("res://scripts/materiais.gd")
const UITema := preload("res://scripts/ui/ui_theme.gd")
const LONGE := 0.95   # braço esticado na selfie

var lobby: Node3D
var ligada := false
var selfie := false
var zoom := 75.0
var modelo: Node3D
var _visor: Control
var _dica: Label
var _cam: Camera3D


static func cria() -> Node3D:
	var p := "res://assets/models/item_camera.glb"
	var n: Node3D = (load(p) as PackedScene).instantiate() if ResourceLoader.exists(p) else Node3D.new()
	Mat.apply_to(n)
	return n


func setup(l: Node3D, camada: CanvasLayer) -> void:
	lobby = l
	_cam = Camera3D.new()
	_cam.fov = 62
	add_child(_cam)
	_visor = Control.new()
	_visor.set_anchors_preset(Control.PRESET_FULL_RECT)
	_visor.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_visor.visible = false
	_visor.draw.connect(_desenha)
	camada.add_child(_visor)
	camada.move_child(_visor, 0)
	_dica = Label.new()
	_dica.set_anchors_preset(Control.PRESET_CENTER_TOP)
	_dica.grow_horizontal = Control.GROW_DIRECTION_BOTH
	_dica.position.y = 26
	_dica.add_theme_font_size_override("font_size", 16)
	_dica.add_theme_constant_override("outline_size", 6)
	_visor.add_child(_dica)


func mostra(on: bool) -> void:
	if on == ligada:
		return
	ligada = on
	selfie = false
	zoom = 75.0
	_visor.visible = on
	if on:
		modelo = cria()
		lobby.add_child(modelo)
		modelo.top_level = true
		lobby.toon.carry = modelo
		lobby.toon.carry_grip = 0.045
	else:
		lobby.toon.reto = false
		if is_instance_valid(modelo):
			if lobby.toon.carry == modelo:
				lobby.toon.carry = null
			modelo.queue_free()
		modelo = null
		lobby.camera.current = true
		lobby.camera.fov = 75.0


func _desenha() -> void:
	var t := _visor.size
	var c := Color(1, 1, 1, 0.75)
	var m := Vector2(t.x * 0.08, t.y * 0.09)
	for q in [[m, Vector2(1, 1)], [Vector2(t.x - m.x, m.y), Vector2(-1, 1)], [Vector2(m.x, t.y - m.y), Vector2(1, -1)], [t - m, Vector2(-1, -1)]]:
		_visor.draw_line(q[0], q[0] + Vector2(46, 0) * q[1], c, 3.0)
		_visor.draw_line(q[0], q[0] + Vector2(0, 46) * q[1], c, 3.0)
	for k in [1, 2]:   # terços
		_visor.draw_line(Vector2(t.x * k / 3.0, m.y), Vector2(t.x * k / 3.0, t.y - m.y), Color(1, 1, 1, 0.13), 1.0)
		_visor.draw_line(Vector2(m.x, t.y * k / 3.0), Vector2(t.x - m.x, t.y * k / 3.0), Color(1, 1, 1, 0.13), 1.0)


## Botões do mouse e tecla R enquanto a câmera está na mão. true = usei.
func evento(e: InputEvent) -> bool:
	if not ligada or Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
		return false
	if e is InputEventMouseButton and e.pressed:
		match e.button_index:
			MOUSE_BUTTON_LEFT:
				clica()
				return true
			MOUSE_BUTTON_WHEEL_UP, MOUSE_BUTTON_WHEEL_DOWN:
				zoom = clampf(zoom + (-6.0 if e.button_index == MOUSE_BUTTON_WHEEL_UP else 6.0), 18.0, 82.0)
				return true
	elif e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_R:
		selfie = not selfie
		return true
	return false


func lente() -> Vector3:
	return _cam.global_position


func clica() -> void:
	if Settings.fotos.ocupada:
		return
	Net.lobby_event_send("foto", [])
	pose()
	await get_tree().create_timer(0.35).timeout   # dá tempo de a turma fazer pose
	if not ligada:
		return
	var some: Array = []
	if is_instance_valid(modelo):
		some.append(modelo)
	if not selfie and not lobby.third:
		some.append(lobby.toon)
	await Settings.fotos.tira(some)


## Quem está na frente e perto olha para a câmera e faz pose.
func pose() -> void:
	var c: Camera3D = _cam if selfie else lobby.camera
	for n in lobby.npcs:
		var d: Vector3 = n.global_position + Vector3(0, 1.1, 0) - c.global_position
		if n.down or d.length() > 6.0 or (-c.global_basis.z).angle_to(d) > 0.75:
			continue
		n.toon.olhar_para(c.global_position, 2.5)
		if not n.toon.sitting and n.toon.emote == "" and n.toon.carry == null:
			n.toon.play_emote(["joinha", "acenar", "comemorar", "palmas"].pick_random())


func _process(delta: float) -> void:
	if not ligada:
		return
	_dica.text = "Clique: foto   Rodinha: zoom   R: %s" % ("câmera de trás" if selfie else "selfie")
	var t: Node3D = lobby.toon
	t.reto = selfie
	if selfie:
		var frente: Vector3 = -Basis(Vector3.UP, lobby.yaw).z
		var rosto: Vector3 = t.head.global_position + Vector3(0, 0.16, 0)
		var lado := frente.cross(Vector3.UP)
		_cam.global_position = rosto + frente * LONGE + lado * 0.08 + Vector3(0, 0.12 + lobby.pitch * 0.25, 0)
		_cam.look_at(rosto + lado * 0.14 + Vector3(0, -0.06, 0))
		_cam.fov = lerpf(_cam.fov, clampf(zoom * 0.83, 30.0, 70.0), clampf(delta * 10.0, 0.0, 1.0))
		_cam.current = true
		t.rotation.y = lerp_angle(t.rotation.y, lobby.yaw, clampf(delta * 12.0, 0.0, 1.0))
		t.olhar_para(_cam.global_position, 0.3)
		modelo.visible = false   # está atrás da lente
	else:
		if _cam.current:
			lobby.camera.current = true
		lobby.camera.fov = lerpf(lobby.camera.fov, zoom, clampf(delta * 10.0, 0.0, 1.0))
		modelo.visible = lobby.third


## Onde vai cada mão (o lobby usa no lugar das mãos livres).
func mao(i: int) -> Vector3:
	var b := Basis(Vector3.UP, lobby.yaw if not lobby.third or selfie else lobby.toon.rotation.y)
	var p: Vector3 = lobby.player.global_position
	if selfie:
		return Vector3.INF if i == 0 else p + b * Vector3(0.44, 0.66, -0.62)   # braço esticado, saindo pelo canto da foto
	if not lobby.third:   # olho no visor: as mãos ficam embaixo, fora do quadro
		return p + b * Vector3(0.2 if i == 1 else -0.2, 0.45, -0.2)
	return p + b * Vector3(0.09 if i == 1 else -0.1, lobby.EYE - 0.12 + lobby.pitch * 0.2, -0.36)
