extends "res://tools/lights_together_test.gd"
const Talks=preload("res://scripts/features/lights/tensions.gd")
var table=Desk.new()

func show_table():
 table=Desk.new()
 table.ui=Canvas.new()
 table.open(sim,"tensions",Talks)
 table.game.draw(table)
 for button in table.game.hot:
  check(Rect2(0,0,1000,450).encloses(button[0]),"inside the desk")

func click(op,value=0):
 for b in table.game.hot:
  if b[1]!=op or b[2]!=value:continue
  table.event("down",b[0].get_center())
  table.event("up",b[0].get_center())
  table.game.draw(table)
  return check(sim.valid(JSON.parse_string(JSON.stringify(sim.s))),"valid after "+op)
 return check(false,"button "+op+" / "+str(value))

func quiet():
 fresh()
 show_table()
 check(table.data.is_empty() and Talks.notice(sim.s)=="","single person remains optional")
 check(not Talks.begin(sim,PARTNER,"me",3),"no imaginary partner")
 click("history")
 click("history")

func start_family():
 reset_house()
 sim.s.time=485
 for person in h.data.actors.values():
  person.free=false
  person.needs=[80,90,80,80,72,75]
  person.queue=[]
 show_table()

func conversation():
 for whom in [PARTNER,KID]:
  for topic in [1,2,3,4]:
   for plan in 3:
    start_family()
    var was=Kids.bond(sim.s,"Sky")
    var bond=sim.Lights.Bonds.person(sim.s,20).grace
    if not click("who",whom) or not click("open",topic):return
    if not check(Talks.notice(sim.s)=="Family talk" and table.data.talk.a==whom,"first concern"):return
    check(not Talks.act(table,"plan",plan),"no rushed plans")
    if not click("space") or not click("hear",0):return
    var time=sim.s.time
    check(not Talks.act(table,"hear",0) and sim.s.time==time,"unrepeatable listening")
    restart()
    show_table()
    if not click("hear",1) or not click("plan",plan):return
    check(Talks.notice(sim.s)=="Follow up","promise shown")
    check(Talks.request(sim.s,table.data.talk.by)==Talks.JOBS[plan],"correct follow-up job")
    check(Talks.request(sim.s,"absent")==[],"other plans safe")
    var now=sim.s.time
    if not click("join"):return
    check(sim.s.time==now+[30,35,30][plan] and table.data.log[0][4]==plan+3,"spent time once")
    var points=3+int(Talks.NEED[topic]==plan)
    if whom==KID:check(Kids.bond(sim.s,"Sky")==mini(100,was+points),"child received care")
    else:check(sim.Lights.Bonds.person(sim.s,20).grace==mini(24,bond+points),"adult remembers")
    restart()
    show_table()
    var loaded=sim.s.duplicate(true)
    check(not Talks.act(table,"join") and not Talks.begin(sim,PARTNER,"me",2) and loaded==sim.s,"no second closure")
    click("history")
    click("history")

func movement():
 start_family()
 var kids=h.data.actors[KID]
 var me=h.data.actors.me
 if not check(world.queue(h,KID,5,"2") and world.queue(h,"me",5,"2"),"compete for sofa"):return
 var q=kids.queue.duplicate(true)
 var q2=me.queue.duplicate(true)
 frames(28)
 if not check(Talks.notice(sim.s)=="Family talk" and Talks.read(sim.s).talk.item==2,"actual shared queue"):return
 check(kids.queue==q and me.queue==q2,"no queue mutations")
 show_table()
 if not click("space") or not click("hear",0) or not click("hear",1) or not click("plan",0):return
 var k=table.data.talk.by
 if not check(world.queue(h,k,24,"cards"),"queued a shared game"):return
 if not drain(k,1200):return
 if not check(Talks.notice(sim.s)=="" and not table.data.log.is_empty(),"promise honored at home"):return
 check(table.data.log[0][4]==3,"queued action counted as promised")
 var history=table.data.log.duplicate(true)
 Talks.finished(h,k,"cards","")
 check(table.data.log==history,"only count it once")
 persist()
 start_family()
 h.data.actors[PARTNER].trait=9
 check(world.queue(h,"me",h.data.actors[PARTNER].cell,"tease",PARTNER),"slipper prank")
 if not drain():return
 if not check(Talks.read(sim.s).get("talk",{}).get("topic")==4,"hurtful prank triggered"):return
 check(world.queue(h,"me",h.data.actors[PARTNER].cell,"makeup",PARTNER),"apologize")
 if not drain():return
 if not check(Talks.notice(sim.s)=="","apology recognized"):return
 check(Talks.read(sim.s).log[0][4]==2,"apology saved")
 persist()

