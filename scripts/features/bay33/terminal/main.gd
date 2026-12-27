extends RefCounted

# Both entry points use Desk.open(g.sim, "trips", Terminal). The terminal
# borrows that very ticket. No separate passport, fares or save extension.
const Flight = preload("rules/flight.gd")
const Paths = preload("paths.gd")
const Stage = preload("art/stage.gd")
const Hud = preload("feedback/hud.gd")
const Wardrobe = preload("res://scripts/features/wardrobe.gd")
const SPEED = {"hall":4.6, "bridge":3.65, "cabin":2.55}
const DURATION = {"drop":1.6, "scan":1.4, "board":.9, "fly":2.}
const DIRECTIONS = {
 KEY_W:Vector2.UP, KEY_S:Vector2.DOWN, KEY_A:Vector2.LEFT, KEY_D:Vector2.RIGHT,
 KEY_UP:Vector2.UP, KEY_DOWN:Vector2.DOWN, KEY_LEFT:Vector2.LEFT, KEY_RIGHT:Vector2.RIGHT
}
var flight = Flight.new()
var stage = Stage.new()
var paths = Paths.new()
var hud = Hud.new()
var leaving = true
var paused = false
var field = Rect2(0,0,1000,450)
var hot = {}
var zone = "hall"
var panel = ""
var pos = Vector2.ZERO
var stick = Vector2.ZERO
var angle = 0.
var yaw = 0.
var route = []
var motion = ""
var progress = 0.
var result = ""
var _notice = 0.
var _time = 0.
var _keys = {}
var _moving = false
var _host
var _data
var _quality = -1
var _last_action = ""
var _last_time = -1.

static func valid(d,s):
 return Flight.Trips.valid(d,s)

func start(h):
 release()
 if not flight.start(h):return
 leaving = false
 paused = false
 _data = h.data
 _last_time = -1.
 _time = 0.
 _say("")
 _spawn()

func _spawn():
 zone = "hall"
 pos = [Vector2(0,8),Vector2(0,6.6),Vector2(0,-3.2)][mini(2,_data.p)]
 angle = 0.
 yaw = 0.
 progress = 0.
 motion = ""
 panel = ""
 if _data.p==2:_say("changed",5.)

func mount(h,g):
 if leaving or not is_instance_valid(g):return
 _host = g
 if _data.p>=3:
  if not flight.trips.host:flight.mount(h,g)
 else:
  _build(h)
 _render(not paused)

func _build(h):
 if not is_instance_valid(_host):return
 var level = clampi(_host.venues.coast.quality,0,2)
 if is_instance_valid(stage.viewport) and _quality==level:return
 _cancel()
 _drop_stage()
 stage = Stage.new()
 stage.style = Wardrobe.read(h.s)
 stage.age = h.sim.Daily.age(h.s)
 _quality = level
 stage.start(_host,level)
 _resize()
 _layout()
 stage.frame(view(),0.)
 _render(not paused)

func _drop_stage():
 if is_instance_valid(stage.viewport):stage.release()
 _quality = -1

func _resize():
 var size = _host.view
 field = Rect2(-roundf((size.x-1000.)*.5),0,size.x,size.y-50.)
 stage.resize(field,_quality)

func _layout():
 paths.configure(zone,stage.obstacles(zone),_data.p==2)

func _render(enabled):
 var mode = SubViewport.UPDATE_ALWAYS if enabled else SubViewport.UPDATE_DISABLED
 if is_instance_valid(stage.viewport):stage.viewport.render_target_update_mode = mode
 if flight.trips.world:
  flight.trips.world.viewport.render_target_update_mode = mode if flight.trips.strolling else SubViewport.UPDATE_DISABLED

func _cancel():
 stick = Vector2.ZERO
 _keys.clear()
 route.clear()
 hot.clear()
 hud.cancel()
 _moving = false

func suspend():
 paused = true
 _cancel()
 flight.trips.suspend()
 _render(false)

func resume():
 if leaving:return
 paused = false
 _render(true)

func release():
 suspend()
 _drop_stage()
 flight.release()
 leaving = true
 _host = null
 _data = null
 zone = "hall"
 panel = ""
 motion = ""

