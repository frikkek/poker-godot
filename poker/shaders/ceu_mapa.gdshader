// Céu dos mapas: cores próprias (ou as da hora, com ciclo = 1) e o horizonte do lugar.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, ambient_light_disabled;
#include "res://shaders/ceu.gdshaderinc"
#include "res://shaders/horizonte.gdshaderinc"
uniform vec3 alto : source_color;
uniform vec3 meio : source_color;
uniform vec3 baixo : source_color;
uniform vec3 sol : source_color;
uniform vec3 nuvem : source_color;
uniform vec3 nuvem2 : source_color;
uniform vec3 sol_em;
uniform float estrelas;
uniform float ciclo;
uniform float tem_lua;
varying vec3 mundo;

void vertex() { mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	vec3 d = normalize(mundo - CAMERA_POSITION_WORLD);
	vec3 em = normalize(sol_em), nada = vec3(0.0, -1.0, 0.0);
	if (ciclo > 0.5) {
		ALBEDO = horizonte_agora(ceu_agora(d, TIME), d);
	} else {
		vec3 c = ceu_pinta(d, alto, meio, baixo, tem_lua > 0.5 ? nada : em, tem_lua > 0.5 ? vec3(0.0) : sol, tem_lua > 0.5 ? em : nada, estrelas, nuvem, nuvem2, TIME);
		float s = max(dot(normalize(d.xz), normalize(em.xz)), 0.0);
		vec3 nevoa = mix(baixo, meio, 0.3) + sol * pow(s, 6.0) * 0.12;
		vec3 geral = mix(meio, alto, 0.4) * 0.5 + baixo * 0.25 + 0.03;
		ALBEDO = horizonte(c, d, nevoa, geral, mix(sol, vec3(0.16, 0.2, 0.36), tem_lua) * 0.8, smoothstep(-0.7, 0.7, em.x), max(tem_lua, 0.75 * estrelas));
	}
}
