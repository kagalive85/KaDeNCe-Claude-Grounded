shader_type spatial;
render_mode cull_back, diffuse_burley, specular_schlick_ggx;
#include "lib.gdshaderinc"
#include "machine_anim.gdshaderinc"
uniform sampler2DArray ta : source_color, filter_linear_mipmap_anisotropic, repeat_enable;
uniform sampler2DArray tn : filter_linear_mipmap_anisotropic, repeat_enable;
uniform float layer = 0.0; uniform float scl = 0.45; uniform vec3 base : source_color = vec3(0.5); uniform float metal = 0.6; uniform float rough = 0.5; uniform float paint_k = 0.0; uniform float dark_k = 1.0;
uniform float wear_k = 0.8; uniform vec3 wear_c : source_color = vec3(0.62, 0.60, 0.57); uniform float grime = 0.6; uniform float nstr = 0.7; uniform float tex_k = 0.5;
uniform vec3 glow : source_color = vec3(1.0, 0.7, 0.4); uniform float glow_k = 0.0; uniform int mode = 0; uniform float irid_k = 0.0; uniform float stripe = 0.0; uniform float plain = 0.0;
instance uniform vec4 paint : source_color = vec4(0.80, 0.45, 0.16, 1.0);
varying vec3 op; varying vec3 on; varying vec3 wp; varying flat float sd;
void vertex(){
	op = VERTEX; on = NORMAL; if (plain > 0.5) COLOR = vec4(0.95, 0.14, 0.0, 0.0); else motion(VERTEX, NORMAL, UV, UV2); wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; sd = fract(dot(MODEL_MATRIX[3].xyz, vec3(0.137, 0.311, 0.173)));
}
void fragment(){
	float lod = -VERTEX.z; vec3 w = pow(abs(on), vec3(5.0)); w /= w.x + w.y + w.z + 1e-4; vec3 p = op * scl + sd * 7.0; vec3 a = vec3(0.0); vec4 q = vec4(0.0); vec3 nn = vec3(0.0);
	if (w.x > 0.04){ vec3 u = vec3(p.zy, layer); a += texture(ta, u).rgb * w.x; vec4 t = texture(tn, u); q += t * w.x; nn += vec3(0.0, t.g * 2.0 - 1.0, t.a * 2.0 - 1.0) * w.x; }
	if (w.y > 0.04){ vec3 u = vec3(p.xz, layer); a += texture(ta, u).rgb * w.y; vec4 t = texture(tn, u); q += t * w.y; nn += vec3(t.a * 2.0 - 1.0, 0.0, t.g * 2.0 - 1.0) * w.y; }
	if (w.z > 0.04){ vec3 u = vec3(p.xy, layer); a += texture(ta, u).rgb * w.z; vec4 t = texture(tn, u); q += t * w.z; nn += vec3(t.a * 2.0 - 1.0, t.g * 2.0 - 1.0, 0.0) * w.z; }
	float g1 = texture(g_noise, op.xz * 0.11 + op.y * 0.07 + sd).r, g2 = texture(g_noise, vec2(op.x + op.z, op.y) * 0.43 + sd * 3.0).a;
	float lum = dot(a, vec3(0.33)); vec3 bc = mix(base, paint.rgb * dark_k, paint_k); vec3 c = bc * mix(1.0, clamp(lum * 2.6, 0.35, 1.7), tex_k); c = mix(c, a, tex_k * 0.15);
	float edge = COLOR.g * (0.35 + 0.65 * smoothstep(0.25, 0.55, g2 + g1 * 0.4)); float chip = smoothstep(0.735, 0.76, g2 * 0.62 + g1 * 0.5 + COLOR.g * 0.16) * paint_k;
	float wr = clamp((edge + chip) * wear_k, 0.0, 1.0); c = mix(c, wear_c * (0.55 + 0.6 * lum), wr); float m = mix(metal, 0.92, wr); float r = mix(rough * (0.62 + 0.75 * q.r), 0.34, wr);
	float dirt = grime * smoothstep(0.75, 0.25, COLOR.r + (g1 - 0.5) * 0.7); float low = grime * smoothstep(1.6, 0.0, op.y + g1 * 1.4) * 0.65; float streak = grime * 0.35 * smoothstep(0.52, 0.72, texture(g_noise, vec2((op.x + op.z) * 0.9 + sd, op.y * 0.035)).r) * (1.0 - abs(on.y));
	float d = clamp(max(dirt, low) + streak, 0.0, 0.9); c = mix(c, vec3(0.13, 0.095, 0.07), d); r = mix(r, 0.93, d); m *= 1.0 - d * 0.85;
	if (stripe > 0.5){ float s = step(0.5, fract((op.x + op.z + op.y) * 1.1)); c = mix(vec3(0.03), vec3(0.95, 0.52, 0.04), s) * mix(1.0, clamp(lum * 2.2, 0.4, 1.3), 0.6); c = mix(c, vec3(0.25), chip + d * 0.6); }
	vec3 vn = normalize(on); float wet = g_wet * smoothstep(0.2, 0.9, (INV_VIEW_MATRIX * vec4(NORMAL, 0.0)).y); r = mix(r, 0.12, wet * 0.7); c *= 1.0 - wet * 0.3;
	if (irid_k > 0.0) c = mix(c, irid(dot(NORMAL, VIEW) * 1.3 + g1) * 0.8, irid_k * pow(1.0 - max(dot(NORMAL, VIEW), 0.0), 1.5));
	vec3 vnn = (VIEW_MATRIX * MODEL_MATRIX * vec4(nn, 0.0)).xyz; NORMAL = normalize(NORMAL + vnn * nstr * smoothstep(90.0, 20.0, lod));
	ALBEDO = c; METALLIC = m; ROUGHNESS = clamp(r, 0.06, 1.0); SPECULAR = 0.5; AO = COLOR.r * mix(1.0, q.b, 0.5); AO_LIGHT_AFFECT = 0.35;
	vec3 e = vec3(0.0); float bt = exp(-fract(st.x) * 3.2);
	if (glow_k > 0.0){
		if (mode == 0) e = glow * glow_k * (0.35 + 0.65 * st.y) * (0.8 + 0.4 * bt * st.y);
		else if (mode == 1) e = state_col(st.z) * glow_k * (0.55 + 0.65 * bt * step(0.5, st.y) + 0.5 * step(1.5, st.z) * step(0.5, fract(TIME * 1.1)));
		else if (mode == 2){ float n = texture(g_noise, op.xz * 0.21 + TIME * vec2(0.012, 0.02)).r; float n2 = texture(g_noise, op.xy * 0.5 - TIME * 0.04).a; float h = clamp((n * 0.8 + n2 * 0.5) * (0.25 + 0.95 * st.y), 0.0, 1.2); e = mix(vec3(0.35, 0.02, 0.0), mix(vec3(1.0, 0.24, 0.03), vec3(1.0, 0.75, 0.32), smoothstep(0.55, 0.95, h)), smoothstep(0.1, 0.6, h)) * glow_k * h * (0.8 + 0.5 * bt * st.y); ALBEDO *= 0.2; }
		else if (mode == 3) e = glow * glow_k * (0.75 + 0.25 * sin(TIME * 2.0));
		else if (mode == 4){ float f = smoothstep(0.02, -0.02, (op.y - 0.8) / 8.0 - st.w); e = mix(vec3(0.01, 0.02, 0.025), vec3(0.18, 0.95, 0.85), f) * glow_k; }
		else if (mode == 5){ vec2 s = vec2(op.x + op.z, op.y) * 2.2; float wv = sin(s.x * 7.0 + st.x * 6.28) * (0.1 + 0.22 * st.y) * sin(s.x * 1.7 + TIME); float ln = smoothstep(0.06, 0.0, abs(fract(s.y * 0.5) - 0.5 - wv)); float gr = step(0.93, fract(s.x * 3.0)) * 0.12 + step(0.93, fract(s.y * 3.0)) * 0.12; e = (state_col(st.z) * ln * 1.4 + vec3(0.05, 0.16, 0.18) * (0.5 + gr * 3.0)) * glow_k * (0.9 + 0.1 * sin(op.y * 260.0)); ALBEDO = vec3(0.01); ROUGHNESS = 0.15; }
		else if (mode == 6) e = glow * glow_k * mix(0.12, 1.0, max(g_night, 0.12)) * step(0.5, st.y);
	}
	EMISSION = e + scan_ring(wp) * 0.25;
}
