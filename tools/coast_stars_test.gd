extends "res://tools/visit_test.gd"

# -s tools/coast_stars_test.gd -- --smoke --coast [--visual] [--winter]
const Camp=preload("res://scripts/features/camp_book.gd")
const C="screen/camp/"
const S="screen/stars/"
var shots="res://output/stars/"
var c
var f
var site=17
var who=1
var first=0
var winter=false

func rendering(enabled):
 if not is_instance_valid(c.stage) or not is_instance_valid(c.stage.viewport):return false
 for view in [c.stage.viewport,c.stage.reflection]:
  if is_instance_valid(view) and view.render_target_update_mode!=(SubViewport.UPDATE_ALWAYS if enabled else SubViewport.UPDATE_DISABLED):return false
 return true

func controls():
 var screen=Rect2(Vector2.ZERO,g.view)
 var seen=[]
 for b in g.hitboxes:
  var box=b[0]
  if not check(screen.encloses(box) and box.size.x>=44 and box.size.y>=44,"touch target "+b[1]+" "+str(box)):return false
  for other in seen:
   if box.intersects(other[0]):return check(false,"overlap "+b[1]+" / "+other[1])
  seen.append(b)
 return check(rendering(false),"paused coast behind "+g.page)

func hit(id):
 for b in g.hitboxes:
  if b[1]==id:return b[0]
 return Rect2()

# Capture the last stable frame before a touch. The optional second frame
# lets any newly composed subviewport reach the main texture.
func prepare(label=""):
 await frame()
 if visual and label!="":
  await frame()
  var image=root.get_texture().get_image()
  check(image!=null and image.save_png(shots+label+".png")==OK,"capture "+label)
 if g.page in [f.PAGE,g.venues.camp.PAGE]:return controls()
 return true

func press(id,label=""):
 if not await prepare(label):return false
 var box=hit(id)
 var center=box.get_center()
 if not check(box.has_area() and g.get_hit(center)==id,"reachable "+id):
  printerr("Available: ",g.hitboxes.map(func(b):return b[1]))
  return false
 touch_at(center,true)
 touch_at(center,false)
 return true

func taps(ids):
 for id in ids:
  if not await press(id):return false
 return true

func begin():
 launch()
 g.s.pace=false
 c=g.venues.coast
 f=g.venues.stars
 await frame()

func camp_today():
 if winter:
  site=18
  who=20
  first=3
  g.s.day=22
  g.s.time=1120.
 if not check(c.at_cafe() and Camp.plan(g.sim,who,site)=="","plan a trip from the cafe"):return false
 for i in 4:
  if not check(Camp.advance(g.sim,i)=="","set up camp "+str(i)):return false
 if not check(Camp.finish(g.sim,0)=="" and Camp.today(g.s).who==who,"complete today's camp"):return false
 c.sync_light(g)
 return check((g.s.time>=1170)==winter and g.sim.valid(g.s),"spring daylight or winter night")

func atlas(label=""):
 if not await taps([H+"menu",H+"camp"]):return false
 if not check(g.page==g.venues.camp.PAGE and g.venues.camp.mode=="album","four seasons album"):return false
 if not await press(C+"stars",label):return false
 return check(g.page==f.PAGE and f.mode=="atlas","open star atlas")

func walk_to_camp():
 if not await atlas("album"):return false
 var before=g.s.duplicate(true)
 for op in ["start:"+str(first),"wait","star:0","card:"+str(first),"friend:"+str(who),"shower"]:
  g.activate(S+op)
 if not check(f.mode=="atlas" and g.s==before,"cannot wait, trace or unlock stories at the cafe"):return false
 if not await press(S+"go","route"):return false
 if not check(g.page==c.PAGE and c.guide.destination==site and rendering(true),"follow the campsite route"):return false
 var start=c.point
 for i in 3500:
  if c.guide.destination<0:break
  g._process(.065)
 for i in 12:g._process(.05)
 await frame()
 var goal=c.guide.goal(c.stage.district,site)
 if not check(c.guide.destination<0 and c.point!=start and c.point.distance_to(goal)<.28,"reach island "+str(site)):return false
 if not check(rendering(true) and g.hitboxes.size()<=2 and c.primary(g) not in ["camp","stars"],"quiet street after camp"):return false
 return await atlas()

