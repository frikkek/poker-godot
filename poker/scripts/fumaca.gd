## Fumaça de cigarro, na placa de vídeo: um fio fino sobe reto da brasa, se abre, enrola e se desmancha (shaders/fumaca.gdshader);
## de vez em quando sai uma baforada macia para a frente. Um desenho só, dividido por todos os bonecos.
extends Node3D

static var _sopro_m: ParticleProcessMaterial
static var _folha: QuadMesh
static var _tira: QuadMesh
var _fio: MeshInstance3D
var _puxa := Vector3.ZERO
var _antes := Vector3.INF
var _sopro: GPUParticles3D
var _t := randf_range(3.0, 8.0)


static func _prepara() -> void:
	if _folha != null:
		return
	var g := Gradient.new()   # bolinha macia, sem borda
	g.offsets = PackedFloat32Array([0.0, 0.35, 0.7, 1.0])
	g.colors = PackedColorArray([Color(1, 1, 1, 0.75), Color(1, 1, 1, 0.42), Color(1, 1, 1, 0.1), Color(1, 1, 1, 0)])
	var tx := GradientTexture2D.new()
	tx.gradient = g
	tx.width = 64
	tx.height = 64
	tx.fill = GradientTexture2D.FILL_RADIAL
	tx.fill_from = Vector2(0.5, 0.5)
	tx.fill_to = Vector2(1.0, 0.5)
	var m := StandardMaterial3D.new()
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.vertex_color_use_as_albedo = true
	m.albedo_texture = tx
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.billboard_keep_scale = true
	m.disable_receive_shadows = true
	_folha = QuadMesh.new()
	_folha.size = Vector2.ONE
	_folha.material = m
	_tira = QuadMesh.new()
	_tira.size = Vector2(0.26, 0.62)
	_tira.subdivide_depth = 14
	var fm := ShaderMaterial.new()
	fm.shader = preload("res://shaders/fumaca.gdshader")
	_tira.material = fm
	_sopro_m = _receita(0.03, 0.17, 0.3, 0.25, 0.45, 11.0)
	_sopro_m.direction = Vector3(0, 0.1, -1)
	_sopro_m.damping_min = 0.3
	_sopro_m.damping_max = 0.4
	_sopro_m.gravity = Vector3(0, 0.09, 0)


static func _receita(de: float, ate: float, alfa: float, v0: float, v1: float, abre: float) -> ParticleProcessMaterial:
	var m := ParticleProcessMaterial.new()
	m.direction = Vector3.UP
	m.spread = abre
	m.gravity = Vector3.ZERO
	m.initial_velocity_min = v0
	m.initial_velocity_max = v1
	m.scale_min = 0.85
	m.scale_max = 1.15
	var c := Curve.new()
	c.max_value = 1.0
	c.add_point(Vector2(0, de))
	c.add_point(Vector2(1, ate))
	var ct := CurveTexture.new()
	ct.curve = c
	m.scale_curve = ct
	var g := Gradient.new()
	g.offsets = PackedFloat32Array([0.0, 0.08, 0.5, 1.0])
	g.colors = PackedColorArray([Color(0.86, 0.88, 0.93, 0), Color(0.86, 0.88, 0.93, alfa), Color(0.82, 0.83, 0.87, alfa * 0.5), Color(0.8, 0.8, 0.84, 0)])
	var gt := GradientTexture1D.new()
	gt.gradient = g
	m.color_ramp = gt
	return m


func _ready() -> void:
	_prepara()
	_fio = MeshInstance3D.new()
	_fio.mesh = _tira
	_fio.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_fio.custom_aabb = AABB(Vector3(-0.7, -0.7, -0.7), Vector3(1.4, 1.5, 1.4))
	_fio.set_instance_shader_parameter("semente", randf())
	add_child(_fio)
	_sopro = _nova(_sopro_m, 14, 1.9)
	_sopro.one_shot = true
	_sopro.explosiveness = 0.75
	_sopro.emitting = false
	_sopro.position = Vector3(0, 0, 0.05)


func _nova(m: ParticleProcessMaterial, n: int, vida: float) -> GPUParticles3D:
	var p := GPUParticles3D.new()
	p.amount = n
	p.lifetime = vida
	p.process_material = m
	p.draw_pass_1 = _folha
	p.local_coords = false
	p.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	p.visibility_aabb = AABB(Vector3(-0.6, -0.3, -1.0), Vector3(1.2, 1.2, 1.6))
	add_child(p)
	return p


func mostra(sim: bool, camada: int) -> void:
	visible = sim
	for p in [_fio, _sopro]:
		if p != null:
			p.layers = camada


func _process(delta: float) -> void:
	if not visible:
		return
	var aqui := global_position   # quem anda deixa a fumaça para trás
	if _antes == Vector3.INF or aqui.distance_to(_antes) > 1.0:
		_antes = aqui
	var alvo := ((_antes - aqui) / maxf(delta, 0.001) * 0.32).limit_length(0.5)
	alvo.y = clampf(alvo.y, -0.2, 0.2)
	_antes = aqui
	_puxa = _puxa.lerp(alvo, 1.0 - exp(-4.0 * delta))
	_fio.set_instance_shader_parameter("puxa", _puxa)
	_t -= delta
	if _t <= 0.0:
		_t = randf_range(6.0, 13.0)
		_sopro.restart()
