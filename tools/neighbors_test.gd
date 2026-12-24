extends SceneTree

const Neighbors=preload("res://scripts/features/neighbors.gd")
const C="screen/neighbors/"
var g
var n
var checks=0
var errors=0
var taps=0
var visual=false
var events=[]
var slot=""

func _init():run.call_deferred()
func check(ok,where):
 checks+=1
 if ok:return
 printerr("FAIL ",where," in ",g.page," / ",n.mode," / ",n.who)
 errors+=1
 if errors>=6:quit(1)
func frame():
 g._process(.05)
 g.ui.queue_redraw()
 await process_frame
 await process_frame
 RenderingServer.force_draw(false)
func snap(key):
 if not visual:return
 for step in 4:await frame()
 check(root.get_texture().get_image().save_png("res://output/v08_neighbor_"+key+".png")==OK,"screenshot "+key)
func tap(op):
 var cmd="back" if op=="back" else C+op
 if not visual:
  g.activate(cmd)
  return
 g.time+=.3
 await frame()
 for box in g.hitboxes:
  if box[1]!=cmd:continue
  var point=box[0].get_center()
  check(Rect2(Vector2.ZERO,g.view).encloses(box[0]) and g.get_hit(point)==cmd,"touch "+op)
  for press in [true,false]:
   var e=InputEventScreenTouch.new()
   e.index=1
   e.position=point
   e.pressed=press
   g._input(e)
  taps+=1
  return
 check(false,"missing "+cmd)
func record(_game,place,kind,data):
 if kind=="neighbor_chat":events.append([place,data.duplicate(true)])
func walk(dest):
 for i in 1800:
  if g.room==dest:break
  g._process(.066)
 check(g.room==dest,"navigation")
 await process_frame

func timetable():
 var before=g.s.duplicate(true)
 check(Neighbors.valid({}) and not Neighbors.valid([]) and not Neighbors.valid({"1":{}}),"legacy and malformed records")
 check(n.place(g,0)=="" and n.place(g,16)=="" and n.place(g,21)=="" and not n.has_memory(g,16),"unlisted people")
 for id in range(1,21):
  if id==16:continue
  var plan=n.catalog[str(id)].agenda
  for day in [1,5,6,7,8]:
   g.s.day=day
   for pair in [[480.,0],[719.99,0],[720.,1],[1079.99,1],[1080.,2],[1439.,2]]:
    g.s.time=pair[0]
    var entry=plan[pair[1]+(3 if day in [6,7] else 0)]
    check(n.place(g,id)==entry[0] and n.activity(g,id)==entry[1] and g.Life.KEY.has(entry[0]),"timetable "+str(id))
 g.s.day=before.day
 g.s.time=before.time
 check(before==g.s,"reading agenda has no cost")
 n.profile(g,16)
 check(g.page=="","Ruby has her own entry")

func first_visit():
 g.s.pace=false
 n.profile(g,1)
 check(g.page==n.PAGE and n.mode=="profile" and not g.s.extensions.has("neighbors"),"Mia's profile")
 await snap("profile")
 await tap("listen")
 await tap("cn")
 await tap("cn")
 await tap("go")
 await walk(0)
 check(n.mode=="ask" and n.topic=="foam","first question")
 await snap("choice")
 await tap("audio")
 await tap("cn")
 await tap("hear:0")
 await tap("hear:1")
 var before=g.s.duplicate(true)
 await tap("choose:0")
 g.activate(C+"choose:1")
 check(g.s.xp==before.xp+5 and g.sim.greet(1)==3 and g.s.time==before.time+10 and g.s.cash==before.cash and n.fresh,"first answer paid once")
 check(events.size()==1 and events[0][0]=="cafe" and events[0][1]=={"who":1,"topic":"foam","path":"a","first":true},"event payload")
 await snap("reply")
 await tap("mine")
 await tap("question")
 await tap("listen")
 await tap("finish")
 await snap("today")
 before=g.s.duplicate(true)
 g.activate(C+"go")
 check(n.mode=="profile","no second meeting on same day")
 await tap("replay")
 await tap("mine")
 await tap("back")
 await tap("close")
 check(g.s==before and g.page=="site" and n.stage.viewport==null and root.get_camera_3d()==g.cam,"back from replay")
 g.sim.local=false
 var saved=g.Life.new(true,slot)
 saved.local=false
 check(not saved.fallback and saved.s.extensions.neighbors==JSON.parse_string(JSON.stringify(before.extensions.neighbors)) and saved.valid(saved.s),"round trip")
 g.sim=saved
 g.s=saved.s
 check(saved.sleep_at(3) and n.has_memory(g,1) and n.echo(g)==n.catalog["1"].events.foam.a.after,"next morning")
 g.s.recall=true
 n.profile(g,1)
 await snap("memory")
 await tap("listen")
 await tap("go")
 check(n.topic=="menu" and n.mode=="ask" and n.hidden,"new question in place")
 g.activate(C+"choose:1")
 check(g.s.xp==before.xp and n.mode=="ask","hidden choices ignored")
 await tap("show")
 await tap("choose:1")
 check(g.s.xp==before.xp+5 and not n.has_memory(g,1) and n.path=="b","second day")
 await tap("back")
 await tap("back")
 g.s.recall=false
 var record=g.s.extensions.neighbors
 check(Neighbors.valid(record),"live record valid")
 check(not Neighbors.valid(record,g.s.day-1),"future interaction rejected")
 for bad in [["topic","missing"],["path","c"],["day",-1],["visits",1],["saved",[]],["saved",{"menu.c":1}]]:
  var corrupt=record.duplicate(true)
  corrupt["1"][bad[0]]=bad[1]
  check(not Neighbors.valid(corrupt),"invalid "+bad[0])

