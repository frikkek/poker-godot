// Fio de água caindo da torneira: afina no meio, treme e tem riscos claros descendo.
shader_type spatial;
render_mode cull_back, specular_schlick_ggx, shadows_disabled;
uniform vec4 cor : source_color = vec4(0.62, 0.86, 1.0, 0.62);
uniform float ritmo = 1.0;

void vertex() {
	float v = UV.y * 2.0;
	float t = TIME * ritmo;
	float g = 1.0 - 0.38 * sin(clamp(v, 0.0, 1.0) * 2.6) + 0.10 * sin(v * 17.0 - t * 34.0) + smoothstep(0.86, 1.0, v) * 0.5;
	VERTEX.xz *= g;
	VERTEX.x += sin(v * 6.0 - t * 19.0) * 0.0012 * v;
}

void fragment() {
	float v = UV.y * 2.0;
	float r = sin(UV.x * 18.85 + sin(v * 9.0 - TIME * 21.0) * 1.3) * 0.5 + 0.5;
	float borda = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 2.0);
	float claro = clamp(step(0.82, r) * 0.7 + borda, 0.0, 1.0);
	ALBEDO = mix(cor.rgb, vec3(1.0), claro);
	EMISSION = ALBEDO * 0.12;
	ALPHA = mix(cor.a, 0.95, claro);
	ROUGHNESS = 0.08;
	SPECULAR = 0.7;
}
