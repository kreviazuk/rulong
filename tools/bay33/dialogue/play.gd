extends SceneTree
# -s tools/bay33/dialogue/play.gd -- --smoke --coast [--auto] [--missing] [--zh] [--low]
const Host=preload("res://tools/bay33/dialogue/host.gd")
const C="screen/coast/"
const L="screen/learning/"
const D="dialogue:"
const FLOWERS="We arranged flowers together."
var g
var f
var host
var main
var device
var checks=0
var failures=0
var args=OS.get_cmdline_user_args()

class Faults extends Logger:
 var count=0
 func _log_error(_fn:String,_file:String,_line:int,_code:String,_reason:String,_notify:bool,kind:int,_trace:Array[ScriptBacktrace])->void:
  if kind in [ERROR_TYPE_SCRIPT,ERROR_TYPE_SHADER,ERROR_TYPE_ERROR]:count+=1
var faults=Faults.new()

func _init():run.call_deferred()

func check(ok,label):
 checks+=1
 if not ok:
  failures+=1
  printerr("FAIL ",label)
 return ok

func start(manual=false):
 if "--smoke" not in args or "--coast" not in args:
  printerr("Use -- --smoke --coast to run against a temporary life.")
  quit(2)
  return false
 OS.add_logger(faults)
 seed(3319)
 g=load("res://main.tscn").instantiate()
 g.sim=g.Life.new(false)
 var sim=g.sim
 # Build the shared event with the shipped planner and settlement. Finish once,
 # before the trial starts; chats never invoke either of these methods.
 sim.choose_start("solo")
 sim.s.pace=false
 sim.extension_state("seasons").seed=3319
 var outing=g.Life.FriendBook
 var planned=outing.plan(sim,1,1,sim.s.day)
 var completed=outing.finish(sim,1,1,outing.PLACES[1],true)
 root.add_child(g)
 g.set_process(manual)
 g.set_process_input(manual)
 f=g.venues.coast
 if "--zh" in args:g.toggle_language()
 host=Host.new()
 host.install(g,manual)
 main=host.main
 device=host.voice.plugin
 check(g.testing and g.slots==null and not sim.local and g.language.path=="","in-memory game and locale")
 check(planned and completed.get("kind")==1 and sim.valid(sim.s),"completed flower outing")
 check(not host.voice.has_mic() and main.voice==host.voice and main.simulated,"scripted device only")
 return true

func frame(count=1):
 for i in count:
  g._process(.04)
  await process_frame
 RenderingServer.force_draw(false)

func target(id):
 for item in g.hitboxes:
  if item[1]!=id:continue
  var p=item[0].get_center()
  check(g.get_hit(p)==id and Rect2(Vector2.ZERO,g.view).encloses(item[0]),"reachable "+id)
  return p
 check(false,"missing "+id+" on "+g.page+" "+str(g.hitboxes.map(func(b):return b[1])))
 return null

func touch(p,down,canceled=false):
 var e=InputEventScreenTouch.new()
 e.index=3
 e.position=p
 e.pressed=down
 e.canceled=canceled
 g._input(e)

func tap(id,mouse=false):
 await frame()
 var p=target(id)
 if p==null:return false
 for down in [true,false]:
  if mouse:
   var e=InputEventMouseButton.new()
   e.button_index=MOUSE_BUTTON_LEFT
   e.device=0
   e.position=p
   e.pressed=down
   g._input(e)
  else:touch(p,down)
 return true

func key(code):
 var e=InputEventKey.new()
 e.keycode=code
 e.pressed=true
 g._input(e)

func select_friend(npc,where,mouse=false):
 if not await tap(L+"dialogue:"+where,mouse):return false
 if not await tap(L+"npc:"+str(npc),mouse):return false
 await frame(2)
 return check(g.page=="screen/dialogue" and main.state.npc==npc and main.state.place==where,"open %s at %s"%[npc,where])

func send(text,mouse=false):
 var editor=g.venues.learning.input
 if not check(is_instance_valid(editor) and editor.visible,"original learning editor"):return false
 editor.text=text
 return await tap(D+"send",mouse)

func finish(label):
 main.release()
 main.release()
 if f.active:f.close(g)
 g.queue_free()
 for i in 3:await process_frame
 check(not is_instance_valid(g),"game released")
 check(faults.count==0,"no engine, script or shader errors")
 OS.remove_logger(faults)
 print(label,": ",checks," checks, failures=",failures)
 quit(mini(1,failures))

func auto_round():
 await tap(C+"menu")
 await tap(C+"casual")
 if not await select_friend(0,"Cafe"):return false
 check(FLOWERS in main.state.line,"shared opener")
 device.delay=3
 if not await send("I'd pick the yellow ones."):return false
 await frame(6)
 var expected="missing" if device.missing else "mock"
 check(main.state.phase=="reply" and main.state.source==expected and device.asks==1,"first reply "+expected)
 print("TRIAL ",main.state.place," / ",main.state.source," / ",main.state.line)
 await tap(D+"bye")
 await frame(28)
 if not check(g.page==g.venues.learning.PAGE and g.venues.learning.mode=="contacts","goodbye to contacts"):return false
 if not await select_friend(0,"Harbor",true):return false
 check(FLOWERS in main.state.line,"same event on re-entry")
 if not await send("What do you remember?",true):return false
 await frame(6)
 print("TRIAL ",main.state.place," / ",main.state.source," / ",main.state.line)
 check(main.state.source==expected and device.asks==2,"second reply "+expected)
 key(KEY_ESCAPE)
 await frame(24)
 return check(g.page==g.venues.learning.PAGE,"keyboard back to contacts")

func run():
 var manual="--auto" not in args
 if not start(manual):return
 if "--low" in args:
  # Render the first coast sky before disposing its reflection and street views.
  if DisplayServer.get_name()!="headless":
   g.ui.queue_redraw()
   for i in 3:
    await process_frame
    RenderingServer.force_draw(false)
  f.quality=0
  f.rebuild(g)
 if manual:
  print("Trial • Café or South Harbor St → Mia • Esc to return • Clock → Chat • scripted replies only")
  g.activate(C+"menu")
  g.activate(C+"casual")
  return
 check(await auto_round()==true,"play, leave and re-enter")
 await finish("Dialogue trial")
