extends RefCounted

# Synthesize once on entry. The two surf layers share samples but run at
# different speeds, so the wind and backwash drift past one another.
const RATE := 11025
var _players := {}
var _rng := RandomNumberGenerator.new()
var _last_step := -1
var _previous := ""
var _bearing := 0.0
var _focus := 0.0
var _pressed := false
var _cooldown := 0.0


func _clip(kind: String, seconds: float) -> AudioStreamWAV:
	var count := roundi(RATE * seconds)
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	var low := 0.0
	var mid := 0.0
	for i in count:
		var t := float(i) / RATE
		var noise := _rng.randf_range(-1.0, 1.0)
		low += (noise - low) * 0.076
		mid += (noise - mid) * 0.41
		var x := 0.0
		match kind:
			"surf":
				var swell := 0.5 - 0.5 * cos(TAU * t / seconds)
				x = (1.7 * low + 0.32 * (mid - low)) * (0.25 + 0.7 * swell)
			"step":
				x = 0.58 * sin(t * (840.0 - 950.0 * t)) * exp(-26.0 * t) + mid * exp(-39.0 * t)
			"gear", "switch":
				x = mid * exp(-95.0 * t) + 0.32 * sin(12300.0 * t) * exp(-65.0 * t)
				if kind == "switch":
					x += 0.31 * sin(1810.0 * t) * exp(-43.0 * t)
			"berth":
				# A fender bump followed by the wet rope sliding on the post.
				x = 0.63 * sin(t * 442.0) * exp(-14.0 * t)
				x += (mid + low) * 0.57 * smoothstep(0.08, 0.21, t) * (1.0 - smoothstep(0.21, seconds, t))
		var edge := minf(t, float(count - 1 - i) / RATE)
		x *= smoothstep(0.0, 0.019 if kind == "surf" else 0.001, edge)
		bytes.encode_s16(i * 2, roundi(clampf(x, -1.0, 1.0) * 32767.0))
	var clip := AudioStreamWAV.new()
	clip.format = AudioStreamWAV.FORMAT_16_BITS
	clip.mix_rate = RATE
	clip.data = bytes
	if kind == "surf":
		clip.loop_mode = AudioStreamWAV.LOOP_FORWARD
		clip.loop_end = count
	return clip


func _add(g, key: String, clip: AudioStreamWAV):
	var node := AudioStreamPlayer.new()
	node.name = "Beacon_" + key
	node.stream = clip
	node.volume_db = -50.0
	g.add_child(node)
	_players[key] = node


func mount(g):
	release()
	if AudioServer.get_driver_name() == "Dummy" or int(g.s.get("soundscape", 1)) == 0:
		return
	var args := OS.get_cmdline_user_args()
	if "--auto" in args or "--visual" in args or (g.testing and "--smoke" not in args):
		return
	_rng.seed = 1836
	var bed := _clip("surf", 4.63)
	_add(g, "wind", bed)
	_add(g, "wash", bed)
	_add(g, "step", _clip("step", 0.23))
	_add(g, "gear", _clip("gear", 0.078))
	_add(g, "switch", _clip("switch", 0.14))
	_add(g, "berth", _clip("berth", 0.66))


func _bed(node: AudioStreamPlayer, level: float, speed: float, dt: float):
	if node.stream_paused:
		node.stream_paused = false
	if not node.playing:
		node.pitch_scale = speed
		node.play()
	node.volume_db = move_toward(node.volume_db, level, dt * 42.0)


func _sound(key: String, level: float, speed: float):
	var node: AudioStreamPlayer = _players[key]
	node.volume_db = level
	node.pitch_scale = speed
	node.play()


func sync(m, dt: float):
	if _players.is_empty():
		return
	if m.paused or m.muted or m.leaving or m.mode == "pause":
		freeze()
		return
	var duck := -10.0 if m.radio_time > 0.0 else 0.0
	var outside: bool = m.camera_mode in ["sea", "gallery"]
	_bed(_players.wind, (-26.0 if outside else -36.0) + duck, 1.0, dt)
	_bed(_players.wash, (-23.0 if outside else -29.0) + duck, 0.57, dt)
	_cooldown = maxf(0.0, _cooldown - dt)
	var foot := floori(m.climb * 12.0)
	if m.mode == "climb" and foot != _last_step:
		_sound("step", -19.0, 1.06 if foot % 2 else 0.93)
	_last_step = foot if m.mode == "climb" else -1
	var s: Dictionary = m.s
	if m.mode == "watch" and _previous != "":
		if s.phase == "docked" and _previous == "return":
			_sound("berth", -16.0 + duck, 1.0)
		if s.pressed != _pressed:
			_sound("switch", -19.0 + duck, 0.89 if s.pressed else 1.14)
		var moved := absf(wrapf(s.bearing - _bearing, -180.0, 180.0)) + absf(s.focus - _focus)
		if s.phase in ["find", "aim", "signal"] and _previous == s.phase and moved >= 0.2 and _cooldown == 0.0:
			_sound("gear", -24.0 + duck, _rng.randf_range(0.81, 1.08))
			_cooldown = 0.11
	_previous = s.phase if m.mode == "watch" else ""
	_pressed = s.pressed
	_bearing = s.bearing
	_focus = s.focus


func freeze():
	_previous = ""
	for key in _players:
		var node: AudioStreamPlayer = _players[key]
		if not is_instance_valid(node): continue
		if key in ["wind", "wash"]:
			node.stream_paused = true
			node.volume_db = -50.0
		elif node.playing:
			node.stop()


func release():
	for node in _players.values():
		if is_instance_valid(node):
			node.stop()
			node.queue_free()
	_players.clear()
	_previous = ""
	_last_step = -1
	_cooldown = 0.0
