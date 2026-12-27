extends "res://tools/coast_test.gd"

# Visit all ten cards with a fresh character through production touch dispatch.
func run():
 var args=OS.get_cmdline_user_args()
 visual="--visual" in args
 if "--smoke" not in args or "--coast" not in args or (visual and DisplayServer.get_name()=="headless"):
  quit(2)
  return
 seed(3400)
 g=load("res://main.tscn").instantiate()
 g.sim=g.Life.new(false)
 g.sim.choose_start("solo")
 g.sim.s.pace=false
 root.add_child(g)
 g.set_process(false)
 g.set_process_input(false)
 f=g.venues.coast
 var l=g.venues.lights
 var start=f.point
 var cash=g.s.cash
 check(g.testing and g.slots==null and not g.sim.local and g.language.path=="","isolated life")
 check(f.integrated and f.holiday.ITEMS.size()==10,"ten routes registered")
 for chinese in [false,true]:
  await tap(C+"menu")
  if g.language.chinese!=chinese:await tap(C+"language")
  await tap(C+"bay32")
  await frame()
  await capture("life")
  var tabs=[]
  for hit in g.hitboxes:
   if hit[1] in [C+"bay33",C+"bay34"]:tabs.append(hit[0])
  check(tabs.size()==2 and not tabs[0].intersects(tabs[1]),"both directories on Bay Life")
  await tap(C+"bay34")
  await frame()
  await capture("holidays")
  check(f.mode=="bay34" and (f.holiday.title(g)!="Bay holidays")==chinese,"directory language")
  var areas=[]
  for item in f.holiday.ITEMS:
   for i in [1,2]:
    check((g.language.display(item[i])!=item[i])==chinese,"localize "+item[i])
   for pair in g.hitboxes:
    if pair[1]==C+"holiday:"+item[0]:
     for r in areas:check(not r.intersects(pair[0]),"separate card "+item[0])
     areas.append(pair[0])
  check(areas.size()==10,"ten independent hit boxes")
  f.command(g,"holiday:unknown")
  check(f.mode=="bay34" and g.s.cash==cash,"ignore unknown command")
  await tap(C+"back")
  check(f.mode=="bay32","back to life")
  await tap(C+"back")
  await tap(C+"back")
  for item in f.holiday.ITEMS:
   var key=item[0]
   for op in ["menu","bay32","bay34","holiday:"+key]:await tap(C+op)
   await frame()
   var destinations={"ski":19,"balloon":17,"rescue":27,"fossil":13,"florist":10,"wordhunt":23}
   if key in destinations:
    check(f.mode=="walk" and f.guide.destination==destinations[key],"navigation "+key)
    await tap(C+"stop")
    check(f.guide.destination<0 and f.guide.story_arrival=="","cancel "+key)
    f.point=start
   elif key=="foodtruck":
    check(g.workshop.truck!=null,"truck ready")
    g.back()
    g.back()
    await tap("screen/festival/lobby")
    g.back()
   elif key=="greenhouse":
    check(g.workshop.balcony.game!=null and g.workshop.balcony.game.spec.trial,"balcony practice")
    g.back()
    await tap(C+"back")
   elif key=="grooming":
    check(g.quest.groom.activity!=null,"pet practice")
    g.back()
    await tap(C+"pets:close")
   elif key=="mystery":
    check(g.quest.mystery.page=="desk" and l.desk.key=="cases","street cases")
    g.back()
    l.street(g)
   await frame()
   check(g.page==f.PAGE and f.mode=="walk" and g.s.cash==cash,"return without spending "+key)
   if failed>0:break
  if failed>0:break
 var save=preload("res://scripts/features/bay34/save.gd")
 var town=g.s.extensions.get("lights",{})
 for key in save.BOOKS:check(not town.has(key),"browsing creates no records "+key)
 check(not save.commit(g,save.Garden.KEY,save.Garden.fresh(g.s.day,true)),"sample garden cannot persist")
 check(not save.commit(g,save.Fossil.KEY,save.Fossil.initial(),1),"no reward for opening a case")
 check(g.sim.valid(JSON.parse_string(JSON.stringify(g.s))),"round trip after visiting all ten")
 if l.opened:l.release(g)
 f.close(g)
 g.queue_free()
 for i in 3:await process_frame
 print("Bay holidays: ",checks," checks, failures=",failed)
 quit(1 if failed else 0)

func capture(label):
 if not visual:return
 for i in 4:await frame()
 var name="user://"+label+("-zh" if g.language.chinese else "-en")+".jpg"
 check(root.get_texture().get_image().save_jpg(name,.95)==OK,"capture "+name)
