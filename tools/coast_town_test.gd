extends SceneTree
# Run with -- --smoke --coast. Add --visual for screenshots from the actual viewport.
const C="screen/coast/"
const OUT="res://output/coast_019/game/"
const Data=preload("res://scripts/features/coast_stories.gd")
const Events=preload("res://scripts/features/coast_events.gd")
const Route=preload("res://scripts/features/coast_route.gd")
const Junction=preload("res://scripts/features/coast_junction.gd")
const Learning=preload("res://scripts/features/learning_book.gd")
const SUFFIXES=["",".bak",".writing"]
var g
var f
var slot=""
var visual=false
var failed=0
var checks=0
var picked=[]
var recorded=[]
var initial=[]

func _init():run.call_deferred()

func check(ok,label):
 checks+=1
 if not ok:
  failed+=1
  printerr("FAIL ",label," / ",g.page," / ",f.mode)
 return ok

func frame():
 g._process(.05)
 await process_frame
 RenderingServer.force_draw(false)

func snap(label):
 if not visual:return
 await frame()
 var image=root.get_texture().get_image()
 check(image!=null and image.save_png(OUT+label+".png")==OK,"capture "+label)

func tap(cmd):
 await frame()
 for button in g.hitboxes:
  if button[1]!=cmd:continue
  var p=button[0].get_center()
  if not check(g.get_hit(p)==cmd and Rect2(Vector2.ZERO,g.view).encloses(button[0]),cmd+" reachable"):return false
  for down in [true,false]:
   var event=InputEventScreenTouch.new()
   event.index=1
   event.position=p
   event.pressed=down
   g._input(event)
  return true
 return check(false,cmd+" missing")

func inventory(s):
 return [s.home.duplicate(),s.cash,s.bank,s.bread,s.coffee,s.meals,s.flowers]

func rewards():
 return [Events.count(g.s),Learning.count_all(g.s),g.s.xp,g.s.kid]

func saved_count(n):
 var saved=g.Life.new(true,slot)
 check(not saved.fallback and saved.valid(saved.s),"save validation "+str(n))
 check(inventory(saved.s)==initial,"town spawn and inventory "+str(n))
 check(Events.count(saved.s)==n and Learning.count_all(saved.s)==n,"saved stories and expressions "+str(n))
 for i in Data.EVENTS.size():
  if not Events.found(g.s,i):continue
  var item=Data.EVENTS[i]
  var row=Learning.row(saved.s,"coast-"+item.id)
  check(Events.found(saved.s,i) and row.size()>=2 and row[0]==item.answer and row[1]==item.meaning,"saved bilingual reply "+item.id)

func catalog():
 var ids={}
 var answers={}
 if not check(Data.PEOPLE.size()==3 and Data.EVENTS.size()==12,"three residents and twelve stories"):return
 for i in 12:
  var row=Data.EVENTS[i]
  check(row.who==floori(i/4.) and row["when"]==["any","morning","evening","rain"][i%4],"schedule "+row.id)
  check(not ids.has(row.id) and row.id!="" and not answers.has(row.answer),"unique story and answer "+row.id)
  ids[row.id]=true
  answers[row.answer]=true
  check(row.ask!="" and row.zh!="" and row.meaning!="" and row.thanks!="" and row.thanks_zh!="","bilingual content "+row.id)
  check(row.others.size()==2 and row.others[0]!=row.others[1] and row.answer not in row.others,"two distinct distractors "+row.id)
 var incomplete={"day":3,"extensions":{"streetlife":{}}}
 for day in [-1,0,4,"3",null]:
  incomplete.extensions.streetlife[Data.EVENTS[0].id]=day
  check(not Events.found(incomplete,0) and Events.best_new(incomplete,0)==0,"invalid day "+str(day))
 check(not Events.found(g.s,-1) and not Events.found(g.s,12),"invalid index")

