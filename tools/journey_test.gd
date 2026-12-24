extends SceneTree
var g
var f
const C="screen/journey/"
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
 check(root.get_texture().get_image().save_png("res://output/journey_"+key+".png")==OK,"capture "+key)
func buttons():
 return g.hitboxes.map(func(entry):return entry[1])
func run():
 var opts=OS.get_cmdline_user_args()
 if "--smoke" not in opts:
  quit(2)
  return
 visual="--visual" in opts
 slot="user://qa-journey-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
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
 check(checks>=85,"tour completed")
 print("Journey tests: ",checks," checks, ",taps," taps, failures=",errors)
 quit(mini(1,errors))

func walk():
 for i in 65:
  if f.moving<0:break
  f.tick(g,.06)
 check(f.moving<0,"arrived")
func clear_task():
 var k=f.task
 await tap(C+"visit:"+str(k))
 walk()
 check(f.mode=="answer","answering")
 await tap(C+"answer:"+str(k))
 check(f.mode=="reply" and f.has(g,k),"postcard stamped")
func tour():
 f=g.venues.journey
 g.display("phone")
 var learn=g.venues.learning
 learn.open(g)
 var start=g.s.xp
 var before=g.s.duplicate(true)
 f.open(g)
 check(f.mode=="map" and f.regions.size()==10,"destination map")
 await snap("passport")
 await tap(C+"select:8")
 await draw_frame()
 check(not buttons().has(C+"enter") and g.s==before,"locked city preview")
 g.activate(C+"enter")
 check(f.mode=="map","blocked locked region")
 await tap(C+"select:9")
 await draw_frame()
 check(not buttons().has(C+"enter") and g.s==before,"locked overseas")
 await tap(C+"select:0")
 await tap(C+"enter")
 check(f.mode=="walk" and f.task==1,"first task")
 await snap("beach")
 await tap(C+"listen")
 await tap(C+"hide")
 check(f.hidden,"hide interface")
 await snap("scenic")
 await tap(C+"restore")
 var from=f.stage.hero_pos
 var point=Vector2(.234*g.view.x,.765*g.view.y)
 await draw_frame()
 check(g.get_hit(point)==C+"move","terrain target")
 touch(point,true)
 touch(point,false)
 for i in 29:f.tick(g,.05)
 check(from.distance_to(f.stage.hero_pos)>.74,"manual walk")
 await tap(C+"visit:0")
 walk()
 check(f.wrong==0 and f.mode=="walk" and not g.s.extensions.has("journey"),"wrong object safe")
 await tap(C+"hint")
 await tap(C+"visit:1")
 walk()
 await snap("answer")
 await tap(C+"answer:2")
 check(f.wrong==2 and g.s.xp==start,"wrong answer")
 var lines=learn.count_all(g.s)
 var clock_before=g.s.time
 await tap(C+"answer:1")
 check(f.mode=="reply" and not f.records(g.s)[f.key(0,1)].solo and f.fresh,"assisted completion")
 await snap("result")
 g.activate(C+"answer:1")
 check(g.s.time==clock_before+f.COST and g.s.xp==start+f.XP and learn.count_all(g.s)==lines+1,"earned once")
 var loaded=g.Life.new(true,slot)
 check(not loaded.fallback and f.progress(loaded.s,0)==2 and g.sim.valid(g.s),"stamped save")
 await tap(C+"again")
 await clear_task()
 check(not f.fresh and f.records(g.s)[f.key(0,1)].solo,"clean review")
 check(g.s.time==clock_before+f.COST and g.s.xp==start+f.XP and learn.count_all(g.s)==lines+1,"no double reward")
 await tap(C+"next")
 check(f.task==2,"next")
 await tap(C+"area")
 check(g.page==learn.PAGE and learn.place==15 and not is_instance_valid(f.stage),"local deck")
 g.back()
 await draw_frame()
 check(g.page==f.PAGE and f.mode=="walk" and is_instance_valid(f.stage) and f.task==2,"restore local tour")
 await tap("back")
 await tap("back")
 check(not is_instance_valid(f.stage) and g.page==learn.PAGE and learn.mode=="hub" and learn.origin=="phone","restored learning origin")
 g.back()
 check(g.page=="phone","exit learning hub")
 for bad in [[],{"log":[]},{"log":{"journey-10-1":{"day":1,"solo":true}}},{"log":{"journey-3-1":{"day":-1,"solo":false}}},{"log":{"journey-3-2":{"day":2,"solo":1}}},{"log":{"journey-3-3":{"day":1,"solo":false}}}]:
  check(not f.valid(bad,3),"bad save rejected")
 var seen={}
 for i in f.regions.size():
  var row=f.regions[i]
  check(row.tasks.size()==3 and row.title!="" and row.person!="","three tasks")
  for t in row.tasks:
   check(t.size()==8 and not seen.has(t[4]) and not t.has(""),"bilingual data")
   seen[t[4]]=true
func campaign():
 var learned=g.sim.extension_state("learning").get_or_add("known",{})
 for i in 998:learned[str(i)]=g.s.day
 f.open(g,8)
 check(f.mode=="map","999 lines")
 learned["998"]=g.s.day
 await tap(C+"enter")
 check(f.mode=="walk","1000 lines")
 await tap("back")
 await tap(C+"select:9")
 for i in range(999,2998):learned[str(i)]=g.s.day
 check(not f.unlocked(g),"2999 lines")
 learned["2998"]=g.s.day
 check(f.unlocked(g),"3000 lines")
 var xp=g.s.xp
 var started=g.s.time
 for i in f.regions.size():
  if errors>0:return
  await tap(C+"select:"+str(i))
  await tap(C+"enter")
  check(f.mode=="walk" and f.stage.region==i,"arrived "+str(i))
  await snap("walk"+str(i))
  await tap(C+"hide")
  await snap("visit"+str(i))
  await tap(C+"restore")
  for n in 3:
   if f.count(g.s,i)==3:break
   await clear_task()
   if f.count(g.s,i)==3:
    await tap(C+"map")
    break
   await tap(C+"next")
  check(f.count(g.s,i)==3 and f.mode=="map" and g.sim.valid(g.s),"full district "+str(i))
 check(g.s.time==started+29*f.COST and g.s.xp==xp+29*f.XP,"30 travel activities")
 check(f.records(g.s).size()==30 and g.sim.valid(g.s),"all stamps")
 await snap("complete")
 await tap("back")
 check(g.page=="phone" and not is_instance_valid(f.stage),"closed")
 # A previously earned land deed continues to open both destinations.
 var copy=g.s.duplicate(true)
 g.s.extensions.estate={"deed":3000}
 g.s.extensions.erase("learning")
 for index in [8,9]:
  f.open(g,index)
  check(f.mode=="walk" and f.unlocked(g),"permanent destination")
  f.back(g)
  f.back(g)
 g.s.extensions=copy.extensions
