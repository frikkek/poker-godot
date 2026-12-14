// Pós-processo retrô (estilo PS1/N64/Dreamcast) aplicado na imagem 3D já em baixa resolução:
// reduz as cores por canal e usa pontilhado (dither Bayer 4x4) para suavizar as faixas.
shader_type canvas_item;

uniform bool dither = true;
uniform float levels = 24.0;      // tons por canal (32 ≈ PS1 com 15 bits)
uniform float darkness = 0.94;    // escurece um pouco, clima de bar

const float BAYER[16] = float[](
	0.0, 8.0, 2.0, 10.0,
	12.0, 4.0, 14.0, 6.0,
	3.0, 11.0, 1.0, 9.0,
	15.0, 7.0, 13.0, 5.0);

void fragment() {
	vec3 c = texture(TEXTURE, UV).rgb * darkness;
	if (dither) {
		// posição do pixel na textura pequena (cada pixel grande = 1 célula do padrão)
		ivec2 p = ivec2(floor(UV / TEXTURE_PIXEL_SIZE)) % 4;
		float t = (BAYER[p.y * 4 + p.x] + 0.5) / 16.0 - 0.5;
		c += t / levels;
	}
	c = floor(c * levels + 0.5) / levels;
	COLOR = vec4(c, 1.0);
}
