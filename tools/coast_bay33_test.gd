extends "res://tools/coast_test.gd"

# Visit all ten cards with a fresh character through production touch dispatch.
func run():
 var args=OS.get_cmdline_user_args()
 visual="--visual" in args
 if "--smoke" not in args or "--coast" not in args or (visual and DisplayServer.get_name()=="headless"):
  quit(2)
  return
 seed(3300)
 g=load("res://main.tscn").instantiate()
 g.sim=g.Life.new(false)
 g.sim.choose_start("solo")
 g.sim.s.pace=false
 root.add_child(g)
 g.set_process(false)
 g.set_process_input(false)
 f=g.venues.coast
 var l=g.venues.lights
 var social=g.venues.social33
 var start=f.point
 var cash=g.s.cash
 check(g.testing and g.slots==null and not g.sim.local and g.language.path=="","isolated life")
 check(f.integrated and f.more.ITEMS.size()==10,"ten routes registered")
 for chinese in [false,true]:
  await tap(C+"menu")
  if g.language.chinese!=chinese:await tap(C+"language")
  await tap(C+"bay32")
  await capture("life")
  await tap(C+"bay33")
  await frame()
  await capture("more")
  check(f.mode=="bay33" and (g.language.display("More adventures")!="More adventures")==chinese,"directory language")
  var areas=[]
  for item in f.more.ITEMS:
   for i in [1,2]:
    check((g.language.display(item[i])!=item[i])==chinese,"localize "+item[i])
   for pair in g.hitboxes:
    if pair[1]==C+"more:"+item[0]:
     for r in areas:check(not r.intersects(pair[0]),"separate card "+item[0])
     areas.append(pair[0])
  check(areas.size()==10,"ten independent hit boxes")
  f.command(g,"more:unknown")
  check(f.mode=="bay33" and g.s.cash==cash,"ignore unknown command")
  await tap(C+"back")
  check(f.mode=="bay32","back to life")
  await tap(C+"back")
  await tap(C+"back")
  for item in f.more.ITEMS:
   var key=item[0]
   for op in ["menu","bay32","bay33","more:"+key]:await tap(C+op)
   await frame()
   match key:
    "pilot","terminal","water":
     check(f.mode=="walk" and f.guide.destination==(16 if key=="water" else 19),"route "+key)
     await tap(C+"stop")
     check(f.guide.destination<0 and not l.opened and f.transport.pilot==null,"cancel "+key)
     f.point=start
    "drive","interior","kitchen","trails":
     check(l.opened and l.desk.key==("hearth" if key=="kitchen" else key),"desk "+key)
     if l.opened:l.street(g)
    "visitors":
     check(social.visitors.panel=="" and g.page==f.PAGE,"no pending visitor")
    "dialogue":
     check(g.venues.learning.mode=="dialogue" and g.page==g.venues.learning.PAGE,"contacts")
     g.back()
    "journal":
     check(social.journal.page=="camera","journal camera")
     g.back()
   await frame()
   check(g.page==f.PAGE and f.mode=="walk" and g.s.cash==cash,"no purchases or travel "+key)
   if failed>0 and (g.page!=f.PAGE or f.mode!="walk"):break
  if failed>0:break
 if failed==0:
  f.point=f.guide.goal(f.stage.district,16)
  f.guide.frame_stop(f,16)
  for op in ["menu","bay32","bay33","more:water"]:await tap(C+op)
  var sports=g.venues.pastimes.sports
  check(g.page==sports.PAGE and sports.game!=null and sports.game.phase=="rental","rent at beach")
  g.back()
  await frame()
  check(g.page==g.venues.pastimes.PAGE,"back to pastimes")
  g.back()
  await frame()
  check(g.page==f.PAGE and g.s.cash==cash,"return to beach")
 check(g.sim.valid(JSON.parse_string(JSON.stringify(g.s))),"save after trying the directory")
 if l.opened:l.release(g)
 f.close(g)
 g.queue_free()
 for i in 3:await process_frame
 print("Coast adventures: ",checks," checks, failures=",failed)
 quit(1 if failed else 0)

func capture(label):
 if not visual:return
 for i in 4:await frame()
 var name="user://"+label+("-zh" if g.language.chinese else "-en")+".jpg"
 check(root.get_texture().get_image().save_jpg(name,.95)==OK,"capture "+name)
