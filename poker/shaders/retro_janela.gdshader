// O mesmo pontilhado para a imagem 3D que vem de um SubViewportContainer (a mesa de poker).
shader_type canvas_item;
render_mode unshaded;

#include "retro.gdshaderinc"

void fragment() {
	COLOR = vec4(pontilha(TEXTURE, UV, TEXTURE_PIXEL_SIZE, TIME), 1.0);
}
