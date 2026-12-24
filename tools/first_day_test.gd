extends SceneTree

var Life=load("res://scripts/life.gd")
const O="screen/opening/"
const D="screen/first_day/"
const H="screen/coast/"
const L="screen/learning/"
const OUT="res://output/coast_021/game/"
var slot="user://qa-arrival-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
var slots=load("res://scripts/features/life_slots.gd").new(slot)
var g
var visual=false
var checks=0
var failures=0

func _init():run.call_deferred()
func check(ok,label):
 checks+=1
 if not ok:
  failures+=1
  printerr("FAIL ",label," at ",g.page," / ",g.room," day ",g.s.day)
 return ok
func frame():
 g._process(.04)
 await process_frame
 RenderingServer.force_draw(false)
func snap(name):
 if not visual:return
 await frame()
 var im=root.get_texture().get_image()
 check(im!=null and im.save_png(OUT+name+".png")==OK,"capture "+name)
func tap(id):
 await frame()
 for b in g.hitboxes:
  if b[1]!=id:continue
  var p=b[0].get_center()
  if not check(g.get_hit(p)==id and Rect2(Vector2.ZERO,g.view).encloses(b[0]),"reachable "+id):return false
  for down in [true,false]:
   var e=InputEventScreenTouch.new()
   e.index=1
   e.position=p
   e.pressed=down
   g._input(e)
  return true
 printerr("Available: ",g.hitboxes.map(func(b):return b[1]))
 return check(false,"missing "+id)
func arrive(place):
 for n in 480:
  if g.room>=0 or g.auto_id<0:break
  g._process(.066)
 return check(g.page=="site" and g.room==place,"walk to "+str(place))
func launch():
 g=load("res://main.tscn").instantiate()
 g.slots=slots
 g.sim=Life.new(true,slots.current(),true)
 root.add_child(g)
 g.set_process(false)
 g.set_process_input(false)
func unload():
 g.sim.local=false
 var f=g.venues.learning
 f.close_input()
 f.voice.cancel()
 f.stage.release()
 if g.venues.coast.active:g.venues.coast.close(g)
 g.queue_free()
 for n in 2:await process_frame
func play():
 var coast=g.venues.coast
 if not check(g.page=="screen/opening" and g.sim.choosing and coast.active,"coast opening"):return false
 await snap("opening")
 await tap(O+"family")
 check(coast.stage.family.family.size()==2,"family preview")
 await snap("family_preview")
 await tap(O+"solo")
 g.activate("phone")
 g._notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
 for j in 70:g._process(.066)
 check(not FileAccess.file_exists(slot) and g.s.time==480 and g.page=="screen/opening" and g.venues.previous_hour==-1,"no save or invitations during preview")
 if not (await tap(O+"begin")):return false
 check(g.sim.is_solo() and not g.sim.has_child() and g.s.cash==500 and g.page=="screen/coast","single Alex in town")
 check(Life.new(true,slot,true).is_solo(),"immediate save after confirmation")
 await snap("arrival")
 if not (await tap("first_day")):return false
 await snap("plan")
 await tap("back")
 if not (await tap(H+"town")):return false
 await snap("town")
 if not (await tap("first_day")) or not (await tap(D+"job")) or not arrive(0):return false
 if not (await tap("apply")):return false
 await snap("interview")
 for i in 3:
  if not (await tap("answer:"+str(g.options.find(3)))) or not (await tap("next")):return false
 check(g.s.employed and g.s.shift==0 and g.sim.quest()[0]==0,"barista hired")
 if not (await tap("resultback")) or not (await tap("work")):return false
 for i in 3:
  for j in 4:
   if not (await tap("mix:"+str(j*2+g.recipe[j]))):return false
  if i==0:await snap("shift")
  if not (await tap("serve")) or not (await tap("serve")):return false
 check(g.s.shift==1 and g.s.pay==54 and g.s.cash==554 and g.sim.quest()[0]==4,"one perfect shift")
 if not (await tap("go:4")) or not arrive(4):return false
 if not (await tap("ext/bakery/first_order")):return false
 var lesson=g.venues.learning
 if not check(is_instance_valid(lesson.input),"bakery editor"):return false
 lesson.input.text="Could I please have one bread roll?"
 if not (await tap(L+"send")):return false
 check(not Life.LifePath.bought_food(g.s) and g.s.cash==554,"draft only")
 await snap("buy")
 if not (await tap(L+"buy")):return false
 g.activate(L+"buy")
 check(g.s.bread==1 and g.s.cash==549 and g.sim.quest()[0]==3 and Life.LifePath.bought_food(g.s),"confirmed once")
 var disk=Life.new(true,slot,true)
 check(disk.source=="primary" and disk.is_solo() and disk.s.cash==549 and disk.s.shift==1 and disk.quest()[0]==3,"resume the afternoon")
 if not (await tap("back")) or not (await tap("leave")) or not (await tap("first_day")):return false
 await snap("afternoon")
 if not (await tap(D+"inn")) or not arrive(3):return false
 if not (await tap("sleep")) or not (await tap("restnight")):return false
 await snap("diary")
 check(g.s.day==2 and g.s.cash==549 and g.s.diary.size()==1 and g.s.diary[0].earned==54,"overnight at inn")
 var xp=g.s.xp
 var learned=Life.LearningBook.count_all(g.s)
 check(learned>0 and g.s.extensions.errands_en["bakery-one-bread-roll"].due==2,"English order learned")
 await unload()
 launch()
 check(not g.sim.choosing and g.page=="" and g.sim.is_solo() and not g.sim.fallback,"restart skips selection")
 check(g.s.day==2 and g.s.cash==549 and g.s.bread==1 and g.s.xp==xp and g.s.employed and g.sim.careers.record("barista").shifts==1,"saved day two")
 check(Life.LearningBook.count_all(g.s)==learned and not g.venues.first_day.available(g),"no second award or plan")
 g.venues.coast.open(g)
 check(g.venues.coast.stage.family.family.size()==1,"still alone")
 return true
