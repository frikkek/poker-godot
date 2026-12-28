// Vista de uma janela sem furar a parede: cada pixel segue o olhar para fora e acha a cerca, as árvores, os morros ou o céu,
// cada um na sua distância. Quando a gente anda, o que está perto passa mais depressa que o que está longe.
shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, ambient_light_disabled;
uniform vec2 meio = vec2(0.52, 0.5);     // metade da abertura (m)
uniform float fundo = 0.16;              // grossura da parede
uniform float alto = 1.42;               // altura do meio da janela até o chão lá fora
uniform float casa_acesa = 0.0;          // 1 = vista de fora para dentro de um cômodo com a luz acesa
uniform float semente = 0.0;
varying vec3 olho;
varying vec3 aqui;

float h1(float n) { return fract(sin(n * 127.1 + semente) * 43758.5453); }
float h2(vec2 p) { return fract(sin(dot(p, vec2(127.1, 311.7))) * 43758.5453); }

void vertex() {
	aqui = VERTEX;
	olho = (inverse(MODEL_MATRIX) * vec4(CAMERA_POSITION_WORLD, 1.0)).xyz;
}

float pinheiro(vec2 p, float larg, float alt) {   // p com a origem no pé da árvore
	float y = p.y / alt;
	float andar = fract(y * 4.0);
	float w = larg * (1.05 - y) * mix(1.0, 0.62, andar);
	return smoothstep(0.03, -0.03, abs(p.x) - w) * step(0.0, y) * step(y, 1.0);
}

