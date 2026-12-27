extends "res://tools/visit_test.gd"

# -s tools/coast_camp_test.gd -- --smoke --coast [--visual] [--winter]
const Book=preload("res://scripts/features/camp_book.gd")
const C="screen/camp/"
var shots="res://output/camp/"
var f
var c
var winter=false
var site=17
var who=1
var answer=0

func photo(label):
 if not visual:return
 for i in 2:await frame()
 var im=root.get_texture().get_image()
 check(im!=null and im.save_png(shots+label+".png")==OK,"photo "+label)

func rendering(enabled):
 for view in [c.stage.viewport,c.stage.reflection]:
  if is_instance_valid(view) and view.render_target_update_mode!=(SubViewport.UPDATE_ALWAYS if enabled else SubViewport.UPDATE_DISABLED):return false
 return true

func buttons():
 await frame()
 if not check(rendering(false),"street and reflection paused"):return false
 for b in g.hitboxes:
  var box=b[0]
  if not check(box.size.x>=44 and box.size.y>=44 and Rect2(Vector2.ZERO,g.view).encloses(box),"touch target "+b[1]):return false
  for other in g.hitboxes:
   if b!=other and box.intersects(other[0]):return check(false,"overlap "+b[1]+" / "+other[1])
 return true

func actions(ids):
 for id in ids:
  if not await tap(id):return false
 return true

func start_walk():
 launch()
 g.s.pace=false
 c=g.venues.coast
 f=g.venues.camp
 await frame()

func restart():
 var anchor=c.point
 var pending=Book.pending(g.s)
 var cards=Book.album(g.s)
 if not check(g.sim.valid(g.s),"valid before reload"):return false
 f.stage.release()
 f=null
 c=null
 await unload()
 if visual:RenderingServer.force_draw(false)
 await start_walk()
 if not check(c.point.is_equal_approx(anchor),"restart on the same island"):return false
 return check(g.sim.source=="primary" and Book.pending(g.s)==pending and Book.album(g.s)==cards,"restore plan and album")

func invitation():
 if winter:
  g.s.day=22
  who=20
  answer=1
  site=18
  var dawn=g.venues.dawn
  if not check(dawn.Book.start(g.sim) and dawn.Book.beach(g.sim) and dawn.Book.guess(g.sim,18),"Rowan at the same island"):return false
  dawn.refresh(g,c)
 else:g.s.time=1170.
 c.sync_light(g)
 var old=g.s.duplicate(true)
 g.activate(C+"invite")
 g.activate(H+"camp")
 if not check(g.page==c.PAGE and g.s==old,"no remote shortcut"):return false
 if not await tap(H+"menu"):return false
 await photo("menu")
 if not await tap(H+"camp") or not await buttons():return false
 await photo("friends")
 if not check(g.hitboxes.size()==21 and f.mode=="friends","19 companions plus album and close"):return false
 g.activate(C+"who:16")
 if not check(f.mode=="friends","Ruby does not replace a friend"):return false
 if not await actions([C+"album","back",C+"who:2",C+"invite",C+"cancel","back",C+"cancel",C+"confirm"]):return false
 if not check(Book.pending(g.s).is_empty() and f.mode=="friends" and g.s.time==old.time,"cancel confirmed without cost"):return false
 if not await actions([C+"who:"+str(who),C+"site:18",C+"site:"+str(site),C+"translate",C+"listen"]):return false
 if not check(f.site==site and f.translated and f.mode=="invite" and Book.pending(g.s).is_empty(),"preview only"):return false
 if not await buttons():return false
 await photo("invite")
 if not await tap(C+"invite"):return false
 g.activate(C+"invite")
 g.activate(C+"gear:0")
 if not check(f.mode=="booked" and f.stage.viewport==null and Book.pending(g.s)=={"who":who,"site":site,"step":0,"day":g.s.day},"one invitation, no remote setup"):return false
 if not await buttons():return false
 await photo("booked")
 if not await actions([C+"album","back",C+"go"]):return false
 if not check(c.guide.destination==site and g.page==c.PAGE,"guide to real island"):return false
 g.activate(H+"camp")
 if not check(g.page==c.PAGE and c.primary(g)=="stop","cannot pitch while walking"):return false
 return await actions([H+"stop",H+"menu",H+"camp",C+"go"])

func arrive_at_camp(resuming=false):
 var start=c.point
 for i in 3500:
  if c.guide.destination<0:break
  g._process(.065)
 for i in 12:g._process(.05)
 await frame()
 var goal=c.guide.goal(c.stage.district,site)
 if not check(c.guide.destination<0 and c.point.distance_to(goal)<.28,"reached island "+str(site)+" at "+str(c.point)):return false
 if not check(start.distance_to(goal)<.28 if resuming else c.point!=start,"resume here or walk the first route"):return false
 if not check(rendering(true) and c.primary(g)=="camp" and g.hitboxes.size()==2,"single nearby action"):return false
 if winter:
  var saved_pos=c.point
  var rowan=g.venues.dawn.point
  c.point=rowan.move_toward(goal,1.22)
  check(c.primary(g)=="dawn" and f.near(g,c),"nearby Rowan still takes priority")
  c.point=saved_pos
 await photo("arrival")
 return await tap(H+"camp")

