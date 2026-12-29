extends "res://tools/bay35/dubbing/play.gd"

const Reels = preload("res://scripts/features/bay35/dubbing/rules/reels.gd")
const OUTPUT = "res://docs/screenshots/bay35/dubbing/"


class SilentMic:
	var status := "listening"
	var current := -1
	var starts := 0
	var cancels := 0
	var finishes := 0
	var replies := []

	func begin(ticket):
		starts += 1
		current = ticket
		return status

	func poll():
		return {} if replies.is_empty() else replies.pop_front()

	func finish():
		finishes += 1

	func cancel():
		cancels += 1

	func reply(code, text = "", ticket = current):
		replies.append({"ticket": ticket, "status": code, "text": text})


func testing():
	return true


# Headless Godot has no native window or pixel buffer. Resize the real
# scene root in the same logical units as canvas_items/expand, then probe
# both its actual child viewport and the UI children anchored to it.
func probe_layout(label, target):
	var stage = game.studio
	var area = stage.screen.get_parent()
	var screen = Rect2(Vector2.ZERO, area.size).grow(1.)
	var resolution = Vector2(stage.viewport.size)
	check(absf(resolution.aspect() - target.aspect()) < .004, "actual 3D viewport aspect " + label)
	check(stage.level == f.quality and stage.lens.current, "attached camera at selected quality")
	var controls = []
	for node in area.find_children("*", "Control", true, false):
		if not (node is BaseButton or node is LineEdit) or not node.is_visible_in_tree(): continue
		var box = node.get_global_rect()
		check(screen.encloses(box) and box.size.y >= 35., "usable control " + str(box))
		for other in controls:
			if box.intersects(other): check(false, "overlap %s x %s" % [box, other])
		controls.append(box)
	check(controls.size() >= 5, "visible actions on " + label)
	var faces = []
	for actor in stage.cast.actors:
		# Transform the eye line from the bind pose using the actual Head bone.
		var bone = actor.bone[1]
		var pose = actor.rig.get_bone_global_pose(bone)
		var rest = actor.rig.get_bone_global_rest(bone)
		var eye = actor.rig.global_transform * pose * rest.affine_inverse() * Vector3(0., 1.29, -.20)
		var point = stage.lens.unproject_position(eye) / resolution
		check(not stage.lens.is_position_behind(eye) and Rect2(.015, .108, .97, .55).has_point(point), "eyes above subtitles " + str(point))
		if stage.mode == "browse": check(point.x < .64, "eyes clear of film list")
		faces.append(point)
	check(faces.size() == 2 and faces[1].x - faces[0].x > .1, "actors visually separated")
	print("DUBBING geometry ", label, " tier=", stage.level, " target=", target,
		" viewport=", stage.viewport.size, " controls=", controls.size(), " eye_uv=", faces)


func probe_acting():
	var stage = game.studio
	var cast = stage.cast
	var camera = stage.lens.transform
	var initial_hand = cast.hands[0]
	var initial_head = cast.head_angles[1]
	var initial_look = cast.gaze[0]
	var initial_brow = cast.brows[0]
	var lips = 0.
	var hand = 0.
	var brow = 0.
	var listener = 0.
	for i in 16:
		game.tick(host, .05)
		lips = maxf(lips, cast.mouths[0].x)
		brow = maxf(brow, absf(initial_brow - cast.brows[0]))
		hand = maxf(hand, cast.hands[0].distance_to(initial_hand))
		listener = maxf(listener, cast.head_angles[1].distance_to(initial_head))
	check(lips > .22 and cast.mouths[1].length() < .01, "only speaking actor articulates")
	check(brow > .04 and cast.gaze[0] != initial_look, "brow and gaze react")
	check(hand > .005 and listener > .01, "prop hand moves and listener reacts")
	check(stage.lens.transform != camera, "camera drifts during dialogue")
	print("DUBBING motion lips=", lips, " hand_m=", hand, " listener_rad=", listener, " brow_delta=", brow)


