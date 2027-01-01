shader_type spatial;
render_mode diffuse_toon, specular_toon;
uniform bool curto = false;
uniform vec3 pele : source_color = vec3(0.45, 0.46, 0.54);
uniform vec3 renda : source_color = vec3(0.105, 0.052, 0.135);
uniform vec3 fita : source_color = vec3(0.47, 0.055, 0.145);

void fragment() {
    // O alfaiate dá cinco voltas de UV e usa quadrados de 6 cm.
    float altura = (1.0 - UV.y) * (0.06 / 1.13);
    float inicio = curto ? 0.166 : 0.096;
    float t = (altura - inicio) / (0.25 - inicio);
    float lado = 1.0 - clamp(dot(NORMAL, VIEW), 0.0, 1.0);
    vec2 uv = vec2(UV.x, t * (curto ? 2.0 : 3.0));
    uv.x += 0.5 * mod(floor(uv.y), 2.0);
    vec2 p = fract(uv) - 0.5;
    float raio = length(p);
    float aa = clamp(length(fwidth(uv)), 0.012, 0.28);
    float petala = 0.266 + 0.103 * cos(5.0 * atan(p.y, p.x + 0.00001));
    float flor = 1.0 - smoothstep(0.045, 0.045 + aa, abs(raio - petala));
    float miolo = 1.0 - smoothstep(0.085, 0.085 + aa, raio);
    float rede = 1.0 - smoothstep(0.02, 0.02 + aa, abs(abs(p.x) - abs(p.y)));
    float borda = min(t, 1.0-t);
    float renda_borda = 1.0 - smoothstep(0.103, 0.121, borda + 0.028*cos(UV.x*6.283185));
    float vivo = 1.0 - smoothstep(0.013, 0.029, abs(borda-0.062));
    vec3 tule = mix(pele, renda, 0.52 + lado * 0.38);
    vec3 desenho = mix(tule, renda, max(max(flor, miolo), rede * 0.58));
    ALBEDO = mix(mix(desenho, renda, renda_borda), fita, vivo);
    ROUGHNESS = mix(0.86, 0.46, renda_borda);
    SPECULAR = 0.21;
}
