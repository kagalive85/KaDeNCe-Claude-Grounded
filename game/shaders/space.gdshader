shader_type sky;
#include "lib.gdshaderinc"
uniform vec3 giant = vec3(-0.47, 0.16, -0.86); uniform float giant_r = 0.0; uniform vec3 sun = vec3(0.86, 0.31, -0.43);
float n3(vec3 p){ return texture(g_noise, p.xy * 0.13 + p.z * 0.31).r * 0.6 + texture(g_noise, p.yz * 0.29 - p.x * 0.17).a * 0.4; }
void sky(){
	vec3 d = EYEDIR; vec3 a = abs(d); vec2 uv = a.x > a.y && a.x > a.z ? d.yz / a.x : (a.y > a.z ? d.xz / a.y : d.xy / a.z);
	vec3 c = vec3(0.0); for (int i = 0; i < 3; i++){ vec2 q = uv * (90.0 + 70.0 * float(i)); vec3 h = hash32(floor(q) + float(i) * 37.0); float s = step(0.972, h.z); float r = length(fract(q) - h.xy * 0.8 - 0.1); c += s * exp(-r * r * 240.0) * mix(vec3(1.0, 0.75, 0.5), vec3(0.6, 0.8, 1.0), h.x) * (0.6 + 3.0 * h.y * h.y); }
	float neb = smoothstep(0.42, 0.85, n3(d * 1.6)); float band = exp(-pow(dot(d, normalize(vec3(0.3, 0.8, 0.5))) * 2.6, 2.0)); c += (vec3(0.05, 0.10, 0.16) * band + vec3(0.12, 0.05, 0.10) * neb * band) * (0.3 + n3(d * 5.0));
	if (giant_r > 0.0){
		// Courante, close enough to feel its weight
		vec3 P = normalize(giant), rn = normalize(vec3(0.34, 0.90, 0.28)), L = normalize(sun); float b = dot(d, P), q = b * b - 1.0 + giant_r * giant_r; float hit = b > 0.0 && q > 0.0 ? b - sqrt(q) : -1.0;
		if (hit > 0.0){
			vec3 n = normalize(d * hit - P); float li = smoothstep(-0.10, 0.85, dot(n, L)), la = dot(n, rn); float bn = texture(g_noise, vec2(la * 0.9 + texture(g_noise, vec2(la * 2.2, n.x * 0.22)).r * 0.07, 0.21)).r;
			vec3 pc = mix(vec3(0.46, 0.33, 0.25), vec3(0.90, 0.80, 0.66), smoothstep(0.30, 0.70, bn)) * (0.85 + 0.3 * sin(la * 46.0 + bn * 9.0)); c = pc * li * (1.0 - 0.55 * smoothstep(0.03, 0.0, abs(la - 0.17))) + vec3(0.55, 0.62, 0.72) * pow(1.0 - max(dot(n, -d), 0.0), 3.0) * li * 0.5;
		}
		float dn = dot(d, rn), t = abs(dn) > 1e-4 ? dot(P, rn) / dn : -1.0; vec3 h = d * t - P; float r = length(h) / giant_r;
		if (t > 0.0 && r > 1.28 && r < 2.35 && !(hit > 0.0 && t > hit)){
			float rb = (0.35 + 0.65 * texture(g_noise, vec2(r * 0.55, 0.5)).r) * (0.7 + 0.3 * sin(r * 70.0)) * smoothstep(1.28, 1.36, r) * smoothstep(2.35, 2.2, r) * (1.0 - 0.85 * exp(-pow((r - 1.86) / 0.035, 2.0)));
			float s1 = dot(h, L), sd = length(h - L * s1) / giant_r; float shade = s1 < 0.0 && sd < 1.0 ? 0.08 : 1.0; c = mix(c, vec3(0.92, 0.80, 0.64) * shade * 0.95, clamp(rb * 0.85, 0.0, 1.0));
		}
	}
	COLOR = c;
}
