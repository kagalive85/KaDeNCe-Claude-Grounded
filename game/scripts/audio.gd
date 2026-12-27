extends Node
## All sound. Score stems share one clock, and that clock drives the beat the whole game keeps.
const BPM := 96.0
const UIDB := {"hover": -20.0, "tick": -12.0, "click": -8.0, "select": -8.0, "open": -8.0, "back": -10.0, "deny": -9.0, "pickup": -9.0, "craft": -7.0, "craft_hit": -5.0, "deliver": -5.0}
var lib := {}                 # name -> [streams]
var pool := []
var pool_i := 0
var pool3 := []
var p3_i := 0
var vox: AudioStreamPlayer
var score: AudioStreamPlayer
var sync_: AudioStreamSynchronized
var stems := []               # names in order
var vol := {}                 # stem -> current gain 0..1
var want := {}
var cue: AudioStreamPlayer
var mode := "title"
var biome_i := 0
var danger := 0.0
var amb := {}                 # name -> player
var _t := 0.0
var _beat_n := -1
var _hear := []               # machines close enough to play
var _hear_t := 0.0
var _loops := {}              # building id -> player
var _duck := 1.0
var _seq := 0
const CHORD := {0: [0, 3, 7, 10, 12], 5: [5, 9, 12, 14, 17], 3: [3, 7, 10, 14, 15], -2: [-2, 2, 5, 9, 10]}   # semitones above D, the only notes the pipes agree on
# sixteen two-bar chords shared by every stem: root offset from D
const ROOTS := [0, 0, 5, 0, 3, -2, 0, 0, 5, 3, -2, 0, 3, 5, -2, 0]
const VOICE := {"crucible": ["n_gong", 0, 4], "fabricator": ["n_marimba", 0, 1], "duet": ["n_marimba", 12, 2], "foundry": ["n_gong", -12, 4], "kiln": ["n_pipe", 0, 4], "refinery": ["n_pipe", 0, 4], "decanter": ["n_pipe", 12, 2], "loom": ["n_kalimba", 0, 1], "quartet": ["n_piano", 0, 2], "lithograph": ["n_vibes", 12, 1], "confluence": ["n_vibes", 0, 2], "attune": ["n_glass", 0, 2], "collider": ["n_bass", 0, 4], "choir": ["n_voice", 0, 4], "bore1": ["n_bass", 0, 2], "bore2": ["n_bass", 0, 2], "bore3": ["n_bass", -12, 2], "burner": ["n_bass", 0, 4], "steamer": ["n_bass", -12, 4], "derrick": ["n_bass", 0, 4], "pump": ["n_kalimba", 0, 2]}

func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS; _buses(); _scan("res://assets/audio/sfx", "")
	for i in 20: var p := AudioStreamPlayer.new(); p.bus = "SFX"; add_child(p); pool.append(p)
	for i in 40: var p := AudioStreamPlayer3D.new(); p.bus = "SFX"; p.max_distance = 220.0; p.unit_size = 9.0; p.attenuation_filter_cutoff_hz = 6500.0; p.attenuation_filter_db = -18.0; p.panning_strength = 0.8; add_child(p); pool3.append(p)
	vox = AudioStreamPlayer.new(); vox.bus = "Voice"; add_child(vox); cue = AudioStreamPlayer.new(); cue.bus = "Music"; add_child(cue)
	score = AudioStreamPlayer.new(); score.bus = "Music"; add_child(score); sync_ = AudioStreamSynchronized.new()
	for f in _files("res://assets/audio/score"): stems.append(f.get_basename())
	sync_.stream_count = stems.size()
	for i in stems.size(): var s = load("res://assets/audio/score/%s.ogg" % stems[i]); s.loop = true; sync_.set_sync_stream(i, s); sync_.set_sync_stream_volume(i, -60.0); vol[stems[i]] = 0.0; want[stems[i]] = 0.0
	if stems.size() > 0: score.stream = sync_; score.play()
	for a in _files("res://assets/audio/amb"): var p := AudioStreamPlayer.new(); p.bus = "Amb"; var s = load("res://assets/audio/amb/" + a); s.loop = true; p.stream = s; p.volume_db = -60.0; add_child(p); amb[a.get_basename()] = [p, 0.0]
func _bus(n: String, to := "Master") -> int:
	var i := AudioServer.get_bus_index(n)
	if i < 0: AudioServer.add_bus(); i = AudioServer.bus_count - 1; AudioServer.set_bus_name(i, n); AudioServer.set_bus_send(i, to)
	return i