# Exercise every collection mask, then randomized transitions, with a private seed.
func check_selection():
 var rng: RandomNumberGenerator = RandomNumberGenerator.new()
 rng.seed = 20250451
 var pool_ok: bool = true
 var repeat_ok: bool = true
 var immut_ok: bool = true
 for who in range(3):
  for hour in range(3):
   for raining in [false, true]:
    var last_idx: int = -1
    for step in range(24):
     var sl: Dictionary = {}
     var elig: Array[int] = []
     var unseen: Array[int] = []
     var mask: int = step if step < 16 else rng.randi_range(0, 15)
     for b in range(4):
      var i: int = who * 4 + b
      var ev: Dictionary = Data.EVENTS[i]
      var id: String = String(ev["id"])
      if (mask & (1 << b)) != 0:
       sl[id] = 1
      var w: String = String(ev["when"])
      if w == "any" or (w == "morning" and hour == 0) or (w == "evening" and hour > 0) or (w == "rain" and raining):
       elig.append(i)
       if not sl.has(id):
        unseen.append(i)
     var state: Dictionary = {"day": 4, "extensions": {}} if step == 0 else {"day": 4, "extensions": {"streetlife": sl}}
     var original = state.duplicate(true)
     var idx: int = Events.choose(state, who, hour, raining, last_idx, rng)
     var pool: Array[int] = unseen if not unseen.is_empty() else elig
     immut_ok = immut_ok and state == original
     pool_ok = pool_ok and pool.has(idx)
     repeat_ok = repeat_ok and (pool.size() <= 1 or idx != last_idx)
     last_idx = idx
 var empty = {"day": 4, "extensions": {}}
 var oob_ok = Events.choose(empty, -1, 0, false, -1, rng) == -1 and Events.choose(empty, 3, 0, false, -1, rng) == -1
 var r1: RandomNumberGenerator = RandomNumberGenerator.new()
 var r2: RandomNumberGenerator = RandomNumberGenerator.new()
 r1.seed = 9001
 r2.seed = 9001
 var repro_ok: bool = true
 for k in range(12):
  var first = Events.choose(empty, k % 3, k % 3, (k & 1) == 1, -1, r1)
  var second = Events.choose(empty, k % 3, k % 3, (k & 1) == 1, -1, r2)
  if first != second:repro_ok = false
 check(pool_ok and repeat_ok, "selection obeys eligibility, prefers new, avoids repeats")
 check(immut_ok and oob_ok, "selection preserves state and rejects out-of-range person")
 check(repro_ok, "selection is reproducible for identical RNG seeds")

func routes():
 var areas=[Rect2(8.33,-10.8,1.88,15.7),Rect2(8.35,-53.,1.38,20.),Rect2(-8.93,-30.,1.17,12.)]
 for who in 3:
  var r=Route.new()
  r.setup(who,1,480.,false)
  var start=r.pos
  if who==0:check(start.is_equal_approx(Vector2(9.82,-1.95)),"first morning at the cafe")
  var range_ok=true
  var moved=false
  var paused=false
  var labels={}
  var limit=areas[who].grow(.002)
  for step in 1200:
   var before=r.pos
   var minutes=[480.,810.,1110.,1230.][floori(step/300.)]
   r.advance(.05,1 if step<900 else 2,minutes,step>=900,Vector2(2,2),Vector2(3,2),false)
   if not limit.has_point(r.pos) or not is_finite(r.yaw) or r.pos.distance_to(before)>.081:range_ok=false
   if r.pos.distance_to(start)>.5:moved=true
   if not r.walking and r.gesture!="walk":paused=true
   if not r.activity.is_empty():labels[r.activity]=true
  check(range_ok,"continuous sidewalk route "+str(who))
  check(moved and paused and labels.size()>=2,"walk and pause across times of day "+str(who))
  var old=r.pos
  for step in 30:r.advance(.05,2,1230.,true,old+Vector2.RIGHT,old+Vector2(1.,.9),true)
  check(r.pos.is_equal_approx(old) and not r.walking,"resident waits during conversation "+str(who))

func signals():
 # Isolate each signal interlock from traffic density or initial car positions.
 var j=Junction.new()
 check(j.phase==Junction.GREEN and j.light()==0 and not j.may_start(),"initial vehicle green")
 j.request_walk()
 j.request_walk()
 for i in 100:
  if j.phase==Junction.AMBER:break
  j.advance(.05,false,false,false)
 check(j.phase==Junction.AMBER and j.light()==1,"request progresses to amber")
 check(j.must_stop(18.,6.) and not j.must_stop(1.,8.) and not j.must_stop(-.1,1.),"amber braking distance")
 for i in 120:j.advance(.05,true,false,false)
 check(j.phase==Junction.CLEAR and not j.may_start() and j.light()==2,"car on stripes holds clearance")
 check(j.must_stop(.5,2.) and not j.must_stop(-.01,2.),"red respects committed cars")
 for i in 60:
  if j.may_start():break
  j.advance(.05,false,false,false)
 check(j.may_start() and j.phase==Junction.WALK and j.light()==2,"walk after clearance")
 for i in 60:
  j.request_walk()
  j.advance(.05,false,true,false)
 check(not j.may_start() and j.seconds_left()>=0,"late start rejected despite repeated requests")
 for i in 220:j.advance(.05,false,true,false)
 check(j.phase==Junction.FINISH and j.light()==2 and not j.may_start(),"family still in road holds red")
 j.request_walk()
 for i in 150:
  if j.may_start():break
  j.advance(.05,false,false,false)
 check(j.may_start(),"queued request honored after family leaves")
 var automatic=Junction.new()
 for i in 1000:automatic.advance(.05,false,false,true)
 check(automatic.cycles>0,"automatic night cycle")