func pitch():
 if not await arrive_at_camp():return false
 if not check(f.mode=="camp" and f.step==0 and f.stage.light==(0 if winter else 2) and is_instance_valid(f.stage.viewport),"real camp opens"):return false
 if not await buttons():return false
 var s=g.s.duplicate(true)
 if not await actions([C+"listen",C+"gear:1"]):return false
 if not check(g.s==s and f.miss=="gear","wrong tool is free"):return false
 if not await tap(C+"gear:0"):return false
 await photo("poles")
 g.activate(C+"gear:0")
 if not check(f.step==1 and Book.pending(g.s).step==1,"double tap cannot skip fabric"):return false
 if not await tap("back") or not check(f.stage.viewport==null and c.primary(g)=="camp","return to shore"):return false
 if not await actions([H+"camp",C+"gear:1","back"]):return false
 if not await restart() or not await actions([H+"menu",H+"guide"]):return false
 await photo("map")
 if not await tap(H+"route:"+str(site)):return false
 if not await arrive_at_camp(true) or not check(f.step==2 and Book.pending(g.s).step==2,"resume tent from map"):return false
 if not await tap(C+"translate"):return false
 await photo("tent")
 return await tap(C+"gear:2")

func cook():
 if not await buttons():return false
 var s=g.s.duplicate(true)
 g.activate(C+"reply:0")
 g.activate(C+"finish")
 if not await tap(C+"grill") or not check(f.miss=="early" and g.s==s,"too early"):return false
 for i in 35:g._process(.05)
 if not await tap(C+"take") or not check(f.miss=="late" and g.s==s,"too late"):return false
 if not await actions(["back",H+"camp"]):return false
 if not check(f.step==3 and f.heat()<.08 and f.miss=="","fresh chance to grill"):return false
 for i in 25:g._process(.05)
 if not check(f.ready(),"pointer in green"):return false
 await photo("grill")
 if not await tap(C+("take" if winter else "grill")):return false
 g.activate(C+"take")
 return check(f.step==4 and Book.pending(g.s).step==4 and g.s.time==s.time and g.sim.greet(who)==0,"food ready without settlement")

func talk():
 var before=g.s.duplicate(true)
 g.activate(C+"finish")
 if not await actions([C+"listen",C+"reply:"+str(1-answer),C+"reply:"+str(answer)]):return false
 if not check(g.s==before and f.choice==answer,"can change reply"):return false
 if not await buttons():return false
 await photo("story")
 if not await tap(C+"finish"):return false
 for i in 14:g._process(.05)
 var result=Book.today(g.s)
 if not check(f.mode=="done" and result.who==who and result.choice==answer and result.site==site,"selected ending"):return false
 if not check(g.s.time==before.time+90 and g.sim.greet(who)==2 and g.s.cash==before.cash,"pay once"):return false
 var paid=g.s.duplicate(true)
 g.activate(C+"finish")
 await photo("photo")
 if winter:
  if not await actions([C+"stars","back"]):return false
  if not check(f.mode=="album" and f.stage.viewport==null and rendering(false),"direct from photo to stars and album"):return false
 elif not await tap(C+"album"):return false
 if not await tap("back"):return false
 if not check(g.page==c.PAGE and c.primary(g)!="camp" and g.s==paid,"leave with photo"):return false
 if not await restart() or not await actions([H+"menu",H+"camp"]):return false
 if not check(f.mode=="album" and Book.today(g.s)==result,"daily limit and saved photo"):return false
 await photo("album")
 var index=(site-17)*4+Book.Climate.season(g.s.day)
 g.s.time=1240. if winter else 1330.
 if not await actions([C+"card:"+str(index),C+"replay",C+"listen"]) or not await buttons():return false
 check(f.stage.light==(0 if winter else 2) and f.card.minute==paid.time,"photo lighting is independent of clock")
 if not check(f.mode=="memory" and f.lines()[0]==Book.Lines.story(who).start,"replay original story"):return false
 if not await actions([C+"replay",C+"translate"]):return false
 var story=Book.Lines.story(who)
 if not check(f.lines()==[story.choices[answer],story.replies[answer]],"unchanged answer and reply"):return false
 await photo("memory")
 g.activate(C+"finish")
 if not await actions(["back","back"]):return false
 return check(g.page==c.PAGE and g.sim.greet(who)==2 and g.s.time==(1240. if winter else 1330.) and g.sim.valid(g.s),"no second settlement")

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
 if winter:shots="res://output/camp_winter/"
 if visual:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(shots))
 await start_walk()
 if check(await invitation(),"invite") and check(await pitch(),"pitch tent"):
  if check(await cook(),"grill dinner"):check(await talk(),"fireside and album")
 f.stage.release()
 f=null
 c=null
 await unload()
 clean()
 slots=null
 Life=null
 for i in 3:
  await process_frame
  if visual:RenderingServer.force_draw(false)
 print("Coast island camp: ",checks," checks, failures=",failures)
 quit(mini(failures,1))
