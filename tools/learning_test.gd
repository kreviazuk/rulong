extends SceneTree
var g
var f
const C="screen/learning/"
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
 check(root.get_texture().get_image().save_png("res://output/v016_"+key+".png")==OK,"capture "+key)
func buttons():
 return g.hitboxes.map(func(entry):return entry[1])
func run():
 var opts=OS.get_cmdline_user_args()
 if "--smoke" not in opts:
  quit(2)
  return
 visual="--visual" in opts
 slot="user://qa-learning-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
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
 print("Learning tests: ",checks," checks, ",taps," taps, failures=",errors)
 quit(mini(1,errors))

func tour():
 f=g.venues.learning
 if g.venues.coast!=null:
  # The exported Coast build opens on the promenade. The phone is indoors.
  await tap("screen/coast/cafe")
  check(g.room==0,"enter café from Coast")
  if g.sim.has_child():g.back()
 if "--zh" in OS.get_cmdline_user_args():g.toggle_language()
 await tap("phone")
 await snap("phone")
 await tap("learning")
 check(g.page==f.PAGE and f.mode=="hub","open learning")
 await snap("hub")
 await tap(C+"places")
 await snap("places")
 await tap(C+"place:0")
 await snap("deck")
 await tap(C+"unit:0")
 await snap("pick")
 await tap(C+"pick:"+str((f.right+1)%3))
 check(f.assisted,"wrong answer")
 await tap(C+"pick:"+str(f.right))
 check(f.mode=="finish" and f.count_all(g.s)==1,"first lesson")
 await tap(C+"star")
 await snap("finish")
 await tap(C+"words")
 await tap(C+"word:2")
 await snap("words")
 await tap("back")
 await tap(C+"again")
 await tap(C+"pick:"+str(f.right))
 check(f.count_all(g.s)==1,"duplicate award")
 await tap("back")
 await tap(C+"level")
 await tap(C+"unit:0")
 await snap("tiles")
 for i in f.parts.size():await tap(C+"tile:"+str(i))
 check(f.mode=="finish" and f.count_all(g.s)==2,"assemble response")
 await tap("back")
 await tap(C+"level")
 await tap(C+"unit:0")
 check(is_instance_valid(f.input),"editor exists")
 f.input.text="Could you repeat that?"
 await tap(C+"send")
 check(f.assisted,"typed correction")
 f.input.text=f.line[0].to_lower().replace(".","")
 await snap("say")
 await tap(C+"send")
 check(f.mode=="finish" and f.count_all(g.s)==3,"typed success")
 await tap("back")
 await tap("back")
 await tap("back")
 await tap(C+"list:saved")
 check(f.queue.size()==1 and f.queue[0]=="0","favorite")
 await snap("saved")
 await tap("back")
 await tap(C+"report")
 await snap("week")
 await tap("back")
 await tap(C+"chat")
 await snap("chat")
 f.input.text="My name is Sam."
 # Never invoke a device microphone or the model in the default suite.
 f.chat.last="Hello!"
 f.chat.receive(g,"answer:Nice to see you!")
 await tap(C+"switch")
 await snap("people")
 await tap(C+"npc:15")
 await snap("ruby")
 await tap("back")
 await tap(C+"estate")
 check(g.page=="screen/estate","open estate")
 await tap("back")
 await tap(C+"travel")
 check(g.page=="screen/journey","open journey")
 await tap("back")
 await tap("back")
 check(g.page=="phone","exit to phone")
 await tap("back")
 if g.room!=0:g.enter(0)
 else:g.display("site")
 g.begin_exchange("practice",0,0)
 await snap("classic")
 await tap("chat_here")
 await tap(C+"example")
 await tap(C+"send")
 check(f.chat.order.get("item")=="large iced latte" and f.chat.order.get("sugar")=="less sugar","coffee parsed")
 await snap("order")
 var cash=g.s.cash
 await tap(C+"buy")
 g.activate(C+"buy")
 check(g.s.coffee==1 and g.s.cash==cash-6,"charged once")
 await tap("back")
 check(g.page=="talk","return to prior conversation")
 g.display("bag")
 await tap("sip")
 check(g.s.coffee==0 and g.s.energy==100,"drink purchased item")
 g.display("")
 check(g.sim.valid(g.s) and not g.Life.new(true,slot).fallback,"device data valid")
func campaign():
 g.display("phone")
 f.open(g)
 f.level=0
 var d=g.sim.extension_state("learning").known
 for i in 49:d[str(i)]=1
 f.select(g,0)
 f.lesson(g,4)
 await tap(C+"pick:"+str(f.right))
 check(f.count_all(g.s)==50 and f.award==0,"50 lines")
 await snap("unlock")
 await tap(C+"estate")
 check(g.venues.estate.tier()==1,"deed received")
 await tap("back")
 await tap("back")
 await tap("back")
 await tap("back")
 f.Book.import_text(g.sim,"Come on in! | 快进来！\nTake off your boots. | 把靴子脱了。")
 await tap(C+"list:custom")
 await tap(C+"practice:0")
 await tap(C+"pick:"+str(f.right))
 check(f.count_all(g.s)==51,"custom lesson")
 await tap("back")
 await tap("back")
 await tap(C+"chat")
 if "--model" in OS.get_cmdline_user_args():
  f.input.text="Which pastry goes well with coffee?"
  await tap(C+"send")
  var start=Time.get_ticks_msec()
  while f.voice.pending!="" and Time.get_ticks_msec()-start<44000:
   OS.delay_msec(50)
   g._process(.05)
  print("Live offline reply: ",f.chat.line)
  check(f.chat.live and f.chat.line[0].length()>2,"real local response")
  await snap("ai")
 await tap("back")
 await tap("back")
 g.s.compact=false
 g.display("phone")
 await tap("learning")
 await tap("back")
 g.display("")
 check(g.sim.valid(g.s),"all progress valid")

