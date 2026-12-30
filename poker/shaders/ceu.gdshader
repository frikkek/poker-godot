// Céu da praça e do quintal: a cor sai da direção do olhar, então as paredes do fundo parecem infinitas. Muda com a hora (scripts/ceu.gd).
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, ambient_light_disabled;
#include "res://shaders/ceu.gdshaderinc"
#include "res://shaders/horizonte.gdshaderinc"
varying vec3 mundo;

void vertex() { mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	vec3 d = normalize(mundo - CAMERA_POSITION_WORLD);
	vec3 c = ceu_agora(d, TIME);
	ALBEDO = horizonte_agora(c, d);
}
