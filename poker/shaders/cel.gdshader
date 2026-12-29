shader_type spatial;
render_mode unshaded, blend_mul, depth_draw_never, shadows_disabled, fog_disabled;
// Sombra de desenho animado: um corte só, de borda dura, sempre do mesmo lado alto da tela. Multiplica a cor que já está ali, então a luz
// colorida e a escuridão de cada sala continuam valendo. A sombra puxa para o frio e fica mais viva (cor, não preto); do lado
// claro entra um fio de luz na beirada. Tudo na placa de vídeo: nenhum cálculo por quadro no processador.

uniform vec3 sombra = vec3(0.6, 0.5, 0.68);   // por quanto cada cor é multiplicada na sombra
uniform vec3 fundo = vec3(0.86, 0.82, 0.9);     // e mais um tanto na dobra bem virada para baixo
uniform float luz = 1.2;                         // fio de luz na beirada do lado claro
uniform float corte = 0.3;

void fragment() {
	vec3 cima = normalize((VIEW_MATRIX * vec4(0.0, 1.0, 0.0, 0.0)).xyz);
	vec3 chave = normalize(cima * 0.75 + vec3(-0.75, 0.0, 0.62));
	vec3 n = normalize(NORMAL);
	float d = dot(n, chave);
	float b = max(fwidth(d), 0.012);
	float claro = smoothstep(corte - b, corte + b, d);
	float meio = smoothstep(-0.3 - b, -0.3 + b, d);
	float f = 1.0 - max(dot(n, normalize(VIEW)), 0.0);
	float bf = max(fwidth(f), 0.02);
	float beira = smoothstep(0.66 - bf, 0.66 + bf, f) * smoothstep(0.45, 0.5, d);
	ALBEDO = mix(sombra * mix(fundo, vec3(1.0), meio), vec3(mix(1.04, luz, beira)), claro);
}
