extends RefCounted

const Visits = preload("res://scripts/features/lights/visit_book.gd")
const Calls = preload("res://scripts/features/lights/call_book.gd")
const Friends = preload("res://scripts/features/friend_book.gd")
const KEY = "bay33_visitors"
const STORIES = ["visit", "wedding", "help"]
const ACTIONS = {"visit":"invite", "wedding":"chat", "help":"help"}
# Same private threshold as Visit.interact("invite"). Previewing an offer
# must never perform the interaction, even on a throwaway life.
const GOALS = [6, 2, 4, 3, 3]
const STALE = "Plans have changed."
const UNSAVED = "Could not save. Please try again."

# Only the latest decision is needed. One invitation per day prevents an
# inbox backlog, and keeps the next-day reply until the player reads it.
static func valid(d, s) -> bool:
	if not d is Dictionary:
		return false
	if d.is_empty():
		return true
	if d.size() != 5 or not Visits.D._adult(d.get("id")) or d.get("story") not in STORIES:
		return false
	if not Visits.Num.integer(d.get("day"), 1, s.day) or not d.get("seen") is bool:
		return false
	if d.get("choice") == "cancel":
		return d.seen
	return d.get("choice") in ["accept", "decline", "defer"] and (not d.seen or d.day < s.day)

static func home(sim) -> int:
	var villa = sim.s.extensions.get("lights", {}).get("build", {})
	if villa.get("owned", false):
		return 1 + int(villa.style)
	return 0 if sim.housed() else -1

static func _away(s, id) -> bool:
	if Visits._out(s, id):
		return true
	var lights = s.extensions.get("lights", {})
	var fair = lights.get("commons", {})
	if fair.get("end") == 0 and fair.team.any(func(n): return n == id):
		return true
	var stall = lights.get("sidewalk", {})
	if stall.get("end") == 0 and id in [stall.a, stall.b]:
		return true
	if lights.get("cinema", {}).get("active", {}).get("guest") == id:
		return true
	var picnic = s.extensions.get("picnic", {})
	if picnic.get("day") == s.day and picnic.get("who") == id and picnic.get("state") in ["booked", "playing"]:
		return true
	var plan = Friends.pending(s)
	return plan.get("who") == id and plan.day == s.day

static func reason(sim, id, story) -> String:
	if not sim.is_solo() or not Visits.D._adult(id) or story not in STORIES:
		return STALE
	id = int(id)
	var s = sim.s
	if s.time < 480 or s.time >= 1260 or Visits.N.family(s).get("who") == id:
		return STALE
	# In the original invite action a second tap on the *current guest*
	# means goodbye. Check both directions before even previewing that action.
	if Calls.active(s) > 0 or Calls.pending(s) != "" or _away(s, id):
		return STALE
	if story != "help" and Visits.home_reason(sim, id) != "":
		return STALE
	if Visits.check_action(sim, id, ACTIONS[story]) != "":
		return STALE
	var goal = GOALS[Visits.personality(s, id)]
	if sim.greet(id) < goal and Visits.profile(s, id).trust < goal:
		return STALE
	return ""

static func _event(sim, id, story, phase, rescheduled = false, choice = "") -> Dictionary:
	var day = int(sim.s.day)
	return {"id":int(id), "story":story, "day":day, "phase":phase, "home":home(sim),
		"rescheduled":rescheduled, "choice":choice, "key":"%d:%s:%d" % [id, story, day]}

# Pure projection, including across midnight. A due reservation holds its
# place until resolved, even if a schedule conflict temporarily blocks it.
static func next_event(sim, d, story = "", id = -1) -> Dictionary:
	var s = sim.s
	if not sim.is_solo() or not valid(d, s) or d.get("day") == s.day:
		return {}
	if not d.is_empty() and d.choice == "defer":
		if s.day > d.day + 1:
			return _event(sim, d.id, d.story, "expired", true)
		if d.seen:
			var phase = "offer" if reason(sim, d.id, d.story) == "" else "expired"
			return _event(sim, d.id, d.story, phase, true)
	if not d.is_empty() and not d.seen:
		return _event(sim, d.id, d.story, "reply", false, d.choice)
	if (story != "" and story not in STORIES) or (id != -1 and not Visits.D._adult(id)):
		return {}
	# Rotate stories and seed the first resident once per in-game day.
	var first = Visits.Residents.number(s, 223 + int(s.day)) % Visits.IDS.size()
	for i in (STORIES.size() if story == "" else 1):
		var kind = STORIES[(int(s.day) - 1 + i) % STORIES.size()] if story == "" else story
		for j in (Visits.IDS.size() if id == -1 else 1):
			var who = Visits.IDS[(first + j) % Visits.IDS.size()] if id == -1 else int(id)
			if reason(sim, who, kind) == "":
				return _event(sim, who, kind, "offer")
	return {}

static func _accept(sim, event) -> bool:
	var op = ACTIONS[event.story]
	var id = int(event.id)
	var local = sim.local
	# Legacy interact saves internally. Stage all effects in memory and do
	# one write only after the invitation and the legacy record agree.
	sim.local = false
	Visits.interact(sim, id, op)
	sim.local = local
	if not Visits.used(sim.s, id, Visits.OPS.find(op)):
		return false
	if event.story == "visit":
		return Visits.visitor(sim.s) == id and Calls.active(sim.s) == id
	if event.story == "wedding":
		Visits._record(sim, id, "Wedding toast", "We raised our glasses to the happy couple.")
		sim.event("I joined %s for a wedding toast." % sim.PEOPLE[id])
	return true

# Desk.s and Desk.data can still be open behind the invitation. Preserve
# dictionary identity when undoing a failed save, including nested ledgers.
static func _restore(target, snapshot):
	for key in target.keys():
		if not snapshot.has(key):
			target.erase(key)
	for key in snapshot:
		var value = snapshot[key]
		if value is Dictionary and target.get(key) is Dictionary:
			_restore(target[key], value)
		elif value is Array and target.get(key) is Array:
			if value != target[key]:
				target[key].assign(value)
		else:
			target[key] = value

# d is the caller's isolated record until the key is registered. A supplied
# persist(sim, d) commits the pair; it must report failure without publishing.
static func decide(sim, d, event, choice, persist = Callable()) -> String:
	if sim.source == "blocked" or sim.choosing or not valid(d, sim.s):
		return UNSAVED
	if not event is Dictionary or not Visits.D._adult(event.get("id")) or event.get("story") not in STORIES:
		return STALE
	var current = next_event(sim, d, event.story, event.id)
	if current.is_empty():
		return STALE
	for field in current:
		if current[field] != event.get(field):
			return STALE
	match current.phase:
		"offer":
			if choice not in ["accept", "decline", "defer"]:
				return STALE
		"reply":
			if choice != "read":
				return STALE
		"expired":
			if choice != "cancel":
				return STALE
	var prior = d.duplicate()
	var before = sim.s.duplicate(true)
	var dirty = sim.dirty
	var ok = choice != "accept" or _accept(sim, current)
	if ok:
		if choice == "read":
			d.seen = true
		else:
			d.assign({"day":current.day, "story":current.story, "id":current.id,
				"choice":choice, "seen":choice == "cancel"})
		sim.dirty = true
		if persist.is_null():
			sim.save()
			ok = not sim.local or sim.saved
		else:
			ok = persist.is_valid() and persist.call(sim, d) == true
	if not ok:
		_restore(sim.s, before)
		d.assign(prior)
		sim.dirty = dirty
		return UNSAVED
	return ""
