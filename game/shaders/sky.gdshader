shader_type sky;
render_mode use_half_res_pass;
#include "lib.gdshaderinc"
uniform vec3 zenith = vec3(0.10, 0.22, 0.34); uniform vec3 horizon = vec3(0.62, 0.52, 0.46); uniform vec3 haze = vec3(0.9, 0.55, 0.35);
uniform float cover = 0.46; uniform float aurora = 0.0; uniform float storm = 0.0;
uniform vec3 ring_dir = vec3(-0.55, 0.42, -0.72); uniform vec3 moon_dir = vec3(0.35, 0.62, -0.5);
float fb(vec2 p){ return texture(g_noise, p).r * 0.6 + texture(g_noise, p * 2.7 + 0.3).r * 0.28 + texture(g_noise, p * 7.3).a * 0.12; }
float dens(vec2 p, float h){ float n = fb(p * 0.05 + vec2(TIME * 0.0006, TIME * 0.0002)); float c = 1.0 - cover - storm * 0.35; float s = smoothstep(0.0, 0.25, h) * smoothstep(1.0, 0.35, h); return smoothstep(c, c + 0.28, n + (texture(g_noise, p * 0.31 + h * 0.12).b - 0.35) * 0.18 ) * s; }
vec4 clouds(vec3 d){
	if (d.y < 0.015) return vec4(0.0);
	vec3 L = g_sun; float tr = 1.0; vec3 c = vec3(0.0); float mu = dot(d, L); float hg = 0.6 + 2.2 * pow(max(mu, 0.0), 14.0) + 0.5 * pow(max(mu, 0.0), 2.0);
	vec3 sunc = g_suncol * (1.0 - g_night); vec3 amb = mix(horizon, zenith, 0.45) * 0.9 + vec3(0.03, 0.045, 0.07) * g_night;
	for (int i = 0; i < 12; i++){
		float h = (float(i) + fract(52.9829 * fract(dot(d.xz * 700.0, vec2(0.0671, 0.00584))))) / 12.0; vec2 p = d.xz / (d.y + 0.08) * (1.0 + h * 0.09) * 2.2; float k = dens(p, h);
		if (k > 0.01){ float s = dens(p + L.xz * 0.22, h + 0.1) + dens(p + L.xz * 0.6, h + 0.2) * 0.7; float li = exp(-s * 1.9); float a = 1.0 - exp(-k * 0.75); c += tr * a * (sunc * li * hg + amb * (0.45 + 0.6 * h)) * (1.0 - storm * 0.45); tr *= 1.0 - a; if (tr < 0.03) break; }
	}
	float f = smoothstep(0.015, 0.16, d.y); return vec4(c, (1.0 - tr)) * f;
}
vec2 sph(vec3 d, vec3 c, float r){ float b = dot(d, c); float q = b * b - 1.0 + r * r; return q < 0.0 ? vec2(-1.0) : vec2(b - sqrt(q), sqrt(q)); }
void sky(){
	vec3 d = EYEDIR;
	if (AT_HALF_RES_PASS){ vec4 c = clouds(d); COLOR = c.rgb; ALPHA = c.a; }
	else {
		float up = max(d.y, 0.0); float day = 1.0 - g_night; float mu = max(dot(d, g_sun), 0.0);
		vec3 c = mix(horizon, zenith, 1.0 - exp(-up * 4.2)); c = mix(c, haze, exp(-up * 9.0) * (0.35 + 0.65 * pow(mu, 3.0)));
		c += g_suncol * (pow(mu, 700.0) * 22.0 + pow(mu, 60.0) * 0.55 + pow(mu, 7.0) * 0.16) * day;
		// stars, two densities, and a river of dust
		float nb = 0.0; vec3 st = vec3(0.0);
		if (g_night > 0.02){
			vec2 s = vec2(atan(d.z, d.x) * 1.2, d.y * 2.4); for (int i = 0; i < 2; i++){ float S = i == 0 ? 95.0 : 210.0; vec2 g = floor(s * S), f = fract(s * S) - 0.5; vec3 h = hash32(g + float(i) * 91.0); float k = step(0.945, h.x) * (0.22 + 1.5 * pow(h.y, 5.0)); st += k * smoothstep(0.22 * h.y * h.y + 0.05, 0.0, length(f + (h.yz - 0.5) * 0.5)) * mix(vec3(1.0, 0.72, 0.5), vec3(0.6, 0.8, 1.0), h.z) * (0.6 + 0.4 * sin(TIME * (1.0 + h.y * 3.0) + h.x * 90.0)); }
			float band = exp(-pow(dot(d, normalize(vec3(0.5, 0.45, 0.7))) * 2.6, 2.0)); nb = band * fb(s * 0.33) * 1.3; st *= 1.0 + band * 1.6;
			c += (st * 1.5 + mix(vec3(0.10, 0.07, 0.17), vec3(0.10, 0.20, 0.22), fb(s * 0.12)) * nb * nb * 0.9) * g_night * smoothstep(0.0, 0.2, up);
		}
		// Courante, the ringed giant that fills a quarter of the west
		vec3 P = normalize(ring_dir); float R = 0.23; vec2 q = sph(d, P, R); vec3 rn = normalize(vec3(0.32, 0.88, 0.36)); float occl = 0.0;
		if (q.x > 0.0){ vec3 n = normalize(d * q.x - P); float li = smoothstep(-0.12, 0.75, dot(n, normalize(g_sun + vec3(0.3, 0.2, 0.5)))); float la = dot(n, rn); float bn = fb(vec2(la * 1.9 + texture(g_noise, vec2(la * 3.0, n.x * 0.25)).r * 0.10, 0.21)); vec3 pc = mix(vec3(0.62, 0.42, 0.36), vec3(0.94, 0.80, 0.66), smoothstep(0.32, 0.62, bn)); pc = mix(pc, vec3(0.36, 0.52, 0.56), smoothstep(0.62, 0.75, bn) * 0.7);
			float sh = smoothstep(0.02, 0.0, abs(la - 0.16)) * 0.5; float rim = pow(1.0 - max(dot(n, -d), 0.0), 3.0); vec3 pl = pc * li * (1.0 - sh) * 0.85 + vec3(0.5, 0.6, 0.7) * rim * li * 0.5; c = mix(c, pl * mix(0.55, 0.9, g_night) + c * mix(0.62, 0.05, g_night), smoothstep(0.0, 0.05, q.y)); occl = 1.0; }
		float dn = dot(d, rn); if (abs(dn) > 1e-4){ float t = dot(P, rn) / dn; vec3 h = d * t - P; float r = length(h) / R; if (t > 0.0 && r > 1.28 && r < 2.35 && !(occl > 0.0 && t > q.x)){ float rb = texture(g_noise, vec2(r * 0.55, 0.5)).r * 0.6 + texture(g_noise, vec2(r * 2.3, 0.1)).a * 0.4; float al = smoothstep(1.28, 1.36, r) * smoothstep(2.35, 2.2, r) * (0.25 + 0.95 * smoothstep(0.35, 0.6, rb)) * (1.0 - 0.85 * smoothstep(0.035, 0.0, abs(r - 1.86))); c += vec3(0.95, 0.80, 0.68) * al * mix(0.17, 0.42, g_night); } }
		// Gigue, the broken moon, with its spill of rubble
		vec3 M = normalize(moon_dir); float mr = 0.045; vec2 m = sph(d, M, mr); vec3 sx = normalize(cross(M, vec3(0.2, 1.0, 0.1))), sy = cross(M, sx); vec2 lm = vec2(dot(d, sx), dot(d, sy)) / mr; float crack = lm.x * 0.8 + lm.y * 0.25 + (texture(g_noise, lm * 0.13).r - 0.5) * 0.9;
		if (m.x > 0.0 && abs(crack - 0.28) > 0.075){ vec3 n = normalize(d * m.x - M); float li = smoothstep(-0.05, 0.6, dot(n, normalize(g_sun + vec3(-0.6, 0.5, 0.2)))); c = mix(c, vec3(0.86, 0.82, 0.80) * li * (0.55 + 0.6 * texture(g_noise, lm * 0.21).r) + c * mix(0.6, 0.05, g_night), 0.95); }
		if (dot(d, M) > 0.0){ vec2 g = lm * vec2(3.4, 3.4); vec2 ci = floor(g), cf = fract(g) - 0.5; vec3 h = hash32(ci + 7.0); float arc = exp(-pow(lm.y * 1.5 - lm.x * 0.28, 2.0)) * smoothstep(6.5, 1.0, abs(lm.x)) * step(0.7, length(lm)); c += vec3(0.9, 0.85, 0.8) * step(0.72, h.x) * smoothstep(0.22 * h.y + 0.05, 0.0, length(cf + (h.yz - 0.5) * 0.4)) * arc * mix(0.3, 0.8, g_night); }
		// aurora: curtains that sway in 3/4
		if (aurora * g_night > 0.01 && d.y > 0.05){ vec3 au = vec3(0.0); for (int i = 0; i < 9; i++){ float h = 1.0 + float(i) * 0.09; vec2 p = d.xz / d.y * h; float w = texture(g_noise, p * 0.035 + vec2(TIME * 0.0022, 0.0)).g; float ray = texture(g_noise, vec2(p.x * 0.35 + p.y * 0.12, 0.3)).r; float k = smoothstep(0.80, 0.97, w) * (0.35 + ray); au += mix(vec3(0.15, 1.0, 0.65), vec3(0.75, 0.25, 1.0), float(i) / 8.0) * k * (1.0 - float(i) / 10.0); } c += au * 0.17 * aurora * g_night * smoothstep(0.05, 0.3, d.y); }
		vec4 cl = HALF_RES_COLOR; c = c * (1.0 - cl.a) + cl.rgb;
		if (d.y < 0.0) c = mix(c, horizon * 0.35, smoothstep(0.0, -0.25, d.y));
		COLOR = c;
	}
}
