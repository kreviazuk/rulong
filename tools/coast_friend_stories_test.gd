extends "res://tools/coast_friend_plans_test.gd"

const Story=preload("res://scripts/features/friend_story_book.gd")
const S="screen/friend_stories/"
const MSG="screen/messages/"
const DEST="res://output/friend_stories/"

func shot(label):
 if not visual:return
 await frame()
 await frame()
 var img=root.get_texture().get_image()
 check(img!=null and img.save_png(DEST+label+".png")==OK,"capture "+label)

func visit_friend(id,kind=2):
 if not check(Book.plan(g.sim,id,kind,g.s.day),"plan outing"):return false
 if not check(not Book.finish(g.sim,id,kind,Book.PLACES[kind],true).is_empty(),"complete outing"):return false
 next_day()
 return true

func letter():
 if not (await actions([H+"menu",H+"friend_stories"])):return false
 await frame()
 var cards=g.hitboxes.filter(func(b):return b[1].begins_with(S+"who:"))
 check(cards.size()==19,"all friends listed")
 for card in cards:
  check(Rect2(Vector2.ZERO,g.view).encloses(card[0]) and g.get_hit(card[0].get_center())==card[1],"reachable portrait "+card[1])
 await shot("friends")
 g.activate(S+"who:16")
 check(g.page=="screen/friend_stories" and not g.s.extensions.has(Story.KEY),"no family story")
 if not (await actions([S+"who:20","back"])):return false
 if not check(f.who==20 and not g.s.extensions.has(Story.KEY),"invite from locked story without writing"):return false
 if not visit_friend(20,1) or not visit_friend(20):return false
 await frame()
 var social=g.venues.screens.calendar.run.get_object()
 var stories=g.venues.friend_stories
 var unread=social.unread(g)
 var inbox=g.s.extensions.social.inbox.duplicate(true)
 if not check(stories.has_mail(g) and Story.unread(g.s,20) and not g.s.extensions.has(Story.KEY),"first story at day 3"):return false
 if not (await tap(H+"menu")):return false
 await shot("menu")
 if not (await tap(H+"friend_stories")):return false
 await shot("index")
 if not (await tap(S+"who:20")):return false
 check(stories.who==20 and social.unread(g)==unread-1 and not stories.has_mail(g),"one read receipt")
 var saved=g.s.duplicate(true)
 if not (await actions([S+"ask",S+"cn",S+"preview:0",S+"cn",S+"preview:1"])):return false
 check(g.s==saved and stories.preview==1,"preview both responses without commitment")
 await shot("talk")
 var before=g.sim.greet(20)
 var known=Life.LearningBook.count_all(g.s)
 if not (await tap(S+"send")):return false
 var reply=g.s.duplicate(true)
 g.activate(S+"preview:0")
 g.activate(S+"send")
 g.activate(S+"go")
 g.activate(S+"keep")
 check(Story.phase(g.s,20)=="waiting" and Story.record(g.s,20).choice==1 and g.s==reply,"one reply and no early reveal")
 check(g.sim.greet(20)==before+2 and g.s.time==saved.time and Life.LearningBook.count_all(g.s)==known+1,"friendship and learning")
 check(g.s.extensions.social.inbox==inbox and stories.messages(g).is_empty(),"no duplicate inbox")
 if not (await actions([S+"say",S+"reply"])):return false
 await shot("waiting")
 if not (await tap(S+"done")):return false
 if not visit_friend(20,0):return false
 check(Story.phase(g.s,20)=="waiting" and not stories.has_mail(g),"new outing does not overwrite story")
 next_day()
 await unload()
 await setup()
 return check(g.sim.source=="primary" and Story.unread(g.s,20) and Story.record(g.s,20).choice==1,"reload in two days")