func _say(code,seconds=3.):
 result = code
 _notice = seconds
 return false

func _goal():
 if zone=="bridge":return "door"
 if zone=="cabin":return "seat"+str(int(_data.st))
 if _data.p==2:return "gate"+str(flight.gate)
 if _data.p==1:return "security" if flight.checked else "drop"
 return "desk"

func view():
 if leaving:return {}
 var goal = _goal()
 var target = Paths.STOPS[goal]
 return {"zone":zone,"pos":pos,"yaw":yaw,"moving":_moving,
  "motion":motion,"progress":progress,"target":target,"gate":flight.gate,
  "d":_data.d,"st":_data.st,"b":_data.b,"p":_data.p,"checked":flight.checked,
  "time":_time,"angle":angle,"goal":goal,"near":paths.nearby(pos) if paths.zone!="" else "",
  "panel":panel,"result":result,"language":is_instance_valid(_host) and _host.language.chinese,
  "distance":pos.distance_to(target)}

func draw(h):
 hot.clear()
 if leaving:return
 if _data.p>=3:
  flight.trips.draw(h)
  return
 if not is_instance_valid(stage.viewport):return
 if field.size!=_host.view-Vector2(0,50):
  _cancel()
  _resize()
 h.ui.draw_texture_rect(stage.viewport.get_texture(),field,false)
 hud.draw(h,self)

func _walk(dt):
 var start_pos = pos
 var step = SPEED[zone]*dt
 var manual = stick
 for key in _keys:manual+=DIRECTIONS[key]
 if manual.length_squared()>.01:
  route.clear()
  pos = paths.slide(pos,manual.limit_length().rotated(-angle)*step)
 else:
  while step>0 and not route.is_empty():
   var to = route.front()
   var length = pos.distance_to(to)
   pos = pos.move_toward(to,step)
   if step>=length:route.pop_front()
   step-=length
 _moving = pos.distance_squared_to(start_pos)>.000001
 if _moving:
  var delta = pos-start_pos
  yaw = lerp_angle(yaw,atan2(-delta.x,-delta.y),1.-exp(-16.*dt))
 elif paths.nearby(pos)!="":
  yaw = lerp_angle(yaw,0.,1.-exp(-9.*dt))

func tick(h,dt):
 if leaving or paused or not is_instance_valid(_host):return
 dt = clampf(dt,0.,.05)
 _time+=dt
 _notice-=dt
 if _notice<=0.:result = ""
 if _data.p>=3:
  flight.trips.tick(h,dt)
  return
 if _quality!=_host.venues.coast.quality:_build(h)
 if motion!="":
  progress = minf(1.,progress+dt/DURATION[motion])
  if progress>=1.:_finish(h)
 elif panel=="":_walk(dt)
 if _data.p<3:stage.frame(view(),dt)

func _can_walk():
 return not leaving and not paused and panel=="" and motion=="" and _data.p<3

# Resolve posted signs in screen space first. Rays through letters two
# metres above the floor would otherwise send the traveller behind them.
func pick(pixel:Vector2):
 if not _can_walk() or not field.has_point(pixel):return false
 var closest = INF
 var choice = ""
 var cam = stage.camera
 for id in Paths.ZONES[zone]:
  var spot = Paths.STOPS[id]
  var height = 2.37
  var width = 1.75
  match id:
   "desk","drop":
    if not stage.hall.canopies.visible:continue
    spot.y = 2.80
   "security":
    if not stage.hall.checkpoint.visible:continue
    spot.y = -.87
   "door":
    height = 2.91
    spot.y = -5.41
   "seat0","seat1","seat2":
    height = 1.51
    width = .42
    spot.x = Stage.Airside.SEATS[int(id.right(1))]
    spot.y+=.665
   _:spot.y = -9.55
  var at = stage.project(spot,height)
  if not at.is_finite():continue
  var radius = maxf(21.,at.distance_to(stage.project(spot,height+.34)))
  var span = maxf(24.,at.distance_to(stage.project(spot+Vector2(width,0),height)))
  if absf(pixel.y-at.y)>radius or absf(pixel.x-at.x)>span:continue
  var distance = cam.position.distance_squared_to(Vector3(spot.x,height,spot.y))
  if distance<closest:
   choice = id
   closest = distance
 if choice!="":return _guide(choice)
 return walk_to(stage.ground(pixel))

