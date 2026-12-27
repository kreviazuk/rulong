extends SceneTree

# -- --smoke --coast          interactive, starts at the airport
# -- --smoke --coast --auto   exercise actual controls and return unattended
const Host=preload("res://tools/bay33/pilot/host.gd")
const Circuit=preload("res://tools/bay33/pilot/circuit.gd")
var g
var f
var h
var driver
var failed=0
var checks=0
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
 var args=OS.get_cmdline_user_args()
 var auto="--auto" in args
 if not await open_game(auto):return
 if not auto:
  print("Bay Airport | Enter or tap to board | F8 exit")
  return
 if await board():
  var result=await driver.fly(30)
  check(result.phase=="parked" and result.seen==3 and result.go_arounds>0,"both landmarks, missed approach, full stop")
  leave_airport()
  await frame()
  check(h.pilot==null and h.available(),"returned to airport")
  g.set_process(true)
  driver.press(KEY_ENTER)
  await frame()
  check(h.pilot!=null and h.pilot.snapshot().phase=="taxi" and not g.is_processing(),"fresh session by keyboard")
  leave_airport()
  check(g.is_processing() and g.is_processing_input(),"live street restored")
  driver.key(KEY_W,true)
  for i in 4:await process_frame
  driver.key(KEY_W,false)
  check(f.point!=f.guide.goal(f.stage.district,19),"walk away from the airport")
 await finish("Pilot play")

func open_game(auto):
 var args=OS.get_cmdline_user_args()
 if "--smoke" not in args or "--coast" not in args or (visual and DisplayServer.get_name()=="headless"):
  printerr("Use -- --smoke --coast. For --visual use a graphical display.")
  quit(2)
  return false
 OS.add_logger(errors)
 seed(3311)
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
 driver=Circuit.new(h)
 await frame()
 check(g.testing and g.slots==null and not g.sim.local and g.sim.is_solo() and g.language.path=="","in-memory solo and preferences")
 check(f.integrated and f.guide.NAMES.size()==33 and f.point==Vector2(-96,-34) and h.available(),"original airport and one action")
 return true

func frame():
 h.queue_redraw()
 await process_frame
 RenderingServer.force_draw(false)

func board():
 check(h.entry.has_area() and h.available(),"flight school action displayed")
 driver.tap(h.entry.get_center())
 await frame()
 check(h.pilot!=null,"boarded by touch at station 19")
 return h.pilot!=null

func leave_airport():
 driver.press(KEY_ESCAPE)

func check(ok,label):
 checks+=1
 if not ok:
  failed+=1
  printerr("FAIL ",label)

func finish(label):
 h.leave()
 f.close(g)
 g.queue_free()
 for i in 3:await process_frame
 check(not errors.found,"no script, shader or load errors")
 OS.remove_logger(errors)
 print(label,": ",checks," checks, failures=",failed)
 quit(mini(failed,1))
