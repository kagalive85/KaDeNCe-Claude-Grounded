shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx, depth_draw_opaque;
#include "lib.gdshaderinc"
#include "machine_anim.gdshaderinc"
uniform vec3 tint : source_color = vec3(0.55, 0.75, 0.78); uniform float alpha = 0.16; uniform float glow_k = 0.0; uniform vec3 glow : source_color = vec3(0.3, 1.0, 0.9); uniform float liquid = 0.0; uniform float plain = 0.0;
varying vec3 op;
void vertex(){ op = VERTEX; if (plain < 0.5) motion(VERTEX, NORMAL, UV, UV2); if (liquid > 0.5) VERTEX += NORMAL * 0.06 * sin(op.y * 3.0 + TIME * 2.0 + op.x * 2.0) * (0.4 + st.y); }
void fragment(){
	float f = pow(1.0 - abs(dot(NORMAL, VIEW)), 3.0); float n = texture(g_noise, op.xy * 0.2 + op.z * 0.1 + TIME * 0.01 * liquid).r;
	if (liquid > 0.5){ float v = texture(g_noise, op.xy * 0.15 + vec2(TIME * 0.02, -TIME * 0.05 * (0.3 + st.y))).r; ALBEDO = tint * (0.4 + v); ALPHA = alpha; EMISSION = glow * glow_k * (0.25 + st.y) * smoothstep(0.35, 0.8, v + f * 0.4) * (0.7 + 0.6 * exp(-fract(st.x) * 3.0)); ROUGHNESS = 0.08; }
	else { ALBEDO = tint * 0.25; ALPHA = clamp(alpha + f * 0.55 + smoothstep(0.6, 0.8, n) * 0.08, 0.0, 0.9); ROUGHNESS = 0.05 + 0.25 * smoothstep(0.5, 0.75, n); METALLIC = 0.0; SPECULAR = 0.8; EMISSION = irid(f * 1.5 + n * 0.4) * f * 0.03; }
}
