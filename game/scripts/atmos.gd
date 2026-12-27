class_name Atmos extends Node3D
## Sun, sky, fog, weather and per-biome grading.
var env: Environment
var we: WorldEnvironment
var sun: DirectionalLight3D
var shine: DirectionalLight3D
var sky_mat: ShaderMaterial
var cam_attr: CameraAttributesPractical
var post: ColorRect
var world: World
var night := 0.0
var day := 0.36          # 0 midnight, 0.5 noon
var day_len := 1800.0
var running := true
var storm := 0.0
var storm_to := 0.0
var _next_weather := 240.0
var cur := {}
var under := 0.0
var beat := 0.0
var bpm := 96.0
var rain: GPUParticles3D
var motes: GPUParticles3D
var flash := 0.0
var exposure := 1.0
var space := false      # cutscenes in orbit light themselves
# zenith, horizon, haze, fog colour, fog density, volumetric density, cloud cover, gain, aurora, mote colour
const P := [
	["0f3a4a", "c98f70", "e8a070", "a88a80", 0.00055, 0.010, 0.44, "fff8f0", 0.0, "ffd8a0"],
	["12283a", "8a9aa4", "c0b0a0", "7f8f98", 0.00095, 0.018, 0.58, "f0f6ff", 0.1, "c0d8e8"],
	["2a1f4e", "c88ab4", "f0a0b0", "a884a8", 0.00060, 0.010, 0.38, "fff4ff", 0.2, "f0a0ff"],
	["1a2f28", "a08a4a", "d09a48", "7a7440", 0.00220, 0.045, 0.62, "fff6e0", 0.0, "ffb050"],
	["2c5a78", "ecd0c0", "ffd0b8", "e0c4b8", 0.00050, 0.007, 0.30, "ffffff", 0.0, "ffffff"],
	["3a2030", "d07a4a", "ff8040", "b06a48", 0.00110, 0.024, 0.46, "fff0e0", 0.0, "ff7030"],
	["180f34", "7a4a80", "b06090", "583a68", 0.00230, 0.050, 0.60, "f6f0ff", 0.0, "c080ff"],
	["123050", "a8c4e0", "e0d0e0", "9ab4d0", 0.00085, 0.020, 0.50, "f2f8ff", 1.0, "ffffff"],
	["10202c", "b89a78", "ffc890", "94846e", 0.00065, 0.014, 0.24, "fffaf0", 0.5, "80ffe8"]]