func pressures():
 for i in [1,2,3]:
  start_family()
  var k=PARTNER if i==1 else "me"
  var r=h.data.actors[PARTNER]
  if i==1:r.needs[1]=18
  if i==3:r.needs[4]=18
  if i==2:
   sim.Lights.Bonds.change_tension(sim,4)
   sim.s.extensions.lights.family.chores[1]=int(sim.s.day)
  else:
   if not check(world.queue(h,k,5,"2") and world.queue(h,k,1,"1"),"full day"):return
  Talks.minute(h)
  if not check(Talks.read(sim.s).get("talk",{}).get("topic")==i,"pressure "+str(i)):return
  show_table()
  click("truce")
  check(Talks.notice(sim.s)=="","small truce")
  persist()

func personality():
 for topic in 5:
  start_family()
  sim.Lights.Roots.sync(sim)
  var roots=sim.Lights.Roots.read(sim.s)
  var axis=[0,1,2,1,0][topic]
  var side=[1,-1,-1,1,-1][topic]
  var person=roots[KID]
  h.data.actors[KID].trait=5
  person.now[axis]=side
  check(Talks.sensitive(sim,KID,topic)=="","small preference")
  person.now[axis]=side*2
  check(Talks.sensitive(sim,KID,topic)!="","strong preference")
  if not check(Talks.begin(sim,KID,"me",topic,2 if topic==0 else 0),"personal issue"):return
  var heat=table.data.talk.heat
  person.now[axis]=0
  restart()
  check(Talks.read(sim.s).talk.heat==heat,"later learning cannot rewrite old argument")

func deadlines():
 start_family()
 if not click("open",2):return
 var heat=table.data.talk.heat
 day()
 if not check(table.data.talk.drift and table.data.talk.heat==mini(6,heat+1),"left overnight"):return
 var once=table.data.duplicate(true)
 Talks.overnight(sim)
 check(table.data==once,"no duplicate effect")
 day()
 if not check(table.data.talk.is_empty() and not table.data.log.is_empty(),"neglected"):return
 check(table.data.log[0][4]==0 and sim.Lights.Bonds.person(sim.s,20).grudge>0 and N.family(sim.s).who==20,"strain but no forced split")
 day()
 show_table()
 if not click("open",3) or not click("space") or not click("hear",0) or not click("hear",1) or not click("plan",0):return
 day()
 restart()
 show_table()
 if not check(Talks.notice(sim.s)=="Follow up" and click("join"),"next day still counts"):return
 for i in 12:
  day()
  show_table()
  if not click("open",3) or not click("truce"):return
 check(table.data.log.size()==Talks.LIMIT,"bounded history")
 click("history")
 click("page",4)
 click("page",8)
 click("page",4)
 click("page",0)
 persist()

func safety():
 start_family()
 click("open",1)
 var d=table.data
 sim.s.time=1436
 var snapshot=sim.s.duplicate(true)
 for op in ["hear","space","truce"]:check(not Talks.act(table,op),"too late")
 check(snapshot==sim.s,"no hidden cost")
 for key in d.keys():
  var bad=d.duplicate(true)
  bad.erase(key)
  check(not Talks.valid(bad,sim.s),"missing "+key)
 for key in d.talk.keys():
  for broken in [null,[],999999999]:
   var bad=d.duplicate(true)
   bad.talk[key]=broken
   check(not Talks.valid(bad,sim.s),"invalid "+key)
 var dupe=d.duplicate(true)
 dupe.talk.b=dupe.talk.a
 check(not Talks.valid(dupe,sim.s),"same speaker")
 var old=N.family(sim.s).since
 N.family(sim.s).since=old+1
 check(Talks.notice(sim.s)=="" and Talks.request(sim.s,PARTNER).is_empty(),"new household does not owe a promise")
 N.family(sim.s).since=old
 persist()

func _initialize():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 quiet()
 if party():
  conversation()
  movement()
  pressures()
  personality()
  deadlines()
  safety()
 print("Family matters: ",tested," checks, failures=",failures)
 quit(1 if failures else 0)