func meet(who):
 var person=Data.PEOPLE[who].id
 var before=rewards()
 if not (await tap(C+"people")):return false
 if not check(f.mode=="people","residents panel"):return false
 if who==0:await snap("people")
 if not (await tap(C+"visit:"+str(who))):return false
 if not check(f.mode=="walk","visit "+person):return false
 for i in 5:g._process(.05)
 await snap("visit_"+person)
 if not (await tap(C+"meet:"+str(who))):return false
 var t=f.town
 if not check(f.mode=="meet" and t.who==who and t.event in range(12),"meet "+person):return false
 var event_id=t.event
 var row=Data.EVENTS[event_id]
 var choices=t.options.duplicate()
 choices.sort()
 if not check(row.who==who and choices==[0,1,2],"one correct response "+person):return false
 var pos=t.paths[who].pos
 for i in 15:g._process(.05)
 check(t.paths[who].pos.is_equal_approx(pos),"conversation pauses "+person)
 await snap("meet_"+person)
 if not (await tap(C+"listen")):return false
 check(t.event==event_id and rewards()==before,"listen without reward")
 var right=t.options.find(0)
 var miss=(right+1)%3
 if not (await tap(C+"pick:"+str(miss))):return false
 check(f.mode=="meet" and t.wrong==miss and rewards()==before and not Events.found(g.s,event_id),"wrong choice "+person)
 if not (await tap(C+"pick:"+str(right))):return false
 if not check(f.mode=="heard" and Events.found(g.s,event_id),"complete "+row.id):return false
 picked.append(event_id)
 check(recorded.size()==picked.size() and recorded.back().id==row.id and recorded.back().resident==person,"first encounter event "+person)
 var after=rewards()
 check(after[0]==before[0]+1 and after[1]==before[1]+1 and Events.count(g.s,who)==1,"new story and one expression "+person)
 g.activate(C+"pick:"+str(right))
 check(rewards()==after and not Events.complete(g,event_id),"stale reply ignored "+person)
 saved_count(picked.size())
 if who==0:await snap("heard")
 g.back()
 return check(f.mode=="walk","return from conversation "+person)

func recall(reentry=false):
 var before=rewards()
 if not (await tap(C+"people")):return false
 if not reentry:await snap("memories")
 if not (await tap(C+"recall:"+str(picked[0]))):return false
 check(f.mode=="heard" and f.town.event==picked[0],"read collected story")
 if not reentry:await snap("recall")
 for action in ["question","listen","thanks"]:
  if not (await tap(C+action)):return false
 g.back()
 if not check(f.mode=="people" and rewards()==before,"recall returns to collection without reward"):return false
 g.back()
 return check(f.mode=="walk","close collection")

func across(to_west):
 var traffic=f.stage.traffic
 var j=traffic.junction
 var start=f.point
 var side="west" if to_west else "east"
 if not (await tap(C+"cross")):return false
 if not check(f.mode in ["wait","cross"],"crossing requested "+side):return false
 var saw_cross=false
 var safe=true
 var took_picture=false
 var checked_lanes=[false,false]
 for step in 700:
  if f.mode=="walk":break
  g._process(.05)
  if f.mode=="wait":
   if absf(f.point.x)<6.45:safe=false
  if f.mode=="cross":
   saw_cross=true
   if j.light()!=2 or traffic.blocks(f.point):safe=false
   if absf(f.point.x)<6.45 and absf(f.point.y+29.)>1.45:safe=false
   if not took_picture and absf(f.point.x)<2.5:
    took_picture=true
    await snap("cross_"+side)
  if j.phase in [Junction.WALK,Junction.FINISH]:
   for car in traffic.cars:
    if car.direction==0.:continue
    checked_lanes[0 if car.direction<0. else 1]=true
    if absf(car.body.position.z+29.)<car.half.y+1.42:safe=false
 check(safe and not (false in checked_lanes),"clear stripes and red for both directions "+side)
 if not check(saw_cross and f.mode=="walk" and f.point.distance_to(start)>13.,"complete automatic crossing "+side):return false
 return check(f.point.x< -6.5 if to_west else f.point.x>6.5,"arrive on "+side+" pavement")

