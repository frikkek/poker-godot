shader_type spatial;
render_mode unshaded, cull_front, shadows_disabled;
// Contorno de desenho (casca virada do avesso): traço que afina de perto e não some de longe. "recua" empurra a casca um tico
// para trás: ela só aparece na silhueta e nas dobras fundas, e não fura mais a gola, a costura ou a peça de cima.

uniform vec4 cor : source_color = vec4(0.05, 0.03, 0.04, 1.0);
uniform float grosso = 0.0068;
uniform float recua = 0.009;

void vertex() {
	vec3 v = (MODELVIEW_MATRIX * vec4(VERTEX, 1.0)).xyz;
	vec3 n = normalize(MODELVIEW_NORMAL_MATRIX * NORMAL);
	float esc = length(MODEL_MATRIX[1].xyz);
	float longe = PROJECTION_MATRIX[3][3] > 0.5 ? 1.0 : clamp(-v.z / 2.4, 0.45, 1.9);
	v += n * grosso * esc * longe;
	v.z -= recua * esc;
	POSITION = PROJECTION_MATRIX * vec4(v, 1.0);
}

void fragment() {
	ALBEDO = cor.rgb;
}