func museum():
 var stories=g.venues.friend_stories
 var social=g.venues.screens.calendar.run.get_object()
 var n=social.unread(g)
 g.activate("phone")
 if not (await actions(["page_phone:1","app/messages"])):return false
 await shot("inbox")
 if not (await tap(MSG+"story:20")):return false
 check(not Story.unread(g.s,20) and social.unread(g)==n-1 and Book.offer(g.s).who==20 and not Book.offer(g.s).seen,"separate invitation and follow-up")
 if not (await actions(["back",MSG+"story:20"])):return false
 check(social.unread(g)==n-1,"read story is still on the first page without a second receipt")
 if not (await actions([S+"after",S+"history",S+"reply",S+"history"])):return false
 await shot("outcome")
 g.activate(S+"keep")
 if not check(Story.phase(g.s,20)=="update","no gift remotely"):return false
 if not (await tap(S+"go")):return false
 if visual and g.room<0:await frame()
 for i in 2400:
  if g.room>=0 or g.auto_id<0:break
  g._process(.066)
 if not check(g.room==13 and g.page==stories.PAGE and stories.who==20,"walk into the museum"):return false
 check(Story.record(g.s,20).kept==0,"arrival is not collection")
 var clock=g.s.time
 var before=g.sim.greet(20)
 var cash=g.s.cash
 if not (await tap(S+"keep")):return false
 var saved=g.s.duplicate(true)
 g.activate(S+"keep")
 check(g.s==saved and Story.phase(g.s,20)=="kept" and g.s.time==clock+10 and before+2==g.sim.greet(20) and cash==g.s.cash,"keep poster once")
 if not (await tap(S+"token")):return false
 await shot("poster")
 if not (await actions([S+"history",S+"ask",S+"history",S+"done"])):return false
 check(g.page=="site" and not stories.here(g,13),"return to museum without lingering offer")
 next_day()
 await unload()
 await setup()
 if not check(g.sim.source=="primary" and Story.phase(g.s,20)=="kept","permanent story after restart"):return false
 if not (await actions([H+"menu",H+"friends",C+"album",C+"stories",S+"who:20",S+"token","back"])):return false
 if not check(g.page==f.PAGE and f.mode=="album","return to outing album"):return false
 return await tap("back")

func more_friends():
 var stories=g.venues.friend_stories
 for id in [1,2,11]:
  if not visit_friend(id) or not visit_friend(id):return false
  var owner=g.venues.people.neighbors
  owner.profile(g,id)
  if not (await actions([N+"story",S+"preview:0",S+"send","back"])):return false
  if not check(owner.mode=="profile" and g.page==owner.PAGE and Story.record(g.s,id).choice==0,"support from profile"):return false
  if not (await tap("back")):return false
 next_day()
 next_day()
 g.enter(10)
 var cmd="ext/florist/friend_story"
 var entries=g.choices_for(10)
 var index=entries.find_custom(func(item):return item[1]==cmd)
 if not check(index>0,"secondary action for in-person follow-up"):return false
 if not (await tap("site_more")):return false
 if g.site_pages(entries)>1:
  for n in int(index/4):
   if not (await tap("page_site:1")):return false
 if not (await tap(cmd)):return false
 check(stories.guests.size()==3 and Story.unread(g.s,1) and Story.unread(g.s,11),"wait for a choice before reading")
 await shot("shared")
 if not (await actions([S+"who:2",S+"keep"])):return false
 check(stories.who==2 and Story.phase(g.s,2)=="kept" and Story.unread(g.s,1),"one friend's gift at a shared venue")
 await shot("mint")
 if not (await tap(S+"list")):return false
 await shot("collection")
 if not (await tap(S+"who:11")):return false
 g.s.time=1380
 if not (await tap(S+"keep")):return false
 check(Story.phase(g.s,11)=="update","too late to collect")
 if not (await tap("back")):return false
 return check(g.sim.valid(g.s),"final story save")

# Render all branches without creating a save containing conflicting choices.
func samples():
 g.ui.draw_rect(Rect2(Vector2.ZERO,g.view),Color("ffefd5"))
 var n=0
 for id in Story.Lines.STORIES:
  for path in 2:
   var cell=g.view/Vector2(10,4)
   var p=cell*Vector2(n%10+.5,n/10+.42)
   g.venues.friend_stories.UI.Art.draw(g,id,path,p.x,p.y,1.04)
   g.txt(Story.Lines.get_story(id).paths[path].token[1],p.x,p.y+55,15,g.INK,1,cell.x-5)
   n+=1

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
 if check(await letter(),"Lily's first letter") and check(await museum(),"exhibit and poster"):
  check(await more_friends(),"shared venue and second path")
 if visual:
  g.ui.draw.connect(samples)
  await shot("art")
  g.ui.draw.disconnect(samples)
 g.venues.friend_stories.stage.release()
 f.stage.release()
 g.venues.people.neighbors.stage.release()
 await unload()
 if visual:RenderingServer.force_draw(false)
 clean()
 print("Coast friend stories: ",checks," checks, failures=",failures)
 quit(0 if failures==0 else 1)
