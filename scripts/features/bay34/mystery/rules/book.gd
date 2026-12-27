extends RefCounted

const Num = preload("res://scripts/features/learning_book.gd")
const KEY = "bay34_mystery"

# Indices are persistent. The stamps also appear on the backs of the real props.
# Each first witness remembers one detail incorrectly. The other supplies context.
const CASES = [
	{
		"name": "The stray bread basket",
		"question": "I sent breakfast to the market. Why did my basket come back from the diner?",
		"sites": [4, 2, 11],
		"items": [
			{"site": 4, "kind": "basket", "stamp": "07:10 / SIX", "name": "Willow basket",
				"fact": "07:10   Six warm rolls packed for the market crew."},
			{"site": 11, "kind": "receipt", "stamp": "07:40 / FREE", "name": "House slip",
				"fact": "07:40   Six rolls, table by the heater. No charge."},
			{"site": 2, "kind": "sign", "stamp": "07:25 / SHUT", "name": "Rain sign",
				"fact": "07:25   West gate shut for the morning. Flooded steps."},
			{"site": 4, "kind": "tag", "stamp": "07:15 / WEST", "name": "Torn address tag",
				"fact": "07:15   Dispatch copy. Market, west gate. Blue ribbon."}
		],
		"witnesses": [
			{"site": 2, "person": 3, "name": "Kai", "words": "The west gate stayed open past eight. I'm sure of it. I had the east shift."},
			{"site": 11, "person": 12, "name": "Oscar", "words": "Six market coats by my heater. The rider hung a blue ribbon there to dry."}
		],
		"order": [0, 3, 2, 1], "conflict": 2,
		"options": ["The bakery wrote the wrong address.", "The rider followed the crew out of the rain.", "The diner bought the rolls to sell."],
		"solution": 1,
		"truth": "The west steps flooded. The rider found all six workers warming up at the diner.",
		"action": ["Draw a rainy-day route", "Thank the rider with a roll"],
		"mail": [
			"Your little map is under the lid. Today the crew drew a sun beside the diner.",
			"Our rider split the extra roll with Kai. He tied the blue ribbon to her bell."
		],
		"gift": "Blue ribbon"
	},
	{
		"name": "The missing timetable",
		"question": "The last bus timetable vanished. How did my dad know when to catch his ride home?",
		"sites": [14, 12, 24],
		"items": [
			{"site": 24, "kind": "clock", "stamp": "21:50 / FIX", "name": "Dial timer",
				"fact": "21:50   Timer tested. The large-print bus times light up again."},
			{"site": 14, "kind": "ticket", "stamp": "22:10 / LAST", "name": "Punched stub",
				"fact": "22:10   Punched on boarding the last bus. One senior fare."},
			{"site": 14, "kind": "sign", "stamp": "21:30 / DARK", "name": "Service notice",
				"fact": "21:30   Display dark. Panel removed for service."},
			{"site": 12, "kind": "tag", "stamp": "21:40 / LED", "name": "Parcel label",
				"fact": "21:40   LED strip for the station. Collected by Hugo."}
		],
		"witnesses": [
			{"site": 14, "person": 13, "name": "June", "words": "Nobody boarded the last bus. I left when the board went dark."},
			{"site": 24, "person": 8, "name": "Hugo", "words": "I fix arcade lights. A man with a cane helped me test the big numbers at the stop."}
		],
		"order": [2, 3, 0, 1], "conflict": 1,
		"options": ["The last bus was cancelled.", "The panel went into an arcade game.", "Hugo fixed the display in time for Dad."],
		"solution": 2,
		"truth": "Hugo fitted a new light. Dad could read the times from his bench before the last bus.",
		"action": ["Send Hugo a thank-you ticket", "Print a spare timetable for Dad"],
		"mail": [
			"Hugo pinned your ticket above the workbench. Dad now tests every new light.",
			"Dad folded your timetable into his wallet. Tonight he helped a new driver read it."
		],
		"gift": "A tiny brass bus"
	}
]

# No snapshots of the street, people or player's wallet. A missing entry means
# unaccepted. A paused entry can survive overnight even with zero observations.
const EMPTY = {
	"active": false, "bits": 0, "sorted": false, "circled": false, "review": -1,
	"solved": false, "ending": 0, "day": 0, "read": false
}
const ALL_CLUES = 63

static func valid(d, s) -> bool:
	if not d is Dictionary or d.size() > CASES.size():
		return false
	for key in d:
		if key not in ["0", "1"]:
			return false
		var r = d[key]
		if not r is Dictionary or r.size() != EMPTY.size():
			return false
		for field in ["active", "sorted", "circled", "solved", "read"]:
			if not r.get(field) is bool:
				return false
		if not Num.integer(r.get("bits"), 0, ALL_CLUES) or not Num.integer(r.get("review"), -1, 3):
			return false
		if not Num.integer(r.get("ending"), 0, 2) or not Num.integer(r.get("day"), 0, s.day):
			return false
		if (r.sorted and r.bits != ALL_CLUES) or (r.circled and not r.sorted):
			return false
		if r.review >= 0 and (not r.circled or r.solved or r.review != CASES[int(key)].conflict):
			return false
		if r.solved and not r.circled:
			return false
		if r.ending > 0 and (r.active or not r.solved):
			return false
		if (r.ending == 0) != (r.day == 0) or (r.read and (r.day == 0 or r.day >= s.day)):
			return false
	return true

static func record(d, i) -> Dictionary:
	var r = d.get(str(i), EMPTY).duplicate()
	# JSON decodes integral numbers as floats. Masks and array indices need ints.
	for field in ["bits", "review", "ending", "day"]:
		r[field] = int(r[field])
	return r

# Pure transition. The caller checks physical proximity and publishes the
# returned copy only after the save succeeds. A refusal never changes d.
static func change(d, i, op, v, day):
	if not Num.integer(i, 0, CASES.size() - 1) or not Num.integer(day, 1, 2147483647):
		return null
	if not valid(d, {"day": day}):
		return null
	i = int(i)
	var file = CASES[i]
	var r = record(d, i)
	if op not in ["accept", "read"] and not r.active:
		return null
	match op:
		"accept":
			if r.active or r.ending != 0:
				return null
			r.active = true
		"pause":
			r.active = false
		"item", "talk":
			var item = op == "item"
			if not Num.integer(v, 0, 3 if item else 1):
				return null
			var flag = 1 << (int(v) if item else 4 + int(v))
			if item and v == r.review:
				r.review = -1
			elif r.bits & flag:
				return null
			r.bits |= flag
		"sort":
			if r.sorted or r.bits != ALL_CLUES or not v is Array or v != file.order:
				return null
			r.sorted = true
		"circle":
			if not r.sorted or r.circled or not Num.integer(v, file.conflict, file.conflict):
				return null
			r.circled = true
		"solve":
			if not r.circled or r.solved or r.review >= 0 or not Num.integer(v, 0, 2):
				return null
			if v == file.solution:
				r.solved = true
			else:
				r.review = file.conflict
		"send":
			if not r.solved or not Num.integer(v, 0, 1):
				return null
			r.ending = 1 + int(v)
			r.day = int(day)
			r.active = false
		"read":
			if r.ending == 0 or r.read or day <= r.day:
				return null
			r.read = true
		_:
			return null
	var result = d.duplicate(true)
	result[str(i)] = r
	return result
