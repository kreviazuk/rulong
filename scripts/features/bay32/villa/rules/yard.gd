extends RefCounted

# This is another view of the player's Build a Home plan. The seven
# planters project the south edge of the ground floor onto the terrace.
const Rooms=preload("res://scripts/features/lights/build_rooms.gd")
const Hearth=preload("res://scripts/features/lights/hearth_book.gd")
const P=Rooms.P
const SLOTS=[45,46,47,48,50,51,52]
# Materials for a new fitting only. Neither a deed nor access to existing
# fixtures is sold here. The palette is shared with Home Life.
const MATERIALS={17:4,18:8,21:6,24:12,8:3}

var _history=[]
var _owner

static func slots(_s):
 return SLOTS.duplicate()

static func cost(item):
 if not P.Num.integer(item,1,32):return -1
 return MATERIALS.get(int(item),-1)

static func _lights(s):
 return s.extensions.get("lights",{})

static func _safe(s):
 var lights=_lights(s)
 var plan=lights.get("build",{})
 return P.valid(plan,s) and not plan.is_empty() and Hearth.valid(lights.get("hearth",{}),s)

static func _owned(s):
 return _safe(s) and _lights(s).build.owned

# Numeric IDs from a JSON save are floats. Keep private beds out of the
# door lock map even when the bed ID would fail a typed array lookup.
static func _door_locks(plan,home):
 var doors={}
 var locks=home.get("locks",{})
 for key in locks:
  if int(plan.cells[int(key)][1]) not in [1,29]:doors[key]=locks[key]
 return doors

# A visit never initializes the house or its residents. Resolve real
# furniture, not site defaults, including objects moved to another floor.
# The car and the floor finish are different parts of a garage.
static func read(s,who="me"):
 var lights=_lights(s)
 var safe=_safe(s)
 var plan=lights.build.duplicate(true) if safe else P.create(0)
 var home=lights.get("hearth",{}) if safe else {}
 var locks=_door_locks(plan,home)
 var result={"plan":plan,"owned":plan.owned,"theme":int(home.get("theme",0)),
  "pool":-1,"garage":-1,"car":-1,"garden":-1,"tree":-1}
 for floor_id in 3:
  var base=floor_id*P.SIZE
  var rows=plan.cells.slice(base,base+P.SIZE)
  var reachable=Rooms.access(rows,locks,base,who)
  for i in P.SIZE:
   if not reachable.has(i):continue
   var at=base+i
   if rows[i][0]==6 and result.garage<0:result.garage=at
   match int(rows[i][1]):
    17:
     if result.garden<0:result.garden=at
    18:
     if result.tree<0:result.tree=at
    20:
     if result.pool<0:result.pool=at
    23:
     if result.car<0:result.car=at
 if result.garden<0:result.garden=result.tree
 return result

# Preserve all previously usable routes. Unlike a blanket demand that
# every room be connected, this also handles older sealed-off rooms.
static func _keeps_paths(before,after,locks={},who=""):
 var reachable=Rooms.access(after,locks,0,who)
 for i in Rooms.access(before,locks,0,who):
  if not reachable.has(i):return false
 return true

static func check(s,cell,item):
 if not _owned(s):return "preview"
 if not P.Num.integer(cell,0,P.SIZE-1) or cost(item)<0:return "bounds"
 var i=int(cell)
 if i==P.ENTRY or i==40:return "blocked"
 if i not in SLOTS:return "bounds"
 var lights=_lights(s)
 var home=lights.get("hearth",{})
 var rows=lights.build.cells.slice(0,P.SIZE)
 if rows[i][1]!=0:return "occupied"
 # Never paint over rooms, paths, doorways (from either side) or
 # existing metadata left behind by a previous renovation.
 if int(rows[i][0]) not in [0,5,8,9,10,11]:return "blocked"
 for d in 4:
  var j=Rooms.neighbor(i,d)
  if j>=0 and rows[maxi(i,j)][2+d%2]==2:return "blocked"
 for field in ["quality","turns","locks"]:
  if home.get(field,{}).has(str(i)):return "occupied"
 var actors=home.get("actors",{})
 for actor in actors.values():
  if actor.cell==i:return "occupied"
  for job in actor.queue:
   if job[0]==i:return "occupied"
 var proposal=rows.duplicate()
 proposal[i]=rows[i].duplicate()
 proposal[i][1]=int(item)
 var locks=_door_locks(lights.build,home)
 if not Rooms.access(proposal,locks,0,"me").has(i):return "blocked"
 if not _keeps_paths(rows,proposal):return "blocked"
 if not locks.is_empty():
  # A second corridor may exist but still require someone else's key.
  var people=actors.keys()
  if "me" not in people:people.append("me")
  for who in people:
   if not _keeps_paths(rows,proposal,locks,who):return "blocked"
 if s.cash<cost(item):return "cash"
 return ""