void fragment() {
	vec3 d = normalize(aqui - olho);
	float z = max(-d.z, 0.02);
	vec3 c;
	// primeiro o vão da parede
	vec2 saida = aqui.xy + d.xy / z * fundo;
	if (abs(saida.x) > meio.x || abs(saida.y) > meio.y) {
		vec2 q = (meio - aqui.xy * sign(d.xy)) / max(abs(d.xy), vec2(0.0001));
		bool lado = q.x < q.y;
		float ate = min(q.x, q.y) * z / fundo;
		c = vec3(0.80, 0.75, 0.66) * (lado ? 0.62 : (d.y > 0.0 ? 0.42 : 0.85));
		c *= mix(1.0, 0.5, ate);
	} else if (casa_acesa > 0.5) {
		vec2 p = aqui.xy + d.xy / z * 1.6;
		c = mix(vec3(0.95, 0.66, 0.34), vec3(0.72, 0.42, 0.2), smoothstep(-0.8, 0.9, abs(p.x)));
		c *= 0.8 + 0.3 * smoothstep(1.4, 0.0, length(p - vec2(0.2, 0.75)));
		float quadro = step(max(abs(p.x + 0.35) - 0.26, abs(p.y - 0.18) - 0.2), 0.0);
		c = mix(c, vec3(0.3, 0.16, 0.1), quadro);
		c = mix(c, vec3(0.42, 0.22, 0.1), step(p.y, -0.55));
	} else {
		// céu da noite, como o da praça
		float a = atan(d.x, z);
		c = mix(vec3(0.36, 0.22, 0.38), vec3(0.10, 0.10, 0.29), smoothstep(-0.05, 0.3, d.y));
		c = mix(c, vec3(0.03, 0.035, 0.13), smoothstep(0.2, 0.8, d.y));
		vec2 g = vec2(a * 34.0, d.y * 40.0);
		vec2 q = floor(g);
		float s = h2(q + semente);
		c += smoothstep(0.13, 0.02, length(fract(g) - vec2(h2(q + 3.1), h2(q + 7.7)) * 0.6 - 0.2)) * step(0.86, s) * smoothstep(0.02, 0.2, d.y) * (0.55 + 0.35 * sin(TIME * (1.0 + s) + s * 40.0));
		vec3 lua = normalize(vec3(0.34, 0.27, -1.0));
		float l = dot(d, lua);
		c += vec3(0.4, 0.38, 0.5) * pow(max(l, 0.0), 90.0) * 0.45;
		c = mix(c, vec3(1.0, 0.95, 0.82), smoothstep(0.9980, 0.9985, l));
		// morros, com casinhas acesas
		float m = 0.075 + 0.045 * sin(a * 3.1 + 1.0 + semente) + 0.02 * sin(a * 8.0);
		c = mix(c, vec3(0.13, 0.12, 0.25), smoothstep(0.004, -0.004, d.y - m));
		float m2 = 0.015 + 0.03 * sin(a * 4.3 + 2.0 + semente);
		c = mix(c, vec3(0.08, 0.10, 0.18), smoothstep(0.004, -0.004, d.y - m2));
		vec2 cs = vec2(a * 26.0, (d.y - m2 + 0.05) * 46.0);
		c += vec3(1.0, 0.68, 0.3) * step(0.72, h2(floor(cs) + 11.0)) * smoothstep(0.17, 0.09, max(abs(fract(cs.x) - 0.5), abs(fract(cs.y) - 0.5))) * step(0.0, cs.y) * step(cs.y, 2.0);
		// gramado
		if (d.y < 0.0) {
			float t = (alto + aqui.y) / -d.y;
			vec2 ch = vec2(aqui.x + d.x * t, z * t);
			vec3 gr = mix(vec3(0.075, 0.17, 0.10), vec3(0.09, 0.12, 0.17), smoothstep(3.0, 26.0, ch.y));
			gr *= 0.85 + 0.3 * h2(floor(ch * 9.0)) * smoothstep(9.0, 2.0, ch.y);
			gr += vec3(0.30, 0.19, 0.09) * exp(-dot(ch - vec2(0.0, 1.0), ch - vec2(0.0, 1.0)) * 0.32);   // a luz da casa cai no gramado
			c = mix(c, gr, smoothstep(-0.0, -0.012, d.y - min(m2, 0.0)));
		}
		// árvores em duas distâncias
		for (int k = 0; k < 2; k++) {
			float dist = k == 0 ? 15.0 : 8.0;
			float passo = k == 0 ? 2.1 : 3.4;
			vec2 p = aqui.xy + d.xy / z * dist;
			p.y += alto;
			float n = floor(p.x / passo);
			float r = h1(n + float(k) * 31.0);
			vec2 e = vec2(p.x - (n + 0.5 + (r - 0.5) * 0.4) * passo, p.y);
			e.x += sin(TIME * 0.7 + r * 9.0) * 0.012 * e.y;
			float tem = step(0.3, r);
			float copa = pinheiro(e - vec2(0.0, 0.35), 0.62 + r * 0.25, 2.3 + r * 1.3) * tem;
			float tronco = step(abs(e.x), 0.07) * step(0.0, e.y) * step(e.y, 0.5) * tem;
			vec3 v = k == 0 ? vec3(0.07, 0.12, 0.17) : vec3(0.05, 0.13, 0.10);
			c = mix(c, vec3(0.10, 0.07, 0.07), tronco);
			c = mix(c, v * (0.75 + 0.6 * smoothstep(-0.4, 0.5, e.x)), copa);
		}
		// cerca branca de ripas
		vec2 f = aqui.xy + d.xy / z * 4.2;
		f.y += alto;
		float rx = fract(f.x / 0.21) - 0.5;
		float ripa = step(abs(rx), 0.31) * step(f.y, 0.74 - abs(rx) * 0.2) * step(0.0, f.y);
		float trave = step(abs(f.y - 0.52), 0.03) + step(abs(f.y - 0.22), 0.03);
		vec3 br = vec3(0.50, 0.48, 0.55) * (0.72 + 0.28 * smoothstep(0.0, 0.7, f.y));
		c = mix(c, br * 0.72, clamp(trave, 0.0, 1.0));
		c = mix(c, br, ripa);
	}
	// vidro: um reflexo leve em diagonal
	float refl = smoothstep(0.10, 0.0, abs(fract((aqui.x + aqui.y * 0.6) * 0.55 + olho.x * 0.12) - 0.5)) * 0.05;
	ALBEDO = c + refl;
}
