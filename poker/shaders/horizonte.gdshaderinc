// O que se vê de longe em volta do mapa: uma foto de 360 graus tirada de um cenário modelado (tools/blender_horizonte.py), pintada com a hora.
// Custa duas leituras de textura. hz_luz: R sol da manhã, G sol da tarde, B janelas, A distância.
uniform sampler2D hz_cor : source_color, filter_linear_mipmap, repeat_enable;
uniform sampler2D hz_luz : filter_linear_mipmap, repeat_enable;
uniform float hz_nevoa = 1.0;
uniform float hz_sobe = 0.0;     // graus: onde tem muro em volta, o horizonte sobe para aparecer

vec3 horizonte(vec3 c, vec3 d, vec3 nevoa, vec3 geral, vec3 sol_cor, float lado, float noite) {
	float g = degrees(asin(clamp(d.y, -1.0, 1.0))) - hz_sobe;
	vec2 uv = vec2(atan(d.x, d.z) / TAU + 0.5, clamp((27.0 - g) / 30.0, 0.002, 0.998));
	vec2 dx = dFdx(uv), dy = dFdy(uv);
	dx.x -= round(dx.x);   // a emenda da volta não pode virar um risco
	dy.x -= round(dy.x);
	if (g > 27.0) {
		return c;
	}
	vec4 t = textureGrad(hz_cor, uv, dx, dy);
	vec4 l = textureGrad(hz_luz, uv, dx, dy);
	vec3 p = t.rgb * (geral + sol_cor * mix(l.r, l.g, lado));
	float h = 1.0 - exp(-l.a * l.a * 1.15 * hz_nevoa);
	h = clamp(h + 0.2 * smoothstep(9.0, 0.0, g) * smoothstep(0.12, 0.4, l.a), 0.0, 0.93);   // a névoa deita no pé das coisas
	p = mix(p, nevoa, h);
	p += t.rgb * smoothstep(0.45, 0.9, l.b) * noite * 1.5 * (1.0 - 0.5 * h);
	return mix(c, p, t.a);
}

// com o sol, a lua e a hora do dia
vec3 horizonte_agora(vec3 c, vec3 d) {
	float s = max(dot(normalize(d.xz), normalize(ceu_sol.xz)), 0.0) * smoothstep(-0.15, 0.1, ceu_sol.y);
	vec3 nevoa = mix(ceu_meio, ceu_baixo, 0.32) * 0.92 + ceu_sol_cor * pow(s, 6.0) * 0.12;   // contra o sol a névoa acende
	vec3 geral = mix(ceu_meio, ceu_alto, 0.4) * 0.45 + ceu_baixo * 0.2 + vec3(0.05, 0.06, 0.12) * ceu_noite;
	vec3 luz = ceu_sol_cor * smoothstep(-0.02, 0.2, ceu_sol.y) * 0.85 + vec3(0.10, 0.13, 0.24) * ceu_noite;
	float x = mix(ceu_sol.x, ceu_lua.x, step(0.5, ceu_noite));
	return horizonte(c, d, nevoa, geral, luz, smoothstep(-0.7, 0.7, x), smoothstep(0.1, 0.55, ceu_noite));
}