func everyone():
 var before=events.size()
 var branches=0
 for id in range(1,21):
  if id==16:continue
  var sim=g.Life.new(false)
  g.sim=sim
  g.s=sim.s
  g.s.pace=false
  var keys=n.catalog[str(id)].events.keys()
  var rounds=keys.size()*2
  for j in rounds+1:
   g.s.day=j+1
   var venue=g.Life.KEY.find(n.place(g,id))
   if venue!=g.room:g.enter(venue)
   n.profile(g,id)
   if j>0:
    var last=keys[(j-1)%keys.size()]
    var path="a" if j<=keys.size() else "b"
    check(n.has_memory(g,id) and n.prompt(g)==n.catalog[str(id)].events[last][path].after,"choice-specific memory "+str(id))
   g.activate(C+"go")
   check(n.mode=="ask" and n.topic==keys[j%keys.size()],"topic rotation")
   g.activate(C+("choose:1" if j>=keys.size() and j<rounds else "choose:0"))
   check(n.mode=="result" and n.fresh==(j<rounds),"first time per branch")
   check(g.s.xp==mini(rounds,j+1)*5 and g.sim.greet(id)==mini(rounds,j+1)*3,"no duplicate rewards")
   check(Neighbors.valid(JSON.parse_string(JSON.stringify(g.s.extensions.neighbors))),"round trip "+str(id))
   branches+=1
   g.back()
   g.back()
  await process_frame
 check(events.size()==before+branches,"one event per visit")
 g.s.day+=1
 g.s.time=1430
 n.profile(g,20)
 g.activate(C+"go")
 check(n.mode=="profile" and not n.finished(g),"no time")
 g.back()
 g.s.time=480
 g.s.extensions.deliveries={"record":{"school_snack":{"day":g.s.day-1,"visits":1}}}
 n.profile(g,7)
 check(n.has_memory(g,7) and n.echo(g)==n.deliveries.school_snack.thanks,"delivery follow-up")
 g.back()
 g.s.time=715.
 g.s.day=8
 g.enter(0)
 n.profile(g,1)
 g.activate(C+"go")
 g.activate(C+"choose:1")
 check(n.mode=="result" and n.stage.stage_place=="cafe" and n.place(g,1)=="market","change of schedule during chat")
 g.back()
 check(n.stage.stage_place=="market","new location in profile")
 g.back()

func run():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 slot="user://qa-neighbors-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
 for suffix in ["",".bak",".writing"]:
  if FileAccess.file_exists(slot+suffix):
   quit(2)
   return
 visual="--visual" in OS.get_cmdline_user_args()
 g=load("res://main.tscn").instantiate()
 root.add_child(g)
 g.set_process(false)
 g.set_process_input(false)
 g.sim.path=slot
 g.sim.local=true
 g._process(.05)
 var entry=g.venues.screen_for(Neighbors.PAGE)
 if entry.is_empty():
  printerr("FAIL missing neighbors registration")
  quit(1)
  return
 n=entry.run.get_object()
 g.venues.occurred.connect(record)
 timetable()
 await first_visit()
 if errors==0:await everyone()
 g.sim.local=false
 for suffix in ["",".bak",".writing"]:
  if FileAccess.file_exists(slot+suffix):DirAccess.open("user://").remove(slot+suffix)
 print("Neighbor tests: ",checks," checks, ",taps," taps, failures=",errors)
 quit(mini(1,errors))
