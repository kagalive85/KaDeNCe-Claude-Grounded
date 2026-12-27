shader_type spatial;
render_mode diffuse_burley, specular_schlick_ggx;
#include "lib.gdshaderinc"
uniform sampler2DArray ta : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray tn : hint_default_white, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2D detail : filter_linear_mipmap_anisotropic, repeat_disable;
uniform sampler2D w0 : filter_linear, repeat_disable;
uniform sampler2D w1 : filter_linear, repeat_disable;
varying vec3 wp;
const int FL[9] = int[](0, 2, 4, 6, 8, 10, 12, 13, 15);
const int CL[9] = int[](1, 3, 5, 7, 9, 11, 7, 14, 1);
const vec3 FT[9] = vec3[](vec3(0.62,0.80,0.74), vec3(0.55,0.72,0.74), vec3(0.98,0.80,1.02), vec3(0.62,0.66,0.44), vec3(1.55,1.42,1.38), vec3(1.55,0.86,0.62), vec3(1.10,0.66,1.18), vec3(1.42,1.52,1.72), vec3(1.25,1.12,0.92));
const vec3 CT[9] = vec3[](vec3(0.80,0.84,0.98), vec3(1.9,2.1,2.7), vec3(0.95,0.80,1.15), vec3(0.62,0.78,0.60), vec3(1.0,0.96,1.04), vec3(1.15,0.72,0.60), vec3(0.62,0.52,0.82), vec3(0.78,0.94,1.30), vec3(0.98,0.90,0.84));
const float FS[9] = float[](0.35, 0.25, 0.3, 0.45, 0.35, 0.8, 0.25, 0.1, 0.5);
const float CS[9] = float[](0.3, 0.2, 0.15, 0.55, 0.45, 0.85, 0.35, 0.2, 0.5);
const float SL[9] = float[](0.20, 0.10, 0.09, 0.22, 0.26, 0.13, 0.20, 0.30, 0.17);
void vertex(){ wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; }
vec3 tint(vec3 c, vec3 t, float s){ float l = dot(c, vec3(0.3, 0.55, 0.15)); return mix(vec3(l), c, s) * t; }
struct Mt { vec3 a; float h; vec3 n; float r; float ao; };
Mt grab(vec2 uv, float l, vec2 dx, vec2 dy){
	vec4 a = textureGrad(ta, vec3(uv, l), dx, dy), n = textureGrad(tn, vec3(uv, l), dx, dy); Mt m; m.a = a.rgb; m.h = a.a; m.r = n.r; m.ao = n.b;
	vec2 xy = vec2(n.a, n.g) * 2.0 - 1.0; m.n = vec3(xy, sqrt(max(0.05, 1.0 - dot(xy, xy)))); return m;
}
Mt blend(Mt a, Mt b, float t){
	float ha = a.h + (1.0 - t) * 1.4, hb = b.h + t * 1.4; float m = max(ha, hb) - 0.28; float x = max(ha - m, 0.0), y = max(hb - m, 0.0); float k = y / (x + y);
	Mt o; o.a = mix(a.a, b.a, k); o.h = mix(a.h, b.h, k); o.n = mix(a.n, b.n, k); o.r = mix(a.r, b.r, k); o.ao = mix(a.ao, b.ao, k); return o;
}
void fragment(){
	vec2 uv = (wp.xz + 4096.0) / 8192.0;
	vec4 dt = texture(detail, uv); vec2 nxz = dt.rg * 2.0 - 1.0;
	float dist = length(wp - CAMERA_POSITION_WORLD);
	vec3 gn = normalize((INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).xyz);
	vec3 fn = normalize(vec3(nxz.x, sqrt(max(0.02, 1.0 - dot(nxz, nxz))), nxz.y));
	vec3 N = normalize(mix(gn, fn, smoothstep(40.0, 260.0, dist)));
	vec4 nz = texture(g_noise, wp.xz * 0.0031), nf = texture(g_noise, wp.xz * 0.041);
	vec4 a = texture(w0, uv), b = texture(w1, uv); float w[9];
	w[1]=a.r; w[2]=a.g; w[3]=a.b; w[4]=a.a; w[5]=b.r; w[6]=b.g; w[7]=b.b; w[8]=b.a; w[0]=max(0.0, 1.0 - dot(a, vec4(1.0)) - dot(b, vec4(1.0)));
	int i0 = 0, i1 = 0; float b0 = -1.0, b1 = -1.0;
	for (int i = 0; i < 9; i++){ if (w[i] > b0){ b1 = b0; i1 = i0; b0 = w[i]; i0 = i; } else if (w[i] > b1){ b1 = w[i]; i1 = i; } }
	float bt = clamp((b1 / max(b0 + b1, 0.001) - 0.5) * 2.2 + 0.5 + (nf.r - 0.5) * 0.7, 0.0, 1.0) * step(0.02, b1);
	vec2 px = dFdx(wp.xz), py = dFdy(wp.xz); vec3 bx = dFdx(wp), by = dFdy(wp);
	float slope = 1.0 - N.y; float far = smoothstep(18.0, 110.0, dist);
	Mt res; float rockk = 0.0; float iri = 0.0;
	for (int q = 0; q < 2; q++){
		if (q == 1 && bt < 0.01) break;
		int id = q == 0 ? i0 : i1; float th = SL[id];
		float ck = smoothstep(th - 0.05, th + 0.07, slope + (nf.g - 0.5) * 0.10);
		Mt f, c; float S = 0.22;
		if (ck < 0.99){
			f = grab(wp.xz * S, float(FL[id]), px * S, py * S);
			if (far > 0.01){ Mt g = grab(wp.zx * S * 0.13 + 0.37, float(FL[id]), px.yx * S * 0.13, py.yx * S * 0.13); f.a = mix(f.a, g.a, far * 0.75); f.n = mix(f.n, g.n, far * 0.6); f.h = mix(f.h, g.h, far); }
			f.a = tint(f.a, FT[id], FS[id]);
			if (id == 0){ f.a = mix(f.a, f.a * vec3(1.55, 0.86, 0.62), smoothstep(0.52, 0.72, nz.r)); }
			if (id == 1){ f.a = mix(f.a, vec3(0.20, 0.19, 0.20) * (0.6 + f.h), smoothstep(0.45, 0.6, nz.g) * 0.8); }
			if (id == 3){ f.r = mix(f.r, 0.16, smoothstep(3.6, 1.2, wp.y + nf.r * 1.6)); f.a *= mix(1.0, 0.45, smoothstep(4.0, 1.0, wp.y)); }
			if (id == 4){ float rp = sin((wp.x * 0.86 + wp.z * 0.5) * 5.0 + nf.r * 9.0 + nz.r * 30.0); f.n.xy += vec2(0.86, 0.5) * rp * 0.10 * (1.0 - far); f.a *= mix(vec3(1.0), vec3(1.05, 0.90, 0.90), nz.r); }
			if (id == 6){ f.a = mix(f.a, vec3(0.17, 0.09, 0.22) * (0.5 + f.h), smoothstep(0.42, 0.62, nf.r) * 0.75); }
			if (id == 8){ vec2 cc = wp.xz - vec2(350.0, -450.0); float r = length(cc) / 950.0, t = atan(cc.y, cc.x); float ch = cos(r * 34.0) * cos(t * 6.0) + cos(r * 21.0 + 1.3) * cos(t * 10.0); f.a = mix(f.a, f.a * vec3(0.42, 0.40, 0.45), smoothstep(0.25, 0.05, abs(ch)) * 0.8); f.a = mix(f.a, vec3(0.86, 0.80, 0.66) * (0.6 + f.h * 0.5), smoothstep(0.5, 1.4, abs(ch)) * 0.6); }
		} else { f.a = vec3(0.0); f.h = 0.0; f.n = vec3(0.0, 0.0, 1.0); f.r = 1.0; f.ao = 1.0; }
		if (ck > 0.01){
			vec3 an = abs(N); float CScl = id == 1 ? 0.10 : 0.085; Mt c1 = grab(wp.zy * CScl * vec2(1, -1), float(CL[id]), bx.zy * CScl, by.zy * CScl), c2 = grab(wp.xy * CScl * vec2(1, -1), float(CL[id]), bx.xy * CScl, by.xy * CScl);
			float bw = pow(an.x, 4.0) / (pow(an.x, 4.0) + pow(an.z, 4.0) + 1e-4); c = blend(c2, c1, bw);
			// distant rock: a much larger, turned sample hides the tiling
			if (far > 0.01){
				float B2 = CScl * 0.155; vec2 zu = vec2(wp.z * 0.94 + wp.y * 0.34, wp.y * 0.94 - wp.z * 0.34), xu = vec2(wp.x * 0.94 + wp.y * 0.34, wp.y * 0.94 - wp.x * 0.34);
				vec2 warp = (nz.rg - 0.5) * 0.9; bool sx = an.x > an.z; vec2 u2 = (sx ? zu : xu) * B2 + warp; vec2 ddx = (sx ? bx.zy : bx.xy) * B2, ddy = (sx ? by.zy : by.xy) * B2;
				Mt g = grab(u2, float(CL[id]), ddx, ddy); c.a = mix(c.a, g.a, far * 0.88); c.h = mix(c.h, g.h, far * 0.9); c.n = mix(c.n, g.n, far * 0.85); c.r = mix(c.r, g.r, far); c.ao = mix(c.ao, g.ao, far);
			}
			c.a = tint(c.a, CT[id], CS[id]);
			if (id == 5){ float st = wp.y * 0.115 + nz.r * 1.6; vec3 bnd = mix(vec3(1.2, 0.80, 0.62), vec3(0.62, 0.30, 0.26), smoothstep(0.35, 0.65, fract(st))); bnd = mix(bnd, vec3(1.35, 1.12, 0.92), smoothstep(0.9, 0.96, fract(st * 0.37))); c.a *= bnd; }
			if (id == 2){ iri = max(iri, ck); }
			if (id == 7){ c.a = mix(c.a, vec3(0.86, 0.92, 1.0), smoothstep(0.62, 0.85, c.h) * 0.5); }
		} else { c = f; }
		Mt m = blend(f, c, ck); m.n.xy *= 1.0 - 0.0 * ck;
		if (q == 0){ res = m; rockk = ck; } else { res = blend(res, m, bt); rockk = mix(rockk, ck, bt); }
	}
	// beaches and wet margins around the sea
	float shore = smoothstep(4.5, 1.2, wp.y + (nf.r - 0.5) * 2.4) * (1.0 - rockk) * (1.0 - w[3]);
	res.a = mix(res.a, vec3(0.50, 0.44, 0.40) * (0.75 + 0.4 * res.h), shore * 0.85);
	float wet = max(smoothstep(1.3, 0.1, wp.y), g_wet * (0.35 + 0.65 * smoothstep(0.55, 0.35, res.h)) * smoothstep(0.35, 0.05, slope));
	res.a *= mix(1.0, 0.5, wet); res.r = mix(res.r, 0.12, wet * 0.85);
	// macro light and dark so no hillside is ever one colour
	res.a *= 0.72 + 0.62 * nz.r; res.a *= mix(vec3(0.92, 0.98, 1.08), vec3(1.10, 1.0, 0.90), nz.b);
	res.a = mix(res.a, res.a * 0.55, smoothstep(0.45, 0.25, dt.a) * 0.6);
	vec3 V = normalize(CAMERA_POSITION_WORLD - wp);
	// cantite threads: thin lines of light in the crater that answer the beat
	float ve = texture(g_noise, wp.xz * 0.011 + wp.y * 0.006).g; float vein = smoothstep(0.955, 0.985, ve + (nf.a - 0.5) * 0.035);
	vec3 em = vec3(0.30, 1.0, 0.88) * vein * w[8] * (0.35 + 1.5 * g_night) * (0.55 + 0.9 * exp(-fract(g_beat - length(wp.xz) * 0.004) * 4.0));
	if (iri > 0.0){ float ph = wp.y * 0.055 + dot(N, V) * 0.9 + nz.r * 1.5 + res.h * 0.15; vec3 ir = irid(ph); ir = mix(vec3(dot(ir, vec3(0.33))), ir, 0.62) * vec3(0.98, 0.94, 1.02); ir = mix(ir, vec3(0.52, 0.49, 0.54), smoothstep(0.35, 0.75, nf.g) * 0.55); res.a = mix(res.a, ir * (0.24 + 0.40 * res.h), iri * 0.84); METALLIC = 0.55 * iri; res.r = mix(res.r, 0.36 + 0.34 * res.r, iri); }
	// bend geometric normal by the material normal, in the plane of the surface
	vec3 T = normalize(cross(vec3(0.0, 0.0, 1.0), N) + vec3(0.0001, 0.0, 0.0)); vec3 B = cross(N, T); T = normalize(vec3(1.0, 0.0, 0.0) - N * N.x); B = normalize(vec3(0.0, 0.0, 1.0) - N * N.z);
	float ns = mix(1.15, 0.6, far); vec3 wn = normalize(N * res.n.z + T * res.n.x * ns + B * res.n.y * ns);
	NORMAL = normalize((VIEW_MATRIX * vec4(wn, 0.0)).xyz);
	ALBEDO = clamp(res.a, 0.0, 1.0); ROUGHNESS = clamp(res.r, 0.08, 1.0); SPECULAR = 0.42;
	AO = res.ao * mix(1.0, dt.b, 0.85); AO_LIGHT_AFFECT = 0.25;
	EMISSION = em + scan_ring(wp);
}
