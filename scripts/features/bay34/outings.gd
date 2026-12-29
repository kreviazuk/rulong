extends RefCounted

# The coast and Lights each own a dispatcher. Never replace an active ticket
# or the Quay desk. Both are needed verbatim when the excursion ends.
const Ski=preload("res://scripts/features/bay34/ski/main.gd")
const Terminal=preload("res://scripts/features/bay33/terminal/main.gd")
const Balloon=preload("res://scripts/features/bay34/balloon/main.gd")
const Berth=preload("res://scripts/features/bay34/rescue/berth.gd")
const STOPS={"ski":19,"balloon":17,"rescue":27}
const ENTER="ski:enter"
const PARK="balloon:park"
const BOARD="balloon:board"
var balloon
var ski
var berth=Berth.new()
var ui
var _pauses={}
var _completed=false

func _near(g,key):
 var f=g.venues.coast
 if not f.active or not f.integrated or g.page!=f.PAGE or f.mode!="walk" or g.room>=0:return false
 if not g.sim.is_solo() or f.stroll.active() or f.commons.on_site or g.venues.lights.opened:return false
 if f.guide.destination>=0 or not is_instance_valid(f.stage):return false
 var p=f.guide.goal(f.stage.district,STOPS[key])
 return p!=null and f.point.distance_to(p)<=2.25

# Called only as the fallback nearby offer. A booked camp takes precedence.
func nearby(g):
 if not _near(g,"balloon"):return {}
 return {"id":PARK,"label":Balloon.entry_label(g)}

func open(g,key):
 var f=g.venues.coast
 if not key in STOPS or g.page!=f.PAGE or not f.active or not g.sim.is_solo():return
 if f.mode not in ["bay34","walk"] or f.stroll.active() or f.commons.on_site or g.venues.lights.opened:return
 f.show(g,"walk")
 if _near(g,key):arrive(g,key)
 else:f.guide.start(g,f,STOPS[key],false,"outing:"+key)

func arrive(g,key):
 if not key in STOPS or not _near(g,key):return
 var f=g.venues.coast
 var l=g.venues.lights
 match key:
  "ski":
   if f.action(g)!="airport":return
   l.open_terminal(g,true)
   if g.page==l.PAGE and l.desk.data.p==0:
    g.notice("Choose Frostpine Ski Trail. Board the lift on arrival.")
  "rescue":
   if f.action(g)!="quay:27":return
   l.from_quay(g,27)
  "balloon":
   if f.action(g)==PARK:f.show(g,PARK)
   else:g.notice("Finish your outing first.")

func _reset(g):
 g.clear_inputs()
 g.pressed_on=""
 g.dragged=false
 g.focus=-1
 g.hitboxes.clear()
 g.ui.queue_redraw()

func command(g,op):
 if active():
  if op=="back":back(g)
  return true
 var f=g.venues.coast
 if g.page==f.PAGE:
  if op==PARK:
   if _near(g,"balloon") and f.action(g)==PARK:f.show(g,PARK)
   return true
  if f.mode==PARK:
   if op==BOARD:
    f.show(g,"walk")
    if _near(g,"balloon") and f.action(g)==PARK:
     _completed=false
     f.show(g,"balloon")
     balloon=Balloon.new()
     balloon.start(self)
     balloon.mount(self,g)
     _reset(g)
   elif op=="back":back(g)
   return true
  return op==BOARD
 var l=g.venues.lights
 if g.page!=l.PAGE:return false
 if op==ENTER:
  if l.finger<0 and g.tap_id<0 and offered(g):
   var next=Ski.new()
   next.start(l.desk)
   next.mount(l.desk,g)
   if next.leaving:next.release()
   else:
    _completed=false
    ski=next
    _reset(g)
  return true
 if op==Berth.ACTION:
  if not l.require_boarding(g,"rescue",command.bind(g,Berth.ACTION)):return true
  berth.board(g)
  return true
 return false

func destination(g):
 var game=g.venues.lights.desk.game
 return game.flight.trips if game is Terminal else game

func offered(g):
 return Ski.can_enter(g) and destination(g).strolling and not destination(g).overlay

func offer(g):
 var l=g.venues.lights
 if offered(g):
  g.origin=l.origin(g)
  g.button(509,64,145,51,Ski.entry_label(g),l.C+ENTER,g.GOLD,"",17,true)

