extends RefCounted

const Reels = preload("rules/reels.gd")
const Stage = preload("art/stage.gd")
const DubPanel = preload("feedback/panel.gd")
const Speech = preload("speech.gd")
const MIC_LIMIT := 15.
const PLAYING := ["take", "partner", "replay"]
const REHEARSAL := ["cue", "partner", "take"]

var films: Array
var film_index := 0
var role := 0
var index := 0
var phase := "films"
var leaving := true
var paused := false
var slow := false
var muted := false
var captions := true
var demo := false
var listening := false
var spoken := false
var notice := ""
var verdict := {}
var takes := {}
var timing := {}
var misses := {}
var completed := {}
# Keep the assisted completion marks separate from eligibility for today's
# studio bonus. The latter survives a film switch only until leaving the room.
var challenge := false
var qualified := false
var elapsed := 0.
var duration := 0.
var voice
var studio
var ui
var ticket := 0
var _host
var _game
var _layer: CanvasLayer
var _view: Control
var _speech = Speech.new()
var _wait := 0.
var _onset := INF
var _mic_time := 0.
var _zh := false
var _size := Vector2.ZERO
var _wrote := false
var _frozen := false
var _pointer := -1
var _target: WeakRef
static var _serial := 0

static func entry_label(g) -> String:
	return DubPanel.entry(g.language.chinese)

func start(h):
	release()
	_host = h
	films = Reels.films()
	leaving = false
	paused = false
	phase = "films"
	film_index = 0
	role = 0
	ticket = 0
	captions = true
	slow = false
	muted = false
	completed.clear()
	challenge = false
	qualified = false
	_reset_take()

func mount(h, g):
	if leaving or is_instance_valid(_layer): return
	_host = h
	_game = g
	g.clear_inputs()
	_zh = g.language.chinese
	if voice == null: voice = Speech.LocalMic.new(g)
	_layer = CanvasLayer.new()
	_layer.name = "DubbingStudio"
	_layer.layer = 25
	g.add_child(_layer)
	_view = Control.new()
	_layer.add_child(_view)
	_view.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_size = _view.size
	studio = Stage.new()
	studio.mount(_view, g)
	ui = DubPanel.new()
	ui.mount(_view, g, self)
	_show("browse")
	_freeze(paused)

func line() -> Dictionary:
	return films[film_index].lines[index]

func text() -> String:
	if phase in ["replay", "take"]: return takes.get(index, line().text)
	return line().text

func editor() -> LineEdit:
	if ui == null: return null
	return ui.editor()

func button(action: String) -> Control:
	if ui == null: return null
	return ui.button(action)

func _sync():
	if ui == null or leaving: return
	_target = null
	_pointer = -1
	ui.sync(self)

func premiere() -> bool:
	return challenge and misses.is_empty() and timing.values().count("good") >= 3

func _show(mode: String):
	var expression: String = line().mood
	if mode == "finish": expression = "surprise" if premiere() else "smile"
	studio.update_shot(film_index, role if mode == "finish" else line().actor,
			expression, text(), mode, duration, index)
	_sync()

func _write(value: String):
	var field := editor()
	if is_instance_valid(field):
		_wrote = true
		field.text = value
		field.caret_column = value.length()
		_wrote = false

func typing(value: String):
	# Timestamp the start of the answer, never the recognition latency
	# or the time the player spent typing the rest of a sentence.
	if _wrote or leaving or paused or phase != "cue": return
	if listening:
		_cancel_mic()
		notice = ""
		_sync()
	if notice == "blank" and not value.is_empty():
		notice = ""
		_sync()
	if value.is_empty():
		_onset = INF
	elif is_inf(_onset):
		_onset = _wait

func _blur():
	var field := editor()
	if is_instance_valid(field) and field.has_focus(): field.release_focus()

func _reset_take():
	_stop()
	index = 0
	takes.clear()
	misses.clear()
	timing.clear()
	notice = ""
	verdict = {}
	_wait = 0.
	_onset = INF
	_write("")

func _stop():
	_cancel_mic()
	_speech.stop()
	_blur()
	spoken = false
	demo = false
	elapsed = 0.
	duration = 0.

func _cast(which: int):
	_reset_take()
	film_index = which
	phase = "cast"
	_show("browse")

func _begin(actor: int):
	_reset_take()
	role = actor
	_seek(0)

