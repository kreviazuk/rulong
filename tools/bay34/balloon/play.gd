extends SceneTree

# -- --smoke --coast          manual play at station 17
# -- --smoke --coast --auto   same viewport, two-finger input, one whole trip
const Host=preload("res://tools/bay34/balloon/host.gd")
const DT=1./30.
var g
var f
var h
var a:
 get:return h.activity
var checks=0
var failed=0
var visual=false
var errors=Errors.new()

class Errors extends Logger:
 var found=false
 func _log_error(fn:String,_file:String,_line:int,_code:String,_reason:String,_notify:bool,kind:int,_trace:Array[ScriptBacktrace])->void:
  if kind in [ERROR_TYPE_SCRIPT,ERROR_TYPE_SHADER] or (kind==ERROR_TYPE_ERROR and fn!="get_system_ca_certificates"):
   found=true

func _init():
 run.call_deferred()

func run():
 var auto="--auto" in OS.get_cmdline_user_args()
 if not await open_game(auto):return
 if not auto:
  print("Flower Island Park | Tap the park, then the balloon. Enter also opens them. F8 exits.")
  return
 if await board():
  check(await fly(0),"complete dawn trip")
  tap("exit")
  await frame()
  check(not a and h.available(),"back at the original action")
  g.set_process(true)
  press(KEY_ENTER)
  press(KEY_ENTER)
  await frame()
  check(a!=null and a.phase=="board" and a.found.is_empty(),"re-enter from live street")
  press(KEY_ESCAPE)
  check(not a and g.is_processing() and g.is_processing_input(),"restore game input and ticking")
  var start=f.point
  key(KEY_W,true)
  for i in 5:await process_frame
  key(KEY_W,false)
  check(f.point!=start,"walk after return")
 await finish("Balloon play")

func open_game(auto):
 var args=OS.get_cmdline_user_args()
 if "--smoke" not in args or "--coast" not in args or (visual and DisplayServer.get_name()=="headless"):
  printerr("Use -- --smoke --coast. For --visual use a graphical display.")
  quit(2)
  return false
 OS.add_logger(errors)
 seed(3422)
 g=load("res://main.tscn").instantiate()
 g.sim=g.Life.new(false)
 g.sim.choose_start("solo")
 g.sim.s.pace=false
 root.add_child(g)
 f=g.venues.coast
 var layer=CanvasLayer.new()
 layer.layer=8
 g.add_child(layer)
 h=Host.new()
 layer.add_child(h)
 h.setup(g,auto)
 await frame()
 check(g.testing and g.slots==null and not g.sim.local and g.sim.is_solo() and g.language.path=="","temporary solo and language")
 check(f.integrated and f.guide.NAMES.size()==33 and f.point==Vector2(-63,-60) and h.available(),"actual Flower Island Park")
 return true

func frame():
 h.queue_redraw()
 await process_frame
 RenderingServer.force_draw(false)

func check(ok,label):
 checks+=1
 if not ok:
  failed+=1
  printerr("FAIL ",label)
 return ok

func finish(label):
 h.leave()
 f.close(g)
 g.queue_free()
 for i in 3:await process_frame
 check(not errors.found,"no script, shader or load errors")
 OS.remove_logger(errors)
 print(label," checks=",checks," failures=",failed)
 quit(mini(failed,1))

func touch(id,point,down,cancel=false):
 var e=InputEventScreenTouch.new()
 e.index=id
 e.position=point
 e.pressed=down
 e.canceled=cancel
 root.push_input(e,true)

func drag(id,point,delta):
 var e=InputEventScreenDrag.new()
 e.index=id
 e.position=point
 e.relative=delta
 root.push_input(e,true)

func key(code,down):
 var e=InputEventKey.new()
 e.keycode=code
 e.pressed=down
 root.push_input(e,true)

func press(code):
 key(code,true)
 key(code,false)

func center(id):
 var rect=(a.hot if a else h.zones).get(id,Rect2())
 check(rect.has_area() and Rect2(Vector2.ZERO,h.size).encloses(rect),"visible target "+id)
 return rect.get_center()

func tap(id):
 var p=center(id)
 touch(2,p,true)
 touch(2,p,false)

func board():
 tap(Host.PARK)
 await frame()
 if not check(h.menu and h.zones.has(Host.BOARD),"secondary island menu"):return false
 tap(Host.BOARD)
 await frame()
 return check(a!=null and a.phase=="board" and a.found.is_empty(),"fresh route selector")

# Use the same input path as a finger. Break long turns into strokes that
# fit the visible glass and allow a render after the final correction.
func aim(id):
 for i in 20:
  var error=a.angles(id)-Vector2(a.yaw,a.pitch)
  error.x=wrapf(error.x,-PI,PI)
  if error.length()<.005:break
  var p=a.field.get_center()
  var travel=(error/a.turn_scale()).limit_length(a.field.size.y*.32)
  touch(4,p,true)
  drag(4,p+travel,travel)
  touch(4,p+travel,false)
  h.advance(DT)
 await frame()
 # Commit a rendered view before reading the texture on the next tap.
 if DisplayServer.get_name()!="headless":await frame()
 return check(a.focus==id,"center "+id+" (got "+a.focus+")")

