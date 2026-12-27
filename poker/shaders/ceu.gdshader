// Céu de noite do quintal: a cor sai da direção do olhar, então as paredes do fundo parecem infinitas.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, fog_disabled, ambient_light_disabled;
varying vec3 mundo;

float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void vertex() { mundo = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }

void fragment() {
	vec3 d = normalize(mundo - CAMERA_POSITION_WORLD);
	float a = atan(d.x, d.z);
	vec3 c = mix(vec3(0.42, 0.22, 0.36), vec3(0.12, 0.10, 0.30), smoothstep(-0.02, 0.28, d.y));
	c = mix(c, vec3(0.025, 0.03, 0.12), smoothstep(0.2, 0.85, d.y));
	vec2 g = vec2(a * 38.0, d.y * 46.0);   // estrelas
	vec2 q = floor(g);
	float s = h(q);
	vec2 o = vec2(h(q + 3.1), h(q + 7.7)) * 0.6 + 0.2;
	float e = smoothstep(0.13, 0.02, length(fract(g) - o)) * step(0.86, s) * smoothstep(0.05, 0.3, d.y);
	c += e * (0.6 + 0.4 * sin(TIME * (1.0 + s * 2.0) + s * 40.0)) * vec3(1.0, 0.97, 0.88);
	vec3 lua = normalize(vec3(-0.75, 0.55, -0.45));
	float l = dot(d, lua);
	c += vec3(0.35, 0.33, 0.45) * pow(max(l, 0.0), 60.0) * 0.5;
	c = mix(c, vec3(1.0, 0.95, 0.8) * (0.9 + 0.1 * sin(d.x * 60.0) * sin(d.y * 70.0)), smoothstep(0.9975, 0.9982, l));
	float m1 = 0.09 + 0.05 * sin(a * 3.0 + 1.0) + 0.025 * sin(a * 7.0);   // morros
	float m2 = 0.03 + 0.035 * sin(a * 5.0) + 0.012 * sin(a * 23.0);
	c = mix(c, vec3(0.12, 0.10, 0.22), smoothstep(m1 + 0.004, m1 - 0.004, d.y));
	c = mix(c, vec3(0.05, 0.09, 0.10), smoothstep(m2 + 0.004, m2 - 0.004, d.y));
	ALBEDO = c;
}
