// Fio de fumaça do cigarro: sobe reto da brasa, se abre em duas linhas com um véu no meio, enrola e se desmancha lá em cima.
// Uma tira só, virada para a câmera; o vento de quem anda puxa a ponta.
shader_type spatial;
render_mode unshaded, cull_disabled, shadows_disabled, ambient_light_disabled, depth_draw_never, world_vertex_coords;
global uniform sampler2D ceu_ruido : repeat_enable, filter_linear_mipmap;
const float LARG = 0.26;
const float ALTO = 0.62;
instance uniform float semente = 0.0;
instance uniform vec3 puxa = vec3(0.0);
varying float h;
varying float x;

void vertex() {
	h = 1.0 - UV.y;
	x = (UV.x - 0.5) * LARG;
	vec3 o = MODEL_MATRIX[3].xyz;
	vec3 dir = CAMERA_POSITION_WORLD - o;
	vec3 lado = normalize(cross(vec3(0.0, 1.0, 0.0), dir + vec3(0.0001, 0.0, 0.0)));
	VERTEX = o + lado * x + vec3(0.0, h * ALTO, 0.0) + puxa * pow(h, 1.4);
}

float fio(float c, float g) { return exp(-pow((x - c) / g, 2.0)); }

void fragment() {
	float t = TIME + semente * 17.0;
	float solto = smoothstep(0.16, 0.95, h);                       // embaixo é reto; em cima dança
	float n = texture(ceu_ruido, vec2(semente, h * 0.16 - t * 0.03)).r - 0.5;
	float onda = sin(h * 8.5 - t * 1.7 + 1.4 * sin(h * 3.7 - t * 0.8 + semente * 6.0)) + n * 1.6;
	float abre = 0.004 * smoothstep(0.05, 0.3, h) + 0.034 * solto * (0.6 + 0.4 * sin(h * 6.0 - t * 1.1 + semente * 3.0));
	float meio = onda * 0.042 * solto;
	float a = meio + abre * sin(h * 11.0 - t * 1.3), b = meio - abre * cos(h * 9.0 - t * 1.05);
	float g = mix(0.0022, 0.010, solto);
	float f = max(fio(a, g), 0.85 * fio(b, g * 1.15));
	float veu = smoothstep(min(a, b) - g, min(a, b) + g, x) * smoothstep(max(a, b) + g, max(a, b) - g, x);
	float v = f * mix(0.85, 0.5, solto) + veu * 0.24 * mix(1.0, 0.7, solto);
	v *= 0.72 + 0.56 * texture(ceu_ruido, vec2(x * 2.2 + semente, h * 1.1 - t * 0.16)).g;
	v *= smoothstep(0.0, 0.025, h) * pow(1.0 - h, 0.85) * smoothstep(0.5, 0.36, abs(x / LARG));
	ALBEDO = mix(vec3(0.74, 0.79, 0.9), vec3(0.9, 0.9, 0.92), solto);   // azulada perto da brasa
	ALPHA = clamp(v, 0.0, 0.85);
}
