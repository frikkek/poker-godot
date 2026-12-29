shader_type spatial;
render_mode diffuse_toon, specular_disabled;
// Pano fino (meia, tule): de frente aparece a pele por baixo; de lado o fio se junta e a cor do pano fecha.
uniform vec3 pele : source_color = vec3(0.45, 0.46, 0.54);
uniform vec3 pano : source_color = vec3(0.42, 0.04, 0.12);
uniform float denso = 0.38;

void fragment() {
	float lado = pow(1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0), 1.4);
	ALBEDO = mix(pele, pano, clamp(denso + lado * 0.75, 0.0, 1.0));
	ROUGHNESS = 0.8;
}
