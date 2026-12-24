extends SceneTree
var g
var f
const C="screen/season/"
var errors=0
var checks=0
var taps=0
var visual=false
var slot=""

func _init():run.call_deferred()
func check(ok,note):
 checks+=1
 if ok:return
 printerr("FAIL ",note," ",g.room," / ",g.page)
 errors+=1
 if errors>=6:quit(1)
func draw_frame():
 g._process(.05)
 await process_frame
 await process_frame
 RenderingServer.force_draw(false)
func touch(p,pressed):
 var e=InputEventScreenTouch.new()
 e.index=1
 e.position=p
 e.pressed=pressed
 g._input(e)
func tap(cmd):
 await draw_frame()
 for box in g.hitboxes:
  if box[1]!=cmd:continue
  var p=box[0].get_center()
  check(g.get_hit(p)==cmd and Rect2(Vector2.ZERO,g.view).encloses(box[0]),"touch "+cmd)
  touch(p,true)
  touch(p,false)
  taps+=1
  return
 check(false,"button missing "+cmd)
func snap(key):
 if not visual:return
 for step in 9:g._process(.05)
 for step in 3:await draw_frame()
 check(root.get_texture().get_image().save_png("res://output/v012_"+key+".png")==OK,"capture "+key)
func buttons():
 return g.hitboxes.map(func(entry):return entry[1])
func run():
 var opts=OS.get_cmdline_user_args()
 if "--smoke" not in opts:
  quit(2)
  return
 visual="--visual" in opts
 slot="user://qa-season-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
 for suffix in ["",".bak",".writing"]:
  if FileAccess.file_exists(slot+suffix):
   quit(2)
   return
 g=load("res://main.tscn").instantiate()
 root.add_child(g)
 g.set_process(false)
 g.set_process_input(false)
 g.s.pace=false
 g.sim.path=slot
 g.sim.local=true
 g._process(.033)
 await tour()
 if "--all" in opts and errors==0:await campaign()
 g.sim.local=false
 for suffix in ["",".bak",".writing"]:
  if FileAccess.file_exists(slot+suffix):DirAccess.open("user://").remove(slot+suffix)
 print("Season tests: ",checks," checks, ",taps," taps, failures=",errors)
 quit(mini(1,errors))

func walk():
 for i in 1900:
  if g.page==f.PAGE:break
  g._process(.06)
 check(g.page==f.PAGE and g.room==f.target(g) and f.mode in ["find","choose"],"arrive in activity")
func steady():
 for i in 14:g._process(.05)
func snapshots():
 var saved=g.s.duplicate(true)
 var before=g.pos
 var lens=g.orbit
 await tap(C+"preview")
 check(g.sky.preview,"in preview")
 await snap("preview")
 await tap(C+"hide")
 await snap("spring")
 await tap(C+"restore")
 await tap(C+"season:1")
 await tap(C+"weather")
 await tap(C+"hide")
 await snap("rain")
 await tap(C+"restore")
 await tap(C+"weather")
 for j in 3:await tap(C+"hour")
 await tap(C+"fest")
 await tap(C+"hide")
 await snap("summer")
 var center=g.view*.5
 touch(center,true)
 g.handle_drag(1,center+Vector2(47,0))
 touch(center+Vector2(47,0),false)
 check(f.hidden and g.orbit!=lens,"swipe without game interaction")
 await tap(C+"restore")
 await tap(C+"season:2")
 await tap(C+"fest")
 for j in 3:await tap(C+"hour")
 await tap(C+"hide")
 await snap("autumn")
 await tap(C+"restore")
 await tap(C+"hour")
 await tap(C+"weather")
 await tap(C+"fest")
 await tap(C+"season:3")
 await snap("winter_preview")
 await tap(C+"hide")
 await snap("winter")
 g.back()
 check(f.mode=="preview" and not f.hidden,"restore via back")
 await tap("back")
 check(g.pos==before and g.s==saved and g.orbit==lens and not g.sky.preview and f.mode=="plan","no preview side effects")
func visit(n=0):
 var item=f.visit.order.find(f.entry().items[0])
 await tap(C+"pick:"+str(item))
 check(f.mode=="choose","received item")
 steady()
 if f.hidden:await tap(C+"reveal")
 await tap(C+"answer:"+str(n))
 check(f.mode=="done" and f.branch==n,"branch")