func crossing():
 var old_stage=f.stage.get_instance_id()
 if not (await tap(C+"menu")):return false
 if not (await tap(C+("level:2" if visual else "level:0"))):return false
 check(f.stage.get_instance_id()!=old_stage and f.town.paths.size()==3,"rebuild with residents")
 if not (await tap(C+"stop:1")):return false
 if not check(f.mode=="walk" and f.point.x>6.5,"crossing arrival"):return false
 await snap("intersection")
 if not (await tap(C+"cross")):return false
 if not check(f.mode=="wait","wait during vehicle green"):return false
 await snap("wait")
 g.back()
 if not check(f.mode=="walk" and f.point.x>6.5,"back cancels waiting at curb"):return false
 if not (await across(true)):return false
 await snap("other_side")
 if not (await across(false)):return false
 check(Events.count(g.s)==3,"progress retained across rebuild and crossing")
 return true

func collection():
 # Pre-learn one response to cover event saves when English was already known.
 var next=Events.best_new(g.s,0)
 if not check(next in range(4),"available new story"):return
 var row=Data.EVENTS[next]
 check(g.venues.learning.earn(g,"coast-"+row.id,row.answer,row.meaning),"prelearn one response")
 check(Events.complete(g,next),"record story with known response")
 saved_count(4)
 for i in 12:
  if not Events.found(g.s,i):check(Events.complete(g,i),"collect remaining story "+str(i))
 saved_count(12)
 var before=rewards()
 var days=g.s.extensions.streetlife.duplicate()
 g.s.day+=1
 for i in 12:check(not Events.complete(g,i),"review does not repay "+str(i))
 check(g.s.extensions.streetlife==days and rewards()==before,"original dates and total preserved")
 for who in 3:
  check(Events.count(g.s,who)==4 and Events.best_new(g.s,who)==-1,"all four stories per person")
 g.s.day-=1

func tour():
 var town_pos=g.pos
 if not (await tap("quick:coast")):return false
 if not check(f.mode=="walk" and f.active and f.town.paths.size()==3,"coast with three residents"):return false
 var starts=[]
 for path in f.town.paths:starts.append(path.pos)
 var moved=[false,false,false]
 for step in 280:
  g._process(.05)
  for i in 3:
   if starts[i].distance_to(f.town.paths[i].pos)>.15:moved[i]=true
 check(not (false in moved),"visible residents move without player input")
 check(not g.s.extensions.has("streetlife"),"watching residents does not create progress")
 for who in 3:
  if who>0:
   if not (await tap(C+"menu")):return false
   if not (await tap(C+"light:"+str(who))):return false
  if not (await meet(who)):return false
 if not (await recall()):return false
 if not (await tap(C+"menu")):return false
 if not (await tap(C+"light:0")):return false
 if not (await crossing()):return false
 g.back()
 if not check(g.page=="" and not f.active and g.pos==town_pos and not root.disable_3d,"return to town"):return false
 if not (await tap("quick:coast")):return false
 if not (await recall(true)):return false
 g.back()
 collection()
 return true

func run():
 var args=OS.get_cmdline_user_args()
 if "--smoke" not in args or ("--coast" not in args and not OS.has_feature("coast")):
  quit(2)
  return
 visual="--visual" in args
 if visual:DirAccess.make_dir_recursive_absolute(ProjectSettings.globalize_path(OUT))
 slot="user://qa-town-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
 for suffix in SUFFIXES:
  if FileAccess.file_exists(slot+suffix):
   quit(2)
   return
 g=load("res://main.tscn").instantiate()
 root.add_child(g)
 g.set_process(false)
 g.set_process_input(false)
 f=g.venues.coast
 if not g.testing or g.sim.local or f==null:
  quit(2)
  return
 g.venues.occurred.connect(func(_game,_place,kind,details):
  if kind=="coast_encounter":recorded.append(details))
 g.s.pace=false
 g.s.coffee=1
 g.s.bread=2
 initial=inventory(g.s)
 g.sim.path=slot
 g.sim.local=true
 g.sim.save()
 saved_count(0)
 catalog()
 check_selection()
 routes()
 signals()
 var done=await tour()
 check(done,"residents and crossing tour")
 if f.active:f.close(g)
 g.sim.local=false
 g.queue_free()
 for i in 2:await process_frame
 var dir=DirAccess.open("user://")
 for suffix in SUFFIXES:
  if FileAccess.file_exists(slot+suffix):dir.remove(slot+suffix)
 print("Coast town tests: ",checks," checks, failures=",failed)
 quit(mini(1,failed))
