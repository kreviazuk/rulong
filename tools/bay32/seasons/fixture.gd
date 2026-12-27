extends "res://tools/coast_test.gd"

# Only this in-memory fixture seeds dates. The street extension never owns the clock.
const Climate=preload("res://scripts/features/climate.gd")
const Forecast=preload("res://scripts/features/lights/forecast.gd")
const News=preload("res://scripts/features/lights/gazette_book.gd")
const CAFE=[Vector2(9.04,0.),-PI*.5,.075,8.2]
const SHORE=[Vector2(-8.,-38.),-.10,-.045,8.]
const TRAIL=[Vector2(-82.,-121.),1.82,.035,8.]
const WEST=[Vector2(-118.,-34.),PI*.5,-.04,8.]
const NORTH=[Vector2(-7.9,-80.),.23,-.045,8.]
const LOOKOUTS=[CAFE,SHORE,TRAIL,WEST,NORTH]
var module
var initial={}

class Guard extends Logger:
 var clean=true
 func _log_error(_fn,_file,_line,_code,_why,_notify,kind,_traces):
  if kind in [ERROR_TYPE_SCRIPT,ERROR_TYPE_SHADER]:clean=false

var guard=Guard.new()

func boot():
 var args=OS.get_cmdline_user_args()
 visual="--visual" in args
 if "--smoke" not in args or "--coast" not in args or (visual and DisplayServer.get_name()=="headless"):
  printerr("Use -- --smoke --coast (optional --visual requires a graphics device)")
  quit(2)
  return false
 OS.add_logger(guard)
 seed(3204)
 g=load("res://main.tscn").instantiate()
 g.sim=g.Life.new(false)
 g.sim.choose_start("solo")
 root.add_child(g)
 g.set_process(false)
 g.set_process_input(false)
 g.s.pace=false
 f=g.venues.coast
 initial=g.s.duplicate(true)
 check(g.testing and not g.sim.local and not g.slots and g.language.path=="","no storage or preferences")
 check(f.active and g.page==f.PAGE and f.stage.cam.current,"live street and camera")
 var extension=load("res://scripts/features/bay32/seasons/main.gd")
 if not extension or not extension.can_instantiate():
  printerr("Seasons module could not be loaded")
  OS.remove_logger(guard)
  quit(1)
  return false
 module=extension.new()
 return true

func viewpoint(view):
 g.clear_inputs()
 f.next_point=null
 f.point=view[0]
 f.heading=view[1]
 var s=f.stage
 s.orbit=view[1]
 s.elevation=view[2]
 s.zoom=view[3]
 s.update(0.,f.point,f.heading,false,true)
 check(s.can_stand(f.point,f.heading),"walkable viewpoint "+str(f.point))

func sample(day,minute):
 f.preview=-1
 g.sky.preview=false
 g.s.day=day
 g.s.time=minute

func preview(which,period,wet):
 f.preview=-1
 g.sky.preview=true
 g.sky.which=which
 g.sky.period=period
 g.sky.wet=wet

func advance(dt=.05):
 f.sync_light(g)
 f.stage.update(dt,f.point,f.heading,false,true)
 weather_step(dt)
 g.ui.queue_redraw()

func weather_step(dt):
 # Manual simulation bypasses Game._process. Keep the native rain overlay
 # moving in real seconds while the selected calendar minute stays fixed.
 g.time+=dt
 module.tick(g,f,dt)

func rebuild(level):
 module.release()
 f.quality=level
 f.rebuild(g)

func shutdown(label):
 module.release()
 f.close(g)
 check(not module.stats().attached and f.stage==null,"normal exit")
 check(guard.clean,"no script or shader errors")
 g.queue_free()
 for i in 3:await process_frame
 OS.remove_logger(guard)
 print(label,": ",checks," checks, failures=",failed)
 quit(mini(1,failed))
