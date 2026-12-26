extends "res://tools/lights_hearth_test.gd"

const T=Life.Lights.Town
const Cases=T.Cases
const V=Life.Lights.Vitality
const Bonds=Life.Lights.Bonds
const R=T.R
const Walk=Life.Lights.Walk
const Clock=preload("res://scripts/features/neighborhood_clock.gd")

func daily_rounds():
 fresh()
 var s=sim.s
 check(T.read(s).is_empty(),"no old save mutation")
 var d=T.open(sim)
 check(d.asked==s.day and d.slot==0 and d.events.size()==1,"day one")
 var who=int(d.invite.who)
 var start=d.duplicate(true)
 T.open(sim)
 check(d==start,"same period cannot reroll")
 T.reply(sim,"later")
 check(d.invite.later and sim.greet(who)==0,"promise")
 T.reply(sim,"join")
 check(not d.invite.is_empty(),"too early")
 sim.advance(300)
 for id in R.IDS:
  var p=T.person(d,id)
  check(p.action==1 and Clock.at({"s":s,"Life":Life},id)[0]==sim.KEY[p.at],"at work")
 sim.advance(240)
 T.reply(sim,"join")
 check(sim.greet(who)==3 and T.person(d,who).social==100,"kept promise")
 T.reply(sim,"join")
 check(sim.greet(who)==3,"cannot repeat")
 day()
 who=int(d.invite.who)
 T.reply(sim,"later")
 day()
 check(Bonds.person(s,who).grudge==4,"missed call changed sentiment")
 who=int(d.invite.who)
 T.reply(sim,"later")
 check(Walk.begin(sim,who,15,""),"accept walk")
 check(Walk.finish(sim,15,0,"","Shell").length()>0 and d.invite.is_empty(),"walk counted")
 var count=sim.greet(who)
 Walk.finish(sim,15,0,"","Shell")
 check(sim.greet(who)==count,"no duplicate walk reward")
 day()
 var town=R.world(s)
 var before=d.people.duplicate(true)
 town.on=false
 T.paused(sim)
 sim.advance(555)
 day()
 check(before==d.people and d.invite.is_empty(),"no simulation or broken plans while off")
 town.on=true
 town.day=s.day
 T.paused(sim)
 check(d.slot==0 and not d.invite.is_empty(),"resumed")
 var still=d.people.duplicate(true)
 for i in 4:
  town.on=not town.on
  T.paused(sim)
 check(d.people==still,"toggle cannot farm")
 sim.advance(720)
 day()
 for n in 64:
  if not d.events.is_empty():
   var events=Cases.ready(d,s.day)
   if not events.is_empty():Cases.decide(sim,d,events[0],n%2)
  if n%4==0:sim.advance(500)
  day()
  check(d.slot==0 and d.day==s.day and d.log.size()<=36 and d.events.size()<=6,"bounded timeline")
  persist()
 check(d.people.all(func(p):return p.wins>0),"every neighbor made independent progress")
 check(d.inherited,"inheritance came up")
 check(s.extensions.life_path.partner=="single","no forced family")

func all_options():
 for key in Cases.CASES:
  for option in (3 if Cases.EXTRA.has(key) else 2):
   fresh()
   var s=sim.s
   s.cash=500
   if key=="cuts":sim.hire("barista")
   var d=T.open(sim)
   d.events=[]
   if key=="terms":d.debt=96
   check(Cases.schedule(sim,d,key,1),"post "+key)
   check(not Cases.schedule(sim,d,key,1),"dedup "+key)
   var c=d.events[0]
   var a=Cases.choice(key,option)
   if option==2:
    var gate=Cases.EXTRA[key]
    check(not Cases.unlocked(sim,c) and Cases.restrict(sim,d,c,option)!="","earned choice locked")
    if gate[0]=="bond":sim.reward(1,gate[1])
    elif gate[0]=="team":
     V.state(sim)
     V.Work.state(sim,c.job).team=gate[1]
     V.trigger(sim,"warning")
    else:sim.Daily.benefit(sim,{},gate[0],25)
    check(Cases.unlocked(sim,c) and Cases.requirement(sim,c)!="","earned choice unlocked")
   var before=int(s.time)
   var funds=s.cash+s.bank
   var out=Cases.decide(sim,d,c,option)
   check(out.contains(a[6]) and not d.events.has(c),"resolve "+key+str(option))
   if a[4]=="transfer":check(not V.Work.read(s,c.job).warning and V.job(s)==c.job,"transfer keeps job")
   check(s.time==before+a[1] and s.cash+s.bank==funds+a[2],"cost "+key)
   if a[5]!="":
    check(d.events.size()==1 and d.events[0].key==a[5] and d.events[0].due==s.day+1,"next "+key)
    check(Cases.ready(d,s.day).is_empty() and Cases.restrict(sim,d,d.events[0],0)!="","not due")
   var stamp=JSON.stringify(s)
   Cases.decide(sim,d,c,option)
   check(JSON.stringify(s)==stamp,"no repeat "+key)
   persist()

