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
