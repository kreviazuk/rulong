extends SceneTree
const C="screen/ruby/"
const R="screen/ruby_room/"
var t
var g
var f
var b
var errors=0
var checks=0
var taps=0
var visual=false
var events=[]
var slot=""
var count=3
func _init():run.call_deferred()
func check(ok,note):
 checks+=1
 if ok:return
 printerr("FAIL ",note," ",g.room," / ",g.page," / ",f.mode," ",f.id)
 errors+=1
 if errors>=6:quit(1)
func record(_game,place,name,data):
 if name.begins_with("ruby_"):events.append([name,place,data.duplicate(true)])
func draw_frame():
 g._process(.05)
 g.ui.queue_redraw()
 await process_frame
 await process_frame
 RenderingServer.force_draw(false)
func tap(cmd):
 if not visual:
  g.activate(cmd)
  return
 await draw_frame()
 g.time+=.32
 for box in g.hitboxes:
  if box[1]!=cmd:continue
  var p=box[0].get_center()
  check(g.get_hit(p)==cmd and Rect2(Vector2.ZERO,g.view).encloses(box[0]),"touch "+cmd)
  for press in [true,false]:
   var e=InputEventScreenTouch.new()
   e.index=1
   e.position=p
   e.pressed=press
   g._input(e)
  taps+=1
  return
 check(false,"button missing "+cmd)
func snap(key):
 if not visual:return
 for step in 9:g._process(.05)
 for step in 4:await draw_frame()
 check(root.get_texture().get_image().save_png("res://output/v010_family_"+key+".png")==OK,"capture "+key)
func walk(dest):
 for n in 1800:
  if g.room==dest:break
  g._process(.066)
 check(g.room==dest,"reach "+str(dest))
 await process_frame

func reload_data():
 var before=JSON.parse_string(JSON.stringify(g.s.extensions))
 g.sim.local=false
 var after=g.Life.new(true,slot)
 check(not after.fallback and after.valid(after.s),"valid save")
 check(after.s.extensions.get("ruby")==before.ruby,"automatic family save")
 g.sim=after
 g.s=after.s
func start():
 await snap("town")
 await tap("phone")
 await snap("phone")
 await tap("friends")
 await snap("friends")
 await tap("friend:1")
 check(g.page==t.neighbors.PAGE and t.neighbors.who==1,"profile")
 await tap("back")
 await tap("friends_mode")
 await tap("friend:16")
 check(g.page=="talk" and g.sequence=="practice","classic practice")
 await tap("back")
 await tap("friends_mode")
 await tap("back")
 check(g.page=="phone","directory origin")
 await tap("ruby")
 check(g.page==f.PAGE and f.mode=="hub" and f.id=="red_socks","phone family")
 await tap("back")
 await tap("back")
 check(g.page=="" and not g.s.extensions.has("ruby"),"free preview")
 await tap("phone")
 await tap("ruby")
 await snap("hub")
 check(f.id=="red_socks" and f.target(g)=="inn","starter location")
 await tap(C+"album")
 await tap("back")
func travel(i):
 var n=i%3
 await tap(C+"slot:"+str(n))
 check(f.index==n and int(f.row().day)==1+i/3,"weekly calendar")
 var dest=6 if n==1 else 3
 if n>0:
  var before=g.s.time
  var cash=g.s.cash
  var energy=g.s.energy
  await tap(C+"go")
  check(f.mode=="wait","confirm wait")
  if i==1:
   await snap("wait")
   await tap(C+"cancel")
   check(f.mode=="hub" and g.s.time==before,"cancel skip")
   await tap(C+"go")
  await tap(C+"wait")
  check(g.s.time==60*b.HOURS[n] and g.s.cash==cash and g.s.energy==energy,"wait until")
 for a in g.residents+g.visitors:check(g.Life.KEY[a.destination]==t.place(g,a.id),"street schedule")
 await tap(C+"go")
 await walk(dest)
 check(g.page==f.room.PAGE and f.mode=="find" and 16 in t.locals(g),"automatic arrival")
 if i<3:await snap(["room","class","night"][i])
 if i==0:
  await tap("back")
  await tap("back")
  check(g.page=="site","room to site")
  await snap("inn")
  await tap("site_more")
  await tap("friends_here")
  check(t.nearby,"here")
  await tap("friends_area")
  check(not t.nearby,"all")
  await tap("friends_area")
  await tap("friend:16")
  await tap("back")
  await tap("back")
  check(g.page=="site","return from room directory")
  await tap("site_more")
  await tap("ruby")
  await tap(C+"go")
