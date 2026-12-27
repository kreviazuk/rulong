extends SceneTree

# Run with -- --smoke --coast [--zh] [--auto]. All lives stay in memory.
const Host=preload("res://tools/bay33/visitors/host.gd")
const V=preload("res://scripts/features/lights/visit_book.gd")
const Calls=preload("res://scripts/features/lights/call_book.gd")
var h
var checks=0
var failed=0
var visual=false
var args=OS.get_cmdline_user_args()

class Errors extends Logger:
 var found=false
 func _log_error(_fn:String,_file:String,_line:int,_code:String,_reason:String,_notify:bool,kind:int,_trace:Array[ScriptBacktrace])->void:
  if kind in [ERROR_TYPE_SCRIPT,ERROR_TYPE_SHADER]:found=true

func _init():run.call_deferred()

func allowed():
 if "--smoke" in args and "--coast" in args:return true
 printerr("Visitors preview requires -- --smoke --coast")
 quit(2)
 return false

func check(ok,label):
 checks+=1
 if not ok:
  failed+=1
  printerr("FAIL visitors / ",label," / ",h.g.page," / ",h.f.mode," / ",h.m.panel," / ",h.m.targets.keys())
 return ok

func run():
 if not allowed():return
 h=Host.new()
 if "--auto" not in args:
  print("Visitors preview • Tap the doorbell or press V. 1 / 2 / 3 choose a story, T sleeps, L changes language.")
  print("Each decision takes one day. Read the reply before choosing the next story. Close the window to exit.")
  await h.boot(self,true)
  return
 var errors=Errors.new()
 OS.add_logger(errors)
 await h.boot(self,false)
 await journey()
 await finish("Visitors play",errors)

func finish(title,errors):
 h.shutdown()
 for i in 4:await process_frame
 if errors.found:
  failed+=1
  printerr("FAIL visitors / script or shader error")
 OS.remove_logger(errors)
 print(title,": ",checks," checks, failures=",failed)
 quit(int(failed>0))

func frame():
 h._process(.01)
 await process_frame
 RenderingServer.force_draw(false)

func step(seconds):
 for i in int(round(seconds*30.)):h._process(1./30.)

func point(p,down,mouse=false,cancel=false):
 var e
 if mouse:
  e=InputEventMouseButton.new()
  e.button_index=MOUSE_BUTTON_LEFT
  e.device=0
 else:
  e=InputEventScreenTouch.new()
  e.index=3
 e.position=p
 e.pressed=down
 e.canceled=cancel
 h._input(e)

func tap(target,mouse=false):
 await frame()
 var buttons=h.dock if target is int else h.m.targets
 if not check(buttons.has(target),"visible "+str(target)):return false
 var box=buttons[target]
 check(Rect2(Vector2.ZERO,h.g.view).encloses(box) and box.has_area(),"fits "+str(target))
 var p=box.get_center()
 point(p,true,mouse)
 point(p,false,mouse)
 await frame()
 return true

func photo(_name):pass

func tomorrow(choice):
 var day=h.g.s.day
 if not await tap(3):return false
 check(h.g.s.day==day+1 and V.visitor(h.g.s)<0,"next day at home")
 if not check(h.reload_snapshot(),"reload before reply"):return false
 if not await tap(0):return false
 if not check(h.m.panel=="reply" and h.m.event.get("choice")==choice,"reply to "+choice):return false
 if choice=="defer":await photo("reply")
 var saved=h.saves
 if not await tap("read"):return false
 check(h.saves==saved+1,"reply read once")
 return true

func leave_guest(_who):
 return await tap("close")

func complete(story,choice,shot=""):
 var id=h.m.event.get("id",-1)
 if not check(h.m.panel=="offer" and h.m.event.get("story")==story,"face "+story):return false
 var s=h.g.s
 var start=s.time
 var money=s.cash
 var friends=s.friends.duplicate()
 var saves=h.saves
 await frame()
 var original=h.m.targets.get(choice,Rect2()).get_center()
 if not await tap(choice,story=="help"):return false
 if not check(h.m.panel=="result" and h.saves==saves+1,"commit "+story+" "+choice):return false
 var after=s.duplicate(true)
 point(original,true)
 point(original,false)
 check(h.saves==saves+1 and s==after,"second tap cannot spend or reward twice")
 var minutes={"visit":15,"wedding":10,"help":25}[story] if choice=="accept" else 0
 check(s.time==start+minutes and s.cash==money,"charge "+str(minutes))
 if choice!="accept":check(s.friends==friends,"no forced relationship")
 var guest=story=="visit" and choice=="accept"
 check(Calls.active(s)==(id if guest else -1),"single legacy guest")
 if h.m.panel=="result":
  step(1.17)
  if story=="wedding" and choice=="accept":await photo("handover")
  step(1.65)
  if shot!="":await photo(shot)
  if guest:
   if not await leave_guest(id):return false
  elif not await tap("close"):return false
 check(not h.m.busy() and h.g.page==h.f.PAGE,"return to original apartment")
 if h.f.mode=="home":
  check(h.f.home.stage.guest_id==(id if guest else -1) and h.f.home.stage.visitors.size()==int(guest),"apartment actors")
 return true

func journey():
 check(h.g.testing and not h.g.sim.local and h.g.slots==null and h.g.language.path=="","isolated life")
 await frame()
 step(1.2)
 await frame()
 if not check(h.m.panel=="notice" and not h.m.busy(),"incoming doorbell"):return
 await photo("doorbell")
 if not await tap("open"):return
 step(1.32)
 await photo("knock")
 step(1.65)
 if not await complete("visit","accept","welcome"):return
 var id=V.visitor(h.g.s)
 var after=h.g.s.time
 if not check(h.reload_snapshot(),"exit and reopen module"):return
 step(1.2)
 check(V.visitor(h.g.s)==id and not h.m.busy() and h.g.s.time==after and h.m.panel=="","no duplicate on re-entry")
 if not await tomorrow("accept"):return
 if not await tap(0):return
 step(3.)
 if not await complete("visit","decline","goodbye"):return
 if not await tomorrow("decline"):return
 if not await tap(4):return
 if not await tap(1):return
 step(3.)
 await photo("invitation")
 if not await complete("wedding","defer"):return
 if not await tomorrow("defer"):return
 if not check(h.m.event.get("rescheduled")==true,"deferred guest returns"):return
 step(3.)
 if not await complete("wedding","accept","wedding"):return
 if not await tomorrow("accept"):return
 if not await tap(2,true):return
 step(3.)
 await photo("phone")
 if not await complete("help","accept","help"):return
 if not await tomorrow("accept"):return
 check(h.g.s.day==6 and h.saves==15,"five days of stories and replies")
 check(not h.g.s.extensions.lights.has("bay33_visitors") and h.g.sim.valid(h.g.s),"legacy data still valid")