func setup(w: World) -> void:
	world = w
	sky_mat = DB.sm("sky")
	var sky := Sky.new(); sky.sky_material = sky_mat; sky.radiance_size = Sky.RADIANCE_SIZE_256; sky.process_mode = Sky.PROCESS_MODE_REALTIME
	env = Environment.new()
	env.background_mode = Environment.BG_SKY; env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY; env.ambient_light_sky_contribution = 1.0
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX; env.tonemap_exposure = 1.12; env.tonemap_white = 6.0
	env.glow_enabled = true; env.glow_intensity = 0.75; env.glow_strength = 1.05; env.glow_bloom = 0.05; env.glow_hdr_threshold = 1.05; env.glow_blend_mode = Environment.GLOW_BLEND_MODE_SOFTLIGHT if false else Environment.GLOW_BLEND_MODE_SCREEN
	for i in 7: env.set_glow_level(i, [0.0, 0.5, 0.8, 0.8, 0.6, 0.45, 0.3][i])
	env.ssao_enabled = true; env.ssao_radius = 1.6; env.ssao_intensity = 2.4; env.ssao_power = 1.6
	env.ssil_enabled = true; env.ssil_radius = 5.0; env.ssil_intensity = 0.9
	env.ssr_enabled = true; env.ssr_max_steps = 56; env.ssr_fade_in = 0.2; env.ssr_fade_out = 1.6
	env.sdfgi_enabled = true; env.sdfgi_cascades = 6; env.sdfgi_min_cell_size = 0.35; env.sdfgi_use_occlusion = true; env.sdfgi_bounce_feedback = 0.45; env.sdfgi_energy = 1.0; env.sdfgi_read_sky_light = true
	env.fog_enabled = true; env.fog_mode = Environment.FOG_MODE_EXPONENTIAL; env.fog_sky_affect = 0.0; env.fog_aerial_perspective = 0.35; env.fog_sun_scatter = 0.25; env.fog_height = 60.0; env.fog_height_density = 0.0006
	env.volumetric_fog_enabled = true; env.volumetric_fog_length = 220.0; env.volumetric_fog_detail_spread = 2.2; env.volumetric_fog_gi_inject = 0.7; env.volumetric_fog_anisotropy = 0.35; env.volumetric_fog_ambient_inject = 0.35; env.volumetric_fog_sky_affect = 0.0
	env.adjustment_enabled = true; env.adjustment_contrast = 1.06; env.adjustment_saturation = 1.08
	we = WorldEnvironment.new(); we.environment = env
	cam_attr = CameraAttributesPractical.new(); cam_attr.auto_exposure_enabled = false; cam_attr.auto_exposure_scale = 0.42; cam_attr.auto_exposure_speed = 0.7; cam_attr.auto_exposure_min_sensitivity = 60.0; cam_attr.auto_exposure_max_sensitivity = 520.0
	we.camera_attributes = cam_attr; add_child(we)
	sun = DirectionalLight3D.new(); sun.shadow_enabled = true; sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS; sun.directional_shadow_max_distance = 420.0; sun.directional_shadow_split_1 = 0.05; sun.directional_shadow_split_2 = 0.16; sun.directional_shadow_split_3 = 0.42; sun.directional_shadow_blend_splits = true; sun.shadow_bias = 0.06; sun.shadow_normal_bias = 1.6; sun.light_angular_distance = 0.6; sun.light_volumetric_fog_energy = 1.4; add_child(sun)
	shine = DirectionalLight3D.new(); shine.light_color = Color("7ab0c8"); shine.light_energy = 0.0; shine.shadow_enabled = false; shine.light_volumetric_fog_energy = 0.8; add_child(shine)
	shine.look_at_from_position(Vector3.ZERO, -Vector3(-0.55, 0.62, -0.62))
	_particles()
	apply(1.0)

func _quad(c: Color, s: Vector2, e := 1.0) -> QuadMesh:
	var q := QuadMesh.new(); q.size = s; var m := StandardMaterial3D.new(); m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED; m.albedo_color = c; m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA; m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES; m.emission_enabled = e > 1.0; m.emission = c; m.emission_energy_multiplier = e; m.vertex_color_use_as_albedo = true
	var g := GradientTexture2D.new(); g.fill = GradientTexture2D.FILL_RADIAL; g.fill_from = Vector2(0.5, 0.5); g.fill_to = Vector2(0.5, 0.0); var gr := Gradient.new(); gr.set_color(0, Color.WHITE); gr.set_color(1, Color(1, 1, 1, 0)); g.gradient = gr; m.albedo_texture = g; q.material = m; return q
