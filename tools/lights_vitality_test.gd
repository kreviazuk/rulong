extends SceneTree

const Life=preload("res://scripts/life.gd")
const V=Life.Lights.Vitality
const Work=V.Work
const UI=V.UI
const Desk=preload("res://scripts/features/lights/desk.gd")
const Legacy=preload("res://scripts/features/daily_legacy.gd")
const Family=preload("res://scripts/features/lights/hearth_3d_family.gd")
var h=Desk.new()
var sim
var tested=0
var failed=0

class Canvas:
 func draw_string(_font,_pos,_value,_align,_width,_px,_color):pass
 func draw_rect(_rect,_color):pass
 func draw_circle(_xy,_r,_color,_fill,_width,_smooth):pass
 func draw_colored_polygon(_path,_color):pass
 func draw_style_box(_style,_rect):pass
 func draw_line(_a,_b,_color,_size,_smooth):pass
 func draw_texture_rect_region(_t,_r,_src):pass

func check(ok,text):
 tested+=1
 if not ok:
  failed+=1
  printerr("FAILED ",text,"  ·  ",h.message)
 return ok

func fresh():
 sim=Life.new(false)
 check(sim.choose_start("solo"),"solo")
 check(V.read(sim.s).is_empty() and V.illness(sim.s)==0 and V.job(sim.s)=="","read only")
 h.ui=Canvas.new()
 h.open(sim,"vitality",V)
 check(sim.valid(sim.s),"opened")

func tap(r):
 h.event("down",r.get_center())
 h.event("up",r.get_center())
 h.step(.05)
 h.game.draw(h)
 check(sim.valid(sim.s),"valid tap "+str(r.position))
 check(sim.valid(JSON.parse_string(JSON.stringify(sim.s))),"valid JSON "+str(r.position))

func day():
 check(sim.sleep_at(3),"advance")
 check(h.data.day==sim.s.day and sim.valid(sim.s),"valid morning")
 var before=sim.s.duplicate(true)
 V.overnight(sim)
 check(sim.s==before,"idempotent")

func training():
 fresh()
 var b=h.data.body
 check(b.build==50 and b.muscle==25,"initial body")
 tap(UI.ROUTINE)
 for i in 3:
  if i:day()
  tap(UI.act_at(0))
  check(b.met and b.streak==i+1 and b.sessions==1,"daily goal")
 check(sim.s.xp==15 and b.build==24,"streak and body")
 tap(UI.act_at(1))
 tap(UI.act_at(1))
 var prev=sim.s.duplicate(true)
 tap(UI.act_at(0))
 check(prev==sim.s,"no fourth workout")
 tap(UI.act_at(2))
 check(b.meals==1 and b.build>24,"meal")
 tap(UI.act_at(3))
 check(b.meals==2 and sim.s.cash==486,"soups and picnic")
 var c=b.build
 sim.Daily.benefit(sim,{"hunger":55})
 check(b.build>c and b.meals==3,"normal food changes appearance")
 day()
 sim.Daily.benefit(sim,{},"sport")
 check(b.sessions==1,"home or walking activity")
 V.home(sim,"p1","rest",{})
 check(not b.rests,"partner doesn't change adult body")
 V.home(sim,"me","rest",{})
 check(b.rests==1,"player naps")
 check(V.trigger(sim,"sick") and V.illness(sim.s)==2 and V.notice(sim.s)=="Sick","cold")
 prev=sim.s.duplicate(true)
 tap(UI.act_at(1))
 check(prev==sim.s and not V.trigger(sim,"sick"),"no training with cold")
 tap(UI.act_at(4))
 check(b.sick==1 and b.care==sim.s.day,"nap shortens recovery once")
 tap(UI.act_at(5))
 check(not b.sick and b.cause==0 and sim.s.cash==471,"clinic")
 for i in 5:V.trigger(sim,"stress")
 day()
 check(b.sick==3 and b.cause==3 and sim.s.energy==78,"burnout")
 V.trigger(sim,"rest")
 V.trigger(sim,"rest")
 check(b.sick==2,"one recovery per day")
 day()
 day()
 check(not b.sick and not b.streak,"recovered")
 b.stress=0
 b.sessions=3
 b.stress=70
 day()
 check(b.cause==2,"strain")
 sim.s.cash=0
 prev=sim.s.duplicate(true)
 tap(UI.act_at(5))
 check(sim.s==prev,"no free paid treatment")
 sim.s.time=1430
 prev=sim.s.duplicate(true)
 tap(UI.act_at(4))
 check(sim.s==prev,"no midnight rollover")
 sim.s.day=100
 sim.s.time=480
 check(sim.Daily.age(sim.s)>=60 and h.game.exercise_cost(h,1)>=12,"aging")
 h.game.draw(h)
 var room=Node3D.new()
 root.add_child(room)
 var actor=Family.new()._new_actor(room,{"age":75,"id":0,"key":"me"},[0,0,0,0]).actor
 b.muscle=90
 b.build=70
 V.Body.fit(actor,b)
 var x=actor.rig.get_bone_pose_scale(actor.bone[0]).x
 var y=actor.rig.get_bone_pose_scale(actor.bone[1]).x
 check(x>1.1 and is_equal_approx(x*y,1.) and actor.rig.get_bone_pose_scale(actor.bone[8]).x>1.15,"body rig")
 room.free()