func _buses() -> void:
	var v := _bus("Voice"); var m := _bus("Music"); var x := _bus("SFX"); var a := _bus("Amb")
	var lim := AudioEffectHardLimiter.new(); lim.ceiling_db = -0.6; AudioServer.add_bus_effect(0, lim)
	for q in [[m, -26.0, 5.0], [a, -24.0, 3.0]]: var c := AudioEffectCompressor.new(); c.sidechain = "Voice"; c.threshold = q[1]; c.ratio = q[2]; c.attack_us = 30000.0; c.release_ms = 700.0; AudioServer.add_bus_effect(q[0], c)
	var lp := AudioEffectLowPassFilter.new(); lp.cutoff_hz = 20500.0; AudioServer.add_bus_effect(x, lp)
	var rv := AudioEffectReverb.new(); rv.room_size = 0.55; rv.damping = 0.6; rv.wet = 0.07; rv.dry = 1.0; rv.hipass = 0.25; AudioServer.add_bus_effect(x, rv)
	var eq := AudioEffectCompressor.new(); eq.threshold = -18.0; eq.ratio = 2.5; eq.gain = 3.0; AudioServer.add_bus_effect(v, eq)
func _files(d: String) -> Array:
	var o := []
	for f in ResourceLoader.list_directory(d): if f.ends_with(".ogg") and f not in o: o.append(f)
	o.sort(); return o
func _scan(d: String, _p: String) -> void:
	for f in _files(d):
		var n: String = f.get_basename(); var k := n.rstrip("0123456789") if n[-1].is_valid_int() and n[-2] == "~" else n; k = k.trim_suffix("~")
		if not lib.has(k): lib[k] = []
		lib[k].append(load(d + "/" + f))
func volumes() -> void:
	for q in [["Master", "master"], ["Music", "music"], ["SFX", "sfx"], ["Voice", "voice"], ["Amb", "amb"]]: var i := AudioServer.get_bus_index(q[0]); if i >= 0: AudioServer.set_bus_volume_db(i, linear_to_db(maxf(0.0001, float(G.set_[q[1]]))))

# ---------------------------------------------------------------- one-shots
func ui(n: String) -> void:
	if not lib.has(n): return
	var p: AudioStreamPlayer = pool[pool_i]; pool_i = (pool_i + 1) % pool.size(); var l: Array = lib[n]; p.stream = l[randi() % l.size()]; p.volume_db = UIDB.get(n, -4.0); p.pitch_scale = randf_range(0.985, 1.015) if n in ["tick", "hover", "click"] else 1.0; p.play()
func at(n: String, pos: Vector3, db := 0.0, pitch := 1.0) -> void:
	if not lib.has(n): return
	var p: AudioStreamPlayer3D = pool3[p3_i]; p3_i = (p3_i + 1) % pool3.size(); var l: Array = lib[n]; p.stream = l[randi() % l.size()]; p.global_position = pos; p.volume_db = db; p.pitch_scale = pitch * (randf_range(0.96, 1.04) if not n.begins_with("n_") and n not in ["note", "bell"] else 1.0); p.max_distance = 1800.0 if n in ["voice_leviathan", "gate", "bell", "ignite"] else 220.0; p.unit_size = 60.0 if p.max_distance > 300.0 else 9.0; p.play()
func step(pl: Player, run: bool) -> void:
	var g := "st_grass"; var p := pl.global_position; var c := pl.get_last_slide_collision(); var w: float = G.world.water_level(p.x, p.z)
	if p.y < w + 0.1: g = "st_water"
	elif c and c.get_collider() and c.get_collider().has_meta("fid"): g = "st_metal" if G.fac.nodes.has(int(c.get_collider().get_meta("fid"))) and G.fac.nodes[int(c.get_collider().get_meta("fid"))].b not in ["floor", "floor4", "ramp2", "ramp4", "stairs"] else "st_stone"
	elif c and c.get_collider() and c.get_collider().has_meta("ruin"): g = "st_stone"
	else: g = ["st_grass", "st_stone", "st_stone", "st_mud", "st_sand", "st_sand", "st_mud", "st_snow", "st_stone"][G.world.k.biome(p.x, p.z)]
	at(g, p, -13.0 + (4.0 if run else 0.0) - (6.0 if G.has("x:quiet") else 0.0), randf_range(0.92, 1.08))
func loop3d(n: String, node: Node3D) -> AudioStreamPlayer3D:
	var p := AudioStreamPlayer3D.new(); p.bus = "SFX"; p.unit_size = 8.0; p.max_distance = 160.0
	if lib.has(n): var s = lib[n][0]; if s is AudioStreamOggVorbis: s.loop = true; p.stream = s; p.autoplay = true
	node.add_child(p); return p