func _particles() -> void:
	motes = GPUParticles3D.new(); motes.amount = 420; motes.lifetime = 9.0; motes.preprocess = 6.0; motes.visibility_aabb = AABB(Vector3(-40, -20, -40), Vector3(80, 40, 80)); motes.local_coords = false
	var pm := ParticleProcessMaterial.new(); pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; pm.emission_box_extents = Vector3(32, 10, 32); pm.gravity = Vector3(0.1, 0.03, 0); pm.turbulence_enabled = true; pm.turbulence_noise_strength = 0.7; pm.turbulence_noise_scale = 3.0; pm.scale_min = 0.4; pm.scale_max = 1.3
	var g := Gradient.new(); g.set_color(0, Color(1, 1, 1, 0)); g.add_point(0.3, Color(1, 1, 1, 0.8)); g.set_color(g.get_point_count() - 1, Color(1, 1, 1, 0)); var gt := GradientTexture1D.new(); gt.gradient = g; pm.color_ramp = gt
	motes.process_material = pm; motes.draw_pass_1 = _quad(Color.WHITE, Vector2(0.05, 0.05), 3.0); add_child(motes)
	rain = GPUParticles3D.new(); rain.amount = 3200; rain.lifetime = 1.1; rain.visibility_aabb = AABB(Vector3(-40, -30, -40), Vector3(80, 60, 80)); rain.emitting = false; rain.local_coords = false
	var rm := ParticleProcessMaterial.new(); rm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_BOX; rm.emission_box_extents = Vector3(24, 1, 24); rm.direction = Vector3(0.12, -1, 0.05); rm.spread = 2.0; rm.initial_velocity_min = 24.0; rm.initial_velocity_max = 30.0; rm.gravity = Vector3(0, -6, 0)
	rain.process_material = rm; var rq := _quad(Color(0.75, 0.85, 0.95, 0.30), Vector2(0.014, 0.75)); (rq.material as StandardMaterial3D).billboard_mode = BaseMaterial3D.BILLBOARD_FIXED_Y; rain.draw_pass_1 = rq; add_child(rain)

func _process(dt: float) -> void:
	if running: day = fposmod(day + dt / day_len * (1.0 if absf(day - 0.5) < 0.27 else 1.7), 1.0)
	beat += dt * bpm / 60.0
	RenderingServer.global_shader_parameter_set("g_beat", fposmod(beat, 1.0))
	RenderingServer.global_shader_parameter_set("g_bar", fposmod(beat * 0.25, 1.0))
	_next_weather -= dt
	if _next_weather < 0.0: storm_to = 0.0 if storm_to > 0.0 else randf_range(0.5, 1.0); _next_weather = randf_range(90, 200) if storm_to > 0.0 else randf_range(360, 900)
	storm = move_toward(storm, storm_to, dt * 0.03)
	if not space: apply(1.0 - exp(-dt * 0.6))

func _mix(k: PackedFloat32Array) -> Dictionary:
	var o := {"z": Color(0, 0, 0), "h": Color(0, 0, 0), "a": Color(0, 0, 0), "f": Color(0, 0, 0), "d": 0.0, "v": 0.0, "c": 0.0, "g": Color(0, 0, 0), "au": 0.0, "m": Color(0, 0, 0)}
	for i in 9:
		var w: float = k[i]
		if w <= 0.0: continue
		var p = P[i]
		o.z += Color(p[0]) * w; o.h += Color(p[1]) * w; o.a += Color(p[2]) * w; o.f += Color(p[3]) * w; o.d += p[4] * w; o.v += p[5] * w; o.c += p[6] * w; o.g += Color(p[7]) * w; o.au += p[8] * w; o.m += Color(p[9]) * w
	return o
