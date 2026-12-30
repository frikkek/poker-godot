shader_type spatial;
render_mode blend_mix, cull_disabled, shadows_disabled;
// Água da fonte da praça. queda = false: os espelhos d'água (ondas em anel onde a água cai); true: a cortina entre os pratos.
uniform bool queda = false;
uniform vec3 funda : source_color = vec3(0.05, 0.3, 0.42);
uniform vec3 clara : source_color = vec3(0.45, 0.85, 0.95);
varying vec3 p;

void vertex() { p = VERTEX; }

float h(vec2 v) { return fract(sin(dot(v, vec2(12.99, 78.23))) * 43758.5); }
float n(vec2 v) {
	vec2 i = floor(v), f = smoothstep(0.0, 1.0, fract(v));
	return mix(mix(h(i), h(i + vec2(1, 0)), f.x), mix(h(i + vec2(0, 1)), h(i + vec2(1, 1)), f.x), f.y);
}

void fragment() {
	if (queda) {
		float a = UV.x * 90.0;
		float fio = n(vec2(a, 1.0)) * 0.55 + n(vec2(a * 0.45, UV.y * 5.0 - TIME * 5.5)) * 0.6;   // fios que escorrem
		float fim = smoothstep(0.35, 0.5, UV.y);
		ALBEDO = mix(clara, vec3(1.0), smoothstep(0.6, 0.95, fio));
		ALPHA = smoothstep(0.42, 0.85, fio + fim * 0.08) * 0.62;
		EMISSION = ALBEDO * 0.12;
		ROUGHNESS = 0.15;
	} else {
		float r = length(p.xz);
		float cai = p.y < 0.6 ? 1.0 : (p.y < 1.5 ? 0.56 : 0.1);   // onde a cortina de cima bate
		float d = abs(r - cai);
		float perto = exp(-d * 5.0);
		float onda = sin(d * 42.0 - TIME * 7.0) * perto + (n(p.xz * 9.0 + TIME * 0.7) + n(p.xz * 13.0 - TIME * 0.9) - 1.0) * 0.8;
		float espuma = smoothstep(0.62, 0.95, n(p.xz * 26.0 + vec2(TIME * 1.7, -TIME)) * 0.6 + exp(-d * 16.0) * 0.6);
		ALBEDO = mix(mix(funda, clara, clamp(0.35 + onda * 0.35, 0.0, 1.0)), vec3(1.0), espuma * 0.85);
		EMISSION = ALBEDO * 0.16;
		ROUGHNESS = 0.08;
		SPECULAR = 0.7;
		ALPHA = 0.93;
	}
}