func voice(k: String, delay := 0.0) -> float:
	var f := "res://assets/voice/%s.ogg" % k
	if not ResourceLoader.exists(f): return 0.0
	var s: AudioStream = load(f); vox.stream = s
	if delay > 0.0: _later(s, delay)
	else: vox.play()
	return s.get_length()
func _later(s: AudioStream, d: float) -> void:
	await get_tree().create_timer(d).timeout
	if vox.stream == s: vox.play()
func voice_stop() -> void: vox.stop(); vox.stream = null
func duck_music(_x: float) -> void: pass

# ---------------------------------------------------------------- score
func biome(b: int) -> void: biome_i = b
func scene(n: String) -> void:
	mode = n; var f := {"title": "title", "cut_intro": "intro", "cut_phase1": "rise", "cut_phase2": "rise", "cut_phase3": "gates", "cut_fermata": "gates", "cut_phase4": "reveal", "cut_end_metronome": "end_metronome", "cut_end_dacapo": "end_dacapo", "cut_end_fermata": "end_fermata", "credits": "title", "death": "death"}.get(n, "") as String; var p := "res://assets/audio/cue/%s.ogg" % f
	var tw := create_tween()
	if f != "" and ResourceLoader.exists(p):
		var s = load(p); s.loop = n in ["title", "credits"]
		if cue.playing: tw.tween_property(cue, "volume_db", -50.0, 0.8)
		tw.tween_callback(_cue.bind(s))
	else:
		tw.tween_property(cue, "volume_db", -60.0, 5.0); tw.tween_callback(cue.stop)
func _cue(s: AudioStream) -> void: cue.stream = s; cue.volume_db = 0.0; cue.play()
func _process(dt: float) -> void:
	if G.atmos == null: return
	if stems.size() > 0 and score.playing:
		var t := score.get_playback_position() + AudioServer.get_time_since_last_mix() - AudioServer.get_output_latency(); var b := t * BPM / 60.0; var cur: float = G.atmos.beat; var n := 256.0
		if absf(fposmod(b - cur + n * 0.5, n) - n * 0.5) > 0.3: G.atmos.beat = b
		else: G.atmos.beat = cur + (fposmod(b - cur + n * 0.5, n) - n * 0.5) * 0.08
	var playing: bool = G.main.playing and mode == "game"; _mix(dt, playing)
	if playing and not get_tree().paused: _machines(dt); _places(dt)
	else: for a in amb: _fade(a, 0.35 if a == "wind" and mode == "title" else 0.0, dt)
func _mix(dt: float, on: bool) -> void:
	for s in want: want[s] = 0.0
	if on:
		var night: float = clampf((absf(G.atmos.day - 0.5) - 0.24) * 14.0, 0, 1); var cad: float = clampf(float(G.flags.get("cad", 0.0)) * 1.3, 0, 1); var busy := clampf(_hear.size() / 14.0, 0.0, 1.0); var th := false
		for b in G.main.fauna.beasts: if is_instance_valid(b) and not b.d.has("good") and b.get("st") in ["chase", "attack", "wind"] and b.global_position.distance_to(G.player.global_position) < 60.0: th = true
		danger = move_toward(danger, 1.0 if th else 0.0, dt * (0.9 if th else 0.12))
		# breathing room: the lead drops out for stretches so the world can be heard
		var ph := fposmod(G.play_time, 420.0); var lead := 1.0 if ph < 170.0 else 0.0
		want["pad%d" % biome_i] = 0.8 * (1.0 - danger * 0.6); want["lead%d" % biome_i] = lead * 0.75 * (1.0 - danger) * (1.0 - busy * 0.35); want["night"] = night * 0.5 * (1.0 - danger); want["pulse"] = busy * 0.65 * (1.0 - danger); want["works"] = busy * cad * 0.9 * (1.0 - danger); want["danger"] = danger * 0.95
	for i in stems.size():
		var s: String = stems[i]; vol[s] = move_toward(vol[s], want.get(s, 0.0), dt * (0.7 if s == "danger" else 0.16)); sync_.set_sync_stream_volume(i, linear_to_db(maxf(vol[s], 0.001)))
func _fade(a: String, v: float, dt: float) -> void:
	var q: Array = amb[a]; q[1] = move_toward(q[1], v, dt * 0.35); q[0].volume_db = linear_to_db(maxf(q[1], 0.0008))
	if q[1] > 0.002 and not q[0].playing: q[0].play(randf() * 10.0)
	elif q[1] <= 0.002 and q[0].playing: q[0].stop()
