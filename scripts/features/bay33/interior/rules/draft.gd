extends RefCounted

# Only the two surface palettes need new storage. Build a Home owns the
# furniture grid and Home Life owns facing, comfort and bed assignments.
const Rooms=preload("res://scripts/features/lights/build_rooms.gd")
const H=preload("res://scripts/features/lights/hearth_book.gd")
const P=Rooms.P
const Num=P.Num
const KEY="bay33_interior"
const DEFAULT={"walls":[0,0,0],"floors":[0,0,0]}
const FINISH_PRICE={"walls":6,"floors":8}
const PRICES=[0,14,16,18,15,8,16,11,4,24,18,14,25,8,20,16,10,
 -1,-1,-1,-1,-1,-1,-1,-1,6,14,12,9,22,8,16,7]
const LIMIT=32
var plan={}
var home={}
var finish={}
var owned=false
var cost=0
var dirty=false
var _owner
var _original={}
var _base={}
var _past=[]
var _future=[]
var _ready=false
var _saving=false

static func valid(d,_s):
 if not d is Dictionary:return false
 if d.is_empty():return true
 if d.size()!=2:return false
 for kind in DEFAULT:
  if not d.get(kind) is Array or d[kind].size()!=3:return false
  for color in d[kind]:
   if not Num.integer(color,0,3):return false
 return true

static func price(item):
 return PRICES[int(item)] if Num.integer(item,0,PRICES.size()-1) else -1

# Cell centres use Home Life coordinates, not viewport pixels. In particular,
# never clamp a release over a UI panel back into the nearest edge of the lot.
static func snap(level,cell:Vector2):
 if not Num.integer(level,0,2) or not cell.is_finite():return -1
 if not Rect2(-.5,-.5,9,6).has_point(cell):return -1
 return int(level)*P.SIZE+floori(cell.y+.5)*9+floori(cell.x+.5)

static func _record(s):
 var lights=s.extensions.get("lights",{})
 if not lights is Dictionary:return {}
 for key in ["build","hearth",KEY]:
  if lights.has(key) and not lights[key] is Dictionary:return {}
 return {"build":lights.get("build"),"home":lights.get("hearth"),"finish":lights.get(KEY),
  "day":s.day,"time":s.time}

func begin(h):
 _owner=h.s
 _original=_record(h.s).duplicate(true)
 var lights=h.s.extensions.get("lights",{})
 _ready=not _original.is_empty() and P.valid(lights.get("build",{}),h.s) and H.valid(lights.get("hearth",{}),h.s) and valid(lights.get(KEY,{}),h.s)
 plan=lights.get("build",{}).duplicate(true) if _ready else {}
 if plan.is_empty():
  var lot=h.data.get("preview",{})
  plan=lot.duplicate(true) if _ready and P.valid(lot,h.s) and not lot.is_empty() and not lot.owned else P.create(0)
 owned=plan.owned
 home=lights.get("hearth",{}).duplicate(true) if _ready else {}
 if home.is_empty():home=H.initial(h.s)
 finish=lights.get(KEY,{}).duplicate(true) if _ready else {}
 if finish.is_empty():finish=DEFAULT.duplicate(true)
 _base=_snapshot()
 _past.clear()
 _future.clear()
 _past.append(_base)
 _recount()
 return "" if _ready else "invalid"

func _snapshot():
 return {"plan":plan,"home":home,"finish":finish}.duplicate(true)

func _intact():
 if not _ready or _saving:return false
 var saved=_past.back()
 return plan==saved.plan and home==saved.home and finish==saved.finish

# Reuse the family's existing furniture before billing for additional pieces.
# Moving or turning is free. Removing old furnishings never generates cash.
func _recount():
 dirty=_past.back()!=_base
 cost=0
 if not dirty:return
 var delta={}
 for i in plan.cells.size():
  var old=int(_base.plan.cells[i][1])
  var item=int(plan.cells[i][1])
  if old==item:continue
  delta[old]=delta.get(old,0)-1
  delta[item]=delta.get(item,0)+1
 for item in delta:
  cost+=maxi(0,delta[item])*price(item)
 for kind in FINISH_PRICE:
  for level in 3:
   if finish[kind][level]!=_base.finish[kind][level]:cost+=FINISH_PRICE[kind]

func _remember():
 var next=_snapshot()
 if next==_past.back():return
 _future.clear()
 _past.append(next)
 if _past.size()>LIMIT+1:_past.pop_front()
 _recount()

func can_undo():return _past.size()>1
func can_redo():return not _future.is_empty()

func _restore():
 var copy=_past.back().duplicate(true)
 plan=copy.plan
 home=copy.home
 finish=copy.finish
 _recount()
 return ""

func undo():
 if not can_undo() or _saving:return "empty"
 _future.append(_past.pop_back())
 return _restore()

func redo():
 if not can_redo() or _saving:return "empty"
 _past.append(_future.pop_back())
 return _restore()

func paint(level,kind,index):
 if not _intact():return "invalid"
 if not Num.integer(level,0,2) or not DEFAULT.has(kind) or not Num.integer(index,0,3):return "bounds"
 level=int(level)
 if finish[kind][level]!=index:
  finish[kind][level]=int(index)
  _remember()
 return ""

func _room(idx):
 var i=idx%P.SIZE
 if i==P.ENTRY or idx==40:return "entry"
 if idx in [45,46,47,48,50,51,52] or int(plan.cells[idx][0]) not in Rooms.FLOORS:return "yard"
 return ""

func _door(idx):
 var i=idx%P.SIZE
 var base=idx-i
 for side in 4:
  var j=Rooms.neighbor(i,side)
  if j>=0 and plan.cells[base+maxi(i,j)][2+side%2]==2:return true
 return false