func files():
 return [slot,slot+".writing",slot+".bak",slots.other,slots.other+".writing",slots.other+".bak",slots.selector,slots.selector+".writing"]
func clean():
 for path in files():
  if FileAccess.file_exists(path):DirAccess.open("user://").remove(path)
func switch_stories():
 g.venues.coast.open(g)
 if not (await tap(H+"slots")):return false
 await snap("switch")
 if not (await tap(O+"back")):return false
 check(g.page=="screen/coast" and g.sim.with_ruby() and g.venues.coast.stage.family.family.size()==2 and not FileAccess.file_exists(slots.other),"preview cancelled")
 if not (await tap(H+"slots")) or not (await tap(O+"begin")):return false
 check(slots.current()==slots.other,"new story selected")
 await unload()
 launch()
 check(g.sim.is_solo() and g.s.cash==500 and not g.sim.choosing,"new independent story")
 g.sim.hire("cashier")
 g.sim.careers.finish(g.sim,"cashier",1,1)
 g.sim.rent()
 g.sim.mastered(2,0)
 check(g.sim.sleep_at(1),"sleep at rented apartment")
 var wallet=g.s.cash
 g.venues.coast.open(g)
 if not (await tap(H+"slots")) or not (await tap(O+"begin")):return false
 await unload()
 launch()
 check(g.sim.with_ruby() and g.s.cash==500 and g.s.day==1 and g.s.book.is_empty() and not g.sim.housed(),"family unaffected")
 check(slots.switch_to(g.sim),"return to solo")
 await unload()
 launch()
 return check(g.sim.is_solo() and g.s.day==2 and g.sim.housed() and g.s.cash==wallet and g.sim.careers.current()=="cashier" and g.s.book.has("2-0"),"solo restored")
func run():
 var args=OS.get_cmdline_user_args()
 if "--smoke" not in args or "--coast" not in args:
  quit(2)
  return
 for path in files():
  if FileAccess.file_exists(path):
   quit(2)
   return
 visual="--visual" in args
 if visual:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
 launch()
 check(await play(),"solo first day")
 await unload()
 clean()
 launch()
 await tap(O+"family")
 await tap(O+"begin")
 check(g.sim.has_child() and g.sim.with_ruby() and g.page=="screen/coast" and not g.sim.is_solo(),"family chosen")
 await snap("family")
 check(await tap(H+"home") and g.venues.coast.mode=="home","family home")
 await unload()
 launch()
 check(not g.sim.choosing and g.sim.with_ruby() and not g.sim.choose_start("solo"),"family remains on reload")
 check(await switch_stories(),"two independent saves")
 await unload()
 clean()
 slots=null
 Life=null
 for i in 3:await process_frame
 print("First day tests: ",checks," checks, failures=",failures)
 quit(0 if failures==0 else 1)
