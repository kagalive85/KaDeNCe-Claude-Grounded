shader_type spatial;
render_mode cull_disabled, specular_schlick_ggx, depth_draw_always;
#include "lib.gdshaderinc"
uniform sampler2D scr : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform sampler2D dep : hint_depth_texture, filter_nearest, repeat_disable;
uniform vec3 deep : source_color = vec3(0.010, 0.075, 0.095); uniform vec3 shallow : source_color = vec3(0.10, 0.42, 0.40);
uniform float waves = 1.0; uniform float clarity = 0.16; uniform bool still = false;
varying vec3 wp;
vec3 wv(vec2 p, float t){ vec3 o = vec3(0.0); vec2 d = vec2(0.8, 0.6); float a = 0.34, f = 0.055; for (int i = 0; i < 4; i++){ float x = dot(d, p) * f + t * sqrt(f * 9.8) * 0.55; o.y += a * sin(x); o.xz += d * a * 0.6 * cos(x); d = mat2(vec2(0.6, 0.8), vec2(-0.8, 0.6)) * d; a *= 0.56; f *= 1.93; } return o; }
void vertex(){ wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; if (!still){ float fd = smoothstep(900.0, 150.0, distance(wp, CAMERA_POSITION_WORLD)); VERTEX += wv(wp.xz, TIME) * waves * fd; } }
void fragment(){
	float t = TIME; vec2 p = wp.xz; vec3 n = vec3(0.0, 1.0, 0.0); float dc = distance(wp, CAMERA_POSITION_WORLD);
	if (!still){ vec2 e = vec2(0.6, 0.0); float nf = 1.0; vec2 s = vec2(0.0); float amp = 1.0; float sc = 0.018; for (int i = 0; i < 4; i++){ vec2 q = p * sc + vec2(t * 0.008, t * 0.005) * float(i + 1) * (i % 2 == 0 ? 1.0 : -1.0); float h = texture(g_noise, q).r; s += vec2(texture(g_noise, q + vec2(0.004, 0.0)).r - h, texture(g_noise, q + vec2(0.0, 0.004)).r - h) * amp * 3.4; sc *= 2.6; amp *= 0.62; } s *= mix(1.0, 0.35, smoothstep(60.0, 900.0, dc)); n = normalize(vec3(-s.x, 1.0, -s.y)); }
	vec3 vn = normalize((VIEW_MATRIX * vec4(n, 0.0)).xyz); if (!FRONT_FACING) vn = -vn; NORMAL = vn;
	float zd = texture(dep, SCREEN_UV).r; vec4 vp = INV_PROJECTION_MATRIX * vec4(SCREEN_UV * 2.0 - 1.0, zd, 1.0); float bd = -vp.z / vp.w; float sd = -VERTEX.z; float th = max(bd - sd, 0.0);
	vec2 ro = vn.xy * 0.035 * clamp(th * 0.3, 0.0, 1.0); float z2 = texture(dep, SCREEN_UV + ro).r; vec4 v2 = INV_PROJECTION_MATRIX * vec4((SCREEN_UV + ro) * 2.0 - 1.0, z2, 1.0); if (-v2.z / v2.w < sd) ro = vec2(0.0); else th = max(-v2.z / v2.w - sd, 0.0);
	vec3 behind = textureLod(scr, SCREEN_UV + ro, 0.0).rgb; vec3 tr = exp(-th * clarity * vec3(2.6, 0.9, 0.75)); float day = 1.0 - g_night * 0.88;
	vec3 body = mix(shallow, deep, smoothstep(0.0, 14.0, th)) * day; vec3 V = normalize(CAMERA_POSITION_WORLD - wp); float fr = pow(1.0 - max(dot(n, V), 0.0), 5.0);
	float crest = still ? 0.0 : clamp(wv(p, t).y * 0.7 + 0.1, 0.0, 1.0); body += shallow * crest * pow(max(dot(-V, g_sun), 0.0), 3.0) * 0.6 * day;
	float fm = 0.0; if (!still){ float ns = texture(g_noise, p * 0.06 + t * 0.012).r + texture(g_noise, p * 0.17 - t * 0.016).b * 0.6; fm = smoothstep(1.6, 0.0, bd - sd) * smoothstep(0.42, 0.8, ns + 0.35 * sin((bd - sd) * 5.0 - t * 1.5)) * smoothstep(300.0, 60.0, dc); }
	EMISSION = behind * tr * (1.0 - fm) * (1.0 - fr * 0.7) + body * (1.0 - tr) * 0.42 * (1.0 - fm);
	ALBEDO = still ? vec3(0.004, 0.004, 0.012) : vec3(0.85, 0.9, 0.9) * fm; ROUGHNESS = still ? 0.015 : mix(0.05, 0.85, fm); SPECULAR = still ? 1.0 : 0.55; METALLIC = 0.0;
	if (still){ EMISSION = behind * tr * 0.25 + vec3(0.02, 0.015, 0.06) * day; float r = length(wp.xz - g_player.xz); EMISSION += vec3(0.45, 0.35, 1.0) * smoothstep(0.03, 0.0, abs(fract(r * 0.12 - g_beat * 0.5) - 0.5) - 0.0) * 0.02 * g_night; }
	EMISSION += scan_ring(wp) * 0.6;
	if (!FRONT_FACING){ EMISSION = textureLod(scr, SCREEN_UV + vn.xy * 0.06, 0.0).rgb * 0.9 + shallow * 0.12 * day; ALBEDO = vec3(0.0); }
}