func play(i,review=false):
 var act=f.id
 if i==0 and not review:
  for cmd in ["listen","audio","en","cn","pick:book","undo"]:await tap(R+cmd)
  check(f.room.clean and f.room.selected=="","undo isn't a mistake")
 if i==1 and not review:
  await tap(R+"pick:book")
  await tap(R+"submit")
  check(not f.progress(g).clean,"mistake remembered")
 await tap(R+"pick:"+f.row().item)
 await tap(R+"submit")
 check(f.mode=="say" and f.room.viewport==null and f.progress(g).phase=="say","tell Ruby")
 if i==1 and not review:
  await tap("back")
  reload_data()
  await tap(C+"go")
  check(f.mode=="say" and not f.progress(g).clean,"resume from disk")
  for n in f.pieces.size():await tap(C+"tile:"+str(f.pieces.size()-1-n))
  await tap(C+"submit")
  check(f.wrong and f.chosen.is_empty(),"wrong English")
  await tap(C+"hint")
  check(f.hint,"word hint")
 if f.hidden:await tap(C+"show")
 if i==0 and not review:
  await snap("say")
  for cmd in ["tile:0","undo","audio","cn"]:await tap(C+cmd)
 for n in f.pieces.size():await tap(C+"tile:"+str(n))
 await tap(C+"submit")
 check(f.mode=="ready" and f.progress(g).phase=="choose","response ready")
 if i==0 and not review:
  await snap("ready")
  await tap(C+"ask")
  await tap(C+"listen")
 await tap(C+"continue")
 check(f.mode=="choose","question")
 if f.hidden:await tap(C+"show")
 if i==0 and not review:
  await snap("choice")
  await tap(C+"hear:together")
  await tap(C+"hear:solo")
 var key="together" if i%3==0 or review else "solo"
 var xp=g.s.xp
 var clock_before=g.s.time
 await tap(C+key)
 check(f.mode=="done" and f.branch==key and f.speech==f.row()[key].reaction,"reply")
 g.activate(C+key)
 if review:
  check(g.s.xp==xp and g.s.time==clock_before and f.record(g).branch=="solo","rehearsal isolated")
 else:
  check(g.s.xp==xp+(10 if i==1 else 12) and g.s.time==clock_before+10,"one award")
  check(b.records(g.sim)[act].branch==key and b.growth(g.sim).collected==i+1,"collected")
 if i==0 and not review:
  await snap("result")
  await tap(C+"mine")
  await tap(C+"listen")
  await tap(C+"album")
  await tap(C+"view:"+act)
  check(f.speech==f.row().together.reaction,"no preview of tomorrow")
  if visual:
   await draw_frame()
   check(not g.hitboxes.any(func(box):return box[1]==C+"later"),"tomorrow locked")
  await tap("back")
  await tap("back")
  return
 await tap(C+"next")

func rest(i):
 var prev=b.current(g.sim,2)
 await tap("back")
 check(g.page=="site","end of day")
 await tap("sleep")
 await tap("restnight")
 check(g.page=="diary" and g.s.day==2+i/3,"new day")
 if i==2:await snap("diary")
 await tap("ruby")
 check(f.echo_index==2 and f.speech==b.stories[prev].solo.later,"yesterday evening")
 if i==2:
  await tap(C+"echo")
  await tap(C+"echo")
  check(f.echo_index==0 and f.speech==b.stories.red_socks.together.later,"yesterday morning")
  await snap("later")
 await tap(C+"slot:0")
