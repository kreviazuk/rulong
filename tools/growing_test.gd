extends SceneTree
var g
var f
const C="screen/growing/"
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
 if g.page=="screen/ruby":
  for i in 6:g._process(.05)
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
 check(root.get_texture().get_image().save_png("res://output/v013_"+key+".png")==OK,"capture "+key)
func buttons():
 return g.hitboxes.map(func(entry):return entry[1])
func run():
 var opts=OS.get_cmdline_user_args()
 if "--smoke" not in opts:
  quit(2)
  return
 visual="--visual" in opts
 slot="user://qa-growing-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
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
 print("Growing tests: ",checks," checks, ",taps," taps, failures=",errors)
 quit(mini(1,errors))

func birthday(i):
 var age=f.Book.next_age(g.s)
 var before=g.s.xp
 await tap(C+"begin")
 if age==4:
  await snap("wishes")
  await tap(C+"sample:0")
 await tap(C+"choose:"+str(i))
 if age==4:
  await tap(C+"light:2")
  check(f.stage.flames==0,"ignore wrong candle")
 await tap(C+"light:"+str(f.stage.order[0]))
 if age==4:
  await tap("back")
  await tap(C+"begin")
  var restored=g.Life.new(true,slot)
  check(f.Book.party(restored.s).lit==1 and f.stage.flames==1,"resume one candle")
  await snap("candle")
 if age==5:
  await tap(C+"light:"+str(f.stage.order[2]))
  check(f.prompt and f.stage.flames==1,"clue after mistake")
  await tap("back")
  await tap(C+"begin")
  check(f.stage._fire[2].visible and not f.stage._fire[0].visible,"restore right candle")
 await tap(C+"light:"+str(f.stage.order[1]))
 await tap(C+"light:"+str(f.stage.order[2]))
 if age in [4,8,12]:await snap("lit"+str(age))
 await tap(C+"blow")
 check(f.stage.blown and f.mode=="celebrate" and f.Book.age(g.s)==age,"birthday "+str(age))
 if age==12:check(f.speech==f.entry().wishes[0].memory.reply,"song recalled after eight years")
 check(g.visitors[0].look_age==age and g.s.xp==before+15,"updated street and XP")
 g.activate(C+"blow")
 check(g.s.xp==before+15,"no double claim")
 if age in [4,8,12]:
  await snap("party"+str(age))
  await tap(C+"photo")
  await snap("photo"+str(age))
  await tap(C+"photo")
func solve():
 if f.hidden:await tap(C+"reveal")
 for i in f.pieces.size():await tap(C+"piece:"+str(i))
 check(f.answer()==f.episode().say,"assembled response")
 await tap(C+"answer")
 await tap(C+"respond")
 check(f.mode=="reply","story complete")
func tour():
 f=g.venues.growing
 await tap("phone")
 await tap("ruby")
 await snap("hub")
 await tap("screen/ruby/grow")
 check(f.mode=="album" and not g.s.extensions.has("growth"),"browse old save")
 await snap("start")
 await tap(C+"year:12")
 await draw_frame()
 check(not buttons().has(C+"story:1"),"no early access")
 await tap(C+"year:4")
 await birthday(0)
 await tap(C+"story")
 await snap("story")
 await tap(C+"piece:2")
 check(f.wrong==2 and not f.clean,"mistake")
 await tap(C+"hint")
 await tap(C+"piece:0")
 await tap(C+"undo")
 await solve()
 check(f.Book.stars(g.s)==1 and not f.Book.lessons(g.s)["4-0"].mastered,"assisted")
 await snap("reply")
 var xp=g.s.xp
 var time=g.s.time
 g.s.recall=true
 await tap(C+"again")
 check(f.hidden,"recall")
 await solve()
 check(f.Book.lessons(g.s)["4-0"].mastered and g.s.xp==xp and g.s.time==time,"free mastery")
 await tap("back")
 await snap("road")
 await tap(C+"stats")
 await snap("stars")
 await tap("back")
 await tap(C+"memory")
 check(f.mode=="memory","recall wish")
 await tap("back")
 await tap("back")
 check(g.page=="screen/ruby" and g.venues.people.ruby.mode=="hub" and not is_instance_valid(f.stage.viewport),"returned to Ruby")
 await tap("screen/ruby/album")
 g.sim.sleep_at(3)
 await tap("screen/ruby/grow")
 await tap(C+"echo")
 check(f.speech==f.episode().tomorrow,"yesterday's promise")
 await snap("echo")
 await tap("back")
 await tap("back")
 check(g.venues.people.ruby.mode=="album","returned to album")
 await tap("back")
 await tap("back")
 if g.page=="phone":await tap("back")
 check(g.sim.valid(g.s) and g.page=="","back to town")
 for place in [1,3]:
  g.enter(place)
  await draw_frame()
  if buttons().has("site_more"):await tap("site_more")
  var target="ext/"+g.Life.KEY[place]+"/growing"
  for i in 4:
   await draw_frame()
   if buttons().has(target) or not buttons().has("page_site:1"):break
   await tap("page_site:1")
  await tap(target)
  check(g.page==f.PAGE,"family venue")
  await tap("back")
  check(g.page=="site","back to venue")
  await tap("leave")

func campaign():
 g.s.recall=false
 g.s.dishes=7
 for i in 50:g.s.book["15-"+str(i)]=1
 var visits={}
 for key in JSON.parse_string(FileAccess.get_file_as_string("res://data/outings.json")).keys():visits[key]={"day":1}
 g.s.extensions.outings={"completed":visits.keys(),"memories":visits}
 await tap("phone")
 await tap("ruby")
 await tap("screen/ruby/grow")
 await tap(C+"story:1")
 await solve()
 await tap("back")
 for age in range(5,13):
  if errors>0:return
  await birthday(age%2)
  await tap("back")
  await snap("age"+str(age))
  await tap(C+"story:0")
  await solve()
  if age==12:check(f.speech==f.episode().memory.reply,"lamp in illustration")
  await tap(C+"other")
  if age in [8,12]:await snap("challenge"+str(age))
  await solve()
  await tap("back")
  check(g.sim.valid(g.s),"valid "+str(age))
 await snap("final")
 check(f.Book.lessons(g.s).size()==18 and not f.Book.ready(g.s),"all stories complete")
 await tap(C+"year:4")
 check(f.stage.ruby.look_age==4 and g.visitors[0].look_age==12,"past portrait")
 await tap(C+"memory")
 check(f.stage.ruby.look_age==4 and f.stage.flames==3,"past party")
 await tap("back")
 await tap("back")
 await snap("hub12")
 await tap("back")
 await tap("back")
 g.enter(6)
 check(g.kid.look_age==12,"current age in school")
 await snap("school")
 await tap("leave")

