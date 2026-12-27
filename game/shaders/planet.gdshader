shader_type spatial;
render_mode specular_schlick_ggx;
#include "lib.gdshaderinc"
uniform float earth = 0.0;
varying vec3 o;
void vertex(){ o = normalize(VERTEX); }
float n(vec3 p){ vec3 w = pow(abs(o), vec3(4.0)); w /= w.x + w.y + w.z; return texture(g_noise, p.yz).r * w.x + texture(g_noise, p.xz).r * w.y + texture(g_noise, p.xy).r * w.z; }
void fragment(){
	float a = n(o * 0.34) * 0.62 + n(o * 1.1 + 3.0) * 0.28 + n(o * 4.0) * 0.14; float land = smoothstep(0.52, 0.56, a); float f = pow(1.0 - max(dot(NORMAL, VIEW), 0.0), 3.0); float cl = smoothstep(0.50, 0.78, n(o * 0.6 + vec3(TIME * 0.0007, 0.0, 0.0)) * 0.7 + n(o * 2.4) * 0.35);
	vec3 sar = mix(vec3(0.015, 0.06, 0.08), mix(vec3(0.22, 0.09, 0.14), mix(vec3(0.07, 0.17, 0.14), vec3(0.45, 0.20, 0.10), smoothstep(0.55, 0.75, a)), n(o * 0.9 + 7.0)), land);
	vec3 ear = mix(vec3(0.012, 0.028, 0.045), mix(vec3(0.10, 0.09, 0.075), vec3(0.17, 0.15, 0.13), a), land); vec3 c = mix(sar, ear, earth);
	ALBEDO = mix(c, vec3(0.72, 0.70, 0.70) * mix(1.0, 0.4, earth), cl * mix(0.8, 0.55, earth)); ROUGHNESS = mix(0.25, 0.9, max(land, cl)); SPECULAR = 0.4;
	EMISSION = mix(vec3(0.9, 0.45, 0.25), vec3(0.20, 0.28, 0.36), earth) * f * 0.55 + vec3(0.1, 1.0, 0.8) * smoothstep(0.62, 0.70, n(o * 7.0)) * land * (1.0 - cl) * (1.0 - earth) * 0.25;
}
