extends RefCounted

const Trips = preload("res://scripts/features/lights/trips.gd")

# Trips owns the fare, time, two carry-ons, seat, stops and passport. Only
# the physical bag handoff and bridge admission last for one airport visit.
var trips = Trips.new()
var checked := false
var boarded := false
var gate := -1
var _ticket
var _writing := false

# Trips.act normally calls Desk.save() and then shows a success toast.
# Defer both until the original transaction can be validated and saved once.
class Receipt:
 var sim
 var s
 var data
 var time
 var requested := false
 var message := ""

 func _init(h):
  sim = h.sim
  s = h.s
  data = h.data
  time = h.time

 func save():
  requested = true

 func toast(text):
  message = text

static func _bound(h) -> bool:
 if h.key != "trips" or not is_same(h.s,h.sim.s):return false
 if h.sim.source == "blocked" or h.sim.choosing or not h.sim.is_solo():return false
 var lights = h.s.extensions.get("lights")
 return lights is Dictionary and is_same(lights.get("trips"),h.data) and Trips.valid(h.data,h.s)

func start(h) -> bool:
 release()
 if not _bound(h) or not h.sim.valid(h.s):return false
 trips.start(h)
 _ticket = h.data
 # Old Sky Tickets saves only indicate whether packing has started.
 checked = h.data.p >= 2 or not h.data.b.is_empty()
 _update_gate()
 return true

func _update_gate():
 gate = int(_ticket.d)
 if gate >= 0 and _ticket.p >= 2:gate = (gate+1)%3

func mount(h,g):
 if _ticket != null and is_same(_ticket,h.data):trips.mount(h,g)

func release():
 trips.release()
 trips.memory = 0
 trips.hint = false
 checked = false
 boarded = false
 gate = -1
 _ticket = null

func _active(h) -> bool:
 return _ticket != null and not _writing and is_same(_ticket,h.data) and _bound(h) and not h.data.is_empty()

func act(h,op:String,v:int=0) -> String:
 if not _active(h):return "invalid"
 var p = int(h.data.p)
 match op:
  "go":
   if p != 0 or v not in range(3):return "phase"
  "drop":
   if p != 1 or checked:return "phase"
   checked = true
   return "ok"
  "bag","sec":
   if p != 1 or (op == "bag" and v not in range(4)):return "phase"
   if not checked:return "drop"
  "board":
   if p != 2 or boarded:return "phase"
   if v != gate:return "gate"
   if h.data.st < 0:return "seat"
   boarded = true
   return "ok"
  "unboard":
   if p != 2 or not boarded:return "phase"
   boarded = false
   return "ok"
  "back_sec","seat":
   if p != 2 or boarded or (op == "seat" and v not in range(3)):return "phase"
   if op == "seat" and h.data.st == v:return "ok"
  "fly":
   if p != 2:return "phase"
   if not boarded:return "pass"
   if h.data.st < 0:return "seat"
   if h.data.st != v:return "row"
  "book":
   if p not in [0,5]:return "phase"
  "home":
   if p not in [5,6]:return "phase"
  "page":
   if p != 6 or v not in [-1,1] or h.data.m.is_empty():return "phase"
   trips.act(h,op,v)
   return "ok"
  "s1","stop","s2":
   if p not in [3,4] or v not in range(3):return "phase"
  _:return "phase"
 return _transact(h,op,v)

# Keep the original walk/drag, route selection, camera and itinerary inputs.
# Only the buttons that alter the booked trip need the same save barrier.
func input(h,kind,p) -> String:
 if _ticket == null or not is_same(_ticket,h.data):return "invalid"
 if kind == "down":
  for btn in trips.hot:
   if not btn[0].has_point(p):continue
   if btn[1] in ["s1","stop","s2","book","home","page"]:
    trips.hot = []
    return act(h,btn[1],btn[2])
   break
 trips.input(h,kind,p)
 return "ok"

# Life.advance can update needs, the garden and resident schedules. Keep
# dictionary references alive for all hosts, including the original Desk.
static func _restore(dst:Dictionary,before:Dictionary):
 for key in dst.keys():
  if not before.has(key):dst.erase(key)
 for key in before:
  if dst.get(key) is Dictionary and before[key] is Dictionary:
   _restore(dst[key],before[key])
  elif dst.get(key) is Array and before[key] is Array:
   dst[key].assign(before[key])
  else:
   dst[key] = before[key]

static func _persist(h) -> bool:
 if not _bound(h) or not h.sim.valid(h.s):return false
 h.sim.dirty = true
 var saved = h.call("save")
 if saved is bool:return saved
 return h.sim.saved and (not h.sim.local or not h.sim.dirty)

func _transact(h,op,v) -> String:
 var before = h.s.duplicate(true)
 var dirty = h.sim.dirty
 var was_walking = trips.strolling
 var point = trips.world.point if was_walking else Vector2.ZERO
 var memory = trips.memory
 var hint = trips.hint
 var at_destination = h.data.p >= 3
 var receipt = Receipt.new(h)
 _writing = true
 trips.act(receipt,op,v)
 var failed = receipt.requested and not _persist(h)
 _writing = false
 if failed:
  _restore(h.s,before)
  h.sim.dirty = dirty
  trips.memory = memory
  trips.hint = hint
  if op == "fly":trips.close_world()
  if was_walking and not trips.strolling:
   trips.enter_world(h,h.data.d)
   trips.world.point = point
  return "save"
 if at_destination and not receipt.message.is_empty():h.toast(receipt.message)
 if not receipt.requested:
  if op == "bag":return "jug" if v == 3 else "full"
  if op == "sec":return "pair"
  if not h.sim.Lights.Walk.route(h.s).is_empty():return "walk"
  if h.s.time + (50 if op == "go" else (15 if op == "fly" else 10)) > 1439:return "late"
  if op == "go" or (op == "s2" and h.s.cash < Trips.S2[h.data.d][v][2]):return "cash"
  return "phase"
 if op in ["go","home","book"]:checked = false
 if op in ["fly","home","book"]:boarded = false
 _update_gate()
 return "ok"
