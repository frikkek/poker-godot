## Fumaça de cigarro, na placa de vídeo: um fio fino sobe reto da brasa, começa a serpentear e se desmancha;
## de vez em quando sai uma baforada macia para a frente. Um desenho só, dividido por todos os bonecos.
extends Node3D

static var _fio_m: ParticleProcessMaterial
static var _sopro_m: ParticleProcessMaterial
static var _folha: QuadMesh
var _fio: GPUParticles3D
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
	_fio_m = _receita(0.026, 0.085, 0.24, 0.115, 0.135, 2.0)
	_fio_m.turbulence_enabled = true
	_fio_m.turbulence_noise_strength = 0.35
	_fio_m.turbulence_noise_scale = 3.2
	_fio_m.turbulence_noise_speed = Vector3(0, 0.35, 0)
	_fio_m.turbulence_influence_min = 0.03
	_fio_m.turbulence_influence_max = 0.07
	var c := Curve.new()   # reto perto da brasa, enrola lá em cima
	c.add_point(Vector2(0, 0))
	c.add_point(Vector2(0.25, 0.1))
	c.add_point(Vector2(1, 1))
	var ct := CurveTexture.new()
	ct.curve = c
	_fio_m.turbulence_influence_over_life = ct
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
	_fio = _nova(_fio_m, 72, 2.3)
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
	_fio.global_rotation = Vector3.ZERO   # sobe sempre para cima, mesmo com a cabeça torta
	_t -= delta
	if _t <= 0.0:
		_t = randf_range(6.0, 13.0)
		_sopro.restart()
