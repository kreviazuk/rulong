extends RefCounted

# Only anonymous visitors have an off-camera route and an interchangeable
# rig. Never edit the residents, the runners, or a visitor's clock / metres.
var ids = []
var actors = []
var _crowd
var _stage
var _steps = []

func _visitors(f, site, density, turn):
 var options = []
 var radius = _crowd.RANGE[_stage.quality]
 for id in _crowd.people.size():
  if _crowd.active.has(id):continue
  var p = _crowd.people[id]
  if p.rank >= density or p.jogger or p.wave > 0.:continue
  var loop = _crowd.LOOPS[p.loop]
  var start = _crowd.sample(loop,p.metres)
  if start.distance_to(f.point) < radius+3.:continue
  # Prefer a nearby circuit heading away, so the simulated visitor won't
  # be selected again while taking this short detour.
  var end = _crowd.sample(loop,p.metres+loop[3]*22.)
  var score = start.distance_to(site.center) + maxf(0.,radius+8.-end.distance_to(f.point))*3.
  options.append([score+posmod(id*13+turn*17,23)*.5,id])
 options.sort_custom(func(a,b):return a[0]<b[0])
 return options

func _spare():
 for i in range(_crowd.pool.size()-1,-1,-1):
  var actor = _crowd.pool[i]
  if actor not in actors and _crowd.active.find_key(actor) == null:return actor
 if _crowd.pool.size() < _crowd.CAP[_stage.quality]:
  return _crowd._actor(_stage,_crowd.pool.size())
 return null

func borrow(f, site, density, turn):
 var count = site.starts.size()
 if f.neighbors.crowd.active.size()+count > f.neighbors.crowd.CAP[f.stage.quality]:return false
 _crowd = f.neighbors.crowd
 _stage = f.stage
 var candidates = _visitors(f,site,density,turn)
 if candidates.size() < count:
  give_back()
  return false
 for i in count:
  var actor = _spare()
  if not actor:
   give_back()
   return false
  ids.append(candidates[i][1])
  actors.append(actor)
  actor.phase = fposmod(ids[i]*.37,1.)
  actor.delay = 0.
  actor.body.visible = true
  _steps.append(actor.phase)
 return true

# The camera may turn toward a full street during a conversation. Continue
# simulating the farthest extra offscreen, as in CoastCrowd._select. Keep
# its seven-metre priority zone, all runners and waves. Do not hide anyone
# to START an event, only finish a meeting already in progress.
func _distant(id,point):
 var p = _crowd.people[id]
 return not p.jogger and p.wave <= 0. and p.pos.distance_squared_to(point) > 49.

func _unassign(id):
 _crowd.active[id].body.visible = false
 _crowd.active.erase(id)

func _reserve(point):
 while _crowd.active.size()+actors.size() > _crowd.CAP[_stage.quality]:
  var farthest = -1
  var distance = 0.
  for id in _crowd.active:
   if not _distant(id,point):continue
   var d = _crowd.people[id].pos.distance_squared_to(point)
   if d > distance:
    farthest = id
    distance = d
  if farthest < 0:return false
  _unassign(farthest)
 return true

# CoastCrowd selects the first idle slot every .18 s. Resolve a new claim
# in the same frame, before drawing. Reuse another idle rig if available.
func sync(point):
 for id in ids:
  if _crowd.active.has(id):
   if not _distant(id,point):return false
   _unassign(id)
 if not _reserve(point):return false
 for i in actors.size():
  var actor = actors[i]
  var id = _crowd.active.find_key(actor)
  if id == null:continue
  var spare = _spare()
  if not spare:return false
  _crowd.active[id] = spare
  spare.phase = actor.phase
  spare.delay = actor.delay
  spare.body.visible = actor.body.visible
  if spare.body.visible:_crowd._pose(_stage.family,spare,_crowd.people[id])
 # Even a temporary assignment dropped by _reserve() resets a walker's
 # phase. Restore both partners before advancing by the actual foot travel.
 for i in actors.size():
  actors[i].phase = _steps[i]
  actors[i].delay = 0.
 return true

func remember():
 for i in actors.size():_steps[i] = actors[i].phase

func give_back():
 for actor in actors:
  if not is_instance_valid(actor.body):continue
  var id = _crowd.active.find_key(actor)
  if id == null:
   actor.body.visible = false
   actor.delay = 0.
  elif is_instance_valid(_stage) and actor.body.visible:
   _crowd._pose(_stage.family,actor,_crowd.people[id])
 actors.clear()
 ids.clear()
 _steps.clear()
 _crowd = null
 _stage = null