func walk_to(point:Vector2):
 if not _can_walk() or not point.is_finite():return false
 # A tap on a counter, sign or row walks to its public side. It never
 # buys a ticket, passes security or starts a flight.
 var closest = INF
 var stop = ""
 for id in Paths.ZONES[zone]:
  var dist = Paths.STOPS[id].distance_to(point)
  if dist<closest and dist<(1.55 if zone=="hall" else 1.05):
   closest = dist
   stop = id
 if stop!="":return _guide(stop)
 if zone=="hall" and _data.p<2 and point.y<-.55:return _say("locked")
 var dest = point.clamp(paths.limits.position+.01*Vector2.ONE,paths.limits.end-.01*Vector2.ONE)
 if not paths.free_at(dest):return _say("path")
 return _route_to(dest)

func _route_to(point):
 _cancel()
 route = paths.route(pos,point)
 if route.is_empty():return _say("path")
 return true

func _guide(stop):
 if stop not in Paths.ZONES[zone]:return false
 if stop.begins_with("gate") and _data.p!=2:return _say("locked")
 return _route_to(Paths.STOPS[stop])

func turn(delta:float):
 if _can_walk() and is_finite(delta):
  var limit = .68 if zone=="hall" else .27
  angle = clampf(angle+delta,-limit,limit)

func _show(name):
 _cancel()
 panel = name
 _say("")
 return true

func _animate(id):
 _show("")
 motion = id
 progress = 0.
 return true

func _place(room,point):
 _cancel()
 angle = 0.
 yaw = 0.
 zone = room
 pos = point
 panel = ""
 _layout()

func _finish(h):
 var done = motion
 motion = ""
 progress = 0.
 match done:
  "drop":_say("checked")
  "scan":
   _layout()
   _say("changed",6.)
  "board":_place("bridge",Vector2(0,4))
  "fly":
   # Delay the transaction until the animation ends. Mount Trips only
   # after a successful write, so it never constructs a destination on
   # the receipt or renders the terminal and destination together.
   var response = flight.act(h,"fly",int(_data.st))
   if response=="ok":_handoff(h)
   else:
    _show("seat")
    _say(response)

func _handoff(h):
 _cancel()
 _drop_stage()
 flight.mount(h,_host)
 panel = ""
 zone = "destination"

func _return_to_hall(h):
 _cancel()
 flight.trips.release()
 _spawn()
 _build(h)
 h.until = 0.

func _use(h,stop):
 if stop=="desk" and _data.p==0:return _show("desk")
 if stop=="drop" and _data.p==1 and not flight.checked:
  var code = flight.act(h,"drop")
  if code!="ok":return _say(code)
  return _animate("drop")
 if stop=="security" and _data.p==1:
  if not flight.checked:return _say("drop")
  return _show("security")
 if _data.p==2:
  if stop.begins_with("gate"):
   if stop!=_goal():return _say("gate",4.)
   return _show("gate")
  if stop=="door" and flight.boarded:
   _place("cabin",Vector2(0,4))
   return true
  if stop.begins_with("seat") and flight.boarded:
   if stop!=_goal():return _say("row")
   return _show("seat")
 if stop!="" and stop!=_goal():return _say("locked")
 return false