func capture(label):
	if not visual:
		var area = game.studio.screen.get_parent()
		var original = area.size
		for target in [Vector2(1544, 696), Vector2(1024, 768)]:
			area.size = target * maxf(1000. / target.x, 500. / target.y)
			game.tick(host, 0.)
			await frames(2)
			probe_layout(label, target)
		area.size = original
		game.tick(host, 0.)
		await frames(2)
		return
	probe_layout(label, Vector2(DisplayServer.window_get_size()))
	await frames(4)
	var size = DisplayServer.window_get_size()
	var out = OUTPUT + "%dx%d/" % [size.x, size.y]
	if not check(DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(out)) == OK, "create " + out): return
	var image = root.get_texture().get_image()
	if not check(image != null and image.get_size() == size, "native resolution " + label): return
	if check(image.save_jpg(out + label + ".jpg", .95) == OK, "capture " + label):
		shots += 1
		metrics(label)


func check_writing():
	var films = Reels.films()
	check(films.size() >= 3, "three original films")
	for film in films:
		check(film.roles.size() == 2 and film.lines.size() >= 8, film.title)
		for i in film.lines.size():
			var beat = film.lines[i]
			check(beat.actor == i % 2 and beat.hint != "", "alternating line with cue " + beat.text)
			check(beat.choices.size() == 3 and beat.choices.has(beat.text), "model line offered")
			for alternative in beat.choices:
				check(Reels.check(beat, alternative, 1.).ok == (alternative == beat.text), "meaning: " + alternative)
	var cue = films[0].lines[1]
	for words in ["How about six?", "Can we make it 6 pm?", "Could we meet at 18:00 instead?"]:
		check(Reels.check(cue, words, 20.).ok, "natural alternative " + words)
	for words in ["", "Could we meet instead?", "How about five?", "How about 6:30?", "How about sixteen?"]:
		check(not Reels.check(cue, words, .5).ok, "missing or wrong time " + words)
	for delay in [-.1, 0., 10.]:
		var verdict = Reels.check(cue, "How about six?", delay)
		check(verdict.ok and verdict.timing == ("early" if delay < 0 else "good" if delay == 0 else "late"), "timing independent of meaning")


func lifecycle(what):
	host.lifecycle(what)
	g._notification(what)


