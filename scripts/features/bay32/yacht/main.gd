extends RefCounted

# Independent 1000 x 500 activity. No shared map coordinates, race ledger,
# time advancement or Desk.open()/save() calls. The host owns the return trip.
const Physics=preload("res://scripts/features/bay32/yacht/rules/physics.gd")
const Harbor=preload("res://scripts/features/bay32/yacht/art/harbor.gd")
const Helm=preload("res://scripts/features/bay32/yacht/feedback/helm.gd")
const Nav=preload("res://scripts/features/bay32/yacht/navigation.gd")
const Logbook=preload("res://scripts/features/bay32/yacht/logbook.gd")
const RESCUE_TIME=2.
const LOOK_TIME=.8
const RESCUE_RANGE=6.5
const RESCUE_SPEED=1.6
const SURVEY_RANGE=12.
const SURVEY_SPEED=1.8

var boat=Physics.new()
var stage=Harbor.new()
var helm=Helm.new()
var book=Logbook.new()
var toggle_language=Callable()
var speaker=Callable()
var stop_speaker=Callable()
var hot={}
var phase="closed"
var night=false
var quality=1
var view=0
var throttle=0.
var steer=0.
var target=1
var departed=false
var acknowledged=false
var radio_error=false
var radio_time=0.
var replays=0
var progress=0.
var rescued=false
var delivered=false
var inspect=0.
var scan=0
var orbit=0.
var lift=0.
var _look_id=null
var _last=Vector2.ZERO
var mask=0
var complete_time=0.
var peak=0.
var distance=0.
var notice=""
var _notice_left=0.
var _trip=0
var _before_pause=""
var _window:Window
var _pressed={}

static func initial():return Logbook.initial()
static func valid(d,s):return Logbook.valid(d,s)

func start(h):
 if phase!="closed":release()
 var state=h.s if h.s is Dictionary else {}
 if not book.opened:book.open({},int(state.get("cash",0)))
 var minute=state.get("time",720)
 night=minute<360 or minute>=1125
 _chart()

func _chart():
 boat.reset()
 view=0
 target=1
 departed=false
 acknowledged=false
 radio_error=false
 replays=0
 progress=0.
 rescued=false
 delivered=false
 scan=0
 inspect=0.
 mask=0
 complete_time=0.
 distance=0.
 peak=0.
 _change("chart")

func mount(_h,g):
 _unmount()
 if phase=="closed":return
 if g.get("venues")!=null and g.venues.coast!=null:quality=g.venues.coast.quality
 stage.start(g)
 if g.is_inside_tree():
  _window=g.get_window()
  _window.focus_exited.connect(suspend)
 _sync(0.)

func _unmount():
 if is_instance_valid(_window) and _window.focus_exited.is_connected(suspend):
  _window.focus_exited.disconnect(suspend)
 _window=null
 stage.release()

func release():
 _change("closed")
 _unmount()
 speaker=Callable()
 stop_speaker=Callable()
 toggle_language=Callable()

func _clear_input():
 helm.clear()
 _look_id=null
 throttle=0.
 steer=0.
 _pressed.clear()

func _change(next):
 if phase=="radio" and stop_speaker.is_valid():stop_speaker.call()
 _clear_input()
 hot.clear()
 notice=""
 _notice_left=0.
 phase=next

func _tell(line):
 notice=line
 _notice_left=2.4

func pause(_h):suspend()

func suspend():
 _clear_input()
 if phase not in ["sail","rescue","radio","wreck"]:return
 _before_pause="sail" if phase=="rescue" else phase
 progress=0.
 inspect=0.
 _change("paused")

func back(h):
 match phase:
  "offer","archive","radio","wreck","rescue":command(h,"close")
  "sail":suspend()
  "paused":command(h,"resume")
  "chart","moored":command(h,"exit")
 return phase!="closed"

func set_axes(power,turn):
 if phase!="sail":return
 throttle=clampf(power,-1.,1.)
 steer=clampf(turn,-1.,1.)

func input(h,kind,p):
 touch(h,kind,p,0)

func touch(h,kind,p,id):
 if phase=="closed":return
 if kind=="cancel":
  _clear_input()
  if phase=="rescue":_abort_rescue()
  return
 if not kind in ["down","move","up"]:return
 if phase=="wreck":
  if kind=="down" and _look_id==null and Rect2(0,66,1000,318).has_point(p):
   _look_id=id
   _last=p
   return
  if _look_id==id:
   if kind=="up":_look_id=null
   elif kind=="move":
    orbit=clampf(orbit-(p.x-_last.x)*.006,-.78,.78)
    lift=clampf(lift+(p.y-_last.y)*.004,-.17,.35)
    _last=p
   return
 if phase=="sail" and helm.axes(self,kind,p,id):return
 if kind=="down":
  _pressed.erase(id)
  for key in hot:
   if hot[key].has_point(p):
    _pressed[id]=key
    break
 elif _pressed.has(id):
  var key=_pressed[id]
  if not hot.has(key) or not hot[key].has_point(p):
   _pressed.erase(id)
  elif kind=="up":
   _pressed.erase(id)
   command(h,key)

func target_point():return [boat.HOME,boat.RESCUE,boat.WRECK][target]
func found():return int(mask&1)+int((mask>>1)&1)+int((mask>>2)&1)

func can_rescue():
 return not rescued and acknowledged and boat.pos.distance_to(boat.RESCUE)<=RESCUE_RANGE and boat.velocity.length()<=RESCUE_SPEED

func can_wreck():
 return boat.pos.distance_to(boat.WRECK)<=SURVEY_RANGE and boat.velocity.length()<=SURVEY_SPEED

