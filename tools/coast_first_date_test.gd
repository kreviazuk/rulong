extends "res://tools/coast_friend_plans_test.gd"

const DateBook=preload("res://scripts/features/first_date_book.gd")
const Story=preload("res://scripts/features/friend_story_book.gd")
const Q="screen/first_date/"
const S="screen/friend_stories/"
const DEST="res://output/first_date/"
const LILY=20
var date

func shot(label):
 if not visual:return
 await frame()
 await frame()
 var img=root.get_texture().get_image()
 check(img!=null and img.save_png(DEST+label+".png")==OK,"capture "+label)

func pause_taps():
 for i in 7:g._process(.06)

func start_game():
 await setup()
 date=g.venues.first_date

func restart():
 check(g.sim.valid(g.s),"valid before reload")
 date.release()
 g.venues.friend_stories.stage.release()
 g.venues.people.neighbors.stage.release()
 await unload()
 await start_game()
 check(g.sim.source=="primary","read primary slot")

func outing_with(id,kind):
 if not check(Book.plan(g.sim,id,kind,g.s.day),"make ordinary plan"):return false
 if not check(not Book.finish(g.sim,id,kind,Book.PLACES[kind],true).is_empty(),"ordinary outing"):return false
 next_day()
 return true

func unlock(id):
 if not outing_with(id,1) or not outing_with(id,2):return false
 if not check(Story.mark_read(g.sim,id) and not Story.respond(g.sim,id,1).is_empty(),"answer personal story"):return false
 next_day()
 next_day()
 g.enter(Story.Lines.get_story(id).place)
 g.venues.friend_stories.open(g,id)
 return await actions([S+"keep",S+"date"])

func warm_up():
 var before=g.s.duplicate(true)
 for id in [LILY,16,19,21]:date.open(g,id)
 check(g.page=="screen/coast" and before==g.s and date.candidates(g).is_empty(),"preview neither creates data nor skips story")
 if not await unlock(LILY):return false
 if not check(date.mode=="ready" and g.sim.greet(LILY)<15,"Lily is not ready yet"):return false
 var points=g.sim.greet(LILY)
 if not await actions([Q+"preview:0",Q+"send"]):return false
 check(date.mode=="friends" and date.slow and DateBook.active(g.s).is_empty() and g.sim.greet(LILY)==points,"a kind no without a penalty")
 await shot("slow")
 if not await actions(["back",S+"done"]):return false
 check(g.page=="site","return through the same story")
 g.leave_room()
 g.display("")
 next_day()
 if not outing_with(LILY,1):return false
 check(g.sim.greet(LILY)>=15 and Story.phase(g.s,LILY)=="kept","reach threshold naturally")
 if not await tap(H+"menu"):return false
 await shot("menu")
 if not await tap(H+"first_date"):return false
 before=g.s.duplicate(true)
 if not await actions([Q+"cn",Q+"preview:1",Q+"cn",Q+"preview:0",Q+"listen"]):return false
 check(g.s==before and date.mode=="ready","hint previews are read-only")
 await shot("ask")
 if not await tap(Q+"send"):return false
 g.activate(Q+"book")
 check(date.mode=="accepted" and g.s.extensions.life_path.partner=="single" and DateBook.active(g.s).day==0,"mutual invitation without automatic booking or dating")
 pause_taps()
 if not await tap(Q+"tomorrow"):return false
 await shot("accepted")
 if not await tap(Q+"book"):return false
 if not check(date.mode=="booked" and DateBook.active(g.s).day==g.s.day+1,"tomorrow on calendar"):return false
 var clock=g.s.time
 g.activate(Q+"go")
 g.activate(Q+"wait")
 check(g.s.time==clock and g.page==date.PAGE,"tomorrow cannot start early")
 if not await actions([Q+"move",Q+"today",Q+"book"]):return false
 g.activate(Q+"wait")
 check(g.s.time==clock and DateBook.active(g.s).day==g.s.day,"reschedule, no double tap to skip time")
 if not await actions([Q+"end",Q+"back","back"]):return false
 await restart()
 return check(DateBook.phase(g.s,LILY)=="booked","booking survives reload")

func walk():
 var coast=g.venues.coast
 g.activate("phone")
 if not await actions(["page_phone:1","app/messages","screen/messages/calendar"]):return false
 var social=g.venues.screens.calendar.run.get_object()
 check(social._agenda(g).filter(func(item):return item.kind=="first_date").size()==1,"one calendar row")
 await shot("calendar")
 if not await tap(CAL+"first_date"):return false
 await shot("booked")
 if not await tap(Q+"wait"):return false
 check(g.s.time==DateBook.START and DateBook.blocked(g.s,LILY)=="","wait until 16:00")
 if not await tap(Q+"go"):return false
 if not check(coast.guide.story=="first_date" and coast.guide.destination==coast.guide.BEACH,"route along real streets"):return false
 if not await tap(H+"stop"):return false
 if not check(coast.guide.story=="" and DateBook.phase(g.s,LILY)=="booked","interrupt navigation safely"):return false
 if not await actions([H+"menu",H+"first_date",Q+"go"]):return false
 if visual:await frame()
 var crossed=false
 for i in 2600:
  if g.page==date.PAGE:break
  g._process(.065)
  if coast.mode=="cross":crossed=true
 if not check(crossed and date.at_beach(g) and date.mode=="beach" and g.page==date.PAGE,"use crosswalk and meet at White Sand Beach"):return false
 if not await tap("back"):return false
 check(coast.primary(g)=="beach_date" and DateBook.memory(g.s,LILY).is_empty(),"one nearby action on returning to beach")
 if not await tap(H+"beach_date"):return false
 return check(date.mode=="beach","manual arrival resumes")

