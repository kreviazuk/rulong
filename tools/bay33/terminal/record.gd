extends "res://tools/bay33/terminal/play.gd"

# Optional evidence run, separate from normal play and the regression suite.
# -- --smoke --coast --visual --record --zh
# Only render the game's root viewport. One frame corresponds to play.gd's
# 0.05 second step, so encode the resulting numbered sequence at 20 fps.
var directory := ""

func _full():
	return true

func _run():
	var args = OS.get_cmdline_user_args()
	if "--visual" not in args or "--record" not in args or DisplayServer.get_name() == "headless":
		trial.free()
		printerr("Recording requires --visual --record and a graphics driver.")
		quit(2)
		return
	await super._run()

func _frames(count):
	for i in count:
		await frame()
		var image = root.get_texture().get_image()
		if image == null or image.get_size() != DisplayServer.window_get_size():
			return check(false, "full game viewport")
		if image.save_jpg(directory + "/%04d.jpg" % shots, .97) != OK:
			return check(false, "save frame " + str(shots))
		shots += 1
	return true

func _tap(id, hold):
	var point = target(id)
	if point == null:return false
	touch(point, true)
	if not await _frames(3):return false
	touch(point, false)
	return await _frames(hold)

func _drag(id, slot_index):
	var start = target(id)
	var tray = target("tray")
	if start == null or tray == null:return false
	var finish = tray + Vector2(32 + 105 * slot_index, 4)
	var previous = start
	touch(start, true)
	for i in 18:
		var t = smoothstep(0., 1., float(i + 1) / 18.)
		var e = InputEventScreenDrag.new()
		e.position = start.lerp(finish, t) + Vector2(26. * sin(PI * t), 0)
		e.relative = e.position - previous
		e.index = 4
		g._input(e)
		previous = e.position
		if not await _frames(1):return false
	touch(finish, false)
	return await _frames(10)

func exercise():
	directory = "user://terminal-security-%d-%d" % [OS.get_process_id(), Time.get_ticks_usec()]
	if not check(DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(directory)) == OK, "private recording folder"):return false
	print("TERMINAL recording ", ProjectSettings.globalize_path(directory))
	if not await enter():return false
	if not await use("desk") or not await press("go0"):return false
	if not await use("drop") or not await settle() or not await approach("security"):return false

	# No skipped simulation time from here to the last captured frame.
	if not await _frames(13) or not await _tap("use", 17):return false
	if not await _drag("bag3", 0):return false
	if not check(game.result == "jug" and h.data.b.is_empty(), "jug rejected"):return false
	print("TERMINAL jug rejected frame=", shots)
	if not await _frames(26) or not await _tap("sec", 34):return false
	if not check(game.result == "pair" and h.data.p == 1, "two items required"):return false
	print("TERMINAL incomplete tray frame=", shots)
	if not await _drag("bag0", 0) or not await _drag("bag1", 1):return false
	if not check(h.data.b == [0, 1], "two approved items"):return false
	print("TERMINAL scarf and camera frame=", shots)
	if not await _frames(7) or not await _tap("sec", 12):return false
	if not check(game.motion == "scan", "security scanning"):return false
	print("TERMINAL scan frame=", shots)
	if not await _frames(56):return false
	if not check(h.data.p == 2 and game.result == "changed" and game.flight.gate == 1, "new gate announced"):return false
	print("TERMINAL new gate frame=", shots)
	if not await _tap("pass", 33) or not await _tap("to_gate1", 68):return false
	if not check(game.view().near == "gate1", "reached A2"):return false
	print("TERMINAL recorded ", shots, " frames at 20 fps")
	return await leave()
