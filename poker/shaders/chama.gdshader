// Fogo de desenho: três tons chapados que sobem lambendo. "anel" = fileira de chaminhas em volta da boca do fogão.
shader_type spatial;
render_mode unshaded, cull_disabled, depth_draw_never, shadows_disabled;
uniform vec4 fora : source_color = vec4(1.0, 0.25, 0.03, 1.0);
uniform vec4 meio : source_color = vec4(1.0, 0.55, 0.06, 1.0);
uniform vec4 dentro : source_color = vec4(1.0, 0.9, 0.45, 1.0);
uniform float brilho = 1.8;
uniform float semente = 0.0;
uniform float anel = 0.0;     // quantas chaminhas em volta (0 = labareda que olha para a câmera)
uniform float ritmo = 1.0;

float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }
float n(vec2 p) {
	vec2 i = floor(p), f = fract(p);
	f = f * f * (3.0 - 2.0 * f);
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}

void vertex() {
	if (anel < 0.5) {   // gira só no eixo de pé
		vec3 em = MODEL_MATRIX[3].xyz;
		vec3 z = normalize(vec3(CAMERA_POSITION_WORLD.x - em.x, 0.0, CAMERA_POSITION_WORLD.z - em.z) + vec3(0.0, 0.0, 1e-4));
		mat4 m = mat4(vec4(cross(vec3(0, 1, 0), z), 0.0), vec4(0, 1, 0, 0), vec4(z, 0.0), vec4(em, 1.0));
		MODELVIEW_MATRIX = VIEW_MATRIX * m;
	}
}

void fragment() {
	float t = TIME * ritmo + semente * 17.0;
	vec2 p;
	if (anel > 0.5) {
		float u = UV.x * anel;
		p = vec2((fract(u) - 0.5) * 2.0, 1.0 - UV.y * 2.0);
		t += h(vec2(floor(u), semente)) * 9.0;
		p.y /= 0.75 + 0.25 * n(vec2(floor(u) * 3.1, t * 6.0));
	} else {
		p = vec2(UV.x * 2.0 - 1.0, 1.0 - UV.y);
		p.x += (n(vec2(semente * 9.0, p.y * 2.6 - t * 2.3)) - 0.5) * 0.95 * p.y;
		p.y += (n(vec2(p.x * 3.5 + semente * 5.0, p.y * 2.2 - t * 2.9)) - 0.5) * 0.5 * smoothstep(0.1, 0.7, p.y);
	}
	// gota: barriga embaixo, ponta em cima
	float larg = sqrt(max(p.y, 0.0) * 3.2) * pow(max(1.0 - p.y, 0.0), 0.85) * 0.92;
	float d = larg - abs(p.x);
	if (d < 0.015 || p.y > 1.0) discard;
	vec3 c = fora.rgb;
	c = mix(c, meio.rgb, step(0.2, d + (0.5 - p.y) * 0.22));
	c = mix(c, dentro.rgb, step(0.42, d + (0.4 - p.y) * 0.5));
	ALBEDO = c * brilho;
}
