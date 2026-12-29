// Halo de lâmpada: brilho redondo no ar, sempre virado para a câmera. Some de mansinho onde encosta nas coisas e de muito perto. Só placa de vídeo.
shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never, shadows_disabled, fog_disabled;
uniform vec3 cor : source_color = vec3(1.0, 0.8, 0.5);
uniform float forca = 0.4;
uniform sampler2D fundo : hint_depth_texture, filter_nearest;

void vertex() {
	vec3 esc = vec3(length(MODEL_MATRIX[0].xyz), length(MODEL_MATRIX[1].xyz), length(MODEL_MATRIX[2].xyz));
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0] * esc.x, INV_VIEW_MATRIX[1] * esc.y, INV_VIEW_MATRIX[2] * esc.z, MODEL_MATRIX[3]);
}

void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float b = max(1.0 - r, 0.0);
	vec4 q = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, texture(fundo, SCREEN_UV).r, 1.0);
	float atras = VERTEX.z - q.z / q.w;
	ALBEDO = cor;
	ALPHA = forca * (b * b * b + 0.6 * pow(b, 12.0)) * smoothstep(-0.25, 0.25, atras) * smoothstep(0.4, 1.6, -VERTEX.z);
}
