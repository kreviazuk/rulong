extends "res://tools/coast_test.gd"

# Cross all three shortcuts with one disposable save. Exercise the real
# holiday menu and case-file door, with no special stage or screen binding.
const TEA="055-016"
const SPELL="004-022"
const OLD="retired-id"
var q
var output=""

func shot(label):
 if not visual:return
 for i in 4:await frame()
 var img=root.get_texture().get_image()
 check(img!=null and img.get_size()==DisplayServer.window_get_size() and img.save_jpg(output+label+".jpg",.93)==OK,"visual "+label)

func holiday(key):
 for op in ["menu","bay32","bay34","holiday:"+key]:
  await tap(C+op)
 await frame()

func cycle(controller,flag="paused"):
 g.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
 g.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
 g.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
 check(controller.get(flag),"combined focus and background pause")
 g.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
 check(not controller.get(flag),"resume after both notifications")

func pet():
 var old=g.s.duplicate(true)
 await holiday("grooming")
 var b=q.groom
 check(g.page==b.PAGE and b.activity!=null and b.activity.state.profile.demo,"trial pet at studio")
 if not b.activity:return
 cycle(b.activity)
 await shot("salon")
 g.back()
 await frame()
 check(g.page==f.PAGE and f.mode=="pets" and b.activity==null,"returned to companion sheet")
 await shot("pets")
 await tap(b.OPEN)
 check(g.page==b.PAGE and b.activity!=null,"regular studio entrance")
 g.back()
 await tap(C+"pets:close")
 check(f.mode=="walk" and g.s==old,"no demo adoption or reward")

func overlay(key):
 await frame()
 var box=q.mystery.ui.hot.get("mystery:"+key,Rect2())
 check(box.has_area(),"button "+key)
 if box.has_area():
  touch(2,box.get_center(),true)
  touch(2,box.get_center(),false)
 await frame()

func street():
 var desk=g.venues.lights
 var m=q.mystery
 await holiday("mystery")
 check(m.page=="desk" and desk.desk.key=="cases","new street cases from old desk")
 if m.page!="desk":return
 cycle(m,"_paused")
 await shot("files")
 g.back()
 await frame()
 check(m.page=="" and desk.desk.game.index<0,"old files remain available")
 await shot("office")
 await tap("screen/lights/mystery:street")
 await overlay("case:0")
 await overlay("accept")
 check(m.record().active and m.art.stats().sites==3,"accepted case mounts three sites")
 await overlay("go:4")
 check(f.guide.destination==4 and g.page==f.PAGE,"case opens walking guide")
 await tap(C+"stop")
 check(f.guide.destination<0 and m.record().active,"cancel only the walk")
 var life=g.Life.new(true,slot)
 check(life.source=="primary" and life.valid(life.s) and m.Book.record(life.s.extensions.lights[m.Book.KEY],0).active,"new life can reload case")
 check(life.s.extensions.lights.cases.is_empty(),"old investigations unchanged")

func words():
 var park=g.venues.word_park
 var point=f.point
 await holiday("wordhunt")
 check(f.guide.destination==23 and f.guide.story=="quest:wordhunt" and not q.hunt,"route to park")
 await tap(C+"stop")
 check(f.guide.destination<0 and not q.hunt,"cancel en route")
 await holiday("wordhunt")
 for i in 2000:
  if g.page==park.PAGE:break
  g._process(.065)
 await frame()
 check(q.hunt!=null and point.distance_to(f.point)>5. and f.nearby()=="word_park","walk to the real Word Park gate")
 if not q.hunt:return
 check(q.hunt.review and park.review and park.cards[0][0]==TEA and q.hunt.room=="cafe","mistakes first")
 cycle(q.hunt)
 await shot("hunt")
 g.back()
 await frame()
 check(not q.hunt and park.mode=="preview" and g.page==park.PAGE,"back to mistakes")
 await shot("mistakes")
 await tap("screen/word_park/wordhunt:open")
 check(q.hunt!=null and q.hunt.review,"preview re-entry")
 g.back()
 await frame()
 g.back()
 await tap("screen/word_park/exit")
 check(g.page==f.PAGE and f.mode=="walk","back to boardwalk")
 await holiday("wordhunt")
 check(q.hunt!=null and f.guide.destination<0,"open directly when already at gate")
 g.back()
 await frame()
 await tap("screen/word_park/exit")
 check(q.mystery.record().active,"other activity did not clear case")

func run():
 var flags=OS.get_cmdline_user_args()
 visual="--visual" in flags
 if "--smoke" not in flags or "--coast" not in flags or (visual and DisplayServer.get_name()=="headless"):
  quit(2)
  return
 if visual:
  output="res://docs/screenshots/bay34/quest/%dx%d/"%[root.size.x,root.size.y]
  if DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(output))!=OK:
   quit(2)
   return
 seed(342830)
 slot="user://quest-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
 for suffix in ["",".writing",".bak"]:
  if FileAccess.file_exists(slot+suffix):
   quit(2)
   return
 g=load("res://main.tscn").instantiate()
 g.sim=g.Life.new(true,slot,true)
 g.sim.choose_start("solo")
 g.sim.s.pace=false
 var before={"known":{OLD:true},"missed":{TEA:true,SPELL:true},"last":"004-021"}
 g.sim.s.extensions.word_park=before.duplicate(true)
 g.sim.save()
 root.add_child(g)
 g.set_process(false)
 g.set_process_input(false)
 f=g.venues.coast
 q=g.quest
 var cash=g.s.cash
 check(g.testing and g.slots==null and g.language.path=="","disposable solo save")
 await frame()
 await pet()
 g.toggle_language()
 if failed==0:await street()
 if failed==0:await words()
 check(g.s.cash==cash and g.s.extensions.word_park==before and g.sim.valid(g.s),"no repeat rewards or lost word IDs")
 check(g.Life.new(true,slot).s.extensions.word_park==before,"saved progress preserved")
 if g.venues.lights.opened:g.venues.lights.release(g)
 f.close(g)
 g.queue_free()
 for i in 4:await process_frame
 for suffix in ["",".writing",".bak"]:
  if FileAccess.file_exists(slot+suffix):DirAccess.remove_absolute(ProjectSettings.globalize_path(slot+suffix))
 print("Coast studio, mysteries and Word Hunt: ",checks," checks, failures=",failed)
 quit(mini(1,failed))
