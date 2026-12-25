extends "res://tools/first_day_test.gd"

const Book=preload("res://scripts/features/friend_book.gd")
const C="screen/friend_plans/"
const N="screen/neighbors/"
const CAL="screen/calendar/"
const SHOTS="res://output/friend_plans/"
var f

func photo(label):
 if not visual:return
 await frame()
 await frame()
 var img=root.get_texture().get_image()
 check(img!=null and img.save_png(SHOTS+label+".png")==OK,"capture "+label)

func setup():
 launch()
 f=g.venues.friend_plans
 g.s.pace=false
 await frame()

func next_day():
 check(g.sim.sleep_at(3),"stay overnight")
 g.venues.emit_event(g,"day_started",{"day":g.s.day})

func actions(ids):
 for id in ids:
  if not (await tap(id)):return false
 return true

func plan():
 if not (await tap(H+"menu")):return false
 await photo("menu")
 if not (await tap(H+"friends")):return false
 await photo("friends")
 await frame()
 check(g.hitboxes.filter(func(b):return b[1].begins_with(C+"who:")).size()==19,"all 19 friends")
 g.activate(C+"who:16")
 check(f.mode=="list" and Book.read(g.s).is_empty(),"no family member or preview write")
 if not (await actions([C+"who:1",C+"kind:2",C+"tomorrow",C+"send",C+"move"])):return false
 check(Book.pending(g.s)=={"who":1,"kind":2,"day":1},"change activity then move to today")
 if not (await actions([C+"cancel",C+"who:20"])):return false
 await photo("invite")
 if not (await actions([C+"listen",C+"invite",C+"tomorrow",C+"send"])):return false
 check(f.kind==1 and f.day==2 and f.who==20 and Book.pending(g.s).day==2,"invite Lily")
 g.activate(C+"go")
 check(g.room<0 and f.mode=="booked" and g.s.cash==500 and g.s.time==480,"no early travel or charges")
 if not (await tap(C+"later")):return false
 next_day()
 await unload()
 await setup()
 if not check(g.sim.source=="primary" and Book.pending(g.s)=={"who":20,"kind":1,"day":2},"booking survives reload"):return false
 if not (await actions([H+"menu",H+"casual",L+"friends"])):return false
 await photo("booked")
 return check(f.mode=="booked" and f.who==20,"resumed from contacts")

func outing(id,kind,miss=false):
 var target=Book.PLACES[kind]
 if not (await tap(C+"go")):return false
 # Let the renderer initialize the coastal viewport before fast-forwarding.
 if visual and g.room<0:await frame()
 for n in 2400:
  if g.room>=0 or g.auto_id<0:break
  g._process(.066)
 if not check(g.room==target and f.mode=="game" and f.who==id and g.page==f.PAGE,"follow route and start at "+str(target)):return false
 var before=g.s.cash
 var time=g.s.time
 var level=g.sim.greet(id)
 var known=Life.LearningBook.count_all(g.s)
 var goal=f.scene.goal
 var a=C+"task:pick:0:"
 var b=C+"task:pick:1:"
 var submit=C+"task:submit"
 if miss:
  if not (await actions([a+str((goal[0]+1)%3),b+str(goal[1]),submit])):return false
  check(not f.game.clean and f.game.warning!="" and g.s.cash==before and g.s.time==time,"feedback without settlement")
  await photo("retry")
 if not (await actions([a+"1","back","back"])):return false
 if not check(g.page=="site" and g.s.cash==before and not Book.pending(g.s).is_empty(),"put activity on hold"):return false
 if not (await actions(["site_more","ext/"+g.Life.KEY[target]+"/outing",C+"go"])):return false
 if not (await actions([C+"cn",C+"listen",C+"cn",a+str(goal[0]),b+str(goal[1])])):return false
 var name=["diner","flowers","museum"][kind]
 await photo(name)
 if not (await tap(submit)):return false
 if not check(f.mode=="result" and f.result.favorite and f.result.clean!=miss,"correct pair"):return false
 var after=g.s.duplicate(true)
 g.activate(submit)
 check(g.s==after and g.s.time==time+45 and g.s.cash==before-Book.COST[kind] and g.sim.greet(id)==level+4,"one settlement")
 check(Book.pending(g.s).is_empty() and int(Book.record(g.s,id).kind)==kind,"completed outing")
 check(Life.LearningBook.count_all(g.s)==known+int(not miss),"learn only on first try")
 await photo(name+"_result")
 if not (await actions([C+"ask",C+"again"])):return false
 g.activate(C+"today")
 check(f.day==g.s.day+1,"second outing only tomorrow")
 return await tap("back")

func profile():
 if not (await actions(["phone","page_phone:1","friends","friend:20"])):return false
 var n=g.venues.people.neighbors
 check(n.prompt(g)==Book.Lines.memory(20,1),"Lily remembers the flowers")
 await photo("profile")
 if not (await actions([N+"plans","back"])):return false
 check(g.page==n.PAGE and n.who==20 and is_instance_valid(n.stage.viewport),"return to profile")
 # Profile ignores repeat presses on the same point for 260 ms.
 for i in 5:g._process(.066)
 if not (await actions(["back","friend:15",N+"plans",C+"send","back"])):return false
 for i in 5:g._process(.066)
 if not (await actions(["back","back"])):return false
 if not check(g.page=="phone","phone from directory"):return false
 if not (await actions(["page_phone:1","app/calendar"])):return false
 await photo("calendar")
 return await tap(CAL+"outing")

func story():
 if not await plan():return false
 if not await outing(20,1):return false
 next_day()
 if not await profile():return false
 if not await outing(15,0,true):return false
 next_day()
 check(f.Social.opener(g,14)==Book.Lines.memory(15,0),"tomorrow's first conversation recalls meal")
 if not (await actions(["leave",H+"menu",H+"friends",C+"list",C+"who:3",C+"send"])):return false
 if not await outing(3,2):return false
 await unload()
 await setup()
 if not check(g.sim.source=="primary" and g.sim.valid(g.s) and Book.read(g.s).records.size()==3,"multi-day reload"):return false
 if not (await actions([H+"menu",H+"friends",C+"album"])):return false
 var snapshot=g.s.duplicate(true)
 await photo("album")
 for id in [3,15,20]:
  if not (await actions([C+"who:"+str(id),C+"listen",C+"ask"])):return false
  var i=int(Book.record(g.s,id).kind)
  check(f.mode=="memory" and f.scene==Book.Games.get_case(i,(id-1)%3),"show last pair "+str(id))
  if id==20:await photo("memory")
  if not (await tap(C+"album")):return false
 check(snapshot==g.s,"album is read-only")
 if not (await tap("back")):return false
 next_day()
 check(Book.plan(g.sim,4,2,g.s.day) and Book.finish(g.sim,4,2,13,true).clean,"another memory for pagination")
 if not (await actions([H+"menu",H+"friends",C+"album",C+"next",C+"who:20",C+"album",C+"prev",C+"who:4"])):return false
 check(f.mode=="memory" and f.who==4,"newest memory first")
 return await tap("back")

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
 if visual:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(SHOTS))
 await setup()
 check(await story(),"outings across four days")
 f.stage.release()
 g.venues.people.neighbors.stage.release()
 await unload()
 if visual:RenderingServer.force_draw(false)
 clean()
 print("Coast friend plans: ",checks," checks, failures=",failures)
 quit(0 if failures==0 else 1)
