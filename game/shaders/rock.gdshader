shader_type spatial;
#include "lib.gdshaderinc"
uniform sampler2DArray ta : source_color, filter_linear_mipmap_anisotropic, repeat_enable; uniform sampler2DArray tn : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float layer = 3.0; uniform vec3 tint_c = vec3(1.0); uniform float sat = 0.4; uniform float scl = 0.16; uniform float irid_k = 0.0; uniform float metal = 0.0; uniform float rough_k = 1.0; uniform vec3 top : source_color = vec3(0.3, 0.4, 0.35); uniform float top_k = 0.5; uniform vec3 glow : source_color = vec3(0.3, 1.0, 0.85); uniform float glow_k = 0.0;
varying vec3 wp; varying vec3 wn; varying float rv;
void vertex(){ wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; wn = normalize(mat3(MODEL_MATRIX) * NORMAL); vec3 o = MODEL_MATRIX[3].xyz; rv = fract(sin(dot(o.xz, vec2(12.98, 78.23))) * 43758.5); }
void fragment(){
	vec3 N = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz), an = pow(abs(N), vec3(5.0)); an /= an.x + an.y + an.z; vec3 p = wp * scl;
	vec4 a = texture(ta, vec3(p.zy * vec2(1, -1), layer)) * an.x + texture(ta, vec3(p.xz, layer)) * an.y + texture(ta, vec3(p.xy * vec2(1, -1), layer)) * an.z;
	vec4 nx = texture(tn, vec3(p.zy * vec2(1, -1), layer)), ny = texture(tn, vec3(p.xz, layer)), nz = texture(tn, vec3(p.xy * vec2(1, -1), layer));
	vec3 bn = vec3(0.0, nx.g - 0.5, nx.a - 0.5) * an.x + vec3(ny.a - 0.5, 0.0, ny.g - 0.5) * an.y + vec3(nz.a - 0.5, nz.g - 0.5, 0.0) * an.z; vec3 W = normalize(N + bn * 1.7);
	float l = dot(a.rgb, vec3(0.3, 0.6, 0.1)); vec3 c = mix(vec3(l), a.rgb, sat) * tint_c * (0.78 + 0.44 * rv) * (0.6 + 0.7 * texture(g_noise, wp.xz * 0.02 + wp.y * 0.013).r);
	float r = (nx.r * an.x + ny.r * an.y + nz.r * an.z) * rough_k; vec3 V = normalize(CAMERA_POSITION_WORLD - wp);
	float tk = smoothstep(0.55, 0.85, W.y + (a.a - 0.5) * 0.5) * top_k; c = mix(c, top * (0.5 + 0.8 * a.a), tk); r = mix(r, 0.9, tk);
	if (irid_k > 0.0){ c = mix(c, irid(dot(W, V) * 0.9 + COLOR.a * 1.4 + wp.y * 0.045 + rv) * (0.45 + 0.5 * a.a), irid_k); }
	ALBEDO = c * mix(0.4, 1.0, COLOR.r); ROUGHNESS = clamp(mix(r, 0.12, g_wet * 0.6 * smoothstep(0.2, 0.8, W.y)), 0.07, 1.0); METALLIC = metal; SPECULAR = 0.4; NORMAL = normalize((VIEW_MATRIX * vec4(W, 0.0)).xyz); AO = COLOR.r * (nx.b * an.x + ny.b * an.y + nz.b * an.z); AO_LIGHT_AFFECT = 0.3;
	EMISSION = glow * glow_k * COLOR.b * (0.3 + g_night) * (0.6 + 0.8 * exp(-fract(g_beat) * 3.0)) + scan_ring(wp) * 0.6;
}
