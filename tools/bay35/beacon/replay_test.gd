extends SceneTree

# From the worktree, using the same temporary HOME as test.gd:
# "$engine" --headless --audio-driver Dummy --quit-after 5700 -s tools/bay35/beacon/replay_test.gd -- --smoke --coast
const Rule = preload("res://scripts/features/bay35/beacon/rules/watch.gd")
const Replay = preload("res://scripts/features/bay35/beacon/review.gd")
const EXPECTED = 4539
const SAMPLES = 500
const REEF = Vector2(0.0, -32.0)
var checks := 0
var failures := 0

func verify(condition, context):
	checks += 1
	if not condition:
		failures += 1
		if failures <= 12:
			printerr("FAIL beacon replay #", checks, " ", context)

func record_arrival(rule, replay, leg):
	var state = rule.s
	var label = "shift=%d leg=%d " % [state.shift, leg]
	rule.select(state.target)
	var boat = state.boats[state.target]
	rule.adjust(boat.bearing - state.bearing, boat.distance - state.focus)
	rule.step(1.5)
	for i in state.pattern.size():
		var beat = state.pattern[i]
		verify(rule.press(), label + "press beat %d (%s)" % [i, beat])
		rule.step(.6 if beat == "short" else 1.6)
		verify(rule.release_signal(), label + "release beat %d (%s)" % [i, beat])
	verify(state.phase == "return", label + "expected return, got " + state.phase)
	replay.begin(state)
	# Variable frame times force interpolation between recorded samples.
	for n in 1000:
		rule.step(.01 + .005 * (n % 3))
		replay.record(state)
		if state.phase == "docked":
			break
	verify(rule.confirm(), label + "sign arrival")

func inspect_replay(state, replay):
	var label = "shift=%d " % state.shift
	verify(state.phase == "done", label + "expected done, got " + state.phase)
	verify(absf(replay.duration - 7.0 * state.proof.size()) < .08,
		label + "duration=%s logs=%d" % [replay.duration, state.proof.size()])
	var before = state.duplicate(true)
	replay.elapsed = 0.0
	for i in SAMPLES:
		replay.elapsed = replay.duration * i / float(SAMPLES - 1)
		var frame = replay.frame()
		var boat = frame.boats[frame.target]
		var context = label + "sample=%d time=%.4f boat=%d " % [i, replay.elapsed, frame.target]
		var error = absf(angle_difference(deg_to_rad(boat.bearing), deg_to_rad(frame.bearing)))
		verify(error < .001, context + "angular error (rad)=" + str(error))
		var gap = absf(boat.distance - frame.focus)
		verify(gap < .0001, context + "focus error (m)=" + str(gap))
		var point = Vector2.UP.rotated(deg_to_rad(boat.bearing)) * boat.distance
		var clearance = point.distance_to(REEF)
		verify(clearance >= 5.0, context + "reef distance (m)=" + str(clearance))
	verify(state == before, label + "playback changed the live watch state")
	print("REVIEW shift=", state.shift, " duration=", replay.duration, " legs=", replay.tracks.size())

func _init():
	var rule = Rule.new()
	var replay = Replay.new()
	for shift in 3:
		rule.reset(shift)
		replay.clear()
		for leg in (2 if shift == 2 else 1):
			record_arrival(rule, replay, leg)
		inspect_replay(rule.s, replay)
	if checks != EXPECTED:
		failures += 1
		printerr("Incomplete beacon replay suite. Expected ", EXPECTED, " checks, ran ", checks)
	print("BEACON mooring and replay: ", checks, " checks, failures=", failures)
	quit(mini(failures, 1))
