extends RefCounted

const ZH = preload("coach.tres")
const GOALS = [
	"Ride the wave to shore",
	"Catch the wind. Clear 4 gates.",
	"Weave through all 5 gates",
	"Fly through 4 rings and land",
	"First to 3 points wins",
]
const CONTROLS = [
	"Tap at the crest. Lean left or right to balance.",
	"Steer left or right. Slide up or down to trim the sail.",
	"Hold to speed up. Release for tighter turns.",
	"Steer left or right. Hold to rise, release to drop.",
	"Tap to serve. Move to the marker and tap to jump.",
]
const WINS = [
	"You rode the wave all the way in!",
	"Four gates clear. Good sail trim!",
	"Five clean gates. Great cornering!",
	"Four rings and a smooth landing!",
	"You took the match!",
]
const CUES = {
	"crest": "Tap when the dot reaches green.",
	"stand": "Tap now! Get on your feet.",
	"balance": "Keep the gold dot in the green.",
	"trim_up": "Push up to move the dot right.",
	"trim_down": "Push down to move the dot left.",
	"steer": "Hold this line between the flags.",
	"throttle": "Hold the throttle to pick up speed.",
	"ease": "Ease off to turn more sharply.",
	"lift": "Hold to climb to the ring.",
	"lower": "Release to drop to the ring.",
	"land": "Release now for a soft landing.",
	"serve": "Aim left or right. Tap to serve.",
	"receive": "Move toward the landing spot.",
	"jump": "Tap to jump! Aim for open sand.",
	"aim": "Get ready for the return.",
	"point": "Your point! Keep it up.",
	"missed": "Get to the marker before you jump.",
	"net": "Into the net. Jump a little earlier.",
	"out": "Out! Ease up on the stick.",
}
const MISSES = {
	"fall": "Lean in short bursts to stay in the green.",
	"boundary": "Turn back toward the center sooner.",
	"gate": "Start your turn as you pass each gate.",
	"splash": "Hold to climb as soon as the tow starts.",
	"defeat": "Move in first. Tap to jump as the ball drops.",
	"timeout": "Keep the pace up between gates.",
}

static func _line(source:String, zh:bool) -> String:
	return String(ZH.get_message(source)) if zh else source

static func goal(sport:int, zh:bool) -> String:
	return _line(GOALS[sport],zh)

static func controls(sport:int, zh:bool) -> String:
	return _line(CONTROLS[sport],zh)

static func say(r, zh:bool) -> String:
	# The same left/right cue means balancing the board or steering.
	if r.hint in ["left","right"]:
		if r.sport == 0:
			return _line("Lean left." if r.hint == "left" else "Lean right.",zh)
		return _line("Steer left." if r.hint == "left" else "Steer right.",zh)
	if r.sport in [1,2] and r.progress == r.gates.size() and r.hint == "steer":
		return _line("Straight ahead to the finish!",zh)
	if r.sport == 3 and r.hint == "steer":
		return _line("Hold this height through the ring.",zh)
	if r.hint == "aim" and r.incoming:
		return _line("Aim away from your opponent.",zh)
	return _line(CUES.get(r.hint,GOALS[r.sport]),zh)

static func result(r, zh:bool) -> String:
	if r.won:
		return _line(WINS[r.sport],zh)
	if r.reason == "gate" and r.sport == 3:
		if r.progress == r.gates.size():
			return _line("Release just after the last ring to land.",zh)
		return _line("Match the height and aim for the center.",zh)
	if r.reason == "timeout":
		if r.sport == 0: return _line("Tap at the first crest. Don't hold.",zh)
		if r.sport == 1: return _line("Hold for trim assist while you steer.",zh)
	return _line(MISSES.get(r.reason,GOALS[r.sport]),zh)