func review():
 await tap(C+"album")
 check(b.growth(g.sim).retry==1,"one challenge")
 await snap("shelf")
 await tap(C+"filter")
 check(f.filter,"review queue")
 await tap(C+"view:pencil_portrait")
 await snap("memory")
 for cmd in ["ask","mine","question","line","reaction","later","again"]:await tap(C+cmd)
 check(f.practice and f.mode=="find","start practice")
 await play(1,true)
 check(f.mode=="memory" and f.record(g).reviews==1 and b.growth(g.sim).retry==0,"corrected")
 await tap("back")
 await tap(C+"filter")
 await tap("back")
 await tap("back")
 check(g.page=="diary","return to journal")
 await tap("back")
 check(f.stage.viewport==null and f.ui.shelf==null and g.page=="site" and root.get_camera_3d()==g.cam,"world restored")
func street():
 # Test the actual projected centers, including a crowded weekend doorway.
 g.leave_room()
 g.display("")
 g.s.day=6
 g.s.rent=99
 g.s.time=1080
 g.pos=g.doorstep(1)+Vector2(0,3.2)
 g.orbit=.29
 g.camera_move(1,true)
 t.last=""
 t.sync(g)
 for n in 34:
  g.time=n*.2
  g.street_tick(.2)
 var crowd=0
 for a in g.residents+g.visitors:
  if a.destination!=1:continue
  crowd+=1
  var p=g.cam.unproject_position(a.node.position+Vector3.UP)
  check(g.talk_pedestrian(p),"street hit")
  check(g.page==f.PAGE if a.id==16 else g.page==t.neighbors.PAGE and t.neighbors.who==a.id,"nearest friend")
  g.back()
 check(crowd>=2,"shared doorway")
 # The museum hides Eli from this direction. A tap must reach the building.
 g.s.day=8
 g.s.time=480
 g.pos=Vector2(13.5,9.5)
 g.orbit=PI
 g.camera_move(1,true)
 t.last=""
 t.sync(g)
 g.street_tick(.05)
 var point=g.residents[13].node.position+Vector3.UP
 check(g.signs[13][1].intersects_segment(g.cam.position,point)!=null,"museum blocks line of sight")
 check(not g.talk_pedestrian(g.cam.unproject_position(point)),"no interaction through walls")
func run():
 var opts=OS.get_cmdline_user_args()
 if "--smoke" not in opts:
  quit(2)
  return
 visual="--visual" in opts
 slot="user://qa-family-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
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
 g.venues.occurred.connect(record)
 t=g.venues.people
 f=t.ruby
 b=f.book
 if "--all" in opts:count=b.stories.size()
 await start()
 for i in count:
  if errors>0:break
  await travel(i)
  if errors>0:break
  await play(i)
  if i%3==2:
   if visual:print("Family ",i+1," / ",count," @ frame ",Engine.get_process_frames())
   await rest(i)
 if errors==0:
  await review()
  reload_data()
  check(b.growth(g.sim).english==count,"all English correct")
  for type in ["started","found","answered","completed","reviewed"]:
   var found=events.filter(func(e):return e[0]=="ruby_"+type)
   check(found.size()==(1 if type=="reviewed" else count),"event count "+type)
   for event in found:check(event[1]==b.place(g.sim,b.stories[event[2].id].room),"event venue "+type)
 g.sim.local=false
 if errors==0:street()
 for suffix in ["",".bak",".writing"]:
  if FileAccess.file_exists(slot+suffix):DirAccess.open("user://").remove(slot+suffix)
 print("Town life tests: ",checks," checks, ",taps," taps, failures=",errors)
 quit(mini(1,errors))
