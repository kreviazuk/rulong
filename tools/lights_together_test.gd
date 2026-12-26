extends "res://tools/lights_hearth_test.gd"

const Together=House.Together
const PARTNER="p20"
const KID="cSky"
var base={}
class Canvas extends NullCanvas:
 func draw_texture_rect_region(_texture,_r,_src):pass

func party():
 fresh()
 solo()
 if not couple():return false
 h.open(sim,"kids",Kids)
 tap(790,42)
 tap(700,196)
 confirm(700,267)
 day()
 day()
 confirm(700,305)
 for step in 8:day()
 sim.s.cash+=500
 open_house()
 purchase()
 command("speed",1)
 if not check(world.members.has(KID) and world.members[KID].age>=3,"old enough to play"):return false
 check(not h.data.has("together") and sim.valid(sim.s),"old hearth saves still load")
 base=sim.s.duplicate(true)
 return true

func reset_house():
 sim=Life.new(false)
 sim.s=base.duplicate(true)
 h.ui=Canvas.new()
 sim.s.energy=88
 N.Daily.state(sim).needs=N.Daily.DEFAULT.duplicate()
 open_house()
 h.data.actors[KID].free=false
 h.data.actors[PARTNER].needs=[80,90,80,80,18,75]
 check(sim.valid(sim.s),"valid starting point")

func current():
 return Together.current(h.data)

func offer():
 frames(90)
 var p=current()
 return check(Together.ready(world,p) and p.progress==-1,"ready to answer")

func press(yes):
 home.draw(h)
 for b in home.panel.hot:
  if b[1]!="together" or b[2]!=yes:continue
  check(Rect2(0,0,1000,450).encloses(b[0]),"invitation fits")
  home.input(h,"down",b[0].get_center())
  return true
 return check(false,"response available")

func answer():
 reset_house()
 var before=sim.greet(20)
 var social=N.Daily.value(sim.s,"social")
 if not offer():return
 var p=current()
 check(p.kind=="care" and p.by==PARTNER and p.to=="me","lonely partner approaches player")
 check(world.visual.me.target==h.data.actors[PARTNER].cell and world.visual[PARTNER].target==h.data.actors.me.cell,"pair face each other")
 var cast=world.people(h,0)
 check(not cast[1].listener and cast[0].listener and not cast[2].paired,"only the speaker gestures")
 check(sim.greet(20)==before,"approaching pays nothing")
 restart()
 command("speed",0)
 if not press(true):return
 frames(100)
 check(current().progress==0,"pause keeps both still")
 command("speed",1)
 frames(35)
 var progress=current().progress
 check(progress>0 and progress<20,"one shared clock")
 home.suspend(h)
 frames(12)
 check(current().progress==progress,"suspended game is frozen")
 restart()
 check(current().progress==progress and Together.ready(world,current()),"resume both actors")
 home.draw(h)
 command("together",true)
 check(current().progress==progress,"stale acceptance ignored")
 frames(28)
 cast=world.people(h,0)
 check(cast[1].listener and not cast[0].listener and cast[0].paired,"partners take turns speaking")
 frames(59)
 check(current().is_empty() and sim.greet(20)==mini(100,before+3),"bond once")
 check(h.data.actors[PARTNER].needs[4]>48 and N.Daily.value(sim.s,"social")>social,"both benefit")
 check(h.data.actors[PARTNER].mood==1 and h.data.actors.me.mood==1,"both happy")
 check(h.data.log[0].contains("Quiet company"),"logged")
 var log=sim.Lights.Bonds.person(sim.s,20).log
 check(log.front().text==Together.ACTIVITIES.care[4],"partner keeps the memory")
 restart()
 frames(2)
 check(current().is_empty() and sim.greet(20)==mini(100,before+3),"restarting cannot replay")
 check(sim.valid(sim.s),"valid after shared time")

func cancel_offer():
 for plan in ["later","timeout","queue","sleep","apart","stop","sale","change"]:
  reset_house()
  var before=sim.greet(20)
  if not offer():continue
  match plan:
   "later":
    if not press(false):return
    frames(67)
    var plan_after=h.data.actors[PARTNER].queue
    check(plan_after.is_empty() or plan_after[0][2]!="me","no automatic hug after declining")
    check(not Together.propose(world,h,PARTNER),"no immediate repeat")
   "timeout":
    command("speed",4)
    frames(170)
   "queue":
    command("together",true)
    frames(4)
    check(world.queue(h,"me",1,"1") and h.data.actors.me.queue.size()==1,"manual task has priority")
   "sleep":command("sleep")
   "apart":
    sim.s.extensions.lights.family.apart=true
    world.prepare(h)
   "stop":
    if not press(true):return
    frames(15)
    if not press(false):return
   "sale":command("sell")
   "change":
    home.change("edit")
    home.target(h,40)
    command("lock")
  check(current().is_empty() and sim.greet(20)==before,"no payment on "+plan)
  check(sim.valid(sim.s),"valid after "+plan)

