shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx, cull_disabled;
#include "lib.gdshaderinc"
uniform sampler2DArray ta : source_color, filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2DArray tn : filter_linear_mipmap_anisotropic, repeat_enable; uniform float speed = 1.4;
varying vec2 q; varying vec3 wp;
void vertex(){ q = UV; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
void fragment(){
	float s = q.y - TIME * speed; float x = q.x - 0.78; float seg = fract(s / 0.35); float gap = smoothstep(0.0, 0.05, seg) * smoothstep(1.0, 0.95, seg);
	float n = texture(g_noise, vec2(q.x, s) * 0.6).a; vec3 c = mix(vec3(0.010), vec3(0.045, 0.043, 0.042) * (0.7 + n * 0.7), gap);
	float ch = fract(s / 2.8 + abs(x) * 0.5); float chev = smoothstep(0.10, 0.08, abs(ch - 0.5)) * smoothstep(0.42, 0.36, abs(x)); c = mix(c, vec3(0.42, 0.20, 0.06), chev * 0.55 * gap);
	float edge = smoothstep(0.62, 0.74, abs(x)); c = mix(c, vec3(0.16, 0.15, 0.14), edge * 0.6);
	NORMAL = normalize(NORMAL + TANGENT * 0.0); ALBEDO = c; ROUGHNESS = mix(0.62, 0.35, edge + g_wet * 0.4); METALLIC = edge * 0.7; AO = mix(0.4, 1.0, gap); EMISSION = scan_ring(wp) * 0.2;
}