func _seek(i: int, early := false):
	var replay := phase == "replay"
	_stop()
	notice = ""
	verdict = {}
	_write("")
	if i >= films[film_index].lines.size():
		phase = "result"
		if not replay and takes.size() * 2 == films[film_index].lines.size():
			completed[film_index] = int(completed.get(film_index, 0)) | (1 << role)
			if challenge: qualified = true
		_show("finish")
		return
	index = maxi(0, i)
	if replay:
		phase = "replay"
		_perform()
	elif line().actor == role:
		phase = "cue"
		_wait = 0.
		_onset = -1. if early else INF
		_show("wait")
	else:
		phase = "partner"
		_perform()

func _perform(sample := false):
	_stop()
	demo = sample
	var value := text()
	# The silent track also respects phrase length, punctuation and tempo.
	var beats := value.split(" ", false).size() * .33 + value.count(",") * .19 + value.count(".") * .13
	duration = maxf(1.65, .74 + beats) * (1.42 if slow else 1.)
	spoken = _speech.play(_game, value, slow, muted)
	_show("speak")

func _cue_again():
	_stop()
	_wait = 0.
	_onset = INF
	_show("wait")

func _submit(value: String):
	if phase != "cue": return
	if demo: _cue_again()
	_cancel_mic()
	_blur()
	value = value.strip_edges().left(120)
	if value.is_empty():
		notice = "blank"
		_sync()
		return
	notice = ""
	verdict = Reels.check(line(), value, _wait if is_inf(_onset) else _onset)
	if not verdict.ok:
		misses[index] = int(misses.get(index, 0)) + 1
		_wait = 0.
		_onset = INF
		_show("retry")
		return
	takes[index] = value
	timing[index] = verdict.timing
	_write("")
	phase = "take"
	_perform()

func _mic():
	if phase != "cue": return
	if listening:
		if voice.has_method("finish"): voice.finish()
		else:
			_cancel_mic()
			notice = "cancelled"
			_sync()
		return
	if demo: _cue_again()
	_blur()
	_serial += 1
	ticket = _serial
	_mic_time = 0.
	_onset = _wait
	verdict = {}
	var status: String = voice.begin(ticket)
	listening = status == "listening"
	notice = "" if listening else status
	if not listening: _onset = INF
	_sync()

func _cancel_mic():
	if listening:
		listening = false
		voice.cancel()
		_onset = INF

func _poll(dt: float):
	_mic_time += dt
	if _mic_time >= MIC_LIMIT:
		_cancel_mic()
		notice = "timeout"
		_sync()
		return
	var event: Dictionary = voice.poll()
	if not listening or event.get("ticket", -1) != ticket: return
	notice = event.get("status", "missing")
	listening = false
	var heard := str(event.get("text", "")).strip_edges().left(120)
	if notice == "heard" and heard.is_empty(): notice = "empty"
	if notice == "heard":
		_write(heard)
	else:
		_onset = INF
	_sync()

func _replay(i: int):
	phase = "replay"
	_seek(i)

func _result():
	_stop()
	phase = "result"
	_show("finish")

func act(action: String):
	if leaving or paused or ui == null or not action.begins_with("dubbing:"): return
	var op := action.trim_prefix("dubbing:")
	match op:
		"back":
			if not back(): _exit()
		"exit": _exit()
		"language":
			_game.toggle_language()
			_zh = _game.language.chinese
			_sync()
		"films":
			_reset_take()
			phase = "films"
			_show("browse")
		"practice", "challenge":
			if phase == "cast":
				challenge = op == "challenge"
				_sync()
		"try_challenge":
			if phase == "result" and not challenge:
				challenge = true
				_begin(role)
		"swap", "again":
			if phase in REHEARSAL or phase == "result":
				phase = "cast"
				_begin(1 - role if op == "swap" else role)
		"prev":
			if phase in REHEARSAL or phase == "replay":
				_seek(index - 1)
		"listen":
			if phase in PLAYING: _perform()
			elif phase == "cue" and not challenge:
				notice = ""
				if demo: _cue_again()
				else: _perform(true)
		"slow", "mute":
			if op == "slow": slow = not slow
			else: muted = not muted
			if phase in PLAYING or demo: _perform(demo)
			else: _sync()
		"captions":
			captions = not captions
			_sync()
		"cut":
			if phase == "partner" and index + 1 < films[film_index].lines.size():
				_seek(index + 1, elapsed < duration - .2)
		"mic": _mic()
		"submit":
			if phase == "cue" and is_instance_valid(editor()): _submit(editor().text)
		"replay":
			if phase == "result": _replay(0)
			elif phase == "replay": _result()
		_:
			var arg := op.get_slice(":", 1)
			if not arg.is_valid_int(): return
			var n := int(arg)
			match op.get_slice(":", 0):
				"film":
					if phase == "films" and n in range(films.size()): _cast(n)
				"role":
					if phase == "cast" and n in [0, 1]: _begin(n)
				"choice":
					if phase == "cue" and not challenge and n in range(line().choices.size()):
						_submit(line().choices[n])

