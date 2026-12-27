shader_type canvas_item;
// Resonant Glass: blurred world behind smoked glass, hairline edge, one luminous wave along the top that keeps the factory's time.
#include "lib.gdshaderinc"
uniform sampler2D scr : hint_screen_texture, filter_linear_mipmap, repeat_disable;
uniform vec2 size = vec2(400.0, 200.0); uniform float radius = 3.0; uniform vec4 tint : source_color = vec4(0.030, 0.044, 0.050, 0.80); uniform vec4 line : source_color = vec4(0.93, 0.86, 0.74, 0.30); uniform vec4 lit : source_color = vec4(1.0, 0.70, 0.38, 1.0); uniform float wave = 1.0; uniform float blur = 3.2; uniform float hover = 0.0; uniform float cut = 14.0;
float box(vec2 p, vec2 b){ vec2 q = abs(p) - b; float d = max(q.x, q.y); vec2 c = p * vec2(1.0, -1.0); float k = (c.x + c.y - (b.x + b.y - cut)) * 0.7071; return max(d, k); }
void fragment(){
	vec2 p = UV * size; vec2 h = size * 0.5; float d = box(p - h, h - 1.0); if (d > 1.0) discard;
	vec3 b = textureLod(scr, SCREEN_UV, blur).rgb; float lum = dot(b, vec3(0.3, 0.6, 0.1)); b = mix(b, vec3(lum), 0.25);
	vec3 c = mix(b * 0.55, tint.rgb, tint.a); float n = hash12(p + fract(TIME)) - 0.5; c += n * 0.010; c += line.rgb * 0.035 * pow(1.0 - UV.y, 3.0); c += lit.rgb * 0.06 * hover;
	float edge = smoothstep(1.2, 0.0, abs(d + 0.6)); c = mix(c, line.rgb, edge * line.a * (0.55 + 0.45 * (1.0 - UV.y)) + edge * hover * 0.5);
	if (wave > 0.0){ float x = p.x; float env = smoothstep(0.0, 60.0, x) * smoothstep(size.x, size.x - 120.0, x); float bt = exp(-fract(g_beat) * 2.6); float y = 7.0 + (sin(x * 0.055 - TIME * 2.2) * 1.8 + sin(x * 0.021 + TIME * 1.3) * 2.0) * env * (0.35 + bt * 0.55 + g_cadence * 0.6); float w = smoothstep(1.35, 0.0, abs(p.y - y)) * env; float run = smoothstep(0.12, 0.0, abs(fract(x / size.x - g_bar) - 0.5) - 0.38); c += mix(lit.rgb, vec3(0.35, 1.0, 0.85), clamp(g_cadence * 1.4, 0.0, 1.0)) * w * wave * (0.28 + 0.75 * run); }
	COLOR = vec4(c, smoothstep(0.8, -0.4, d) * COLOR.a);
}
