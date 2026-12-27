extends RefCounted

# A visit lives entirely on this table. The profile is a snapshot, never
# the household object. Even a completed visit leaves daily care untouched.
const AREAS = ["back", "side", "paws", "tail"]
const SCARVES = ["coral", "mint", "gold"]
const SOAP = 0.60
const RINSE = 0.55
const DRY = 0.60
const BRUSH = 0.50

var state: Dictionary = {}

func setup(profile: Dictionary):
 var cat = profile.species == "cat"
 state = {
  "profile": profile.duplicate(true), "phase": "welcome", "tool": "",
  "zones": {}, "comfort": 1.0, "tense": false, "shake": 0.0, "relax": 0.0,
  "scarf": "", "wanted": "coral" if cat else "mint",
  "direction": 0, "preferred": 0 if cat else 1,
  "hint": "", "target": "", "progress": 0.0, "dragging": false
 }
 for area in AREAS:
  state.zones[area] = {"dirt": 1.0, "foam": 0.0, "wet": 0.0, "brush": 0.0, "comfort": 1.0}

func tick(dt: float):
 if state.is_empty() or not is_finite(dt) or dt <= 0.0:
  return
 state.shake = maxf(0.0, state.shake - dt)
 state.relax = maxf(0.0, state.relax - dt)
 # Pausing between passes helps, but a startled pet needs explicit reassurance.
 if not state.dragging and not state.tense and state.comfort < 1.0:
  for zone in state.zones.values():
   zone.comfort = minf(1.0, zone.comfort + dt * 0.085)
  _comfort()

func act(op: String) -> bool:
 if state.is_empty() or state.dragging:
  return false
 if op == "calm" and state.phase in ["wash", "dry", "brush"]:
  if state.relax > 0.0 and not state.tense:
   return false
  for zone in state.zones.values():
   zone.comfort = 1.0
  state.shake = 0.0
  state.relax = 1.2
  state.tense = false
  _comfort()
 elif state.tense:
  return false
 elif op == "next":
  match state.phase:
   "welcome": state.phase = "inspect"
   "inspect":
    state.phase = "wash"
    state.tool = "soap"
   "style":
    if state.scarf != state.wanted:
     state.hint = "scarf"
     return false
    state.phase = "review"
   _: return false
 elif state.phase == "wash" and op in ["soap", "rinse"]:
  state.tool = op
 elif state.phase == "dry" and op == "direction":
  state.direction = 1 - state.direction
 elif state.phase == "style" and op in SCARVES:
  state.scarf = op
 else:
  return false
 _guide()
 return true

func stroke(zone: String, amount: float, with_grain: bool) -> bool:
 if state.is_empty() or state.tense or zone not in AREAS or amount <= 0.0 or not is_finite(amount):
  return false
 var part = state.zones[zone]
 match state.tool:
  "soap":
   if part.dirt <= 0.0:
    return false
   part.dirt = _remaining(part.dirt, amount / SOAP)
   part.foam = 1.0 - part.dirt
   part.wet = part.foam * 0.4
  "rinse":
   if part.dirt > 0.0:
    state.hint = "soap"
    return false
   if part.foam <= 0.0:
    return false
   part.foam = _remaining(part.foam, amount / RINSE)
   part.wet = 1.0
   _feel(part, zone, -amount * (0.28 if state.preferred == 0 else 0.11))
  "dryer":
   if part.wet <= 0.0:
    return false
   if state.direction != state.preferred:
    # Cats dislike the direct jet. A dog wriggles away from a slow, tickly pass.
    _feel(part, zone, -amount * (1.25 if state.preferred == 0 else 0.80))
    state.hint = "calm" if state.tense else "direction"
    return false
   part.wet = _remaining(part.wet, amount / DRY)
   _feel(part, zone, amount * 0.18)
  "brush":
   if part.brush >= 1.0:
    return false
   if not with_grain:
    _feel(part, zone, -amount)
    state.hint = "calm" if state.tense else "grain"
    return false
   part.brush = 1.0 - _remaining(1.0 - part.brush, amount / BRUSH)
   _feel(part, zone, amount * 0.35)
  _: return false
 _guide()
 return true

func _remaining(value: float, delta: float) -> float:
 # Snap the final subpixel to avoid requiring a last stroke for roundoff.
 return 0.0 if value - delta < 0.0001 else value - delta

func _feel(part: Dictionary, area: String, delta: float):
 if delta < 0.0:
  if area == ("tail" if state.preferred == 0 else "paws"):
   delta *= 1.3
  if state.profile.get("young", false):
   delta *= 1.15
 part.comfort = clampf(part.comfort + delta, 0.0, 1.0)
 _comfort()

func _comfort():
 # Show the most sensitive spot so distress on one paw is never averaged away.
 state.comfort = 1.0
 for part in state.zones.values():
  state.comfort = minf(state.comfort, part.comfort)
 if state.comfort <= 0.22:
  state.tense = true
  state.relax = 0.0

func _guide():
 state.hint = ""
 state.target = ""
 state.progress = 0.0
 if state.phase in ["style", "review"]:
  if state.scarf == state.wanted:
   state.progress = 1.0
  elif not state.scarf.is_empty():
   state.hint = "scarf"
  return
 if state.phase not in ["wash", "dry", "brush"]:
  return
 var soapy = ""
 var dirty = ""
 for area in AREAS:
  var z = state.zones[area]
  match state.phase:
   "wash":
    # A partially lathered area can only be rinsed once the dirt lifts.
    state.progress += 0.5 * (1.0 - z.dirt)
    if z.dirt > 0.0:
     if dirty == "": dirty = area
    else:
     state.progress += 0.5 * (1.0 - z.foam)
     if z.foam > 0.0 and soapy == "": soapy = area
   "dry":
    state.progress += 1.0 - z.wet
    if z.wet > 0.0 and state.target == "": state.target = area
   "brush":
    state.progress += z.brush
    if z.brush < 1.0 and state.target == "": state.target = area
 state.progress /= AREAS.size()
 if state.phase == "wash":
  state.target = dirty if state.tool == "soap" else soapy
  if state.target == "" and dirty != "":
   state.target = dirty
   state.hint = "soap"
  elif state.target == "" and soapy != "":
   state.target = soapy
   state.hint = "rinse"
 elif state.phase == "dry" and state.direction != state.preferred:
  state.hint = "direction"
 if state.target != "":
  return

 match state.phase:
  "wash":
   state.phase = "dry"
   state.tool = "dryer"
   state.shake = 0.85
   for z in state.zones.values():
    z.comfort = 0.2
   _comfort()
  "dry":
   state.phase = "brush"
   state.tool = "brush"
  "brush":
   state.phase = "style"
   state.tool = ""
 _guide()
 if state.tense: state.hint = "calm"