func nightfall():
 var before=g.s.duplicate(true)
 if not winter:
  g.activate(S+"start:"+str(first))
  if not check(f.mode=="atlas" and g.s==before,"daylight cannot start tracing"):return false
  if not await press(S+"wait","daylight"):return false
  if not check(g.s.time==1170 and g.s.day==before.day,"wait until 19:30"):return false
  # The first frame at dusk delivers the ordinary evening invitations.
  await frame()
 var dark=g.s.duplicate(true)
 var other=0 if winter else 3
 for op in ["wait","start:"+str(other),"start:-1","start:6","card:"+str(first),"star:0"]:
  g.activate(S+op)
 return check(f.mode=="atlas" and g.s==dark,"night cannot be skipped or used to see the other island")

func practice():
 var before=g.s.duplicate(true)
 var start=S+"start:"+str(first)
 if not await press(start,"atlas"):return false
 if not check(f.mode=="trace" and f.points.size()>=3 and f.progress==0,"fresh night sky"):return false
 if not await press(S+"listen","trace") or not await taps([S+"translate",S+"star:1"]):return false
 if not check(f.progress==0 and g.s==before,"wrong first star costs nothing"):return false
 if not await press(S+"star:0","retry") or not await press(S+"star:2"):return false
 if not check(f.progress==1 and g.s==before,"wrong next star keeps the line"):return false
 if not await taps([S+"star:1",S+"undo"]):return false
 if not check(f.progress==1 and g.s==before,"undo one segment"):return false
 if not await prepare():return false
 var a=hit(S+"star:1").get_center()
 var b=hit(S+"star:2").get_center()
 if not check(g.get_hit(a)==S+"star:1" and g.get_hit(b)==S+"star:2","adjacent stars reachable"):return false
 touch_at(a,true)
 var cancel=InputEventScreenTouch.new()
 cancel.index=3
 cancel.position=a
 cancel.canceled=true
 g._input(cancel)
 if not check(f.progress==1 and f.finger<0 and g.tap_id<0 and g.s==before,"cancelled touch leaves the line intact"):return false
 touch_at(a,true)
 for k in range(1,9):
  var drag=InputEventScreenDrag.new()
  drag.index=3
  drag.position=a.lerp(b,k/8.)
  drag.relative=(b-a)/8.
  g._input(drag)
 if not check(f.dragging and f.progress==3,"one stroke enters two adjacent stars"):return false
 touch_at(b,false)
 if not check(f.progress==3 and not f.dragging and f.finger<0 and g.tap_id<0 and g.s==before,"release does not count twice"):return false
 if not await press(S+"undo") or not check(f.progress==2,"undo just the last star of a stroke"):return false
 if not await press(S+"hint") or not await press("back","hint"):return false
 return check(f.mode=="atlas" and g.s==before,"leave a partial drawing without spending time")

func trace(id,replay=false):
 var before=g.s.duplicate(true)
 if not await press(S+"start:"+str(id)):return false
 if not check(f.mode=="trace" and f.progress==0,"start from zero "+str(id)):return false
 var count=f.points.size()
 for i in count:
  if not check(f.mode=="trace" and f.progress==i and g.s==before,"no settlement before point "+str(i)):return false
  var label="line" if i==count-1 and id==first and not replay else ""
  if not await press(S+"star:"+str(i),label):return false
 if not check(f.mode=="story" and g.sim.saved and g.sim.valid(g.s),"saved star story "+str(id)):return false
 if replay:
  if not check(g.s==before,"replay free of time and rewards"):return false
 else:
  if not check(g.s.time==before.time+10 and g.s.cash==before.cash and Camp.today(g.s)==Camp.today(before),"ten minutes per new constellation"):return false
  var entries=g.s.extensions.get("stars",{}).get("entries",[])
  if not check(entries.size()==id-first+1 and entries.back()=={"who":who,"day":g.s.day,"id":id},"record the right companion and pattern"):return false
  var learned=Camp.Learning.count_all(g.s)-Camp.Learning.count_all(before)
  if not check(learned==(2 if id==first else 1),"one line for the shape and one per friend"):return false
 var paid=g.s.duplicate(true)
 g.activate(S+"star:"+str(count-1))
 if not await taps([S+"listen",S+"translate",S+"shape"]):return false
 var label=["story","second","third"][id-first] if not replay else ""
 if not await press(S+"atlas",label):return false
 return check(f.mode=="atlas" and g.s==paid,"no duplicate discovery")

func shore():
 if not await press("back"):return false
 if not check(g.page==g.venues.camp.PAGE and g.venues.camp.mode=="album","atlas returns to the camp album"):return false
 if not await press("back"):return false
 await frame()
 return check(g.page==c.PAGE and c.mode=="walk" and rendering(true),"back to the coast and reflections")

