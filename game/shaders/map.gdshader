shader_type canvas_item;
// A chart, not a satellite photo: inked contours over biome washes; unexplored country stays as blank paper with faint contours.
uniform sampler2D hgt : filter_linear, repeat_disable; uniform sampler2D bio : filter_linear, repeat_disable; uniform sampler2D seen_t : filter_linear, repeat_disable; uniform vec2 off = vec2(0.5); uniform float zoom = 1.0; uniform vec2 asp = vec2(1.0);
float H(vec2 u){ return texture(hgt, u).r * 1000.0 - 150.0; }
void fragment(){
	vec2 u = (UV - 0.5) * asp / zoom + off; float inb = step(0.0, u.x) * step(u.x, 1.0) * step(0.0, u.y) * step(u.y, 1.0); u = clamp(u, 0.0, 1.0);
	float e = max(1.0 / 2048.0, length(dFdx(u))); float h = H(u); vec2 g = vec2(H(u + vec2(e, 0.0)) - H(u - vec2(e, 0.0)), H(u + vec2(0.0, e)) - H(u - vec2(0.0, e))) / (2.0 * e * 8192.0);
	float lit = clamp(0.62 + dot(normalize(vec3(-g.x * 2.2, 1.0, -g.y * 2.2)), normalize(vec3(-0.6, 0.7, -0.5))) * 0.55 - 0.25, 0.0, 1.4); vec3 b = texture(bio, u).rgb; float s = smoothstep(0.15, 0.6, texture(seen_t, u).r);
	float stp = zoom > 5.0 ? 10.0 : 25.0; float f = fwidth(h / stp); float cl = 1.0 - smoothstep(0.0, 1.3, abs(fract(h / stp + 0.5) - 0.5) / max(f, 1e-4)); cl *= smoothstep(0.7, 0.2, f); float big = 1.0 - smoothstep(0.0, 1.5, abs(fract(h / (stp * 5.0) + 0.5) - 0.5) / max(f / 5.0, 1e-4));
	vec3 land = b * lit; land = mix(land, vec3(0.93, 0.86, 0.74), cl * 0.10 + big * 0.12); float sea = 1.0 - smoothstep(-1.0, 1.0, h); float sh = 1.0 - smoothstep(0.0, 1.6, abs(h) / max(fwidth(h), 1e-4)); vec3 wat = mix(vec3(0.045, 0.10, 0.12), vec3(0.02, 0.05, 0.065), smoothstep(0.0, -60.0, h)); wat += vec3(0.02) * (1.0 - smoothstep(0.0, 1.2, abs(fract(h / 12.0) - 0.5) / max(fwidth(h / 12.0), 1e-4)));
	vec3 c = mix(land, wat, sea); c = mix(c, vec3(1.0, 0.75, 0.5), sh * 0.5); vec3 blank = vec3(0.032, 0.040, 0.046) + vec3(0.93, 0.86, 0.74) * (cl * 0.02 + big * 0.035) * (1.0 - sea) + vec3(0.6, 0.45, 0.3) * sh * 0.18; c = mix(blank, c, s); c *= mix(0.25, 1.0, inb); c += (fract(sin(dot(FRAGCOORD.xy, vec2(12.9, 78.2))) * 43758.5) - 0.5) * 0.012; COLOR = vec4(c, 1.0);
}
