extends RefCounted

# The host skips the ordinary game tick while the booth is open. Borrow only
# the idle manual channel, never the cafe turn loop or the chat model.
class LocalMic:
	extends RefCounted
	var _g
	var _id := -1

	func _init(game):
		_g = game

	func begin(id: int) -> String:
		if _g.testing: return "missing"
		var learning = _g.venues.learning
		if learning == null or not learning.voice.has_mic(): return "missing"
		if _id != -1 or learning.cafe_voice.active or learning.voice.pending != "" \
				or _g.page == learning.PAGE or DisplayServer.tts_is_speaking():
			return "busy"
		_id = id
		learning.voice.mic(_g)
		return "listening"

	func poll() -> Dictionary:
		if _id == -1: return {}
		var result: String = _g.venues.learning.voice.poll()
		if result.is_empty(): return {}
		var id := _id
		_id = -1
		if result.begins_with("heard:"):
			return {"ticket": id, "status": "heard", "text": result.substr(6)}
		if result not in ["granted", "denied", "empty", "cancelled"]: result = "missing"
		return {"ticket": id, "status": result}

	func finish():
		if _id != -1 and _g.venues.learning.voice.pending == "listening":
			_g.venues.learning.voice.mic(_g)

	func cancel():
		if _id != -1:
			_g.venues.learning.voice.cancel()
			_id = -1


# No global TTS callbacks: the coffee shop owns its callbacks. Never interrupt
# a line from a different feature, even when backing out of the studio.
var _owns := false

func play(g, value: String, slow: bool, mute: bool) -> bool:
	stop()
	if mute or g.testing: return false
	var learning = g.venues.learning
	if learning != null and (learning.cafe_voice.active or learning.voice.pending != ""):
		return false
	if DisplayServer.tts_is_speaking(): return false
	var voices := DisplayServer.tts_get_voices_for_language("en")
	if voices.is_empty(): return false
	if slow:
		DisplayServer.tts_speak(value, voices[0], 80, 1., .66, 0, false)
	else:
		g.speak(value)
	_owns = true
	return true

func talking() -> bool:
	if not _owns: return false
	if DisplayServer.tts_is_speaking(): return true
	_owns = false
	return false

func stop():
	if _owns:
		DisplayServer.tts_stop()
		_owns = false
