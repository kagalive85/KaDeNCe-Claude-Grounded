shader_type spatial;
render_mode unshaded, blend_add, cull_disabled, depth_draw_never;
#include "lib.gdshaderinc"
varying float l;
void vertex(){ l = UV.y; }
void fragment(){
	float f = pow(abs(dot(normalize(NORMAL), normalize(VIEW))), 1.6); float n = texture(g_noise, vec2(UV.x * 0.8, UV.y * 0.35 + TIME * 1.7)).r;
	float head = smoothstep(0.35, 1.0, l); ALBEDO = mix(vec3(1.0, 0.30, 0.08), vec3(1.0, 0.86, 0.66), head * head) * (2.5 + 12.0 * head * head); ALPHA = clamp(f * pow(l, 2.4) * (0.35 + n), 0.0, 1.0);
}