func restart():
 var clock=g.s.time
 var photo=Camp.today(g.s)
 # JSON decodes nested numbers as floats.
 var stars=JSON.parse_string(JSON.stringify(g.s.extensions.get("stars",{})))
 if not check(not stars.is_empty() and g.sim.valid(g.s),"valid stories before reload"):return false
 f=null
 c=null
 await unload()
 if visual:RenderingServer.force_draw(false)
 await begin()
 return check(g.sim.source=="primary" and g.s.time==clock and Camp.today(g.s)==photo and g.s.extensions.get("stars",{})==stars,"restore atlas and camping companion")

func recall():
 if not await atlas():return false
 var before=g.s.duplicate(true)
 for id in range(first,first+3):
  if not await press(S+"card:"+str(id),"collection" if id==first else ""):return false
  if not check(f.mode=="story","remember constellation "+str(id)) or not await press(S+"atlas"):return false
 if not await press(S+"friends") or not check(f.mode=="friends","friends' story collection"):return false
 for op in ["friend:16","friend:"+str(1 if winter else 20)]:g.activate(S+op)
 if not check(f.mode=="friends" and g.s==before,"only the camping companion is unlocked"):return false
 if not await press(S+"friend:"+str(who),"friends"):return false
 if not check(f.mode=="story","recall the companion's story") or not await taps([S+"translate",S+"listen"]):return false
 if not await press(S+"atlas","recall"):return false
 if not check(f.mode=="atlas" and g.s==before,"revisit from town without any charge"):return false
 return await shore()

func panorama():
 if not check(g.sim.sleep_at(3),"day after the first camp"):return false
 # The other test run exercises this shore's walk and finger paths. Complete
 # the second page via the book, then test the reward after another sleep.
 var other=18 if site==17 else 17
 g.s.time=1080.
 if not check(Camp.plan(g.sim,2,other)=="","new camper on the other island"):return false
 for n in 4:
  if not check(Camp.advance(g.sim,n)=="","second camp step"):return false
 if not check(Camp.finish(g.sim,1)=="","second camp completed"):return false
 for n in 3:
  if not check(f.Book.finish(g.sim,(other-17)*3+n)=="","complete other page"):return false
 if not check(g.sim.sleep_at(3) and f.Book.count(g.s)==6,"all six keep their dates"):return false
 await frame()
 if not await taps([H+"menu",H+"camp",C+"album",C+"stars"]):return false
 if not check(f.trip.is_empty() and f.total==6 and f.people.size()==2,"six shapes between trips"):return false
 var before=g.s.duplicate(true)
 var pos=c.point
 if not await press(S+"shower","complete"):return false
 if not check(f.mode=="shower" and f.panorama==17,"unlock panorama"):return false
 if not await press(S+"wish","shower") or not await press(S+"switch"):return false
 if not check(f.panorama==18 and f.mode=="shower","change background only"):return false
 if not await press("back","beacon") or not await taps([S+"friends",S+"friend:2","back"]):return false
 if not check(f.mode=="friends" and f.record.who==2,"return to second friend's page"):return false
 if not await taps(["back","back","back","back"]):return false
 await frame()
 return check(g.s==before and g.sim.valid(g.s) and c.point==pos and rendering(true) and g.page==c.PAGE,"free replay without travel or charges")

func explore():
 if not camp_today() or not await walk_to_camp() or not await nightfall() or not await practice():return false
 var clock=g.s.time
 for id in range(first,first+3):
  if not await trace(id):return false
 if not await trace(first,true) or not check(g.s.time==clock+30,"exactly three discoveries"):return false
 if not await shore() or not await restart():return false
 if not await recall():return false
 return await panorama()

func run():
 var flags=OS.get_cmdline_user_args()
 if "--smoke" not in flags or "--coast" not in flags:
  quit(2)
  return
 for path in files():
  if FileAccess.file_exists(path):
   quit(2)
   return
 if DisplayServer.get_name()=="headless":root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_KEEP
 visual="--visual" in flags
 winter="--winter" in flags
 if winter:shots="res://output/stars_winter/"
 if visual:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(shots))
 await begin()
 check(await explore(),"stargazing and story album")
 f=null
 c=null
 await unload()
 clean()
 slots=null
 Life=null
 for i in 3:
  await process_frame
  if visual:RenderingServer.force_draw(false)
 print("Coast stars: ",checks," checks, failures=",failures)
 quit(mini(failures,1))