func paused_mic(mic):
	if not await click("mic"): return false
	if not check(game.listening, "explicit mic start"): return false
	var old_id = mic.current
	var old_index = game.index
	var old_cancels = mic.cancels
	lifecycle(Node.NOTIFICATION_APPLICATION_PAUSED)
	lifecycle(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
	lifecycle(Node.NOTIFICATION_APPLICATION_RESUMED)
	advance(8.)
	check(game.paused and game.index == old_index and not game.listening \
		and game.studio.viewport.render_target_update_mode == SubViewport.UPDATE_DISABLED, "held until both resume signals")
	check(mic.cancels == old_cancels + 1 and g.s == baseline.life, "one cancel, no position or progress changes")
	var disk = JSON.parse_string(FileAccess.get_file_as_string(slot))
	check(disk.state.extensions.coast_position == JSON.parse_string(JSON.stringify(baseline.life.extensions.coast_position)), "valid on-disk pause position")
	lifecycle(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
	await frames(3)
	if not check(not game.paused and not game.listening and game.studio.viewport.render_target_update_mode != SubViewport.UPDATE_DISABLED, "stage resumes without auto-starting mic"): return false
	if not await click("mic"): return false
	mic.reply("heard", "stale transcript", old_id)
	advance(.1)
	check(game.listening and game.editor().text != "stale transcript", "stale reply ignored in next take")
	press_key(KEY_ESCAPE)
	return check(not game.listening and game.phase == "cue" and mic.cancels == old_cancels + 2, "back cancels only the pending listen")


func mic_cases(mic):
	check(mic.starts == 0, "no implicit microphone")
	for failure in ["missing", "busy"]:
		mic.status = failure
		if not await click("mic"): return false
		check(not game.listening and game.notice == failure and game.editor().is_visible_in_tree(), "typed fallback " + failure)
	mic.status = "listening"
	for code in ["denied", "empty", "heard"]:
		if not await click("mic"): return false
		mic.reply(code, "  ")
		advance(.05)
		check(not game.listening and game.notice == ("empty" if code == "heard" else code) \
			and game.takes.is_empty(), "declined or empty voice leaves cue")
	if not await click("mic"): return false
	advance(16.)
	check(game.notice == "timeout" and not game.listening and game.phase == "cue", "timeout does not skip cue")
	if not await paused_mic(mic): return false
	if not await click("mic") or not await click("mic"): return false
	mic.reply("heard", "How about six?")
	advance(.1)
	await frames(2)
	if not check(mic.finishes == 1 and game.notice == "heard" and game.editor().text == "How about six?" \
		and game.phase == "cue" and game.takes.is_empty(), "recognition waits for confirmation"): return false
	if not await click("submit"): return false
	return check(game.phase == "take" and game.takes.get(1) == "How about six?", "confirmed synonym used in take")


func keyboard(line):
	var field = game.editor()
	if not check(is_instance_valid(field) and field.is_visible_in_tree(), "line editor available"): return false
	field.clear()
	field.grab_focus()
	for c in line:
		press_key(c.to_upper().unicode_at(0), c.unicode_at(0))
	await frames(2)
	if not check(field.text == line, "real keyboard input " + field.text): return false
	press_key(KEY_ENTER)
	await frames(2)
	return true


func rehearsal():
	var mic = SilentMic.new()
	host.voice = mic
	if not await enter_gallery(): return false
	await capture("films-en")
	if not await click("language") or not check(g.language.chinese, "switch to Chinese in studio"): return false
	if not await click("film:0") or not await click("role:1"): return false
	if not check(game.phase == "partner" and game.index == 0, "partner starts the scene"): return false
	var duration = game.duration
	probe_acting()
	await capture("partner-zh")
	if not await click("slow"): return false
	check(game.slow and game.duration > duration, "phrase duration follows slow playback")
	if not await click("listen"): return false
	check(game.phase == "partner" and game.elapsed < .1, "listen again from start")
	if not await next_cue(): return false
	if not await click("listen"): return false
	check(game.demo and game.index == 1, "model performance")
	advance(36.)
	check(not game.demo and game.phase == "cue" and game.index == 1, "camera waits for player")
	if not await click("slow"): return false
	if not await keyboard("How about five?"): return false
	if not check(not game.verdict.ok and game.index == 1 and game.verdict.key == "six", "reject wrong time with missing idea"): return false
	await capture("retry-zh")
	if not await keyboard("Could we meet instead?"): return false
	check(not game.verdict.ok and game.takes.is_empty(), "incomplete reply can be retried")
	var clock_face = game.studio.room.hour_hand
	check(is_equal_approx(cos(clock_face.rotation.z), cos(5. * PI / 6.)), "bad take leaves clock at five")
	if not await mic_cases(mic): return false
	advance(.7)
	var middle = cos(clock_face.rotation.z)
	check(middle < cos(5. * PI / 6.) and middle > -1., "hands move on confirmed take")
	await capture("answer-zh")
	advance(.85)
	check(is_equal_approx(cos(clock_face.rotation.z), -1.), "clock arrives at six")
	if not await next_cue(): return false
	if not await click("prev"): return false
	if not check(game.phase == "partner" and game.index == 2, "return to preceding line"): return false
	if not await click("cut") or not await choose_line(): return false
	check(game.timing.get(3) == "early", "early cue is coached, not failed")
	if not await finish_reel(): return false
	advance(.3)
	check(not game.premiere() and not game.studio.room.confetti.visible, "practice ending after retries")
	if not await replay(): return false
	if not await click("swap"): return false
	if not check(game.role == 0 and game.phase == "cue" and game.takes.is_empty(), "swap and rehearse from first line"): return false
	if not await click("captions"): return false
	check(not game.captions, "hide prompts")
	if not await click("options"): return false
	check(game.button("dubbing:choice:0") == null, "no answer choices on hidden-line challenge")
	await capture("hidden-zh")
	var starts = mic.starts
	if not await keyboard("Are we still meeting at five?"): return false
	if not check(game.phase == "take" and game.takes.has(0), "independent typed opening"): return false
	if not await next_cue() or not await click("options"): return false
	if not await finish_reel(): return false
	advance(.8)
	check(not game.qualified and not game.premiere() and not game.studio.room.confetti.visible, "using choices keeps the take a rehearsal")
	check(game.completed.get(0) == 3 and not game.captions and mic.starts == starts, "both parts complete, second without mic")
	if not await replay(): return false
	if not await click("try_challenge"): return false
	if not check(game.challenge and game.phase == "cue", "independent challenge from rehearsal"): return false
	if not await click("captions"): return false
	if not check(game.captions and game.button("dubbing:choice:0") == null and game.button("dubbing:listen") == null, "partner captions never reveal the next line"): return false
	game.act("dubbing:listen")
	game.act("dubbing:choice:" + str(game.line().choices.find(game.line().text)))
	if not check(not game.demo and game.phase == "cue" and game.takes.is_empty(), "ignore stale hints in challenge"): return false
	await capture("challenge-zh")
	for i in 4:
		if not await keyboard(game.line().text) or not await next_cue(): return false
	advance(.5)
	check(game.phase == "result" and game.qualified and game.premiere() and game.studio.room.confetti.visible, "independent take earns a premiere and bonus")
	if not await click("again") or not await click("mic"): return false
	var old = mic.cancels
	if not await leave_studio(): return false
	check(mic.cancels == old + 1 and g.venues.learning.voice.pending == "", "exit relinquishes mic")
	host.voice = null
	return true


func replay():
	var takes = game.takes.duplicate()
	if not await click("replay"): return false
	for i in game.films[game.film_index].lines.size():
		if not check(game.phase == "replay" and game.index == i, "replay line " + str(i)): return false
		check(game.text() == takes.get(i, game.line().text), "only confirmed wording")
		if i == 1 and game.captions:
			advance(.75)
			await capture("playback-zh")
		for step in 250:
			game.tick(host, .05)
			if game.phase != "replay" or game.index != i: break
	await frames(3)
	return check(game.phase == "result" and game.takes == takes, "full replay completed")


func street():
	if not await tap("back") or not await tap("leave"): return false
	await frames(4)
	return check(f.active and f.mode == "walk" and f.point.distance_to(baseline.pose[7]) < .01, "same street anchor after normal exit")


func options():
	return await tap(COAST + "menu") and await tap(COAST + "settings")


func no_microphone(quality, film):
	if not await options() or not await tap(COAST + "level:" + str(quality)): return false
	await frames(4)
	if not await tap(COAST + "back"): return false
	if not check(f.quality == quality, "quality " + str(quality)): return false
	if not await enter_gallery(): return false
	if g.language.chinese: g.toggle_language()
	advance(.05)
	if not await click("film:" + str(film)) or not await click("role:0"): return false
	if not await click("mute"): return false
	if not check(game.muted and not game.listening and not game.spoken, "silent practice"): return false
	advance(.7)
	await capture("cafe-low-en" if quality == 0 else "rain-high-en")
	if not await finish_reel(): return false
	if not check(game.completed.get(film) == 1 and game.ticket == 0, "no-mic reel"): return false
	check(not game.qualified and not game.premiere(), "four answers copied from captions don't qualify")
	if not await click("back") or not await click("challenge") or not await click("role:0"): return false
	if not check(game.challenge and game.button("dubbing:options") == null, "choose final take from the cast screen"): return false
	for i in 4:
		if not await keyboard(game.line().text) or not await next_cue(): return false
	check(game.qualified and game.premiere(), "all films can be performed independently")
	if quality == 2: await capture("result-en")
	if not await leave_studio(): return false
	return await street()


func cold_boot():
	var point = f.point
	var saved = g.s.duplicate(true)
	g.sim.save()
	await unload()
	if not await launch(false): return false
	if not check(g.sim.source == "primary" and f.point.distance_to(point) < .01 \
			and f.stage.can_stand(f.point, f.heading), "cold resume on valid Gallery street"): return false
	check(g.s.bad == saved.bad and g.s.cash == saved.cash and g.s.book == saved.book, "old review and cash intact")
	if not await enter_gallery() or not await leave_studio(true): return false
	if not await street() or not await options() or not await tap(COAST + "stop:0"): return false
	await frames(3)
	if not await tap(COAST + "menu") or not await tap(COAST + "order"): return false
	await frames(4)
	var learning = g.venues.learning
	check(g.room == 0 and learning.mode == "chat" and learning.chat.npc == 0 and not learning.cafe_voice.active \
		and learning.voice.pending == "" and learning.input.text.is_empty(), "clean original cafe conversation")
	for i in 3:
		if g.page == "site": break
		g.back()
	await frames(4)
	return await tap("leave")


func suite():
	check_writing()
	if not await rehearsal() or not await street(): return false
	if not await no_microphone(0, 1) or not await no_microphone(2, 2): return false
	return await cold_boot()
