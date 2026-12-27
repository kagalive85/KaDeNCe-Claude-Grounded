shader_type spatial;
render_mode unshaded, blend_add, cull_back, depth_draw_never, shadows_disabled;
#include "lib.gdshaderinc"
uniform vec4 col : source_color = vec4(0.2, 0.9, 1.0, 1.0); uniform float solid = 0.0;
instance uniform float reveal = -1.0;
varying vec3 wp; varying vec3 op;
void vertex(){ wp = (MODEL_MATRIX * vec4(VERTEX, 1.0)).xyz; op = VERTEX; VERTEX += NORMAL * 0.02; }
void fragment(){
	float f = pow(1.0 - abs(dot(NORMAL, VIEW)), 1.6); float l = 0.5 + 0.5 * sin(wp.y * 26.0 - TIME * 5.0); float g = smoothstep(0.92, 1.0, max(fract(wp.x * 0.5), max(fract(wp.z * 0.5), fract(wp.y * 0.5)))); float b = exp(-fract(g_beat) * 3.0);
	float a = 0.10 + f * 0.75 + l * 0.05 + g * 0.18 + b * 0.10;
	if (reveal >= 0.0){ float r = reveal * 34.0; float d = op.y + 1.0 + length(op.xz) * 0.2; if (d < r - 3.0) discard; a = d > r ? 0.05 + f * 0.3 : 0.4 + 2.2 * smoothstep(3.0, 0.0, r - d); a *= 1.0 - reveal; }
	ALBEDO = col.rgb * a * col.a; ALPHA = 1.0;
}
