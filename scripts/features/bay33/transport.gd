extends RefCounted

const Pilot=preload("res://scripts/features/bay33/pilot/main.gd")
const Drive=preload("res://scripts/features/bay33/drive/main.gd")
const AIRPORT=19
var drive=Drive.new()
var pilot
var ui
var data={}
var _background=false
var _unfocused=false

func attach(g,f):
 if not f.motor is Drive:drive.attach(g,f)

func release():
 if pilot:
  pilot.release()
  pilot=null
 drive.release()
 _background=false
 _unfocused=false

func near(g,f):
 return f.integrated and f.active and g.page==f.PAGE and g.room<0 and is_instance_valid(f.stage) and g.sim.is_solo() \
  and not f.stroll.active() and not f.commons.on_site and not g.venues.lights.opened and f.guide.destination<0 \
  and f.point.distance_to(f.guide.goal(f.stage.district,AIRPORT))<=2.5

# The menu and the airport share the same eligibility checks at arrival.
# A cancelled route must not leave a pending lesson or a ticket purchase.
func open(g,f,key):
 if key not in ["pilot","terminal"] or f.mode not in ["bay33","walk"]:return
 if not f.active or not f.integrated or not g.sim.is_solo() or f.stroll.active() or g.page!=f.PAGE:return
 f.show(g,"walk")
 if near(g,f):arrive(g,f,key)
 else:f.guide.start(g,f,AIRPORT,false,"airport:"+key)

func arrive(g,f,key):
 if f.mode!="walk" or not near(g,f) or f.action(g)!="airport":return
 f.guide.clear()
 if key=="terminal":
  g.venues.lights.open_terminal(g,true)
 elif key=="pilot":
  if g.venues.passport!=null and not g.venues.passport.require_gate(g,"pilot",arrive.bind(g,f,key)):return
  f.show(g,"pilot")
  pilot=Pilot.new()
  pilot.start(self)
  pilot.mount(self,g)

func command(g,f,op):
 if f.mode=="pilot":return true
 if f.mode=="airport":
  if op in ["pilot:board","terminal:enter"]:
   f.show(g,"walk")
   arrive(g,f,op.get_slice(":",0))
  return true
 if op!="airport":return false
 if f.mode=="walk" and f.action(g)=="airport":f.show(g,"airport")
 return true

func draw_airport(g,f):
 var baggage=near(g,f) and g.experiences.outdoor.enabled(g)
 g.panel(600,246 if baggage else 180,"At the airport","compass",f.CMD+"back")
 if baggage:g.button(22,166,556,58,g.experiences.outdoor.Baggage.entry_label(g),f.CMD+"baggage:open",g.PAPER,"compass",20,true)
 g.button(22,82,271,72,Pilot.entry_label(g),f.CMD+"pilot:board",g.TEAL,"compass",20)
 g.button(307,82,271,72,"Airport terminal",f.CMD+"terminal:enter",g.GOLD,"planner",20)

func back(g,f):
 if f.mode=="airport":
  f.show(g,"walk")
  return true
 if not pilot:return false
 pilot.back()
 _check_exit(g,f)
 return true

func _check_exit(g,f):
 if not pilot.leaving:return
 pilot.release()
 pilot=null
 f.show(g,"walk")

func capture_input(g,f,e):
 if e is InputEventJoypadButton and e.button_index==JOY_BUTTON_B and e.pressed:return back(g,f)
 pilot.capture_input(g,f,e)
 _check_exit(g,f)
 return true

func tick(g,f,dt):
 pilot.tick(self,dt)
 _check_exit(g,f)

func draw(g):
 ui=g.ui
 pilot.draw(self)
 ui=null

func suspend(what):
 if what==Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT:_unfocused=true
 else:_background=true
 if pilot:pilot.suspend()
 if drive.driving:drive.suspend()

func resume(what):
 if what==0 or what==Node.NOTIFICATION_WM_WINDOW_FOCUS_IN:_unfocused=false
 if what==0 or what==Node.NOTIFICATION_APPLICATION_RESUMED:_background=false
 if _unfocused or _background:return
 if pilot:pilot.resume()
 if drive.paused:drive.resume()