func tour():
 f=g.venues.seasons
 var xp=g.s.xp
 var initial=g.s.time
 await snap("town")
 await tap("phone")
 await snap("phone")
 await tap("seasons")
 check(f.selected==g.s.day and f.id=="window_blooms","first visit")
 await snap("plan")
 await snapshots()
 await tap(C+"day:5")
 check(f.entry().kind=="festival","weekend")
 await snap("festival")
 await tap(C+"day:0")
 await tap(C+"go")
 walk()
 check(g.visit_camera and g.room==0,"two actors")
 await snap("ask")
 await tap(C+"listen")
 var item=f.visit.order.find(f.entry().items[0])
 await tap(C+"pick:"+str((item+1)%3))
 check(f.mode=="find" and f.visit.wrong>=0 and g.s.xp==xp,"try again")
 await snap("try_again")
 await tap(C+"pick:"+str(item))
 steady()
 check(f.mode=="choose" and f.Book.choosing(g.s,f.id),"pending")
 await snap("choose")
 var after=g.Life.new(true,slot)
 after.local=false
 check(not after.fallback and f.Book.choosing(after.s,f.id),"reload before answer")
 await tap("back")
 check(g.page=="site" and not g.visit_camera and f.visit.root==null,"camera and props released")
 await tap("site_more")
 var cmd="ext/cafe/season"
 await draw_frame()
 for page in g.site_pages(g.choices_for(g.site)):
  if cmd in buttons():break
  await tap("page_site:1")
  await draw_frame()
 await tap(cmd)
 await tap(C+"go")
 check(f.mode=="choose" and f.visit.handoff==1.,"resume in venue")
 await tap(C+"answer:0")
 check(g.s.xp==xp+10 and g.s.time==initial+15 and f.Book.finished(g.s) and f.entry().choices[0].diary in g.s.today,"one payout")
 g.activate(C+"answer:1")
 check(f.branch==0 and g.s.xp==xp+10,"double tap ignored")
 await snap("reply")
 await tap("back")
 check(is_instance_valid(f.bouquet) and f.bouquet.position.z<0,"window bouquet")
 await snap("flowers")
 await tap("leave")
 await tap("phone")
 await tap("seasons")
 await tap(C+"album")
 await snap("album")
 await tap(C+"read:window_blooms")
 await snap("memory")
 await tap(C+"go")
 walk()
 await visit(1)
 check(g.s.xp==xp+10 and g.s.time==initial+15 and f.Book.count_paths(g.s)==2,"free replay")
 await tap("back")
 await tap("leave")
 await tap("use")
 check(is_instance_valid(f.bouquet) and f.bouquet.position.z>0,"table bouquet on return")
 await tap("leave")
 g.s.day=3
 g.s.time=491
 g.s.recall=true
 g.lighting()
 await tap("phone")
 await tap("seasons")
 await tap(C+"go")
 check(g.auto_id>=0 and f.walking!="","travel")
 await tap("stop")
 steady()
 check(f.walking=="","interrupted")
 await tap("phone")
 await tap("seasons")
 await tap(C+"go")
 walk()
 await snap("umbrella")
 await visit()
 check(f.id=="shared_umbrella" and f.result.fresh,"rainy morning")
 await tap("back")
 await tap("leave")
 check(g.sim.valid(g.s) and g.s.xp==xp+20 and g.s.time==506,"valid end")
 await process_frame

func campaign():
 var played=[]
 g.s.recall=false
 for day in range(29,57):
  var current=f.Book.today(g.s,day)
  if current in played:continue
  played.append(current)
  g.s.day=day
  g.s.time=570.
  var xp=g.s.xp
  var venue=g.Life.KEY.find(f.Book.entries[current].place)
  g.enter(venue)
  f.open(g)
  await tap(C+"go")
  check(f.id==current and f.mode=="find","begin "+current)
  await snap("trip_"+current)
  await visit(0)
  check(f.result.fresh and g.s.time==585. and g.s.xp==xp+10,"reward "+current)
  await tap(C+"again")
  await visit(1)
  check(not f.result.fresh and g.s.time==585. and g.s.xp==xp+10,"no double pay "+current)
  await tap("back")
  check(not g.visit_camera and g.hero.node.position==g.at(g.pos) and (g.kid==null or g.kid.node.visible),"restore "+current)
  await tap("leave")
  check(g.sim.valid(g.s),"valid "+current)
  if errors>0:return
 check(played.size()==20 and f.Book.count_paths(g.s)==40,"album full")
 var loaded=g.Life.new(true,slot)
 loaded.local=false
 check(not loaded.fallback and f.Book.count_paths(loaded.s)==40,"restore every branch from disk")
 await tap("phone")
 await tap("seasons")
 await tap(C+"album")
 await snap("all")
