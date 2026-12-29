shader_type spatial;
// Fios do bigode: finos, presos na raiz; a ponta fica para trás quando a cabeça mexe (UV.y = 0 na raiz, 1 na ponta).
render_mode unshaded, cull_disabled, shadows_disabled;
uniform vec3 cor : source_color = vec3(0.1);
uniform vec3 dobra = vec3(0.0);
void vertex() {
	float q = UV.y * UV.y;
	VERTEX += dobra * q;
	VERTEX.y += sin(TIME * 1.7 + UV.x * 6.0) * 0.0012 * q;
}
void fragment() {
	ALBEDO = cor;
}
