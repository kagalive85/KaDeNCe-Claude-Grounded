global uniform float g_day; global uniform float g_night; global uniform vec3 g_sun; global uniform vec3 g_suncol;
global uniform float g_beat; global uniform float g_bar; global uniform vec4 g_pulse; global uniform float g_wet;
global uniform vec3 g_wind; global uniform vec3 g_player; global uniform float g_cadence;
global uniform sampler2D g_noise : filter_linear_mipmap, repeat_enable;
float hash12(vec2 p){ vec3 q = fract(vec3(p.xyx) * .1031); q += dot(q, q.yzx + 33.33); return fract((q.x + q.y) * q.z); }
vec3 hash32(vec2 p){ vec3 q = fract(vec3(p.xyx) * vec3(.1031, .1030, .0973)); q += dot(q, q.yxz + 33.33); return fract((q.xxy + q.yzz) * q.zyx); }
// thin-film style spectrum, warm magenta through teal and gold
vec3 irid(float t){ return 0.5 + 0.5 * cos(6.28318 * (vec3(1.0, 0.92, 0.84) * t + vec3(0.02, 0.36, 0.60))); }
// expanding sonar ring from the Sounder
vec3 scan_ring(vec3 wp){
	if (g_pulse.w < 0.0) return vec3(0.0);
	float d = distance(wp, g_pulse.xyz); float r = g_pulse.w;
	float ring = smoothstep(9.0, 0.0, abs(d - r)); float tail = smoothstep(60.0, 0.0, r - d) * step(d, r) * 0.22;
	float lines = 0.5 + 0.5 * sin(d * 2.4); float f = exp(-r * 0.0042);
	return vec3(0.25, 1.0, 0.86) * (ring * 2.6 + tail * lines) * f;
}
