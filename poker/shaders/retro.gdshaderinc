// Acabamento da imagem 3D: um filtro (cinema, TV antiga, quadrinho, noir) e o pontilhado por cima, tudo numa passada só.
uniform float tons = 20.0;     // tons por canal: menos = mais pontilhado; 0 = sem pontilhado
uniform float forca = 1.0;
uniform int filtro = 0;        // 0 nenhum, 1 cinema, 2 TV antiga, 3 quadrinho, 4 noir

float bayer2(vec2 a) { a = floor(a); return fract(a.x / 2.0 + a.y * a.y * 0.75); }
float bayer4(vec2 a) { return bayer2(0.5 * a) * 0.25 + bayer2(a); }
float bayer8(vec2 a) { return bayer4(0.5 * a) * 0.25 + bayer2(a); }

float claro(vec3 c) { return dot(c, vec3(0.299, 0.587, 0.114)); }

vec3 filtra(sampler2D img, vec2 uv, vec2 passo, float t) {
	vec2 m = uv - 0.5;
	vec3 c = texture(img, uv).rgb;
	if (filtro == 0) {
		return c;
	}
	float borda = dot(m, m);
	if (filtro == 1) {         // cinema: sombra fria, luz quente, canto escuro e um fio de cor separada só na beirada
		vec2 d = m * borda * 0.006;
		c = vec3(texture(img, uv + d).r, c.g, texture(img, uv - d).b);
		float l = claro(c);
		c = mix(vec3(l), c, 1.1);
		c = mix(c, c * c * (3.0 - 2.0 * c), 0.28);
		c *= mix(vec3(0.94, 0.99, 1.08), vec3(1.05, 1.01, 0.94), smoothstep(0.1, 0.7, l));
		return clamp(c * (1.0 - smoothstep(0.18, 0.62, borda) * 0.45), 0.0, 1.0);
	}
	if (filtro == 2) {         // TV antiga: linhas, trio de cores do tubo, cor escorrendo para o lado e uma faixa que sobe
		float lin = 1.0 / 360.0;
		vec3 v = texture(img, uv + vec2(0.0022, 0.0)).rgb;
		vec3 w = texture(img, uv - vec2(0.0022, 0.0)).rgb;
		c = vec3(mix(c.r, v.r, 0.6), c.g, mix(c.b, w.b, 0.6)) + (v + w) * 0.05;
		c *= 0.84 + 0.2 * sin(uv.y / lin * 6.28318);
		float k = mod(floor(uv.x / passo.x / max(1.0, floor(1.0 / passo.y / 1080.0))), 3.0);
		c *= mix(vec3(1.0), vec3(k == 0.0 ? 1.25 : 0.9, k == 1.0 ? 1.25 : 0.9, k == 2.0 ? 1.25 : 0.9), 0.45);
		c *= 1.0 + 0.05 * smoothstep(0.12, 0.0, abs(fract(uv.y + t * 0.07) - 0.5));
		return clamp(c * 1.08 * (1.0 - smoothstep(0.15, 0.55, borda) * 0.6), 0.0, 1.0);
	}
	if (filtro == 3) {         // quadrinho: cores chapadas e bolinhas de impressão só na sombra
		float l = claro(c);
		float cel = 1.0 / passo.y / 200.0;
		vec2 g = mat2(vec2(0.7071, 0.7071), vec2(-0.7071, 0.7071)) * (uv / passo) / cel;
		float ponto = length(fract(g) - 0.5);
		float cheio = (1.0 - smoothstep(0.04, 0.42, l)) * 0.62;
		c = mix(vec3(l), c, 1.25);
		c = mix(c, floor(c * 7.0 + 0.5) / 7.0, 0.45);
		c *= 1.0 - 0.42 * smoothstep(cheio + 0.09, cheio - 0.09, ponto) * step(0.05, cheio);
		return clamp(c * 1.06, 0.0, 1.0);
	}
	// noir: preto e branco de contraste, com o vermelho sobrando
	float l = claro(c);
	float verm = smoothstep(0.12, 0.35, c.r - max(c.g, c.b));
	float s = l * l * (3.0 - 2.0 * l);
	vec3 p = vec3(mix(l, s, 0.8)) * vec3(1.02, 1.0, 0.97);
	float grao = fract(sin(dot(floor(uv / passo / 2.0) + floor(t * 18.0), vec2(12.9898, 78.233))) * 43758.5) - 0.5;
	p = mix(p, vec3(c.r * 0.95, c.g * 0.35, c.b * 0.35), verm * 0.85) + grao * 0.045;
	return clamp(p * (1.0 - smoothstep(0.14, 0.6, borda) * 0.6), 0.0, 1.0);
}

vec3 pontilha(sampler2D img, vec2 uv, vec2 passo, float t) {
	vec3 fina = filtra(img, uv, passo, t);
	if (tons < 1.0) {
		return fina;
	}
	vec2 px = 1.0 / passo;
	float cel = max(1.0, floor(px.y / 540.0));
	vec2 q = floor(uv * px / cel);
	vec3 c = fina;
	if (forca > 0.0) {   // só um pouco de pixel grande: textos e cartas continuam lidos
		c = mix(fina, filtra(img, (q + 0.5) * cel * passo, passo, t), forca * 0.35);
	}
	vec3 g = sqrt(max(c, vec3(0.0)));            // mais tons no escuro, onde a faixa aparece
	vec3 d = floor(g * tons + bayer8(q)) / tons;
	return d * d;
}
