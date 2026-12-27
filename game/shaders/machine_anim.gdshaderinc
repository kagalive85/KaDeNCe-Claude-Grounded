// st: x phase in beats, y activity 0..1, z state, w fill or progress. Motion ids are written by tools/blender/kit.py
instance uniform vec4 st = vec4(0.0, 0.0, 0.0, 0.0);
mat2 rot2(float a){ float c = cos(a), s = sin(a); return mat2(vec2(c, -s), vec2(s, c)); }
float hit(float x){ x = fract(x); return x < 0.18 ? smoothstep(0.0, 0.18, x) : 1.0 - smoothstep(0.18, 0.8, x); }
float ease_step(float x){ float f = fract(x); return floor(x) + smoothstep(0.15, 0.6, f); }
void motion(inout vec3 v, inout vec3 n, vec2 uv, vec2 pv){
	int k = int(uv.x + 0.5); if (k == 0) return; float a = uv.y, b = st.x;
	if (k == 1){ mat2 r = rot2(b * a * 1.5708); v.xz = r * (v.xz - pv) + pv; n.xz = r * n.xz; }
	else if (k == 2){ mat2 r = rot2(b * a * 1.5708); v.yz = r * (v.yz - pv) + pv; n.yz = r * n.yz; }
	else if (k == 3){ mat2 r = rot2(b * a * 1.5708); v.xy = r * (v.xy - pv) + pv; n.xy = r * n.xy; }
	else if (k == 4) v.y -= a * hit(b * 0.5 + pv.x) * st.y;
	else if (k == 5) v.x += a * (smoothstep(0.0, 0.4, fract(b * 0.25)) - smoothstep(0.5, 0.9, fract(b * 0.25)) - 0.5) * 2.0 * st.y;
	else if (k == 6) v.z += a * sin(b * 0.7854) * st.y;
	else if (k == 7){ mat2 r = rot2(sin(b * 3.14159) * a * st.y); v.xy = r * (v.xy - pv) + pv; n.xy = r * n.xy; }
	else if (k == 8){ mat2 r = rot2(sin(b * 3.14159) * a * st.y); v.yz = r * (v.yz - pv) + pv; n.yz = r * n.yz; }
	else if (k == 9){ float s = 1.0 + a * (1.0 - fract(b)) * st.y; v.xz = (v.xz - pv) * s + pv; }
	else if (k == 10){ float s = 1.0 + a * (0.5 + 0.5 * sin(b * 1.5708)) * st.y; v.xz = (v.xz - pv) * s + pv; }
	else if (k == 11){ float q = ease_step(b * 0.5); float s = sin(q * 3.14159 + 1.5708) * a * 1.7 * st.y; float t = fract(b * 0.5); mat2 r = rot2(s); v.xz = r * (v.xz - pv) + pv; n.xz = r * n.xz; v.y -= smoothstep(0.9, 3.2, v.y) * 0.45 * smoothstep(0.62, 0.8, t) * smoothstep(1.0, 0.86, t) * st.y; }
	else if (k == 12) v.z += a * sin(TIME * 70.0 + v.y * 1.4 + pv.x * 9.0) * exp(-fract(b + pv.x) * 3.0) * st.y * 2.0;
	else if (k == 13){ mat2 r = rot2(b * 5.0); v.xz = r * (v.xz - pv) + pv; n.xz = r * n.xz; v.y -= a * (0.5 + 0.5 * sin(b * 0.7854)) * st.y; }
	else if (k == 14){ mat2 r = rot2(sin(b * 1.5708) * a * st.y); v.yz = r * (v.yz - pv) + pv; n.yz = r * n.yz; }
	else if (k == 15){ mat2 r = rot2(st.z > 0.5 ? -0.7 : 0.7); v.yz = r * (v.yz - pv) + pv; }
	else if (k == 16) v.y += fract(b * 0.5) - 0.5;
}
vec3 state_col(float s){
	if (s < 0.5) return vec3(0.10, 0.16, 0.20); if (s < 1.5) return vec3(0.16, 1.0, 0.72); if (s < 2.5) return vec3(1.0, 0.50, 0.08);
	if (s < 3.5) return vec3(1.0, 0.86, 0.35); if (s < 4.5) return vec3(1.0, 0.07, 0.05); return vec3(0.52, 0.30, 1.0);
}