func workplace():
 for k in Work.KEYS:
  fresh()
  tap(UI.tab_at(1))
  tap(UI.job_at(Work.KEYS.find(k)))
  tap(UI.meet_at(1))
  var o=Work.read(sim.s,k)
  var coworker=Work.PEOPLE[k][1]
  check(o.team==50 and sim.greet(coworker)==2,"lunch "+k)
  var before=sim.s.duplicate(true)
  tap(UI.meet_at(1))
  tap(UI.LEFT)
  check(sim.s==before and not sim.careers.hired(k),"meeting cap and referral gate")
  day()
  tap(UI.meet_at(1))
  tap(UI.LEFT)
  check(sim.careers.hired(k) and V.job(sim.s)==k,"referral "+k)
  tap(UI.RIGHT)
  check(h.game.tab==2,"project")
  tap(UI.LEFT)
  check(o.due==4 and o.style==1,"deadline")
  for j in 2:
   var pay=sim.careers.finish(sim,k,3,3)
   check(pay.job==k and o.shifts==j+1 and sim.valid(sim.s),"shift "+k)
   if j==0:
    var points=o.score
    tap(UI.LEFT)
    check(o.choice==1 and o.score>points and Work.choose(sim,k,false)=="","shared project choice "+k)
  var base=sim.careers.base(k)
  var cash=sim.s.cash
  tap(UI.LEFT)
  check(o.rank==1 and o.wins==1 and not o.due and sim.s.cash==cash+45 and sim.careers.base(k)==base+6,"promotion "+k)
  tap(UI.LEFT)
  check(not o.due and sim.s.cash==cash+45,"no duplicate")
  day()
  tap(UI.RIGHT)
  check(o.due and o.style==2,"solo project")
  sim.careers.finish(sim,k,3,3)
  tap(UI.RIGHT)
  check(o.choice==2,"solo project choice")
  sim.careers.finish(sim,k,3,3)
  tap(UI.RIGHT)
  check(o.wins==2 and o.rank==2,"solo victory")
  if k=="barista":check(sim.CafePaths.choose(sim,"lab"),"specialization")
  tap(UI.tab_at(1))
  tap(UI.LEFT)
  check(h.game.confirm and sim.careers.hired(k),"resign requires confirmation")
  tap(UI.NO)
  check(not h.game.confirm and sim.careers.hired(k),"cancel")
  tap(UI.LEFT)
  tap(UI.YES)
  check(not sim.careers.hired(k) and o.status==1 and V.job(sim.s)=="","resign")
  if k=="barista":check(not sim.CafePaths.unlocked(sim) and sim.CafePaths.valid(sim.s),"archived cafe path")
  check(sim.careers.finish(sim,k,3,3).is_empty() and not sim.careers.can_assess(sim,k),"contract required")
  day()
  check(sim.hire(k) and o.status==0 and sim.careers.record(k).shifts==4,"return")
  check(sim.careers.base(k)==int(sim.careers.jobs[k].base)+28+14 and sim.valid(sim.s),"pay preserved")
  if k=="barista":check(sim.CafePaths.unlocked(sim),"cafe path resumes")
  check(V.trigger(sim,"warning") and o.warning,"warning")
  tap(UI.meet_at(0))
  check(not o.warning,"appeal")
  check(V.trigger(sim,"warning"),"new review")
  V.Body.recover(sim,3)
  var energy=sim.s.energy
  check(V.trigger(sim,"sick"),"caught cold at work")
  sim.careers.finish(sim,k,3,3)
  check(sim.s.energy==energy-12-24 and not o.warning,"shift cost and review")
  tap(UI.tab_at(3))
  tap(UI.RIGHT)
  check(h.game.offset==6,"older events")
  tap(UI.LEFT)
  check(h.game.offset==0,"more recent")
  check(sim.valid(sim.s),"valid career "+k)

