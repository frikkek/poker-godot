// Pista de dança: quadrados que trocam de cor no ritmo.
shader_type spatial;
uniform vec2 quadros = vec2(6.0, 5.0);

float h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void fragment() {
	vec2 g = UV * quadros;
	vec2 q = floor(g), f = abs(fract(g) - 0.5);
	float t = TIME * 1.1;
	float k = floor(t);
	float a = h(q + k), b = h(q + k + 1.0);
	float v = mix(a, b, smoothstep(0.6, 1.0, fract(t)));
	vec3 c = 0.5 + 0.5 * cos(6.2832 * (v + vec3(0.0, 0.33, 0.67)));
	float borda = smoothstep(0.49, 0.46, max(f.x, f.y));
	ALBEDO = mix(vec3(0.03), c * 0.4, borda);
	EMISSION = c * borda * (0.5 + 0.35 * smoothstep(0.5, 0.0, length(f)));
	ROUGHNESS = 0.18;
}
