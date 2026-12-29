## Luz ambiente macia: um "céu" invisível de duas cores (teto claro, chão quente) ilumina tudo por igual e reflete nos metais.
## As lâmpadas ficam de enfeite: acendem de verdade, mas não são elas que carregam a sala.
extends RefCounted

const TETO := 19         # camada dos tetos: as lâmpadas não batem neles (era daí que vinha o clarão)


## cima = cor que vem do teto; lado = das paredes; baixo = rebatida do chão.
static func ambiente(env: Environment, cima: Color, lado: Color, baixo: Color, forca: float) -> void:
	var sm := ProceduralSkyMaterial.new()
	sm.sky_top_color = cima
	sm.sky_horizon_color = lado
	sm.sky_curve = 0.4
	sm.ground_bottom_color = baixo
	sm.ground_horizon_color = lado
	sm.ground_curve = 0.3
	sm.sun_angle_max = 0.0
	var ceu := Sky.new()
	ceu.sky_material = sm
	ceu.radiance_size = Sky.RADIANCE_SIZE_64
	env.sky = ceu
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.ambient_light_sky_contribution = 1.0
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.ambient_light_energy = forca
	env.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	env.tonemap_white = 3.6       # os claros amaciam em vez de queimar
	env.tonemap_exposure = 1.12
	env.adjustment_enabled = true
	env.adjustment_contrast = 1.09
	env.adjustment_saturation = 1.16
	env.glow_enabled = true
	env.glow_intensity = 0.45
	env.glow_bloom = 0.0
	env.glow_hdr_threshold = 1.7


## A lâmpada deixa de iluminar o teto e perde o reflexo forte no chão.
static func macia(l: Light3D, brilho := 0.15) -> void:
	l.light_cull_mask &= ~(1 << (TETO - 1))
	l.light_specular = brilho


## A luz ambiente de um cômodo só: dentro da caixa vale esta cor, e não a do resto do mapa. É o que deixa uma sala escura do lado de uma acesa.
## De quebra, metal e chão encerado passam a refletir a sala de verdade. A foto do reflexo é tirada uma vez, na placa de vídeo.
static func sonda(pai: Node3D, em: Vector3, tam: Vector3, cor: Color, forca: float) -> ReflectionProbe:
	var p := ReflectionProbe.new()
	p.position = em
	p.size = tam
	p.interior = true
	p.box_projection = true
	p.blend_distance = 0.0
	p.intensity = 1.0            # menos que isso deixa passar a luz geral do mapa
	p.max_distance = tam.length() * 1.2
	p.update_mode = ReflectionProbe.UPDATE_ONCE
	p.ambient_mode = ReflectionProbe.AMBIENT_COLOR
	p.ambient_color = cor
	p.ambient_color_energy = forca
	pai.add_child(p)
	return p


## O porão do Pavio Curto fica com a luz de sempre (pedido dele): lá embaixo os acabamentos novos desligam.
static func so_de_antes(env: Environment, antigo: bool) -> void:
	if env.get_meta("antigo", false) == antigo:
		return
	env.set_meta("antigo", antigo)
	env.ssao_radius = 1.0 if antigo else 0.9
	env.ssao_intensity = 2.0
	env.ssao_power = 1.5 if antigo else 1.6
	env.ssao_light_affect = 0.0 if antigo else 0.12
	env.ssil_intensity = 0.0 if antigo else 1.0
	env.glow_intensity = 0.45 if antigo else 0.5
	env.glow_hdr_threshold = 1.7 if antigo else 1.45


## Canto, dobra e pé de móvel escurecem de leve, e a cor de uma parede passa um pouco para a outra (só na qualidade alta).
static func cantos(env: Environment, forca := 2.0) -> void:
	env.ssao_enabled = true
	env.ssao_radius = 0.9
	env.ssao_intensity = forca
	env.ssao_power = 1.6
	env.ssao_light_affect = 0.12
	env.ssil_enabled = true
	env.ssil_radius = 3.0
	env.ssil_intensity = 1.0
	env.glow_intensity = 0.5
	env.glow_hdr_threshold = 1.45


static var _halos := {}


## O brilho no ar em volta de uma lâmpada (tam = diâmetro em metros).
static func halo(pai: Node3D, em: Vector3, cor: Color, tam := 1.6, forca := 0.32) -> MeshInstance3D:
	var k := "%s%.2f" % [cor.to_html(), forca]
	if not _halos.has(k):
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/halo.gdshader")
		m.set_shader_parameter("cor", cor)
		m.set_shader_parameter("forca", forca)
		_halos[k] = m
	var q := QuadMesh.new()
	q.size = Vector2(tam, tam)
	q.material = _halos[k]
	var mi := MeshInstance3D.new()
	mi.mesh = q
	mi.position = em
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.visibility_range_end = 45.0
	pai.add_child(mi)
	return mi