func consequences():
 fresh()
 sim.hire("hotel")
 sim.hire("taxi")
 check(V.job(sim.s)=="taxi" and V.trigger(sim,"layoff"),"story layoff")
 check(V.job(sim.s)=="hotel" and sim.careers.current()=="hotel" and not sim.careers.hired("taxi"),"existing backup contract")
 check(Work.begin(sim,"hotel",1),"new project")
 for i in 2:day()
 h.open(sim,"vitality",V)
 check(V.notice(sim.s)=="Pitch due" and h.game.tab==2 and h.game.key=="hotel","urgent pitch")
 day()
 var o=Work.read(sim.s,"hotel")
 h.open(sim,"vitality",V)
 check(V.notice(sim.s)=="Job at risk" and h.game.tab==1,"urgent review")
 check(o.lost==1 and o.warning==6 and o.due==0,"missed deadline")
 for i in 3:day()
 check(o.status==2 and V.job(sim.s)=="" and not V.trigger(sim,"warning"),"dismissal")
 check(sim.hire("developer"),"unrelated team")
 check(Work.begin(sim,"developer",1),"new team")
 sim.s.time=820
 for i in 2:sim.careers.finish(sim,"developer",0,3)
 var dev=Work.read(sim.s,"developer")
 check(dev.warning>0 and dev.score<dev.other,"late shifts and low performance")
 Work.pitch(sim,"developer",false)
 check(dev.lost==1 and not dev.rank,"rival wins")
 day()
 check(Work.meet(sim,"developer",2)!="" and dev.rival>30,"truce")
 sim.s.day=110
 check(Legacy.inherit_home(sim),"inherit")
 check(V.body(sim.s)==V.Body.initial() and Work.former(sim.s,"hotel") and not Work.read(sim.s,"developer").warning,"contracts stay, personal effects reset")
 check(sim.valid(sim.s) and sim.Daily.read(sim.s).archive[-1].memories.lights.has("vitality"),"archive")

func persistence():
 fresh()
 sim.hire("barista")
 check(Work.begin(sim,"barista",2),"project started")
 sim.shift(3,3)
 var good=JSON.parse_string(JSON.stringify(sim.s))
 check(sim.valid(good),"valid mid-project")
 for field in V.create(1):
  var invalid=good.duplicate(true)
  invalid.extensions.lights.vitality.erase(field)
  check(not sim.valid(invalid),"missing "+field)
 for field in V.Body.initial():
  var invalid=good.duplicate(true)
  V.body(invalid)[field]=null
  check(not sim.valid(invalid),"damaged body "+field)
 for field in Work.fresh():
  var invalid=good.duplicate(true)
  Work.read(invalid,"barista")[field]=-1
  check(not sim.valid(invalid),"damaged contract "+field)
 for i in 36:V.Body.log_entry(sim,"Work note "+str(i))
 check(h.data.notes.size()==24 and sim.valid(sim.s),"bounded notes")
 var slot="user://qa-health-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
 sim.local=true
 sim.path=slot
 sim.save()
 var again=Life.new(true,slot)
 check(again.source=="primary" and Work.read(again.s,"barista").shifts==1,"resume project")
 sim.save()
 var f=FileAccess.open(slot,FileAccess.WRITE)
 f.store_string(JSON.stringify({"state":sim.s,"version":1}).replace('"muscle":25','"muscle":-100'))
 f.close()
 var backup=Life.new(true,slot)
 check(backup.source=="backup" and backup.fallback and backup.valid(backup.s),"backup recovery")
 var dir=DirAccess.open("user://")
 for ext in ["",".bak"]:dir.remove(slot+ext)

func _init():run.call_deferred()

func run():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 training()
 workplace()
 consequences()
 persistence()
 print("Health and careers: ",tested," checks, failures=",failed)
 quit(1 if failed else 0)
