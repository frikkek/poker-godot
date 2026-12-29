// Prédios do fundo da praça: de noite, janelas acesas; de dia, silhueta azulada na neblina.
shader_type spatial;
render_mode unshaded, shadows_disabled, fog_disabled, ambient_light_disabled;
#include "res://shaders/ceu.gdshaderinc"
uniform sampler2D tex : source_color, filter_linear_mipmap_anisotropic;
void fragment() {
	vec4 t = texture(tex, UV);
	float jan = smoothstep(0.25, 0.6, max(t.r, max(t.g, t.b)));
	vec3 dia = mix(vec3(0.10, 0.13, 0.24), mix(ceu_meio, ceu_baixo, UV.y), 0.3 + 0.3 * UV.y) * (1.0 - 0.12 * jan) + t.rgb * 0.08;
	ALBEDO = mix(dia, t.rgb, smoothstep(0.15, 0.7, ceu_noite));
	ALPHA_SCISSOR_THRESHOLD = 0.5;
	ALPHA = t.a;
}
