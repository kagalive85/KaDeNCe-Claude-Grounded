shader_type spatial;
render_mode cull_disabled, diffuse_burley;
#include "lib.gdshaderinc"
uniform vec3 ca : source_color = vec3(0.2, 0.4, 0.35); uniform vec3 cb : source_color = vec3(0.6, 0.5, 0.3); uniform vec3 glow : source_color = vec3(1.0, 0.7, 0.3);
uniform float glow_k = 0.0; uniform float glow_day = 0.15; uniform float rough = 0.7; uniform float sway = 1.0; uniform float sss = 0.5; uniform float irid_k = 0.0; uniform float metal = 0.0; uniform float grain = 0.3; uniform float fade = 0.0; uniform float listen = 0.0;
uniform float textured = 0.0; uniform sampler2D alb : source_color, filter_linear_mipmap_anisotropic; uniform sampler2D nrm : hint_normal; uniform float sat = 1.0; uniform float cut = 0.0;
varying vec3 wp; varying float rv; varying vec3 ln;
void vertex(){
	vec3 o = (MODEL_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz; wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; rv = fract(sin(dot(o.xz, vec2(12.98, 78.23))) * 43758.5); ln = NORMAL; float s = COLOR.g * sway * (1.0 - textured);
	if (s > 0.0){
		vec2 w = normalize(g_wind.xz); float g = texture(g_noise, wp.xz * 0.006 - w * TIME * 0.035 * g_wind.y).r; float gust = (g - 0.35) * 1.8 * g_wind.y;
		vec2 off = w * (gust + 0.12 * sin(TIME * 2.1 + rv * 20.0 + wp.y)) * s * 0.55;
		// everything here leans toward sound: the player's steps, and the beat
		vec2 tp = g_player.xz - wp.xz; float d = length(tp); off += tp / max(d, 0.3) * listen * s * 0.5 * smoothstep(16.0, 3.0, d); off -= tp / max(d, 0.2) * s * smoothstep(1.3, 0.3, d) * 0.8;
		off += w * exp(-g_beat * 5.0) * 0.05 * s * g_cadence;
		vec3 dw = vec3(off.x, -dot(off, off) * 0.35 / max(s, 0.3), off.y); mat3 im = inverse(mat3(MODEL_MATRIX)); VERTEX += im * dw; wp += dw;
	}
	if (fade > 0.0){ float d = distance(o.xz, CAMERA_POSITION_WORLD.xz); VERTEX *= clamp((fade - d) / (fade * 0.25) + rv * 0.4, 0.0, 1.0); }
}
void fragment(){
	vec3 V = normalize(CAMERA_POSITION_WORLD - wp); vec3 N = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz); vec4 c = COLOR; float ao = c.r;
	vec3 a = mix(ca, cb, clamp(c.a + (rv - 0.5) * 0.3, 0.0, 1.0));
	if (textured > 0.5){ vec4 t = texture(alb, UV); if (cut > 0.0 && t.a < cut) discard; float l = dot(t.rgb, vec3(0.3, 0.6, 0.1)); a = mix(vec3(l), t.rgb, sat) * mix(ca, cb, rv) * 2.0; NORMAL_MAP = texture(nrm, UV).rgb; ao = 1.0; c.b = 0.0; }
	float tn = texture(g_noise, wp.xz * 0.35 + wp.y * 0.21).a; a *= 1.0 - grain * 0.5 + grain * tn; a *= 0.86 + 0.28 * texture(g_noise, wp.xz * 0.004).r * 1.4;
	if (irid_k > 0.0){ vec3 ir = irid(dot(N, V) * 0.85 + c.a * 1.3 + wp.y * 0.03 + rv); a = mix(a, ir * 0.75, irid_k); }
	ALBEDO = a * mix(0.35, 1.0, ao); ROUGHNESS = clamp(rough + (tn - 0.5) * 0.25, 0.04, 1.0); METALLIC = metal; SPECULAR = 0.4; AO = ao; AO_LIGHT_AFFECT = 0.3;
	BACKLIGHT = a * sss * 0.8; float pul = 0.7 + 0.5 * exp(-fract(g_beat + rv * 0.25) * 3.5);
	EMISSION = glow * glow_k * c.b * c.b * mix(glow_day, 1.0, g_night) * pul + scan_ring(wp) * 0.5;
}