func _places(dt: float) -> void:
	var p: Vector3 = G.player.cam.global_position; var w: PackedFloat32Array = G.world.k.weights(p.x, p.z); var night: float = clampf((absf(G.atmos.day - 0.5) - 0.24) * 14.0, 0, 1); var under: bool = G.atmos.under > 0.5; var k := 0.15 if under else 1.0; var alt := clampf((p.y - 60.0) / 250.0, 0, 1); var shore: float = clampf(1.0 - absf(p.y - G.world.water_level(p.x, p.z)) / 9.0, 0.0, 1.0)
	var v := {"wind": (0.22 + alt * 0.5 + G.atmos.storm * 0.4 + w[7] * 0.35) * k, "rain": clampf(G.atmos.storm * 1.4 - 0.4, 0, 1) * 0.8 * k, "day": (w[0] + w[4] * 0.5) * (1.0 - night) * 0.45 * k, "night": (w[0] + w[2] * 0.6 + w[3] * 0.5) * night * 0.5 * k, "pipes": w[1] * 0.6 * k, "fen": w[3] * 0.6 * k, "velvet": w[6] * 0.6 * k, "kiln": w[5] * 0.6 * k, "glass": (w[4] + w[2]) * 0.4 * k, "fermata": w[8] * 0.7 * k, "shore": shore * 0.45 * k, "under": 0.9 if under else 0.0}
	for a in amb: _fade(a, v.get(a, 0.0), dt)
	var lp := AudioServer.get_bus_effect(AudioServer.get_bus_index("SFX"), 0) as AudioEffectLowPassFilter
	if lp: lp.cutoff_hz = lerpf(lp.cutoff_hz, 700.0 if under else 20500.0, 1.0 - exp(-dt * 6.0))

# ---------------------------------------------------------------- the factory as an instrument
func _machines(dt: float) -> void:
	_hear_t -= dt; var p: Vector3 = G.player.cam.global_position
	if _hear_t <= 0.0: _hear_t = 0.5; _hear = G.fac.sim.performers(p, 70.0, 28); _hums(p)
	var n := int(floor(G.atmos.beat * 4.0))
	if n == _beat_n: return
	_beat_n = n; var bar := int(floor(G.atmos.beat / 8.0)) % 16; var root: int = ROOTS[bar]; var played := 0
	for h in _hear:
		if played >= 6: break
		if h[2] < 0.12 or not VOICE.has(h[1]): continue
		var v: Array = VOICE[h[1]]; var div: int = int(v[2]) * 2; var ph: int = int(h[0]) * 5 % (div * 2)
		if n % (div * 2) != ph and not (h[4] >= 200.0 and n % div == ph % div): continue
		var ch: Array = CHORD[root]; var semi: int = int(v[1]) + int(ch[[0, 2, 4, 1, 3, 2, 4, 1][(int(h[0]) + n / (div * 2)) % 8]]); at(v[0], h[3], -15.0 + 9.0 * h[2], pow(2.0, semi / 12.0)); played += 1
const HUM := {"machine": "l_machine", "miner": "l_drill", "gen": "l_furnace", "geo": "l_steam", "pump": "l_pump", "well": "l_pump", "battery": "l_electric", "mast": "l_electric", "conductor": "l_choir", "plumb": "l_electric", "sink": "l_choir", "hub": "l_hub"}
func _hums(p: Vector3) -> void:
	var c := []
	for id in G.fac.near: var n = G.fac.nodes.get(id); if n and n.has("root") and n.st.x == 1.0 and HUM.has(G.fac.kind(n.b)): c.append([n.root.position.distance_squared_to(p), id])
	c.sort_custom(func(a, b): return a[0] < b[0]); var keep := {}
	for q in c.slice(0, 9):
		if q[0] > 45.0 * 45.0: continue
		keep[q[1]] = true
		if not _loops.has(q[1]): var n = G.fac.nodes[q[1]]; var l := loop3d({"crucible": "l_furnace", "foundry": "l_furnace", "kiln": "l_furnace", "refinery": "l_pump", "decanter": "l_pump"}.get(n.b, HUM[G.fac.kind(n.b)]), n.root); l.unit_size = 3.2; l.max_distance = 46.0; l.position.y = 2.0; l.volume_db = -11.0; l.pitch_scale = 0.94 + (int(q[1]) % 7) * 0.02; _loops[q[1]] = l; if l.stream: l.play(randf() * 3.0)
	for id in _loops.keys(): if not keep.has(id): if is_instance_valid(_loops[id]): _loops[id].queue_free(); _loops.erase(id)
