// O céu do jogo, um só para a praça, o quintal, as janelas e os mapas. As cores e a posição do sol e da lua mudam com a hora (scripts/ceu.gd).
global uniform vec3 ceu_alto;
global uniform vec3 ceu_meio;
global uniform vec3 ceu_baixo;
global uniform vec3 ceu_sol_cor;
global uniform vec3 ceu_nuvem0;
global uniform vec3 ceu_nuvem1;
global uniform vec3 ceu_sol;
global uniform vec3 ceu_lua;
global uniform float ceu_noite;
global uniform sampler2D ceu_ruido : repeat_enable, filter_linear_mipmap;

float ceu_h(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

float ceu_estrelas(vec2 g, float t, float tem) {
	vec2 q = floor(g);
	float s = ceu_h(q);
	vec2 o = vec2(ceu_h(q + 3.1), ceu_h(q + 7.7)) * 0.6 + 0.2;
	float d = length(fract(g) - o);
	return (smoothstep(0.1, 0.0, d) + 0.25 * smoothstep(0.3, 0.0, d) * step(0.985, s)) * step(tem, s) * (0.65 + 0.35 * sin(t * (1.0 + s * 2.5) + s * 40.0));
}

vec3 ceu_pinta(vec3 d, vec3 alto, vec3 meio, vec3 baixo, vec3 sol, vec3 sol_cor, vec3 lua, float noite, vec3 nv0, vec3 nv1, float t) {
	float a = atan(d.x, d.z);
	float y = max(d.y, 0.0);
	float s = max(dot(d, sol), 0.0);
	float perto = 1.0 - smoothstep(0.0, 0.45, abs(sol.y));           // sol baixo: o clarão deita no horizonte
	vec3 c = mix(baixo, meio, smoothstep(0.0, 0.26, y + 0.05 * perto * (1.0 - s)));
	c = mix(c, alto, smoothstep(0.12, 0.8, y));
	c += sol_cor * (pow(s, 5.0) * 0.16 + pow(s, 40.0) * 0.35 + pow(s, 400.0) * 0.7);
	c += sol_cor * perto * pow(s, 2.0) * smoothstep(0.35, 0.0, y) * 0.3;
	c = mix(c, mix(sol_cor, vec3(1.0), 0.65) * 1.7, smoothstep(0.99915, 0.9994, s));
	// noite: Via Láctea, dois tamanhos de estrela e, de vez em quando, uma cadente
	float som = noite * smoothstep(0.02, 0.3, d.y);
	if (som > 0.01) {
		float faixa = exp(-pow(dot(d, normalize(vec3(0.55, 0.35, -0.75))) * 3.2, 2.0));
		vec2 vu = vec2(a * 0.5, d.y * 0.9);
		float po = texture(ceu_ruido, vu).b * faixa;
		c += (vec3(0.16, 0.13, 0.30) * po + vec3(0.30, 0.26, 0.36) * po * po * texture(ceu_ruido, vu * 3.0).g) * som * 0.8;
		c += vec3(1.0, 0.96, 0.88) * ceu_estrelas(vec2(a * 38.0, d.y * 46.0), t, 0.9 - 0.08 * faixa) * som;
		c += vec3(0.75, 0.85, 1.0) * ceu_estrelas(vec2(a * 80.0 + 9.0, d.y * 92.0), t, 0.88 - 0.16 * faixa) * som * 0.45;
		float vez = floor(t / 9.0);
		float k = fract(t / 9.0) * 14.0;
		vec2 p0 = vec2(ceu_h(vec2(vez, 1.0)) * 6.28 - 3.14, 0.45 + 0.35 * ceu_h(vec2(vez, 2.0)));
		vec2 r = vec2(a, d.y) - p0 - vec2(0.5, -0.22) * k;
		vec2 dir = normalize(vec2(0.5, -0.22));
		float ao = dot(r, dir);
		c += vec3(1.0) * smoothstep(0.004, 0.0, abs(dot(r, vec2(-dir.y, dir.x)))) * smoothstep(-0.28, 0.0, ao) * step(ao, 0.0) * step(k, 1.2) * som;
	}
	// lua cheia com crateras e a beirada sombreada
	float l = dot(d, lua);
	if (l > 0.9 && noite > 0.01) {
		vec3 lx = normalize(cross(lua, vec3(0.0, 1.0, 0.01)));
		vec3 ly = cross(lx, lua);
		vec2 lp = vec2(dot(d, lx), dot(d, ly)) / 0.062;
		float lr = length(lp);
		c += vec3(0.42, 0.44, 0.62) * (pow(l, 60.0) * 0.28 + pow(l, 700.0) * 0.35) * noite;
		float mancha = smoothstep(0.42, 0.7, texture(ceu_ruido, lp * 0.16 + 0.3).b);
		float cra = 0.0;
		for (int i = 0; i < 5; i++) {
			vec2 e = lp - (vec2(ceu_h(vec2(float(i), 5.0)), ceu_h(vec2(float(i), 9.0))) - 0.5) * 1.2;
			float rr = 0.09 + 0.13 * ceu_h(vec2(float(i), 2.0));
			cra += smoothstep(rr, rr * 0.8, length(e)) * 0.10 - smoothstep(rr * 0.25, 0.0, abs(length(e) - rr)) * 0.06;
		}
		vec3 disco = vec3(1.0, 0.96, 0.85) * (1.02 - 0.2 * mancha - cra - 0.22 * smoothstep(0.2, 1.1, length(lp - vec2(-0.3, 0.3))));
		c = mix(c, disco, smoothstep(1.02, 0.97, lr) * smoothstep(0.0, 0.4, noite));
	}
	// nuvens: duas alturas; cada uma recebe luz do lado do sol (ou da lua) e escurece embaixo
	vec3 chave = normalize(mix(sol, lua, step(0.5, noite)) + vec3(0.0, 0.15, 0.0));
	float ac = smoothstep(0.03, 0.2, d.y);
	if (ac > 0.0) {
		vec2 u = d.xz / (y + 0.22);
		vec2 v = u * 0.17 + vec2(t * 0.0011, t * 0.0004);
		float n = texture(ceu_ruido, v).r * 0.72 + texture(ceu_ruido, v * 3.1 + t * 0.0009).g * 0.28;
		vec2 pl = chave.xz * 0.022;
		float n2 = texture(ceu_ruido, v + pl).r * 0.72 + texture(ceu_ruido, (v + pl) * 3.1 + t * 0.0009).g * 0.28;
		float corpo = smoothstep(0.52, 0.66, n);
		float luz = clamp(0.55 + (n - n2) * 4.0 - (n - 0.6) * 0.7, 0.0, 1.0);
		float volta = pow(max(dot(d, chave), 0.0), 6.0);
		vec3 nc = mix(nv0, nv1, luz);
		nc += mix(sol_cor, vec3(0.5, 0.55, 0.8), step(0.5, noite)) * volta * (1.0 - smoothstep(0.52, 0.8, n)) * 0.55;   // beirada acesa
		float ci = texture(ceu_ruido, u * vec2(0.05, 0.21) + t * 0.0005 + 0.4).b;                                              // fiapos lá no alto
		c = mix(c, mix(nv1, meio, 0.35), smoothstep(0.55, 0.95, ci) * ac * 0.35);
		c = mix(c, nc, corpo * ac * 0.94);
	}
	return c;
}

vec3 ceu_agora(vec3 d, float t) {
	return ceu_pinta(d, ceu_alto, ceu_meio, ceu_baixo, ceu_sol, ceu_sol_cor, ceu_lua, ceu_noite, ceu_nuvem0, ceu_nuvem1, t);
}
