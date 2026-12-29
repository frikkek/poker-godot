// Pontilhado (dithering) por cima da imagem 3D e por baixo dos menus: menos tons por canal e um padrão Bayer 8x8 entre um tom e outro.
// A célula acompanha a altura da tela, para o ponto ter o mesmo tamanho em 1080p e em 4K.
shader_type canvas_item;
render_mode unshaded;

uniform sampler2D tela : hint_screen_texture, repeat_disable, filter_nearest;

#include "retro.gdshaderinc"

void fragment() {
	COLOR = vec4(pontilha(tela, SCREEN_UV, SCREEN_PIXEL_SIZE, TIME), 1.0);
}