func choose_action():
 for key in Together.ACTIVITIES:
  reset_house()
  var d=h.data
  d.actors.me.trait=6
  var r=d.actors[PARTNER]
  r.needs[4]=79
  r.trait=6
  match key:
   "peace":House.feel(sim.s,r,3)
   "comfort":House.feel(sim.s,d.actors.me,2)
   "care":r.needs[4]=13
   "mirror":r.trait=8
   "story":r.trait=1
  if not offer():continue
  check(current().kind==key,"activity adapts to mood and personality "+key)
  var tension=sim.s.extensions.lights.family.tension
  if not press(true):return
  if key=="mirror":
   for who in ["me",PARTNER]:check(world.visual[who].pose=="play","mirroring both poses")
  frames(137)
  if key=="peace":check(sim.s.extensions.lights.family.tension==maxi(0,tension-1),"talk eases tension")
  check(current().is_empty() and sim.valid(sim.s),key+" complete")

func routes():
 reset_house()
 var d=h.data
 d.actors[PARTNER].cell=49
 d.actors.me.cell=49
 d.locks["40"]="me"
 world.prepare(h)
 check(Together.approach(world,h,PARTNER,"me")!=[],"find a free neighbor if both on one cell")
 d.actors.me.cell=31
 check(Together.approach(world,h,PARTNER,"me").is_empty(),"no talk through locks")
 d.locks.clear()
 d.actors.me.cell=103
 world.prepare(h)
 if not check(Together.propose(world,h,PARTNER),"long route"):return
 check(not Together.ready(world,current()),"no answer at distance")
 restart()
 frames(35)
 check(Together.ready(world,current()) and int(h.data.actors[PARTNER].cell)/54==1,"go upstairs")
 if not press(true):return
 frames(104)
 check(current().is_empty(),"upstairs reached")
 reset_house()
 check(world.queue(h,"me",1,"1") and world.queue(h,KID,5,"2"),"reserve both possible listeners")
 check(not Together.propose(world,h,PARTNER),"do not interrupt queues")
 reset_house()
 d=h.data
 d.actors[KID].free=true
 d.actors[KID].needs[4]=13
 check(world.queue(h,"me",5,"2"),"player occupied")
 var before=Kids.bond(sim.s,"Sky")
 frames(100)
 if not check(current().get("to")==KID and current().progress>=0,"independent family responds automatically"):return
 frames(135)
 check(current().is_empty() and Kids.bond(sim.s,"Sky")==before+3,"family plays without player")
 check(sim.valid(sim.s),"family time saves")

func reservations():
 reset_house()
 check(world.queue(h,KID,5,"2") and world.queue(h,KID,40,"hug",PARTNER),"listener reserved later")
 check(not Together.propose(world,h,PARTNER),"respect future interactions")
 reset_house()
 h.data.actors[PARTNER].free=false
 frames(80)
 check(current().is_empty(),"no automatic invitation with Auto off")
 reset_house()
 h.data.actors[PARTNER].needs[1]=14
 frames(80)
 check(current().is_empty(),"rest before company")
 reset_house()
 if not offer():return
 sim.advance(180)
 restart()
 check(current().is_empty(),"expired while out")
 reset_house()
 sim.s.time=1420
 frames(82)
 check(current().is_empty(),"no invitation before bed")

func corrupt():
 reset_house()
 if not offer():return
 var fields={"by":"me","to":"cLost","kind":"invalid","until":1444,"progress":31}
 for key in fields:
  var bad=h.data.duplicate(true)
  bad.together.pair[key]=fields[key]
  check(not House.valid(bad,sim.s),"reject "+key)
 for field in [null,{},{"next":1,"pair":[]},{"next":-1,"pair":{}}]:
  var bad=h.data.duplicate(true)
  bad.together=field
  check(not House.valid(bad,sim.s),"malformed invitation")
 var copy=sim.s.duplicate(true)
 House.inherit_house(copy,{})
 check(not copy.extensions.lights.hearth.has("together"),"no inherited appointments")

func _initialize():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 if party():
  answer()
  cancel_offer()
  choose_action()
  routes()
  reservations()
  corrupt()
 print("Family together: ",tested," checks, failures=",failures)
 quit(1 if failures else 0)