func picture():
 var before=g.s.duplicate(true)
 if not await actions([Q+"preview:0",Q+"send"]):return false
 g.activate(Q+"snap")
 check(date.mode=="photo" and DateBook.memory(g.s,LILY).is_empty(),"double tap cannot take a photo")
 if not await actions([Q+"frame:1",Q+"back",Q+"preview:1"]):return false
 await shot("beach")
 if not await actions([Q+"send",Q+"frame:0",Q+"frame:1",Q+"frame:2"]):return false
 if not check(g.s==before and date.finish_frame==2,"select activity and frame without spending"):return false
 pause_taps()
 await shot("photo")
 var points=g.sim.greet(LILY)
 var known=Life.LearningBook.count_all(g.s)
 if not await tap(Q+"snap"):return false
 var m=DateBook.memory(g.s,LILY)
 if not check(m=={"day":g.s.day,"choice":1,"frame":2} and date.mode=="decide","save the photo and selected activity"):return false
 check(g.s.cash==before.cash and g.s.time==before.time+30 and g.sim.greet(LILY)==points+3 and Life.LearningBook.count_all(g.s)==known+1,"one free thirty-minute date and learned line")
 var saved=g.s.duplicate(true)
 g.activate(Q+"snap")
 g.activate(Q+"send")
 check(g.s==saved and g.s.extensions.life_path.partner=="single","neither a second reward nor an unchosen relationship")
 if not await tap("back"):return false
 check(g.venues.coast.primary(g)!="beach_date","finished activity cannot restart from HUD")
 await restart()
 if not await actions([H+"menu",H+"first_date",Q+"preview:1",Q+"preview:0"]):return false
 await shot("decide")
 if not await tap(Q+"send"):return false
 if not check(date.mode=="dating" and g.s.extensions.life_path.partner=="dating","explicit mutual relationship"):return false
 check(f.Social.relation(g,LILY-1)=="Dating" and f.Social.relation(g,2)!="Dating" and f.Social.relation(g,15)=="Family","only the partner gets a dating label")
 check("Lily and I started dating." in g.s.today,"diary remembers the decision")
 await shot("dating")
 if not await actions([Q+"end",Q+"back",Q+"done"]):return false
 next_day()
 await restart()
 if not check(DateBook.phase(g.s,LILY)=="dating","restore dating status"):return false
 check(f.Social.relation(g,LILY-1)=="Dating" and "Lily and I started dating." in g.s.diary.back().lines,"restore partner label and diary")
 # Godot reads nested JSON numbers as floats. Check all three values.
 var saved_photo=DateBook.memory(g.s,LILY)
 for field in ["day","choice","frame"]:
  if not check(saved_photo.get(field)==m[field],"restore first picture "+field):return false
 if not await actions([H+"menu",H+"first_date",Q+"memory",Q+"mine",Q+"ask",Q+"listen"]):return false
 await shot("memory")
 return await actions([Q+"back",Q+"done"])

func stay_friends():
 var owner=g.venues.people.neighbors
 owner.profile(g,LILY)
 if not await actions([N+"date",Q+"end"]):return false
 var gift=Story.record(g.s,LILY).duplicate(true)
 var points=g.sim.greet(LILY)
 await shot("confirm")
 if not await tap(Q+"confirm"):return false
 check(g.s.extensions.life_path.partner=="single" and DateBook.phase(g.s,LILY)=="friends" and g.sim.greet(LILY)==points,"back to friends")
 check(f.Social.relation(g,LILY-1)=="Friends" and "Lily and I decided to go back to being friends." in g.s.today,"return to friend label and update diary")
 check(Story.record(g.s,LILY)==gift and not DateBook.memory(g.s,LILY).is_empty(),"gifts and photo kept")
 if not await actions([Q+"memory",Q+"back","back","back"]):return false
 if not await unlock(3):return false
 if not await actions([Q+"preview:1",Q+"send"]):return false
 check(date.mode=="friends" and DateBook.active(g.s).is_empty(),"choose friendship from the start")
 if not await actions([Q+"list"]):return false
 await shot("friends")
 if not await actions([Q+"who:20",Q+"memory",Q+"back"]):return false
 check(date.mode=="ready" and g.sim.valid(g.s),"future invitations leave the original memory intact")
 if not await actions(["back",S+"done"]):return false
 return check(g.page=="site" and date.stage==null,"return to the original story and release its view")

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
 await start_game()
 if check(await warm_up(),"express feelings") and check(await walk(),"walk to the beach") and check(await picture(),"date and photo"):
  check(await stay_friends(),"respect friendship")
 date.release()
 g.venues.friend_stories.stage.release()
 g.venues.people.neighbors.stage.release()
 f.stage.release()
 await unload()
 if visual:RenderingServer.force_draw(false)
 clean()
 print("Coast first date: ",checks," checks, failures=",failures)
 quit(0 if failures==0 else 1)