func can_dock():
 return departed and boat.can_dock()

func _broadcast():
 radio_time=0.
 if speaker.is_valid():speaker.call(Helm.MAYDAY)

func _abort_rescue():
 progress=0.
 _change("sail")
 _tell("Rescue interrupted. Move closer and retry.")

func _dock():
 if not can_dock():
  _tell("Return alongside the pier at low speed.")
  return
 if not book.land(_trip,rescued,mask):
  _tell("Try again")
  return
 delivered=rescued
 boat.pose(boat.HOME,0. if cos(boat.heading)>=0 else PI)
 _change("moored")

func _tow():
 boat.recover()
 progress=0.
 inspect=0.
 target=0
 _change("sail")
 _tell("Under tow")

func _sail(id):
 match id:
  "view":view=(view+1)%3
  "pause":suspend()
  "recover":_tow()
  "target":
   target=(target+1)%3
   if target==1 and rescued:target=2
  "dock":_dock()
  "radio":
   if rescued:return
   radio_error=false
   _change("radio")
   _broadcast()
  "rescue":
   if rescued:return
   if not acknowledged:_tell("Call the rescue channel first.")
   elif not can_rescue():_tell("Move closer at idle speed.")
   else:
    progress=0.
    _change("rescue")
  "wreck":
   if not can_wreck():
    _tell("Move closer at idle speed.")
    return
   # Anchor only after a low-speed approach, never teleport to the site.
   boat.pose(boat.pos,boat.heading)
   scan=0
   orbit=0.
   lift=0.
   inspect=0.
   _change("wreck")

func command(_h,id):
 # Each command rechecks its current phase and the physical conditions.
 # Touch areas alone are insufficient: speed can change before release.
 if id=="exit" and phase in ["chart","moored","paused"]:
  release()
  return
 match phase:
  "chart":
   match id:
    "language":
     if toggle_language.is_valid():toggle_language.call()
    "light":night=not night
    "log":_change("archive")
    "route_0","route_1","route_2","pin_0","pin_1","pin_2":target=int(id.right(1))
    "buy":
     if not book.data.owned:_change("offer")
    "launch":
     _trip=book.data.trips+1
     _change("sail")
     _tell("Let go to slow down. Reverse to brake.")
  "archive":
   if id=="close":_change("chart")
  "offer":
   if id=="close":_change("chart")
   elif id=="confirm":
    if book.cash<book.PRICE:_tell("Not enough cash")
    elif book.purchase():_change("chart")
    else:_tell("Try again")
  "sail":_sail(id)
  "paused":
   if id=="resume":_change(_before_pause)
   elif id=="recover":_tow()
  "radio":
   match id:
    "close":_change("sail")
    "repeat":
     replays+=1
     _broadcast()
    "answer_0","answer_2":radio_error=true
    "answer_1":
     acknowledged=true
     radio_error=false
     target=1
     _change("sail")
     _tell("Heading for the survivor")
  "rescue":
   if id=="close":_abort_rescue()
  "wreck":
   match id:
    "close":
     inspect=0.
     if mask==7:target=0
     _change("sail")
    "left","right":
     inspect=0.
     _look_id=null
     orbit=0.
     lift=0.
     scan=posmod(scan+(1 if id=="right" else -1),3)
    "scan":
     if inspect==0. and (mask & (1<<scan))==0:inspect=.0001
  "moored":
   if id=="again":_chart()

func _navigate(dt):
 var was=boat.pos
 boat.step(dt,throttle,steer)
 if notice=="Under tow" and boat.velocity.length()>1.:notice=""
 distance+=boat.pos.distance_to(was)
 peak=maxf(peak,boat.velocity.length())
 if boat.pos.distance_to(boat.HOME)>10.:departed=true
 if phase!="rescue":return
 if not can_rescue():
  _abort_rescue()
  return
 progress=minf(1.,progress+dt/RESCUE_TIME)
 if progress>=1.-1.e-6:
  rescued=true
  boat.guard_rescue=false
  target=0
  progress=0.
  _change("sail")
  _tell("Safe aboard. Return to the gold berth.")

func tick(_h,dt):
 if phase in ["closed","paused"] or dt<=0. or not is_finite(dt):return
 var step=minf(dt,.1)
 _notice_left=maxf(0.,_notice_left-step)
 if _notice_left<=0.:notice=""
 if phase in ["sail","rescue"]:_navigate(step)
 elif phase=="wreck":
  boat.idle(step)
  complete_time=maxf(0.,complete_time-step)
  if inspect>0.:
   inspect+=step/LOOK_TIME
   if inspect>=1.:
    inspect=0.
    mask|=1<<scan
    if mask==7:complete_time=2.5
 elif phase in ["chart","offer","moored","archive"]:boat.idle(step)
 # Advance only the transcript while the VHF holds the voyage in place.
 elif phase=="radio":radio_time=minf(8.,radio_time+step)
 _sync(0. if phase=="radio" else step)

func _sync(dt):
 if not is_instance_valid(stage.view):return
 var camera=view
 match phase:
  "chart","offer","moored","archive":camera=4
  "wreck":camera=3
  "rescue":camera=5
 stage.sync(boat,{"phase":phase,"view":camera,"quality":quality,"night":night,
  "owned":book.data.owned or phase=="offer","rescued":rescued,
  "orbit":orbit,"lift":lift,
  "progress":progress,"scan":scan,"mask":mask},dt)

func draw(h):
 if phase=="closed":return
 hot.clear()
 if is_instance_valid(stage.view):stage.paint(h)
 else:h.box(0,0,1000,500,Nav.INK)
 if phase in ["sail","radio","rescue"]:helm.draw(h,self)
 Nav.draw(h,self)
