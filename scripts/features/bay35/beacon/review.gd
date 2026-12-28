extends RefCounted

# Only record the seven-second approach, not the user's inputs or the island.
# A separate snapshot lets the sea camera replay both arrivals after handover.
const PERIOD := 1.0 / 12.0
var tracks := []
var elapsed := 0.0
var duration := 0.0


func clear():
	tracks.clear()
	elapsed = 0.0
	duration = 0.0


func begin(state: Dictionary):
	tracks.append([state.duplicate(true)])


func record(state: Dictionary):
	if tracks.is_empty():
		return
	var track: Array = tracks.back()
	if state.phase == "docked" or state.time - track.back().time >= PERIOD:
		duration += state.time - track.back().time
		track.append(state.duplicate(true))


func frame() -> Dictionary:
	var t := elapsed
	for track in tracks:
		var span: float = track.back().time - track.front().time
		if t <= span:
			var at: float = track.front().time + t
			for i in range(1, track.size()):
				var b: Dictionary = track[i]
				if b.time < at:
					continue
				var a: Dictionary = track[i - 1]
				var weight := inverse_lerp(float(a.time), float(b.time), at)
				var result := a.duplicate(true)
				result.time = at
				result.fog = lerpf(a.fog, b.fog, weight)
				result.focus = lerpf(a.focus, b.focus, weight)
				result.bearing = _bearing(a.bearing, b.bearing, weight)
				for j in result.boats.size():
					var boat: Dictionary = result.boats[j]
					var next: Dictionary = b.boats[j]
					boat.bearing = _bearing(boat.bearing, next.bearing, weight)
					boat.heading = _bearing(boat.heading, next.heading, weight)
					boat.speed = lerpf(boat.speed, next.speed, weight)
					boat.distance = lerpf(boat.distance, next.distance, weight)
				return result
			return track.back()
		t -= span
	return tracks.back().back()


func _bearing(a: float, b: float, weight: float) -> float:
	return fposmod(a + wrapf(b - a, -180.0, 180.0) * weight, 360.0)
