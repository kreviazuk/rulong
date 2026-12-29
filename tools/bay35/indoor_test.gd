extends "res://tools/store_door_test.gd"

# Run without any preview hosts, using the production main scene and hit boxes.
const VISIT="screen/visit/"
const PARK="screen/word_park/"
const ENTRIES={
 "pitstop":VISIT+"pitstop:open",
 "library":VISIT+"library:open",
 "dubbing":VISIT+"dubbing:open",
 "patisserie":"ext/bakery/patisserie",
 "sentences":PARK+"sentences:open"
}

func visible(id):
 return g.hitboxes.any(func(hit):return hit[1]==id)

func door(id):
 var f=g.venues.coast
 if f.mode=="home":f.leave_home(g)
 await frame()
 f.point=f.guide.goal(f.stage.district,id)
 f.guide.frame_stop(f,id)
 f.stage.update(0.,f.point,f.heading,false,true)
 var action="word_park" if id==23 else "door:"+str(id)
 if not check(f.primary(g)==action,"nearby "+action):return false
 if not await tap(H+action):return false
 if id==23:return await tap(PARK+"resume")
 if id==4:
  if not await tap("site_more"):return false
  for i in g.site_pages(g.choices_for(4)):
   await frame()
   if visible(ENTRIES.patisserie):return true
   if not await tap("page_site:1"):return false
  return false
 if not await tap("visit_map"):return false
 await frame()
 if id==9:
  check(not visible(ENTRIES.library),"library requires Loan desk")
  if not await tap(VISIT+"go:0"):return false
  for i in 220:
   g._process(.05)
   if g.venues.visit.focus==0:break
  if not check(g.venues.visit.focus==0,"arrive at desk"):return false
 if id==13:check(visible(VISIT+"fossil:open"),"Fossil Lab still accessible")
 return true

func state():
 return [g.page,g.room,g.site,g.site_page,g.site_expanded,g.venues.visit.focus,
  g.sim,g.s.cash,g.s.time,g.pos,g.venues.coast.point,g.ui.visible,root.disable_3d]

func check_courses():
 var f=g.venues.word_park
 for code in ["e","i"]:
  for i in 4:
   if f.mode=="home":break
   g.back()
  if not await tap(PARK+"course:"+code) or not await tap(PARK+"resume"):return false
  await frame()
  var pages=FileAccess.file_exists("res://assets/viu_"+code+".zip")
  check(f.book.course==code and f.mode=="preview" and visible(PARK+"read")==pages,"Cambridge reader "+code)
  check(not visible(ENTRIES.sentences) and not visible(PARK+"wordhunt:open"),"OPD commands hidden "+code)
  f.command(g,"sentences:open")
  check(not g.experiences.busy(),"reject stale OPD command")
  if pages:
   if not await tap(PARK+"read"):return false
   check(f.mode=="reader","open page "+code)
   g.back()
  f.pages_available=false
  await frame()
  check(not visible(PARK+"read") and visible(PARK+"start"),"card-only layout "+code)
  f.command(g,"read")
  check(f.mode=="preview","reject stale page action "+code)
 return true

func touch_exit(code,game):
 await frame()
 var p=Vector2.ZERO
 match code:
  "library":p=game.center("exit")
  "pitstop":p=game.rect("exit").get_center()
  _:p=game.hot.get(code+":exit",Rect2()).get_center()
 if not check(p!=Vector2.ZERO and Rect2(Vector2.ZERO,g.view).has_point(p),"reachable exit "+code):return false
 for down in [true,false]:
  var event=InputEventScreenTouch.new()
  event.index=2
  event.position=p
  event.pressed=down
  g._input(event)
 return check(not g.experiences.busy(),"touch exit "+code)

func visit_activity(code,id):
 var host=g.experiences.indoor
 if not await door(id):return false
 await frame()
 if not check(visible(ENTRIES[code]),"show "+code):return false
 var before=state()
 var views=g.find_children("*","SubViewport",true,false).size()
 if not await tap(ENTRIES[code]):return false
 await frame()
 if not check(host.kind==code and host.busy() and g.experiences.busy(),"enter "+code):return false
 var game=host.game
 check(g.hitboxes.is_empty() and g.tap_id<0,"no underlying inputs "+code)
 host.open(g,code)
 check(host.game==game,"prevent duplicate mount "+code)
 g.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_OUT)
 g.notification(Node.NOTIFICATION_APPLICATION_PAUSED)
 g.notification(Node.NOTIFICATION_WM_WINDOW_FOCUS_IN)
 check(game.paused,"pause remains active "+code)
 g.notification(Node.NOTIFICATION_APPLICATION_RESUMED)
 check(not game.paused,"resume "+code)
 if code=="dubbing":
  game.act("dubbing:film:0")
  game.act("dubbing:role:0")
  if game.phase=="partner":game.act("dubbing:cut")
  game.act("dubbing:mic")
  if not check(not game.listening and game.notice=="missing" and is_instance_valid(game.editor()),"offline text fallback"):return false
  game.editor().text=game.line().text
  game.act("dubbing:submit")
  check(game.phase=="take" and g.venues.learning.voice.pending=="","typed line without microphone")
  g.back()
  g.back()
  g.back()
 elif not await touch_exit(code,game):return false
 for i in 3:await frame()
 if not check(not host.busy() and before==state(),"restore room and clock "+code):return false
 check(g.find_children("*","SubViewport",true,false).size()==views,"dispose views "+code)
 check(visible(ENTRIES[code]),"restore entry "+code)
 if code=="sentences":return await check_courses()
 for i in 3:
  if g.page=="site" and not g.site_expanded:break
  g.back()
 return await leave_store(id)

func run():
 var flags=OS.get_cmdline_user_args()
 if "--smoke" not in flags or "--coast" not in flags:
  quit(2)
  return
 if DisplayServer.get_name()=="headless":
  root.content_scale_aspect=Window.CONTENT_SCALE_ASPECT_IGNORE
  root.content_scale_size=Vector2i(1109,500)
 g=load("res://main.tscn").instantiate()
 g.sim=Life.new(false)
 g.sim.choose_start("solo")
 # This route exercises the activity after certification. Admission is tested separately.
 g.Life.PassportBook.certify_tier(g.sim,g.Life.PassportBook.track_by_id("wheels"),3)
 root.add_child(g)
 g.set_process(false)
 g.set_process_input(false)
 g.s.pace=false
 g.s.time=660
 if "--zh" in flags and not g.language.chinese:g.toggle_language()
 for name in ENTRIES:
  g.experiences.indoor.open(g,name)
  check(not g.experiences.busy(),"reject remote "+name)
 for pair in [["pitstop",7],["patisserie",4],["library",9],["dubbing",13],["sentences",23]]:
  var completed=await visit_activity(pair[0],pair[1])
  check(completed and not g.sim.local and g.sim.valid(g.s),"complete "+pair[0])
  print("Indoor ",pair[0]," complete=",completed)
  if not completed:break
 await unload()
 print("Indoor tests: ",checks," checks, failures=",failures)
 quit(mini(1,failures))
