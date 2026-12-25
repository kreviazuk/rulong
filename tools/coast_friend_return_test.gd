extends "res://tools/coast_friend_plans_test.gd"

const MSG="screen/messages/"
const DEST="res://output/friend_return/"

func shot(label):
 if not visual:return
 await frame()
 await frame()
 var img=root.get_texture().get_image()
 check(img!=null and img.save_png(DEST+label+".png")==OK,"capture "+label)

func previous(id,kind):
 if not check(Book.plan(g.sim,id,kind,g.s.day),"initial plan"):return false
 var r=Book.finish(g.sim,id,kind,Book.PLACES[kind],true)
 if not check(not r.is_empty(),"first outing"):return false
 next_day()
 check(Book.offer(g.s).is_empty(),"leave a day for the first conversation")
 next_day()
 return check(Book.offer(g.s).get("who")==id,"return invitation on day + 2")

func friday():
 next_day()
 next_day()
 if not await previous(20,1):return false
 await frame()
 var social=g.venues.screens.calendar.run.get_object()
 var n=social.unread(g)
 var inbox=g.s.extensions.social.inbox.duplicate(true)
 check(not Book.offer(g.s).seen and g.s.day==5,"unread Friday letter")
 if not (await tap(H+"menu")):return false
 await shot("menu")
 if not (await tap(H+"friends")):return false
 check(f.mode=="letter" and f.kind==2 and f.who==20 and "sunflowers" in f.speech(g)[0],"Lily remembers the flowers")
 check(Book.offer(g.s).seen and social.unread(g)==n-1 and g.s.extensions.social.inbox==inbox,"one read receipt without a second thread")
 await shot("letter")
 if not (await actions([C+"cn",C+"listen",C+"cn",C+"reply:0",C+"reply:1"])):return false
 await shot("tomorrow")
 check(Book.pending(g.s).is_empty() and Book.offer(g.s).seen,"listen to both previews without booking")
 if not (await actions([C+"list",C+"letter","back"])):return false
 g.activate("phone")
 if not (await actions(["page_phone:1","app/messages"])):return false
 await shot("inbox")
 if not (await actions([MSG+"outing",C+"reply:1",C+"send"])):return false
 var before=g.s.duplicate(true)
 g.activate(C+"send")
 check(f.mode=="booked" and Book.pending(g.s).day==6 and Book.window(g.s).start==840,"use Saturday hours")
 check(before==g.s and g.s.extensions.social.inbox==inbox,"idempotent send")
 if not (await actions(["back",MSG+"calendar"])):return false
 check(not social._agenda(g).any(func(item):return item.kind=="outing"),"no visit on Friday")
 if not (await tap(CAL+"day:1")):return false
 check(social._agenda(g).filter(func(item):return item.kind=="outing").size()==1,"one calendar entry on Saturday")
 await shot("calendar")
 if not (await actions([CAL+"outing",C+"later"])):return false
 check(g.page=="screen/calendar","return to calendar")
 next_day()
 await unload()
 await setup()
 return check(g.sim.source=="primary" and Book.window(g.s).start==840 and Book.pending(g.s).who==20,"reload on Saturday")

func meet(id):
 if not (await actions([C+"wait"])):return false
 var w=Book.window(g.s)
 check(g.s.time==w.start and Book.blocked(g.s)=="","wait until the chosen start")
 var cash=g.s.cash
 var bond=g.sim.greet(id)
 if not (await tap(C+"go")):return false
 if visual and g.room<0:await frame()
 for i in 2400:
  if g.room>=0 or g.auto_id<0:break
  g._process(.066)
 if not check(f.mode=="game" and f.who==id and g.room==Book.PLACES[f.kind],"automatic walk to venue"):return false
 var goal=f.scene.goal
 if not (await actions([C+"task:pick:0:"+str(goal[0]),C+"task:pick:1:"+str(goal[1])])):return false
 if id==20:
  check(f.game.painted and goal==[1,2],"recognize yellow flowers and a gold frame")
  await shot("exhibit")
 if not (await tap(C+"task:submit")):return false
 if not check(f.mode=="result" and f.speech(g)==Book.Returns.reply(id,Book.record(g.s,id).previous,Book.record(g.s,id).index),"dedicated reply"):return false
 check(g.s.time==w.start+45 and cash-g.s.cash==Book.COST[f.kind] and g.sim.greet(id)==bond+3,"one fee, duration and bond gain")
 var after=g.s.duplicate(true)
 g.activate(C+"task:submit")
 g.activate(C+"send")
 return check(after==g.s and Book.pending(g.s).is_empty() and Book.offer(g.s).is_empty(),"no second reward or lingering letter")

func saturday():
 if not (await actions([H+"menu",H+"friends"])):return false
 await shot("wait")
 if not await meet(20):return false
 check(g.room==13 and "yellow and gold" in f.speech(g)[0],"museum palette")
 await shot("answer")
 if not (await tap(C+"card")):return false
 await shot("painting")
 if not (await actions([C+"listen",C+"return",C+"done"])):return false
 next_day()
 await unload()
 await setup()
 if not check(g.sim.source=="primary" and g.venues.people.neighbors.yesterday_plan(g,20),"shared story restored"):return false
 if not (await actions([H+"menu",H+"friends",C+"album",C+"who:20",C+"card"])):return false
 check("yellow and gold" in f.speech(g)[0] and f.scene.get("palette")==1,"matching painting after restart")
 if not (await actions([C+"album","back"])):return false
 next_day()
 return check(Book.offer(g.s).is_empty(),"a return does not trigger another letter")

func another_letter():
 if not await previous(15,0):return false
 var points=g.sim.greet(15)
 if not (await actions([H+"menu",H+"friends",C+"reply:2",C+"send"])):return false
 check(f.mode=="declined" and g.sim.greet(15)==points and Book.offer(g.s).is_empty(),"decline without penalty")
 await shot("declined")
 if not (await tap(C+"done")):return false
 if not await previous(3,2):return false
 if not (await actions([H+"menu",H+"friends",C+"reply:0",C+"send"])):return false
 var clock=g.s.time
 g.activate(C+"wait")
 check(clock==g.s.time,"a double tap on send cannot skip the day")
 for i in 5:g._process(.066)
 if not await meet(3):return false
 if not (await tap(C+"card")):return false
 await shot("pair")
 return await actions([C+"return",C+"done"])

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
 if visual:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(DEST))
 await setup()
 if check(await friday(),"reply and reschedule") and check(await saturday(),"museum visit"):
  check(await another_letter(),"decline and accept other invitations")
 f.stage.release()
 g.venues.people.neighbors.stage.release()
 await unload()
 if visual:RenderingServer.force_draw(false)
 clean()
 print("Coast friend returns: ",checks," checks, failures=",failures)
 quit(0 if failures==0 else 1)
