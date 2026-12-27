extends RefCounted

# Both cabin keys are complimentary. Only the souvenir album survives a visit.
# The host owns its copy. No wallet, calendar, flight or save calls here.
const KEY := "bay32_liner"
const CABINS := [601, 602]
var commit := Callable()
var cabin := 0
var boarded := false
var viewed := false
var packed := false
var served := false
var danced := false
var finished := false
var completed := false
var earned := false

var _day := 0
var _album: Dictionary = {}

static func _positive(v) -> bool:
	return (v is int or v is float) and is_finite(v) and v >= 1 and v == int(v)

static func valid(d, s) -> bool:
	if not d is Dictionary:
		return false
	if d.is_empty():
		return true
	if d.size() != 3 or not d.has_all(["day", "stamps", "cabin"]):
		return false
	if not s is Dictionary or not _positive(s.get("day")):
		return false
	return (_positive(d.day) and d.day <= s.day
		and _positive(d.stamps) and d.stamps <= d.day
		and _positive(d.cabin) and int(d.cabin) in CABINS)

func snapshot() -> Dictionary:
	return _album.duplicate()

func begin(day: int, record: Dictionary = {}) -> bool:
	if day < 1 or day < _day or (_day > 0 and not finished):
		return false
	if not valid(record, {"day": day}):
		return false
	# Reusing this instance without a supplied record retains the last stamp.
	if not record.is_empty():
		if record.day < _album.get("day", 0) or record.stamps < _album.get("stamps", 0):
			return false
		_album = {"day": int(record.day), "stamps": int(record.stamps), "cabin": int(record.cabin)}
	_day = day
	cabin = 0
	boarded = false
	viewed = false
	packed = false
	served = false
	danced = false
	finished = false
	completed = false
	earned = false
	return true

func act(id: String, day: int) -> bool:
	if _day == 0 or finished or day < _day:
		return false
	if not boarded and id not in ["601", "602", "leave"]:
		return false
	match id:
		"601", "602":
			if boarded:
				return false
			cabin = int(id)
			boarded = true
		"view":
			if viewed:
				return false
			viewed = true
		"bag":
			if packed:
				return false
			packed = true
		"meal":
			if not packed or served:
				return false
			served = true
		"dance":
			if not served or danced:
				return false
			danced = true
		"return", "leave":
			if id == "return" and not danced:
				return false
			# A midnight crossing belongs to the arrival day. Check a candidate
			# before closing the ticket so a failed operation can be retried.
			if id == "return" and day > _album.get("day", 0):
				var next := {"day": day, "stamps": _album.get("stamps", 0) + 1, "cabin": cabin}
				if not valid(next, {"day": day}):
					return false
				if not commit.is_null():
					if not commit.is_valid() or not commit.call(snapshot(),next.duplicate(),0):
						return false
				_album = next
				earned = true
			completed = id == "return"
			finished = true
			boarded = false
		_:
			return false
	_day = day
	return true