# Desk.save() has no return value. A real disk write is acknowledged by
# Life.saved + dirty, while a sandbox host may return an explicit bool.
static func persist(h):
 var sim=h.sim
 if not is_same(sim.s,h.s) or not sim.is_solo() or sim.source=="blocked" or sim.choosing:return false
 sim.dirty=true
 var ok=h.call("save")
 if ok is bool:return ok
 return sim.saved and (not sim.local or not sim.dirty)

# Undo is session-local. Guard against a reload, another editor, life
# actions, a changed deed or family queue, and a second refund.
static func _snapshot(s):
 var lights=_lights(s)
 return {"build":lights.build.duplicate(true),"home":lights.hearth.duplicate(true) if lights.has("hearth") else null,
  "day":s.day,"time":s.time,"cash":s.cash}

func can_undo(s):
 if _history.is_empty() or not is_same(_owner,s):return false
 # Called during drawing. Compare live values with the committed copy
 # directly, without cloning or revalidating every floor on every frame.
 var after=_history.back().after
 if s.day!=after.day or s.time!=after.time or s.cash!=after.cash:return false
 var lights=_lights(s)
 return lights.get("build")==after.build and lights.get("hearth")==after.home

# Preserve the dictionaries held by the Build and Home Life hosts.
static func _restore(s,snapshot,cell):
 var lights=_lights(s)
 s.cash=snapshot.cash
 if cell>=0:
  lights.build.cells[cell][1]=snapshot.build.cells[cell][1]
 elif snapshot.home==null:
  lights.erase("hearth")
 else:
  var home=lights.get_or_add("hearth",{})
  if snapshot.home.is_empty():home.clear()
  else:
   if home.is_empty():home.merge(snapshot.home.duplicate(true))
   else:home.theme=snapshot.home.theme

func _commit(h,before,cell,dirty):
 var s=h.s
 if not persist(h):
  _restore(s,before,cell)
  h.sim.dirty=dirty
  return "save"
 if not is_same(_owner,s) or (not _history.is_empty() and _history.back().after!=before):
  _history.clear()
 _owner=s
 _history.append({"before":before,"after":_snapshot(s),"cell":cell})
 if _history.size()>15:_history.pop_front()
 return ""

func place(h,cell,item):
 if not is_same(h.sim.s,h.s):return "save"
 var reason=check(h.s,cell,item)
 if reason!="":return reason
 var before=_snapshot(h.s)
 var dirty=h.sim.dirty
 if not h.sim.pay(cost(item)):return "cash"
 _lights(h.s).build.cells[int(cell)][1]=int(item)
 return _commit(h,before,int(cell),dirty)

func style(h,theme):
 if not _owned(h.s):return "preview"
 if not P.Num.integer(theme,0,3):return "bounds"
 var lights=_lights(h.s)
 if lights.get("hearth",{}).get("theme",0)==theme:return ""
 var before=_snapshot(h.s)
 var home=lights.get_or_add("hearth",{})
 if home.is_empty():home.merge(Hearth.initial(h.s))
 home.theme=int(theme)
 return _commit(h,before,-1,h.sim.dirty)

func undo(h):
 if _history.is_empty():return "empty"
 if not can_undo(h.s):return "stale"
 var action=_history.back()
 var dirty=h.sim.dirty
 _restore(h.s,action.before,action.cell)
 if not persist(h):
  _restore(h.s,action.after,action.cell)
  h.sim.dirty=dirty
  return "save"
 _history.pop_back()
 return ""