func _exit():
	leaving = true
	_stop()
	_freeze(true)
	if is_instance_valid(_host) and _host.has_method("close_dubbing"):
		_host.close_dubbing()

func back() -> bool:
	if leaving: return false
	if paused: return true
	if listening:
		_cancel_mic()
		notice = "cancelled"
		_sync()
	elif is_instance_valid(editor()) and editor().has_focus():
		_blur()
	elif demo:
		_cue_again()
	elif phase == "films":
		return false
	elif phase == "cast":
		act("dubbing:films")
	elif phase == "replay":
		_result()
	else:
		_cast(film_index)
	return true

func _freeze(value: bool):
	_frozen = value
	if studio != null: studio.freeze(value)

func suspend():
	if leaving or paused: return
	paused = true
	_pointer = -1
	_target = null
	_blur()
	if listening:
		_cancel_mic()
		notice = "cancelled"
	_speech.stop()
	_freeze(true)
	_sync()

func resume():
	if leaving or not paused: return
	paused = false
	_freeze(false)
	if demo or phase in PLAYING: _perform(demo)
	else: _sync()

func tick(_h, dt: float):
	if leaving or ui == null or paused or not is_finite(dt) or dt < 0.: return
	var hidden := not _view.is_visible_in_tree()
	if hidden and not _frozen:
		_blur()
		if listening: notice = "cancelled"
		_cancel_mic()
		_speech.stop()
		_freeze(true)
	if hidden: return
	if _frozen:
		_freeze(false)
		if demo or phase in PLAYING: _perform(demo)
		else: _sync()
	if _zh != _game.language.chinese or _size != _view.size:
		_zh = _game.language.chinese
		_size = _view.size
		_sync()
	studio.tick(dt)
	if listening: _poll(dt)
	if phase == "cue" and not demo: _wait += dt
	if demo or phase in PLAYING:
		elapsed += dt
		if elapsed >= duration and not _speech.talking():
			if demo: _cue_again()
			else: _seek(index + 1)
	ui.pulse(self)

# Native Controls handle normal GUI dispatch. Hosts using their own tap
# dispatcher may instead forward a down/up pair in viewport coordinates.
func draw(_h):
	if not leaving and not paused and ui != null:
		ui.pulse(self)

func input(_h, kind, p):
	if leaving: return false
	_forward(0, str(kind), p)
	return true

func _forward(id: int, kind: String, p: Vector2):
	if paused or ui == null: return
	if kind in ["down", "press"] and _pointer == -1:
		_pointer = id
		var field := editor()
		if is_instance_valid(field) and field.is_visible_in_tree() and field.get_global_rect().has_point(p):
			field.grab_focus()
			return
		for control in _view.find_children("*", "BaseButton", true, false):
			if control.is_visible_in_tree() and not control.disabled and control.get_global_rect().has_point(p):
				_target = weakref(control)
				break
	elif id == _pointer and kind in ["up", "release", "cancel"]:
		var target = _target.get_ref() if _target != null else null
		_target = null
		_pointer = -1
		if kind != "cancel" and is_instance_valid(target) and target.is_visible_in_tree() \
				and target.get_global_rect().has_point(p) and not target.disabled:
			target.pressed.emit()

func capture_input(_g, _f, e) -> bool:
	if leaving: return false
	if e is InputEventKey and e.pressed and not e.echo and e.keycode == KEY_ESCAPE:
		act("dubbing:back")
	elif e is InputEventScreenTouch and e.canceled:
		_forward(e.index, "cancel", e.position)
	# A true return prevents the coast from walking. Do not mark the event
	# handled on the viewport: GUI input still needs to reach the keyboard.
	return true

func release():
	leaving = true
	_stop()
	if ui != null: ui.release()
	if studio != null: studio.release()
	if is_instance_valid(_layer):
		_layer.hide()
		_layer.queue_free()
	if is_instance_valid(_game): _game.clear_inputs()
	_target = null
	_pointer = -1
	takes.clear()
	verdict = {}
	timing.clear()
	misses.clear()
	completed.clear()
	challenge = false
	qualified = false
	_game = null
	_host = null
	_view = null
	_layer = null
	ui = null
	voice = null
	studio = null
