shader_type canvas_item;
uniform sampler2D scr : hint_screen_texture, filter_linear, repeat_disable;
uniform float ca = 0.7; uniform float vig = 0.36; uniform float grain = 0.032; uniform float sharp = 0.22; uniform vec3 lift = vec3(0.0); uniform vec3 gain = vec3(1.0); uniform float satv = 1.06; uniform float hurt = 0.0; uniform float under = 0.0; uniform float dream = 0.0; uniform float fade = 0.0; uniform vec3 fade_col : source_color = vec3(0.0); uniform float bars = 0.0; uniform float glitch = 0.0;
float h(vec2 p){ vec3 q = fract(vec3(p.xyx) * .1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
void fragment(){
	vec2 uv = SCREEN_UV, px = SCREEN_PIXEL_SIZE; vec2 c = uv - 0.5; float r2 = dot(c, c);
	if (under > 0.0) uv += vec2(sin(uv.y * 22.0 + TIME * 1.7), cos(uv.x * 19.0 + TIME * 1.4)) * 0.0026 * under;
	if (glitch > 0.0){ float b = floor(uv.y * 40.0); uv.x += (h(vec2(b, floor(TIME * 18.0))) - 0.5) * 0.06 * glitch * step(0.72, h(vec2(b * 1.7, floor(TIME * 11.0)))); }
	vec2 o = c * r2 * ca * 0.018 + c * dream * 0.006; vec3 m = texture(scr, uv).rgb; vec3 col = vec3(texture(scr, uv + o).r, m.g, texture(scr, uv - o).b);
	vec3 bl = (texture(scr, uv + vec2(px.x, 0.0)).rgb + texture(scr, uv - vec2(px.x, 0.0)).rgb + texture(scr, uv + vec2(0.0, px.y)).rgb + texture(scr, uv - vec2(0.0, px.y)).rgb) * 0.25; col += clamp((m - bl) * sharp * 2.4, -0.06, 0.06);
	if (dream > 0.0){ vec3 s = vec3(0.0); for (int i = 1; i < 8; i++) s += texture(scr, uv - c * float(i) * 0.014 * dream).rgb; col = mix(col, max(col, s / 7.0), 0.65 * dream); }
	float l = dot(col, vec3(0.2126, 0.7152, 0.0722)); col = mix(vec3(l), col, satv); col = col * gain + lift * (1.0 - l);
	col *= 1.0 - vig * smoothstep(0.12, 0.62, r2 * 1.35); col += (h(uv / px + fract(TIME) * 431.0) - 0.5) * grain * (1.1 - l);
	col = mix(col, vec3(0.75, 0.05, 0.04) * (0.4 + l), hurt * smoothstep(0.06, 0.4, r2)); col = mix(col, col * vec3(0.45, 0.85, 0.9), under * 0.8);
	if (bars > 0.0 && abs(c.y) > 0.5 - 0.115 * bars) col = vec3(0.0);
	COLOR = vec4(mix(col, fade_col, fade), 1.0);
}