func active():
 return ski!=null or balloon!=null or berth.game!=null

func draw(g):
 if balloon:
  g.origin=Vector2.ZERO
  ui=g.ui
  balloon.draw(self)
  ui=null
 elif ski:
  g.origin=Vector2.ZERO
  var h=g.venues.lights.desk
  h.ui=g.ui
  ski.draw(h)
  h.ui=null
 elif berth.game:
  berth.paint(g)
 elif g.page==g.venues.coast.PAGE and g.venues.coast.mode==PARK:
  var f=g.venues.coast
  g.ui.draw_texture_rect(f.stage.viewport.get_texture(),Rect2(Vector2.ZERO,g.view),false)
  g.panel(448,174,f.guide.NAMES[17],"sun",f.CMD+"back")
  g.button(22,82,404,66,Balloon.entry_label(g),f.CMD+BOARD,g.GOLD,"compass",20,true)
 else:return false
 return true

func back(g):
 if berth.game:
  berth.back(g)
  return true
 var f=g.venues.coast
 var settled_key="balloon" if balloon else ("ski" if ski else "")
 var earned=_completed
 if balloon or (g.page==f.PAGE and f.mode==PARK):
  release()
  f.show(g,"walk")
 elif ski:release()
 else:return false
 _reset(g)
 if earned and settled_key!="" and g.venues.passport!=null:g.venues.passport.settle(g,settled_key)
 return true

func tick(g,dt):
 if balloon:
  balloon.tick(self,dt)
  if balloon.phase=="review" and balloon.flight.landed and balloon.found.size()==balloon.flight.targets.size():_completed=true
  if balloon.leaving:back(g)
 elif ski:
  ski.tick(g.venues.lights.desk,dt)
  if ski.m.get("phase")=="result":
   var run=ski.m.s
   if run.status=="finished" and run.route!="lesson" and run.passed>0:_completed=true
  if ski.leaving:back(g)
 elif berth.game:berth.tick(g,dt)
 else:return false
 return true

func capture_input(g,e):
 if active():
  if e is InputEventJoypadButton and e.button_index==JOY_BUTTON_B and e.pressed:return back(g)
  if berth.game:return berth.capture_input(g,e)
  var a=balloon if balloon else ski
  a.capture_input(g,g.venues.coast,e)
  if a.leaving:back(g)
  return true
 if g.page==g.venues.coast.PAGE:
  if g.venues.coast.mode==PARK and e is InputEventScreenTouch and e.canceled:
   if g.tap_id==e.index:g.clear_inputs()
   return true
  return false
 # The lift overlaps the destination's own drag surface. Give its touch
 # sequence exclusively to the regular hitbox dispatcher.
 var l=g.venues.lights
 if g.page!=l.PAGE or l.desk.key!="trips" or l.finger>=0:return false
 var touch=e is InputEventScreenTouch
 var mouse=e is InputEventMouseButton and e.device!=-1 and e.button_index==MOUSE_BUTTON_LEFT
 if not touch and not mouse:return false
 if g.get_hit(e.position)!=l.C+ENTER and (g.tap_id<0 or g.pressed_on!=l.C+ENTER):return false
 if e.canceled:g.clear_inputs()
 else:g.handle_press(e.index if touch else 99,e.position,e.pressed)
 return true

func suspend(what):
 if not active():return
 if what!=0:_pauses[what]=true
 if balloon:balloon.suspend()
 if ski:ski.suspend()
 if berth.game:berth.game.suspend()

func resume(what):
 if what==0:_pauses.clear()
 if what==Node.NOTIFICATION_APPLICATION_RESUMED:_pauses.erase(Node.NOTIFICATION_APPLICATION_PAUSED)
 if what==Node.NOTIFICATION_WM_WINDOW_FOCUS_IN:_pauses.erase(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
 if not active() or not _pauses.is_empty():return
 if balloon:balloon.resume()
 if ski:ski.resume()
 if berth.game:berth.game.resume()

func release():
 _completed=false
 if balloon:balloon.release()
 if ski:ski.release()
 if berth.game:berth.release()
 balloon=null
 ski=null
 _pauses.clear()
