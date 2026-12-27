extends RefCounted

# Run immediately after CoastNeighbors.update, before presenting nearby
# actions. The game remains the sole owner of time, weather and save data.
const Routine = preload("res://scripts/features/bay32/street/rules/routine.gd")
const Loans = preload("res://scripts/features/bay32/street/loans.gd")
const Scene = preload("res://scripts/features/bay32/street/art/scene.gd")
const Greeting = preload("res://scripts/features/bay32/street/feedback/greeting.gd")
const HOURS = {
 "chat":Vector2(420,1200), "walk":Vector2(360,1200), "chess":Vector2(600,1080),
 "sketch":Vector2(420,1020), "rain":Vector2(360,1320)
}
const REACH = 2.35
const RANGE = [10.,13.,15.]

var root:Node3D
var event = {}
var loans = Loans.new()
var ids = loans.ids
var actors = loans.actors
var art = Scene.new()
var _routine = Routine.new()
var _greeting = Greeting.new()
var _scan = 0.
var _turn = 0
var _used = false
var _footprint = []
var _guide

func attach(g,f):
 release()
 if not g.sim.is_solo() or not is_instance_valid(f.stage):return
 root = Node3D.new()
 root.name = "StreetLife"
 f.stage.add_child(root)

func sites(f):
 return _routine.sites(f)

func _attached(g,f):
 return is_instance_valid(root) and is_instance_valid(f.stage) and root.get_parent() == f.stage \
  and f.active and g.sim.is_solo()

func _open(g,f,kind):
 var hours = HOURS[kind]
 return g.s.time >= hours.x and g.s.time < hours.y and f.stage.rain == (kind == "rain")

func _select(g,f):
 var nearest = {}
 var best = RANGE[f.stage.quality]
 for site in sites(f):
  # The promenade and the bench face one another across a live road.
  if site.center.x*f.point.x <= 0. or not _open(g,f,site.kind):continue
  var distance = f.point.distance_to(site.center)
  if distance >= best:continue
  nearest = site
  best = distance
 return nearest

func _start(g,f):
 var site = _select(g,f)
 if site.is_empty():return
 for point in _occupied(f):
  for start in site.starts:
   if start.distance_squared_to(point) < _routine.GAP_SQ:return
 var data = _routine.start(f,site)
 if data.is_empty():return
 var density = f.neighbors.crowd.traffic(g.s.time,f.stage.rain)
 if not loans.borrow(f,site,density,_turn+int(g.s.day)):return
 _turn += 1
 event = data
 _used = false
 art.setup(root,f,event,actors)

func _occupied(f):
 var occupied = [f.point,f.stage.welcome.pos]
 for path in f.town.paths:occupied.append(path.pos)
 for path in f.neighbors.paths.values():
  if not path.indoors or not path.route.is_empty():occupied.append(path.pos)
 for actor in f.stage.family.crowd:
  if actor.body.visible:occupied.append(Vector2(actor.body.position.x,actor.body.position.z))
 var crowd = f.neighbors.crowd
 for id in crowd.active:
  if crowd.active[id].body.visible:occupied.append(crowd.people[id].pos)
 return occupied

func _visible(value):
 root.visible = value
 for actor in actors:actor.body.visible = value

# The chess table and easel are solid only while deployed. Leave walking
# routes in progress alone, particularly on the narrow western pavement.
func _space(f):
 if event.kind not in ["chess","sketch"]:return true
 if event.phase == "leave" or f.guide.destination >= 0:
  _clear_space()
  return true
 if not _footprint.is_empty() or event.phase != "live":return true
 var point = event.center
 var radius = .72
 if event.kind == "sketch":
  point += Vector2(-sin(1.34),-cos(1.34))*.62
  radius = .54
 if f.point.distance_to(point) <= radius or f.stage._blocked(point):return false
 _footprint = [point,radius*radius]
 f.stage.obstacles.append(_footprint)
 _guide = f.guide
 _guide.grid = null
 return true

func _clear_space():
 if _footprint.is_empty():return
 if is_instance_valid(root) and root.get_parent():
  root.get_parent().obstacles.erase(_footprint)
 _guide.grid = null
 _guide = null
 _footprint = []

func tick(g,f,dt):
 if not _attached(g,f):
  release()
  return
 if g.get_tree().paused or not is_finite(dt) or dt < 0.:return
 if not event.is_empty() and not loans.sync(f.point):
  cancel()
  return
 # Driving still updates the live pavement. Never leave a frozen table
 # behind when the player takes the car across town.
 if g.page != f.PAGE or f.mode not in ["walk","photo","cross","wait","motor"]:
  if not event.is_empty() and (g.page != f.PAGE or f.mode in ["detail","meet","heard"]):
   _visible(false)
  return
 if event.is_empty():
  if dt == 0.:return
  _scan -= dt
  if _scan > 0.:return
  _scan = .32
  _start(g,f)
  if event.is_empty():return
 var radius = RANGE[f.stage.quality]
 var gap = f.point.distance_to(event.center)
 if gap > radius+5.:
  cancel()
  return
 var stop = gap > radius+2. or not _open(g,f,event.kind)
 if dt > 0. and _routine.advance(f,event,dt,_occupied(f),stop):
  cancel()
  _scan = lerpf(8.,3.,f.neighbors.crowd.density*.01)
  return
 if not _space(f):
  cancel()
  _scan = .8
  return
 _visible(true)
 _greeting.update(g,f,event,dt)
 art.update(f,event,actors,dt)
 loans.remember()

func nearby(g,f):
 if not _attached(g,f) or g.get_tree().paused or g.page != f.PAGE or f.mode != "walk":return {}
 if event.is_empty() or _used or not root.visible or event.phase != "live":return {}
 if f.guide.destination >= 0 or f.stage.travel != "walk" or f.stroll.active() or f.commons.on_site:return {}
 if not _open(g,f,event.kind):return {}
 var best = REACH
 var which = -1
 for i in actors.size():
  var pose = event.actors[i]
  var distance = pose.pos.distance_to(f.point)
  if distance >= best or not actors[i].body.visible:continue
  if not f.stage.cam.is_position_in_frustum(Vector3(pose.pos.x,1.,pose.pos.y)):continue
  best = distance
  which = i
 # Preserve the original primary(), including its ordinary English chats.
 if which < 0 or f.primary(g) != "":return {}
 return {"id":"street:%d:%d" % [_turn,ids[which]],"distance":best,
  "label":_greeting.label(g,event)}

func activate(g,f,id):
 var item = nearby(g,f)
 if item.is_empty() or item.id != id:return false
 _used = true
 _greeting.reply(g,f,event,ids.find(int(id.get_slice(":",2))))
 return true

func cancel():
 _clear_space()
 if not event.is_empty():
  _greeting.reset()
  art.release()
  event = {}
 loans.give_back()
 _scan = 0.
 _used = false

func release():
 cancel()
 art.meshes.clear()
 if is_instance_valid(root):root.free()
 root = null