func wait_until(condition,seconds):
 for i in int(seconds/DT):
  if condition.call():return true
  h.advance(DT)
  if i%15==14:await process_frame
 return condition.call()

# The test overrides these observers to capture live views and exercise
# interruptions. The automated player never writes a flight variable.
func observe(_label):
 pass

func controls():
 pass

func fly(route):
 for i in route:tap("route")
 tap("dusk" if route==1 else "dawn")
 await frame()
 check(a.route==route and a.dusk==(route==1),"choice of time and wind")
 if route==0:await observe("board")
 if route==1:
  tap("language")
  if not a.reduced:tap("motion")
  check(g.language.chinese and a.reduced,"Chinese and reduced motion")
 tap("start")
 await frame()
 if not check(a.phase=="tether","tether before departure"):return false
 var b=a.flight
 var start=b.pos
 var burner=center("burn")
 touch(6,burner,true)
 if route==0:
  for i in 21:h.advance(DT)
  check(a.inflation>0. and a.inflation<1. and b.altitude==0. and a.burn,"inflation precedes lift")
  await observe("inflating")
 var raised=await wait_until(func():return b.altitude>=6.,9)
 touch(6,burner,false)
 if not check(raised and b.pos==start,"rise while tethered"):return false
 if route==0:
  await observe("tether")
  await controls()
 tap("next")
 await frame()
 if not check(a.phase=="free","untie"):return false
 var low=b.wind
 burner=center("burn")
 touch(6,burner,true)
 var turn=await wait_until(func():return b.altitude>=18.,7)
 touch(6,burner,false)
 if not check(turn and b.pos!=start and b.layer==1 and b.wind!=low,"read wind and change course"):return false
 print("Wind ",route," ",low," -> ",b.wind," at ",b.pos," altitude=",b.altitude)
 await observe(["overlook","dusk-low-zh","crosswind"][route])
 tap("next")
 await frame()
 if not check(a.phase=="hunt","landmark challenge"):return false
 tap("aim")
 await frame()
 if not check(a.aiming,"open viewfinder"):return false
 if route==0:
  tap("hint")
  check(a.hint,"show translation without closing viewfinder")
  if not await aim("tower"):return false
  tap("snap")
  check(a.wrong==1 and a.found.is_empty(),"wrong landmark rejected")
  await observe("wrong")
  tap("hint")
  check(not a.hint,"hide translation")
  await wait_until(func():return a.event.is_empty(),2.)
 for id in b.targets:
  if route==1 and id=="wheel":
   check(await wait_until(func():return a.event.is_empty(),2.),"previous caption fades before framing wheel")
  if not await aim(id):return false
  if route==0 and id=="lighthouse":await observe("lighthouse")
  if route==1 and id=="wheel":await observe("wheel-low-zh")
  tap("snap")
  await frame()
  if not check(id in a.found,"recognise "+id):return false
  if route==0 and id=="lighthouse":
   tap("snap")
   check(a.found==[id] and a.photos.size()==1,"repeated shutter cannot count a landmark twice")
 if not check(a.phase=="land" and a.found==b.targets,"three correct photos and landing unlocked"):return false
 if route==2:
  # Climb into the high layer until it carries us beyond the flight area.
  key(KEY_W,true)
  var caught=await wait_until(func():return b.rescues>0,40)
  key(KEY_W,false)
  if not check(caught and b.recovering and b.pos.distance_to(start)<=24.01,"boundary rescue"):return false
  await wait_until(func():return not b.recovering,4)
  check(a.found==b.targets and b.forecast.distance_to(b.pad)<b.radius,"safe return without losing photographs")
 if route==0:
  # Take the wrong wind first. Vent early enough to miss the lawn, then
  # explicitly vent a second time on the safe upwind approach.
  key(KEY_W,true)
  var wide=await wait_until(func():return b.altitude>28. and b.forecast.distance_to(b.pad)>6.,12)
  key(KEY_W,false)
  check(wide,"forecast outside lawn")
  key(KEY_S,true)
  var missed=await wait_until(func():return b.misses>0,18)
  key(KEY_S,false)
  if not check(missed and b.recovering and not b.landed and b.altitude>0,"first approach aborted over water"):return false
  await observe("miss")
  await wait_until(func():return not b.recovering,4)
  check(b.forecast.distance_to(b.pad)<=b.radius,"second approach points at lawn")
 var valve=center("vent")
 touch(7,valve,true)
 if route==0:
  await wait_until(func():return b.altitude<=8.,6)
  await observe("approach")
 var complete=await wait_until(func():return a.phase=="review",30)
 touch(7,valve,false)
 print("Trip ",route," targets=",a.found," misses=",b.misses," rescues=",b.rescues," final=",b.pos," offset=",b.pos.distance_to(b.pad))
 if not check(complete and b.landed and b.pos.distance_to(b.pad)<=b.radius,"touchdown inside marked lawn"):return false
 if route!=2:await observe("postcard" if route==0 else "postcard-low-zh")
 return true
