shader_type sky;
#include "lib.gdshaderinc"
float n3(vec3 p){ return texture(g_noise, p.xy * 0.13 + p.z * 0.31).r * 0.6 + texture(g_noise, p.yz * 0.29 - p.x * 0.17).a * 0.4; }
void sky(){
	vec3 d = EYEDIR; vec3 a = abs(d); vec2 uv = a.x > a.y && a.x > a.z ? d.yz / a.x : (a.y > a.z ? d.xz / a.y : d.xy / a.z);
	vec3 c = vec3(0.0); for (int i = 0; i < 3; i++){ vec2 q = uv * (90.0 + 70.0 * float(i)); vec3 h = hash32(floor(q) + float(i) * 37.0); float s = step(0.972, h.z); float r = length(fract(q) - h.xy * 0.8 - 0.1); c += s * exp(-r * r * 240.0) * mix(vec3(1.0, 0.75, 0.5), vec3(0.6, 0.8, 1.0), h.x) * (0.6 + 3.0 * h.y * h.y); }
	float neb = smoothstep(0.42, 0.85, n3(d * 1.6)); float band = exp(-pow(dot(d, normalize(vec3(0.3, 0.8, 0.5))) * 2.6, 2.0)); c += (vec3(0.05, 0.10, 0.16) * band + vec3(0.12, 0.05, 0.10) * neb * band) * (0.3 + n3(d * 5.0));
	COLOR = c;
}