# Button identifiers belong to the current page. Recheck the physical
# station at dispatch too, including when invoked by a keyboard shortcut.
func command(h,id:String):
 if leaving or paused or not is_instance_valid(_host) or _data.p>=3 or motion!="":return false
 if id==_last_action and _time-_last_time<.24:return false
 _last_action = id
 _last_time = _time
 if id=="close" and panel!="":return _show("")
 if id=="unboard" and zone in ["bridge","cabin"]:
  var code = flight.act(h,"unboard")
  if code!="ok":return _say(code)
  _place("hall",Paths.STOPS[_goal()])
  return true
 if panel=="":
  if id=="guide":return _guide(_goal())
  if id=="use":return _use(h,paths.nearby(pos))
  if id=="pass":return _show("pass")
  return false
 if panel=="pass":
  var stop = id.trim_prefix("to_")
  if stop in Paths.ZONES[zone] and stop!=id:
   _show("")
   return _guide(stop)
  return false
 var nearby = paths.nearby(pos)
 var code = "phase"
 if panel=="desk" and nearby=="desk":
  if id=="book":
   code = flight.act(h,"book")
   if code=="ok":
    _handoff(h)
    return true
  elif id in ["go0","go1","go2"]:
   code = flight.act(h,"go",int(id.right(1)))
   if code=="ok":
    _show("")
    _say("ticket",4.)
    return true
 elif panel=="security" and nearby=="security":
  if id in ["bag0","bag1","bag2","bag3"]:
   code = flight.act(h,"bag",int(id.right(1)))
   if code=="ok":
    _say("packed",1.4)
    return true
  elif id=="sec":
   code = flight.act(h,"sec")
   if code=="ok":return _animate("scan")
 elif panel=="gate" and nearby==_goal() and zone=="hall":
  if id=="back_sec":
   code = flight.act(h,"back_sec")
   if code=="ok":
    _place("hall",Paths.STOPS.security)
    _show("security")
    _say("repack")
    return true
  elif id in ["seat0","seat1","seat2"]:
   code = flight.act(h,"seat",int(id.right(1)))
   if code=="ok":
    _say("selected",1.7)
    return true
  elif id=="board":
   code = flight.act(h,"board",int(nearby.right(1)))
   if code=="ok":return _animate("board")
 elif panel=="seat" and zone=="cabin" and nearby==_goal() and id=="fly" and flight.boarded:
  return _animate("fly")
 return _say(code)

func input(h,kind,p):
 if leaving or paused:return
 if _data.p>=3:
  var code = flight.input(h,kind,p)
  if code=="save":h.toast(hud.message(code,_host.language.chinese))
  if _data.p<3:_return_to_hall(h)
  return
 if kind=="cancel":
  _cancel()
  return
 if motion!="" or not p.is_finite():return
 hud.input(h,self,kind,p)

func keyboard(h,event):
 if leaving or paused or _data.p>=3:return false
 var key = event.keycode
 if key in DIRECTIONS:
  if event.pressed and _can_walk():_keys[key] = true
  else:_keys.erase(key)
  return true
 if not event.pressed or event.echo:return true
 if key==KEY_ESCAPE:return back(h)
 if panel=="":
  match key:
   KEY_SPACE,KEY_ENTER,KEY_E:
    return command(h,"use" if hot.has("use") else "guide")
   KEY_G:return command(h,"guide")
   KEY_P:return command(h,"pass")
   KEY_Q:turn(-.23)
   KEY_R:turn(.23)
   KEY_BACKSPACE:return command(h,"unboard")
 elif key>=KEY_1 and key<=KEY_4:
  var prefix = {"desk":"go","security":"bag","gate":"seat","pass":"to_seat" if zone=="cabin" else "to_gate"}
  if prefix.has(panel):
   var id = prefix[panel]+str(key-KEY_1)
   if hot.has(id):return command(h,id)
 elif key in [KEY_SPACE,KEY_ENTER,KEY_E]:
  var id = {"security":"sec","gate":"board","seat":"fly"}.get(panel,"close")
  return command(h,id)
 return true

func back(h):
 if leaving:return false
 if paused:return true
 _cancel()
 if _data.p>=3:
  if flight.trips.strolling:
   flight.trips.desk_view()
   return true
  if _data.p in [5,6]:
   if flight.act(h,"home")=="ok":_return_to_hall(h)
   else:h.toast(hud.message("save",_host.language.chinese))
   return true
 elif panel!="":return _show("")
 # Do not call Trips.back at p==2. Leaving the building is not a
 # request to discard the selected seat and repeat security.
 leaving = true
 _render(false)
 return false
