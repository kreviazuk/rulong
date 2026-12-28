extends SceneTree

# Run from this worktree with the same temporary HOME as test.gd:
# "$engine" --headless --audio-driver Dummy --quit-after 5700 -s tools/bay35/beacon/projection.gd -- --smoke --coast
# Exercises the real 3D hierarchy and camera transforms. The headless driver
# can verify framing and motion, but cannot measure actual draws or pixels.
const Scene = preload("res://scripts/features/bay35/beacon/art/scene.gd")
const Watch = preload("res://scripts/features/bay35/beacon/rules/watch.gd")
const SIZES = [Vector2i(1544, 696), Vector2i(1024, 768)]
const SAFE_FRAME = Rect2(.096, .19, .815, .542)
const EXPECTED = 1914
var checks := 0
var failures := 0
var scene = Scene.new()
var watch = Watch.new()

func _initialize():
	run.call_deferred()

func check(ok, label):
	checks += 1
	if not ok:
		failures += 1
		if failures <= 10:
			printerr("FAIL beacon projection ", label)

func run():
	for quality in 3:
		var view := SubViewport.new()
		view.size = SIZES[1]
		view.own_world_3d = true
		root.add_child(view)
		var start = Time.get_ticks_msec()
		scene.mount(view, quality)
		print("BEACON projection q=", quality, " mount_ms=", Time.get_ticks_msec() - start,
			" children=", view.find_children("*", "", true, false).size())
		for i in 3:
			await process_frame
		for size in SIZES:
			view.size = size
			for shift in 3:
				watch.reset(shift)
				inspect_cameras(size)
				for passage in (2 if shift == 2 else 1):
					inspect_approach(size, passage)
		scene.release()
		scene.release()
		view.queue_free()
		for i in 3:
			await process_frame
	if checks != EXPECTED:
		failures += 1
		printerr("Incomplete projection suite. Expected ", EXPECTED, " checks.")
	print("Beacon projection checks=", checks, " failures=", failures)
	quit(mini(1, failures))

func inspect_cameras(size):
	var state = watch.s
	for mode in ["gallery", "sea", "room", "stairs"]:
		scene.sync(state, mode, .22, true, .03)
		for i in 2:
			var uv = scene.project(i)
			check(uv.is_finite(), "non-finite ship projection")
			if mode in ["gallery", "sea"]:
				check(SAFE_FRAME.has_point(uv), str([size, state.shift, mode, i, uv]))
		if mode == "stairs":
			for step in 41:
				scene.sync(state, mode, step / 40.0, true, .03)
				var head = scene._keeper.head.global_position
				var face = scene.camera.unproject_position(head) / Vector2(size)
				check(SAFE_FRAME.has_point(face), str(["keeper", size, step, face]))

func inspect_approach(size, passage):
	var state = watch.s
	var boat = state.boats[state.target]
	watch.select(state.target)
	watch.adjust(-state.bearing, 0.0)
	scene.sync(state, "gallery", 1.0, true, .03)
	# The unit cone ends at local y = -0.5. Its tip must stop on the near
	# face of the rock (32 m from the lantern with a 3 m radius).
	var tip = scene._beam.transform * (Vector3.DOWN * .5)
	check(absf(tip.z + 29.0) < .01, "reef occlusion")
	watch.adjust(boat.bearing - state.bearing, boat.distance - state.focus)
	watch.step(1.32)
	for pulse in state.pattern:
		watch.press()
		watch.step(1.51 if pulse == "long" else .62)
		watch.release_signal()
	check(state.phase == "return", "begin approach")
	for step in 36:
		watch.step(.2)
		scene.sync(state, "gallery", 1.0, true, .2)
		var uv = scene.project(state.target)
		check(SAFE_FRAME.has_point(uv), str([size, state.shift, passage, step, uv]))
	check(state.phase == "docked", "docked")
	check(watch.confirm(), "signed arrival")
