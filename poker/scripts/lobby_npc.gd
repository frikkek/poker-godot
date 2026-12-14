## Bicho andando pelo lobby. Quando leva uma garrafada cai com ragdoll:
## o corpo vira um RigidBody, tomba, se debate no chão e depois levanta devagar.
extends CharacterBody3D

const Toon := preload("res://scripts/toon.gd")
const Chars := preload("res://scripts/characters.gd")

var toon: Node3D
var target := Vector3.ZERO
var wait := 0.0
var down := false
var bounds := Vector2(8, 6)
var _rag: RigidBody3D
var _tag: Label3D
var _shape: CollisionShape3D
var puppet := false              # cliente: só segue a posição que o host manda
var net_pos := Vector3.ZERO
var net_yaw := 0.0
var net_walk := 0.0


func setup(look_id: String, area: Vector2) -> void:
	bounds = area
	var cs := CollisionShape3D.new()
	var cap := CapsuleShape3D.new()
	cap.radius = 0.3
	cap.height = 1.5
	cs.shape = cap
	cs.position = Vector3(0, 0.75, 0)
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
	_tag.pixel_size = 0.004
	_tag.outline_size = 8
	_tag.billboard = BaseMaterial3D.BILLBOARD_ENABLED
	_tag.position = Vector3(0, 1.75, 0)
	add_child(_tag)
	_pick_target()


func _pick_target() -> void:
	target = Vector3(randf_range(-bounds.x, bounds.x), 0, randf_range(-bounds.y, bounds.y))
	wait = randf_range(0.5, 3.0)


func _process(delta: float) -> void:
	# vira a cabeça para quem chega perto (a câmera do jogador)
	if down or toon == null:
		return
	var cam := get_viewport().get_camera_3d()
	var yaw := 0.0
	var pitch := 0.0
	if cam != null and cam.global_position.distance_to(global_position) < 4.5:
		var local := toon.to_local(cam.global_position) - toon.to_local(toon.head.global_position)
		yaw = clampf(atan2(-local.x, -local.z), -1.2, 1.2)
		pitch = clampf(atan2(local.y, Vector2(local.x, local.z).length()), -0.5, 0.5)
	toon.head.rotation.y = lerp_angle(toon.head.rotation.y, yaw, delta * 5.0)
	toon.head.rotation.x = lerp_angle(toon.head.rotation.x, pitch, delta * 5.0)


func _physics_process(delta: float) -> void:
	if down:
		toon.walk_speed = 0.0
		return
	if puppet:
		global_position = global_position.lerp(net_pos, clampf(delta * 10.0, 0.0, 1.0))
		toon.rotation.y = lerp_angle(toon.rotation.y, net_yaw, delta * 10.0)
		toon.walk_speed = net_walk
		return
	var to := target - global_position
	to.y = 0
	if wait > 0.0:
		wait -= delta
		velocity = Vector3.ZERO
		toon.walk_speed = 0.0
		if randf() < 0.002:   # de vez em quando faz um emote
			toon.play_emote(["acenar", "dancar", "rir", "pensar", "palmas"].pick_random())
	elif to.length() < 0.4 or get_slide_collision_count() > 0 and randf() < 0.02:
		_pick_target()
	else:
		var dir := to.normalized()
		velocity = dir * 1.6
		toon.rotation.y = lerp_angle(toon.rotation.y, atan2(-dir.x, -dir.z), delta * 6.0)
		toon.walk_speed = 1.6
	velocity.y = -2.0
	move_and_slide()


## Levou uma pancada: ragdoll na direção do golpe.
func knock(impulse: Vector3) -> void:
	if down:
		return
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
		_pick_target())