func life_changes():
 fresh()
 sim.hire("barista")
 var d=T.open(sim)
 var s=sim.s
 d.events=[]
 Cases.schedule(sim,d,"cuts",3)
 Cases.decide(sim,d,d.events[0],1)
 check(V.job(s)=="" and s.cash==568,"layoff")
 day()
 Cases.decide(sim,d,d.events[0],0)
 check(V.job(s)=="cashier","new workplace")
 persist()
 fresh()
 s=sim.s
 s.cash=4
 d=T.open(sim)
 check(d.events[0].key=="bills","cash trouble")
 Cases.decide(sim,d,d.events[0],0)
 check(d.debt==96 and s.cash==84,"borrow")
 T.pay_debt(sim)
 check(d.debt==72 and s.cash==60,"pay part")
 day()
 Cases.decide(sim,d,d.events[0],1)
 check(d.trustee==3 and d.debt==0,"relief")
 for i in 3:Cases.receive(sim,d,25)
 check(d.trustee==0 and s.cash==60,"three payments")
 Cases.receive(sim,d,25)
 check(s.cash==85,"fresh start")
 persist()
 fresh()
 d=T.open(sim)
 sim.s.cash=0
 d.events=[]
 Cases.schedule(sim,d,"storm",1)
 var c=d.events[0]
 Cases.decide(sim,d,c,1)
 check(d.events.has(c) and sim.s.cash==0,"insufficient funds")
 sim.s.time=1435
 Cases.decide(sim,d,c,0)
 check(d.events.has(c) and sim.s.time==1435,"too late")

func fire():
 setup_solo()
 var s=sim.s
 var d=T.read(s)
 d.events.clear()
 s.meals=2
 world.plan.wear[1]=3
 check(perform(6,"bake"),"cake")
 check(d.events.size()==1 and d.events[0].key=="smoke","actual burnt meal triggered fire")
 check(not T.smoke(sim),"only one fire")
 restart()
 d=T.read(sim.s)
 var id=d.events[0].who
 Cases.decide(sim,d,d.events[0],0)
 check(world.plan.wear[1]==4 and Bonds.person(sim.s,id).grace>=5,"damage and trust")
 day()
 check(d.events[0].key=="supper" and d.events[0].who==id,"same helper")
 Cases.decide(sim,d,d.events[0],0)
 check(world.plan.wear[1]==0,"fixed")
 day()
 check(d.events[0].key=="recipe","third day")
 persist()
 V.trigger(sim,"sick")
 check(not world.queue(h,"me",43,"train"),"no home workout while sick")

func household_time():
 fresh()
 solo()
 if not couple():return
 sim.s.cash+=500
 day()
 open_house()
 purchase()
 var s=sim.s
 var d=h.data
 var p=d.actors.p20
 var before=s.duplicate(true)
 var other=Life.new(false)
 other.s.merge(before,true)
 sim.advance(660)
 for minutes in [120,180,120,120,120]:other.advance(minutes)
 check(T.read(s).people==T.read(other.s).people and R.world(s)==R.world(other.s),"fast forward equals separate hours")
 check(not d.log.is_empty() and p.needs!=House.DEFAULTS,"autonomous household while away")
 s.meals=2
 p.needs=[25,90,90,90,90,90]
 check(world.queue(h,"me",1,"1") and world.queue(h,"me",6,"3"),"reserved dinner")
 world.auto(h,"p20")
 check(not p.queue.is_empty() and p.queue[0][1]!="party","preserve reserved groceries")
 p.queue.clear()
 s.meals=1
 world.auto(h,"p20")
 check(p.queue.is_empty() or p.queue[0][1] not in ["party","3","6","bake","31"],"last serving reserved")
 var planned=d.actors.me.queue.duplicate(true)
 T.household(sim,T.read(s),5)
 check(d.actors.me.queue==planned and s.meals==1,"manual queue protected")
 day()
 world.prepare(h)
 var family=Bonds.family_state(s)
 var pact=Bonds.state(sim)
 pact.on=true
 pact.day=s.day
 family.chores[1]=0
 world.plan.clean=s.day-1
 Bonds.discuss(sim,20,0,1)
 check(not Bonds.council(s).is_empty(),"housework requested")
 check(perform(20,"tidy"),"clean using the 3D home")
 check(Bonds.council(s).get("done",false) and family.chores[1]==s.day,"chores shared by council and 3D room")
 day()
 check(Bonds.council(s).is_empty() and Bonds.person(s,20).log[0].text==Bonds.CLOSURES[1],"promise honored next day")
 persist()

func bad_records():
 fresh()
 var d=T.open(sim)
 var fields={"people":[],"events":[{"key":"nonsense","who":5,"due":1}],"log":[[16,1,"bad"]],
 "day":0,"slot":6,"last":16,"invite":{"goal":0,"later":false,"who":16},"fund":5,"debt":-1,"trustee":9,"inherited":1}
 for field in fields:
  var copy=sim.s.duplicate(true)
  copy.extensions.lights.stories[field]=fields[field]
  check(not sim.valid(copy),"reject "+field)
 for i in T.SCHEDULE_FIELDS.size():
  var bad=d.duplicate(true)
  bad.people[0][T.SCHEDULE_FIELDS[i]]=T.LIMITS[i]+1
  check(not T.valid(bad,sim.s),"reject bad actor")
 var slot="user://qa-town-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
 sim.local=true
 sim.path=slot
 sim.save()
 sim.save()
 var file=FileAccess.open(slot,FileAccess.WRITE)
 d.events[0].who=16
 file.store_string(JSON.stringify({"version":1,"state":sim.s}))
 file.close()
 var loaded=Life.new(true,slot,true)
 check(loaded.source=="backup" and loaded.valid(loaded.s),"bad primary falls back")
 loaded.save()
 check(Life.new(true,slot,true).source=="primary","repaired")
 for path in [slot,slot+".bak"]:DirAccess.remove_absolute(ProjectSettings.globalize_path(path))

func _initialize():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 daily_rounds()
 all_options()
 life_changes()
 fire()
 household_time()
 bad_records()
 print("Lights stories: ",tested," checks, failures=",failures)
 quit(1 if failures else 0)
