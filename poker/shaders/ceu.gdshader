// Céu da praça e do quintal: a cor sai da direção do olhar, então as paredes do fundo parecem infinitas. Muda com a hora (scripts/ceu.gd).
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, ambient_light_disabled;
#include "res://shaders/ceu.gdshaderinc"
varying vec3 mundo;

void vertex() { mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	vec3 d = normalize(mundo - CAMERA_POSITION_WORLD);
	float a = atan(d.x, d.z);
	vec3 c = ceu_agora(d, TIME);
	float m1 = 0.09 + 0.05 * sin(a * 3.0 + 1.0) + 0.025 * sin(a * 7.0);   // morros, com a neblina da distância
	float m2 = 0.03 + 0.035 * sin(a * 5.0) + 0.012 * sin(a * 23.0);
	vec3 longe = mix(mix(vec3(0.07, 0.16, 0.15), ceu_baixo, 0.32), vec3(0.035, 0.03, 0.085), ceu_noite);
	vec3 perto = mix(mix(vec3(0.04, 0.12, 0.05), ceu_baixo, 0.12), vec3(0.012, 0.025, 0.035), ceu_noite);
	c = mix(c, longe, smoothstep(m1 + 0.004, m1 - 0.004, d.y));
	c = mix(c, perto, smoothstep(m2 + 0.004, m2 - 0.004, d.y));
	ALBEDO = c;
}
