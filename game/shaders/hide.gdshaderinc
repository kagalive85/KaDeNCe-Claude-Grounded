#include "lib.gdshaderinc"
uniform vec3 ca : source_color = vec3(0.35, 0.25, 0.3); uniform vec3 cb : source_color = vec3(0.7, 0.5, 0.4); uniform vec3 belly : source_color = vec3(0.8, 0.7, 0.6); uniform float rough = 0.55; uniform float scl = 1.6; uniform float bump = 0.6; uniform float irid_k = 0.15; uniform float sss = 0.4; uniform float spots = 0.5; uniform float veil = 0.0; uniform vec3 glow : source_color = vec3(1.0, 0.7, 0.3); uniform float glow_k = 0.0; uniform float metal = 0.0; uniform float sway = 0.0;
instance uniform float hurt = 0.0; instance uniform float dissolve = 0.0; instance uniform float excite = 0.0;
varying vec3 op; varying vec3 on;
float tri(vec3 p, vec3 w){ return texture(g_noise, p.zy).a * w.x + texture(g_noise, p.xz).a * w.y + texture(g_noise, p.xy).a * w.z; }
void vertex(){ op = VERTEX; on = NORMAL; if (sway > 0.0) VERTEX += vec3(sin(TIME * 1.3 + op.y * 1.4 + op.z), 0.0, cos(TIME * 1.1 + op.y * 1.2)) * sway * (1.0 - COLOR.a * 0.3); }
void fragment(){
	vec3 w = pow(abs(on), vec3(4.0)); w /= w.x + w.y + w.z + 1e-4; vec3 p = op * scl * 0.12; float n = tri(p, w), n2 = tri(p * 3.7 + 0.3, w), n3 = tri(p * 13.0 + 0.7, w); float e = 0.006;
	vec3 g = vec3(tri(p + vec3(e, 0, 0), w), tri(p + vec3(0, e, 0), w), tri(p + vec3(0, 0, e), w)) - n; vec3 q = p * 13.0 + 0.7; g += (vec3(tri(q + vec3(e * 4.0, 0, 0), w), tri(q + vec3(0, e * 4.0, 0), w), tri(q + vec3(0, 0, e * 4.0), w)) - n3) * 0.45; vec3 vg = (VIEW_MATRIX * MODEL_MATRIX * vec4(g, 0.0)).xyz;
	NORMAL = normalize((FRONT_FACING ? NORMAL : -NORMAL) - vg * bump * 1.7);
	float f = pow(1.0 - max(dot(NORMAL, VIEW), 0.0), 2.5); vec3 c = mix(ca, cb, clamp(COLOR.a * 0.8 + (n - 0.4) * 0.9, 0.0, 1.0)); c = mix(c, belly, smoothstep(0.1, -0.8, on.y) * 0.7); c = mix(c, c * 0.45, spots * 0.8 * smoothstep(0.55, 0.72, n * 0.8 + n2 * 0.25)); c *= mix(0.62, 1.12, smoothstep(0.32, 0.62, n3)); c = mix(vec3(dot(c, vec3(0.3, 0.6, 0.1))), c, 0.88) * 0.78; c = mix(c, irid(f * 1.4 + n * 0.6), irid_k * (0.3 + f));
	ALBEDO = mix(c, vec3(1.0, 0.25, 0.15), hurt * 0.7) * mix(0.75, 1.15, n2); ROUGHNESS = clamp(rough * (0.65 + n * 0.5 + n3 * 0.3), 0.05, 1.0) * (1.0 - g_wet * 0.5); METALLIC = metal; AO = COLOR.r; AO_LIGHT_AFFECT = 0.4; SSS_STRENGTH = sss * 0.6; BACKLIGHT = c * sss * 0.6;
	float bt = exp(-g_beat * 3.0); EMISSION = glow * glow_k * COLOR.b * (0.45 + 0.4 * bt + excite) * mix(0.45, 1.0, g_night) + vec3(1.0, 0.2, 0.05) * hurt * 0.8 + c * f * 0.04 + scan_ring((INV_VIEW_MATRIX * vec4(VERTEX, 1.0)).xyz) * 0.5;
#ifdef VEIL
	ALPHA = clamp(veil + f * 0.4 + n * 0.2, 0.0, 1.0);
#endif
	if (dissolve > 0.0){ float d = n * 0.7 + n2 * 0.4; if (d < dissolve * 1.15) discard; EMISSION += glow * 6.0 * smoothstep(0.10, 0.0, d - dissolve * 1.15); }
}
