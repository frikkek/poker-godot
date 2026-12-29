shader_type spatial;
render_mode unshaded, cull_disabled;
// Boca por dentro no susto do queixo no chão: tudo desenhado pela posição (e não pela malha), então nada estica.
uniform vec3 cor : source_color = vec3(0.42, 0.05, 0.09);
uniform float lingua = 0.0;
uniform float topo = 0.1;      // altura da boca
uniform float desce = 0.5;     // quanto o queixo desceu
uniform sampler2D pano : source_color, repeat_enable, filter_linear_mipmap;
varying vec3 v;

void vertex() {
	v = VERTEX;
	vec3 olho = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
	VERTEX += normalize(olho - VERTEX) * 0.009;   // o contorno preto do beiço passava na frente
}

void fragment() {
	float baixo = clamp((topo - v.y) / max(desce, 0.05), 0.0, 1.0);   // 0 na garganta, 1 no chão
	vec2 p = vec2(v.x, v.y);
	vec3 c = cor * mix(0.42, 1.08, smoothstep(0.0, 0.55, baixo));
	c *= mix(0.86, 1.08, texture(pano, p / 0.07).r);
	if (lingua > 0.5) {
		c *= mix(0.72, 1.0, smoothstep(0.0015, 0.007, abs(v.x)));          // sulco do meio
		vec2 g = p / 0.0135;                                             // bolinhas da língua, uma fileira sim, outra não
		g.x += 0.5 * mod(floor(g.y), 2.0);
		float b = length(fract(g) - 0.5);
		c = mix(c * 1.13, c, smoothstep(0.2, 0.3, b));
		c += vec3(0.16, 0.12, 0.12) * smoothstep(0.004, 0.0, abs(abs(v.x) - 0.016)) * smoothstep(0.25, 0.5, fract(v.y / 0.11)) * smoothstep(0.95, 0.7, fract(v.y / 0.11)) * baixo;   // brilho molhado
	} else {
		c *= 1.0 - 0.16 * smoothstep(0.35, 0.5, abs(fract(v.y / 0.045 + 0.35 * cos(v.x * 22.0)) - 0.5));   // pregas da bochecha por dentro
	}
	ALBEDO = c;
}
