shader_type spatial;
#include "lib.gdshaderinc"
varying vec3 wp;
void vertex(){ wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment(){
	vec2 p = wp.xz * 0.017; vec2 f = vec2(texture(g_noise, p * 0.5 + TIME * 0.0016).r, texture(g_noise, p * 0.5 + 0.5 - TIME * 0.0013).r) - 0.5; vec4 a = texture(g_noise, p + f * 0.7 + TIME * 0.002), b = texture(g_noise, p * 3.1 - f * 0.9);
	float crust = smoothstep(0.34, 0.62, a.r * 0.65 + b.b * 0.45); float heat = (1.0 - crust) * (0.8 + 0.4 * b.r); float pu = 0.85 + 0.25 * exp(-fract(g_beat + a.b) * 3.0);
	ALBEDO = mix(vec3(0.03, 0.02, 0.02), vec3(0.10, 0.07, 0.065), b.r) * crust; ROUGHNESS = 0.7; NORMAL_MAP = normalize(vec3((a.r - 0.5) * 1.5, (b.r - 0.5) * 1.5, 1.0)) * 0.5 + 0.5;
	EMISSION = (vec3(3.2, 0.62, 0.06) * pow(heat, 1.5) + vec3(5.0, 2.6, 0.7) * pow(heat, 6.0)) * 2.4 * pu;
}