# Rooms.access includes the usable side of furniture but never walks through
# it. Compare reach sets so old, already sealed corners do not freeze editing.
# A vacated tile behind a new piece can be a dead corner, not a lost route.
func _paths(src,dst):
 var base=dst-dst%P.SIZE
 var before=plan.cells.slice(base,base+P.SIZE)
 var after=before.duplicate(true)
 if src>=base and src<base+P.SIZE:after[src-base][1]=0
 after[dst-base][1]=1
 var doors={}
 for key in home.locks:
  var idx=int(key)
  if idx>=base and idx<base+P.SIZE and int(plan.cells[idx][1]) not in [1,29]:
   doors[key]=home.locks[key]
 var assigned=home.locks.get(str(src),"")
 var people=[""]
 if not doors.is_empty():
  people.append("me")
  if assigned!="" and assigned!="me" and not home.actors.has(assigned):people.append(assigned)
  for k in home.actors:
   if k!="me":people.append(k)
 for who in people:
  var locks={} if who=="" else doors
  var reach=Rooms.access(after,locks,base,who)
  if who in ["","me",assigned] and not reach.has(dst-base):return "path"
  for i in Rooms.access(before,locks,base,who):
   if base+i!=src and not reach.has(i):return "path"
 return ""

func check(src,dst,item,turn):
 if not _intact():return "invalid"
 if not Num.integer(src,-1,161) or not Num.integer(dst,0,161) or not Num.integer(turn,0,3) or price(item)<0:return "bounds"
 src=int(src)
 dst=int(dst)
 item=int(item)
 if not item and (src<0 or src!=dst):return "bounds"
 if src>=0:
  var origin=_room(src)
  if origin!="":return origin
  var old=int(plan.cells[src][1])
  if old==0 or price(old)<0 or (item and old!=item):return "bounds"
  if home.locks.has(str(src)) and (old not in [1,29] or not item):return "locked"
 var problem=_room(dst)
 if problem!="":return problem
 if item and _door(dst):return "door"
 if src!=dst:
  if plan.cells[dst][1]!=0:return "occupied"
  if home.locks.has(str(dst)):return "locked"
  if home.quality.has(str(dst)) or home.turns.has(str(dst)):return "occupied"
 for actor in home.actors.values():
  if actor.cell==dst or actor.cell==src:return "busy"
  for job in actor.queue:
   if job[0]==dst or job[0]==src:return "busy"
 # Every supported model fits one Build cell in all four orientations.
 # Vacating its old cell on another floor can only improve access there.
 if item and src!=dst:return _paths(src,dst)
 return ""

func place(src,dst,item,turn):
 var issue=check(src,dst,item,turn)
 if issue!="":return issue
 src=int(src)
 dst=int(dst)
 item=int(item)
 if src>=0 and (src!=dst or not item):
  plan.cells[src][1]=0
  for key in ["quality","turns","locks"]:
   var map=home[key]
   if item and map.has(str(src)):map[str(dst)]=map[str(src)]
   map.erase(str(src))
 plan.cells[dst][1]=item
 if item and home.turns.get(str(dst),0)!=turn:
  if turn==0:home.turns.erase(str(dst))
  else:home.turns[str(dst)]=int(turn)
 _remember()
 return ""

# Keep the active Build and Home Life dictionaries alive. No Desk.open for
# an unregistered key. The host must opt in and acknowledge an atomic save.
func _apply(lights,layout,decor,palette):
 for i in layout.cells.size():lights.build.cells[i][1]=layout.cells[i][1]
 if decor==null:lights.erase("hearth")
 else:
  var live=lights.get_or_add("hearth",{})
  if decor.is_empty():live.clear()
  elif live.is_empty():live.merge(decor.duplicate(true))
  else:
   for key in ["turns","quality","locks"]:
    live[key].clear()
    live[key].merge(decor[key])
 if palette==null:lights.erase(KEY)
 else:lights[KEY]=palette.duplicate(true)

func current(h):
 return is_same(_owner,h.s) and is_same(h.sim.s,h.s) and _record(h.s)==_original

func commit(h):
 if not _intact():return "invalid"
 if not owned or not _base.plan.owned:return "preview"
 if not current(h):return "stale"
 if not h.sim.is_solo() or h.sim.source=="blocked" or h.sim.choosing or not h.has_method("save_interior"):return "save"
 _recount()
 if not dirty:return "empty"
 if not P.valid(plan,h.s) or not H.valid(home,h.s) or not valid(finish,h.s):return "invalid"
 var was_dirty=h.sim.dirty
 var cash=h.s.cash
 if not h.sim.pay(cost):return "cash"
 _saving=true
 var lights=h.s.extensions.lights
 _apply(lights,plan,home if home!=_base.home else _original.home,finish if finish!=_base.finish else _original.finish)
 var ok=false
 if not h.sim.local or h.sim.valid(h.s):ok=h.call("save_interior")
 _saving=false
 if not ok is bool or not ok:
  _apply(lights,_original.build,_original.home,_original.finish)
  h.s.cash=cash
  h.sim.dirty=was_dirty
  return "save"
 return begin(h)

# Reconcile cloned life actions without stranding references held by open
# activities. The two arguments are distinct JSON-like trees of the same type.
static func sync(live,fresh):
 if is_same(live,fresh):return
 var keys
 if live is Array:
  live.resize(fresh.size())
  keys=range(fresh.size())
 else:
  for key in live.keys():
   if not fresh.has(key):live.erase(key)
  keys=fresh.keys()
 for key in keys:
  var value=fresh[key]
  if value is Array or value is Dictionary:
   var prev=live[key] if live is Array else live.get(key)
   if typeof(prev)==typeof(value):sync(prev,value)
   else:live[key]=value.duplicate(true)
  else:live[key]=value
