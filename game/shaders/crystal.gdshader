shader_type spatial;
render_mode cull_disabled;
#include "lib.gdshaderinc"
uniform vec3 ca : source_color = vec3(0.1, 0.5, 0.5); uniform vec3 cb : source_color = vec3(0.8, 0.6, 1.0); uniform float glow_k = 1.0; uniform float clear = 0.5; uniform float day_k = 0.35;
uniform sampler2D scr : hint_screen_texture, filter_linear_mipmap;
varying vec3 wp; varying float rv;
void vertex(){ wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; vec3 o = MODEL_MATRIX[3].xyz; rv = fract(sin(dot(o.xz, vec2(12.98, 78.23))) * 43758.5); }
void fragment(){
	vec3 V = normalize(CAMERA_POSITION_WORLD - wp); vec3 N = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz); float f = pow(1.0 - abs(dot(N, V)), 2.5);
	vec2 off = NORMAL.xy * 0.05; vec3 bg = vec3(textureLod(scr, SCREEN_UV + off * 1.1, 1.5).r, textureLod(scr, SCREEN_UV + off, 1.5).g, textureLod(scr, SCREEN_UV + off * 0.9, 1.5).b);
	vec3 c = mix(ca, cb, clamp(COLOR.a * 0.6 + f * 0.7 + (rv - .5) * .4, 0.0, 1.0)); float inn = texture(g_noise, wp.xy * 0.31 + N.xz * 0.2 + V.xz * 0.15).g; float beat = exp(-fract(g_beat + rv * 0.5) * 3.2);
	ALBEDO = c * 0.35; METALLIC = 0.0; ROUGHNESS = 0.06 + 0.1 * inn; SPECULAR = 0.9; vec3 sp = irid(dot(N, V) * 1.2 + COLOR.a + rv) * f * 0.35;
	EMISSION = bg * mix(c, vec3(1.0), 0.45) * clear * (1.0 - f) + c * glow_k * (0.10 + 0.9 * COLOR.b) * mix(day_k, 1.0, g_night) * (0.55 + 0.7 * beat) * (0.5 + inn) + sp * mix(1.0, 0.25, g_night) + scan_ring(wp) * 0.5;
}