func apply(t: float) -> void:
	var cp := world.focus
	var m := _mix(world.k.weights(cp.x, cp.z))
	if cur.is_empty(): cur = m
	else: for k in m: cur[k] = lerp(cur[k], m[k], t)
	var a := (day - 0.25) * TAU; var dir := Vector3(cos(a) * 0.92, sin(a), 0.38 + 0.2 * cos(a)).normalized(); var up := dir.y
	night = smoothstep(0.06, -0.16, up); var gold := smoothstep(0.42, 0.02, up) * smoothstep(-0.14, 0.03, up)
	var sc := Color(1.0, 0.93, 0.84).lerp(Color(1.0, 0.46, 0.20), gold)
	RenderingServer.global_shader_parameter_set("g_sun", dir); RenderingServer.global_shader_parameter_set("g_suncol", Vector3(sc.r, sc.g, sc.b) * lerpf(1.0, 0.35, storm)); RenderingServer.global_shader_parameter_set("g_night", night); RenderingServer.global_shader_parameter_set("g_day", day)
	RenderingServer.global_shader_parameter_set("g_player", cp); RenderingServer.global_shader_parameter_set("g_wet", storm); RenderingServer.global_shader_parameter_set("g_wind", Vector3(0.9, 0.5 + storm * 1.4, 0.45))
	sun.look_at_from_position(Vector3.ZERO, -dir, Vector3.UP if absf(up) < 0.98 else Vector3.RIGHT)
	sun.light_color = sc; sun.light_energy = smoothstep(-0.05, 0.16, up) * 2.6 * lerpf(1.0, 0.3, storm); sun.visible = sun.light_energy > 0.01
	shine.light_energy = 0.34 * night * lerpf(1.0, 0.5, storm)
	var z: Color = cur.z.lerp(cur.z * 0.16 + Color(0.004, 0.008, 0.02), night); var h: Color = cur.h.lerp(cur.a, gold * 0.6).lerp(cur.f * 0.12 + Color(0.01, 0.02, 0.035), night); var hz: Color = cur.a.lerp(Color(1.0, 0.42, 0.18), gold * 0.6).lerp(cur.f * 0.18, night)
	var gr := Color(0.38, 0.42, 0.46) * lerpf(1.0, 0.2, night); z = z.lerp(gr * 0.6, storm * 0.6); h = h.lerp(gr, storm * 0.65)
	for q in [["zenith", z], ["horizon", h], ["haze", hz]]: var cc: Color = q[1].srgb_to_linear() if false else q[1]; sky_mat.set_shader_parameter(q[0], Vector3(cc.r * cc.r, cc.g * cc.g, cc.b * cc.b) * 1.25)
	sky_mat.set_shader_parameter("cover", cur.c); sky_mat.set_shader_parameter("aurora", cur.au); sky_mat.set_shader_parameter("storm", storm)
	var fc: Color = cur.f.lerp(hz, gold * 0.5).lerp(cur.f * 0.13 + Color(0.008, 0.016, 0.03), night).lerp(gr, storm * 0.5)
	env.fog_light_color = fc; env.fog_density = cur.d * 0.5 * (1.0 + storm * 1.6 + gold * 0.5); env.fog_light_energy = 0.8 + flash * 3.0
	env.volumetric_fog_density = cur.v * 0.16 * (1.0 + storm + gold * 0.7 + night * 0.5); env.volumetric_fog_albedo = fc.lerp(Color.WHITE, 0.55); env.volumetric_fog_emission = cur.f * 0.012 * night
	if under > 0.0: env.fog_density = 0.055; env.fog_light_color = Color(0.03, 0.20, 0.22) * (1.0 - night * 0.8)
	env.ambient_light_energy = lerpf(0.9, 1.1, night); env.tonemap_exposure = exposure * lerpf(lerpf(0.92, 1.12, gold), 2.1, night) * lerpf(1.0, 1.25, storm)
	flash = move_toward(flash, 0.0, get_process_delta_time() * 4.0)
	if storm > 0.6 and randf() < 0.0012: flash = 1.0
	rain.global_position = cp + Vector3(0, 14, 0); rain.emitting = storm > 0.35 and under <= 0.0; rain.amount_ratio = clampf(storm, 0.1, 1.0)
	motes.global_position = cp; var mc: Color = cur.m; ((motes.draw_pass_1 as QuadMesh).material as StandardMaterial3D).emission = mc; ((motes.draw_pass_1 as QuadMesh).material as StandardMaterial3D).emission_energy_multiplier = 1.0 + 4.0 * night
	if post:
		var pm: ShaderMaterial = post.material; pm.set_shader_parameter("gain", Vector3(cur.g.r, cur.g.g, cur.g.b)); pm.set_shader_parameter("under", under)
