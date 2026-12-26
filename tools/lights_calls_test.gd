extends "res://tools/lights_visits_test.gd"

const Calls=preload("res://scripts/features/lights/call_book.gd")
const Room=preload("res://scripts/features/lights/open_house.gd")
const Home=preload("res://scripts/features/lights/hearth.gd")
const Walk=preload("res://scripts/features/lights/walk_book.gd")

func play(desk,i,j):
 var r=desk.game
 var before=desk.s.time
 var old=int(desk.data.bits)
 r._select(desk,i)
 r._play(desk,j)
 for n in 400:
  desk.step(.05)
  if r.pick<0:break
 check(r.pick<0 and int(desk.data.bits)==(old|(1<<i)),"two actors met and acted")
 check(desk.s.time==before+Calls.MINUTES[i],"time charged once")
 var paid=JSON.stringify(desk.s)
 check(Calls.complete(desk.sim,i,1-j)=="" and JSON.stringify(desk.s)==paid,"no repeated payout")
 valid(desk.sim,"after a joint activity")

func tour():
 var sim=fresh()
 var seen={}
 var gallery=0
 for id in Visits.IDS:
  sim.reward(id,15)
  Visits.interact(sim,id,"visit")
  var d=Calls.read(sim.s)
  if not check(Calls.active(sim.s)==id and d.bits==0,"visit "+str(id)):return
  var desk=Desk.new()
  desk.open(sim,"calls",Room)
  var r=desk.game
  seen[r.taste]=true
  check(r.cells[5][1]==r.FIXTURE[r.taste],"home suits resident")
  for cell in r.stops:
   check(cell!=Plans.ENTRY and not r._route(Plans.ENTRY,cell).is_empty(),"accessible location")
  check(Calls.complete(sim,2,1)=="" and Calls.complete(sim,0,2)=="","locked keepsake and invalid option")
  var choice=id%2
  var trust=Visits.profile(sim.s,id).trust
  play(desk,choice,choice)
  check(Visits.profile(sim.s,id).trust==trust+2+2*choice,"two ways to spend time")
  check(Calls.complete(sim,2,0)=="","both activities required")
  play(desk,1-choice,1-choice)
  play(desk,2,choice)
  gallery|=1<<Visits.IDS.find(id)
  check(d.album==gallery and Visits.latest(sim.s,id).label==Calls.KEEPSAKE[r.taste],"souvenir registered per resident")
  sim.sleep_at(3)
  check(Calls.active(sim.s)==-1 and Calls.complete(sim,1,1)=="","expired visit")
 check(seen.size()==5 and gallery==524287,"all hobbies and all 19 neighbors")
 Visits.interact(sim,1,"visit")
 var shelf=Desk.new()
 shelf.open(sim,"visits",Visits)
 shelf.ui=NullCanvas.new()
 shelf.game._tab(shelf,2)
 shelf.event("down",Vector2(385,397))
 shelf.game.draw(shelf)
 check(shelf.game.panel=="shelf","complete keepsake shelf")
 for i in Visits.IDS.size():
  shelf.event("down",shelf.game.slot_rect(i).get_center())
  check(shelf.game.who==Visits.IDS[i] and shelf.game.tab==1,"shelf opens the right neighbor")
  shelf.game._tab(shelf,2)
  shelf.event("down",Vector2(385,397))
 var next=Desk.new()
 next.open(sim,"calls",Room)
 var meals=sim.s.meals
 for i in 3:play(next,i,i%2)
 check(sim.s.meals==meals+1 and next.data.album==gallery,"return visit earns lunch")

func hosts():
 for mode in 4:
  var sim=fresh()
  sim.reward(2,15)
  if mode==0:sim.rent()
  else:house(sim)
  if mode==2:
   var plan=sim.s.extensions.lights.build
   for i in Plans.SIZE:plan.cells[i][1]=0
  if mode==3:
   var hearth=Desk.new()
   hearth.open(sim,"hearth",Home)
   hearth.data.locks["40"]="me"
   check(sim.valid(sim.s),"private room")
  var before=sim.s.extensions.get("lights",{}).get("build",{}).duplicate(true)
  Visits.interact(sim,2,"invite")
  if not check(Calls.active(sim.s)==2,"guest arrives"):return
  var d=Desk.new()
  d.open(sim,"calls",Room)
  if mode==3:check(d.game._route(Plans.ENTRY,24).is_empty(),"guest cannot pass a private door")
  if mode in [2,3]:check(d.game.stops.has(Plans.ENTRY),"picnic at entrance")
  if mode==1:check(d.game.cells==sim.s.extensions.lights.build.cells,"same furniture")
  for i in 3:play(d,i,1)
  if mode==0:check(sim.s.extensions.lights.get("build",{})==before,"apartment uses no build data")
  else:check(sim.s.extensions.lights.build.cells==before.cells,"home unchanged")
  check(Visits.leave(sim,2) and Calls.active(sim.s)<0,"guest gone")
 var sim=fresh()
 check(N.finish(sim,4,"visit") and Calls.active(sim.s)==4,"old visit entrance")
 sim.advance(110)
 check(Calls.complete(sim,0,1)=="" and Calls.active(sim.s)==4,"need the full time")
 sim.advance(10)
 check(Calls.active(sim.s)<0,"away session expires")

func handoffs():
 var sim=fresh()
 sim.rent()
 sim.reward(1,12)
 sim.reward(2,12)
 house(sim)
 Visits.interact(sim,1,"visit")
 check(Calls.complete(sim,0,1)!="","partial away visit")
 var b=Desk.new()
 b.open(sim,"build",sim.Lights.MODULES.build)
 b.game.invite(b)
 check(Visits.visitor(sim.s)<0 and Calls.active(sim.s)==1,"house invitation keeps unfinished visit")
 check(not N.finish(sim,2,"invite") and Visits.home_reason(sim,2)!="","all invitation entrances agree")
 check(Calls.leave_now(sim) and Calls.active(sim.s)<0,"explicit early goodbye")
 check(N.finish(sim,1,"invite"),"apartment visitor")
 check(Calls.complete(sim,0,1)!="" and N.finish(sim,1,"bye"),"say goodbye at apartment")
 b.game.invite(b)
 check(Calls.active(sim.s)==1 and Calls.read(sim.s).bits==0 and Calls.read(sim.s).until==b.game.plan.until,"same guest at villa starts a fresh session")
 for i in 3:check(Calls.complete(sim,i,0)!="","second hosting")
 Home.B.inherit_house(sim.s,{})
 check(Calls.read(sim.s)=={"album":1} and Calls.active(sim.s)<0 and Calls.complete(sim,0,1)=="","family souvenirs pass to successor")
 valid(sim,"after handoff")
 var solo=fresh()
 check(N.finish(solo,3,"visit") and Visits.read(solo.s).is_empty(),"old neighborhood entry with no Visit log")
 Home.B.inherit_house(solo.s,{})
 check(Calls.active(solo.s)==-1,"no old visit after handoff")
 valid(solo,"unopened home")

func validation():
 var sim=fresh()
 check(sim.valid(sim.s) and Calls.read(sim.s).is_empty(),"old save")
 sim.reward(1,11)
 Visits.interact(sim,1,"visit")
 for field in ["who","bits","day","until","album","hosting"]:
  var data=Calls.read(sim.s).duplicate()
  data.erase(field)
  check(not Calls.valid(data,sim.s),"missing "+field)
  for value in [-1,1.25,"invalid",null,999999]:
   data[field]=value
   check(not Calls.valid(data,sim.s),"invalid "+field)
 for i in [4,5,6,8]:
  var data=Calls.read(sim.s).duplicate()
  data.bits=i
  check(not Calls.valid(data,sim.s),"impossible capsule")
 check(not Walk.begin(sim,1,4,"",1),"friend cannot lead out of the home")
 check(Walk.begin(sim,1,4,"") and Calls.active(sim.s)<0,"walk suspended visit")
 check(not Walk.take_lead(sim,1) and not Walk.pace(sim,1.),"nonfamily stays unchanged")
 var w=Walk.read(sim.s).duplicate(true)
 for relay in [[2,0,0,0],[0,0,0,1],[0,-1,0,0],[0,1201,0,0],[0,0,0],[0,2.5,0,0],{}]:
  w.route.relay=relay
  check(not Walk.valid(w,sim.s),"bad relay data")
 check(sim.valid(sim.s),"unmodified live state")

func direct_care():
 var sim=fresh()
 house(sim)
 sim.s.meals=9
 var desk=Desk.new()
 desk.open(sim,"hearth",Home)
 var r=desk.data.actors.me
 var w=desk.game.world
 for n in 6:
  if not check(w.meet_need(desk,"me",n),"direct care "+str(n)):continue
  var job=r.queue.back()
  var effects=Home.A.info(job[1])
  check(effects[4].get(["hunger","energy","hygiene","bladder","social","fun"][n],0)>0 or (n==1 and effects[3]<0),"task serves requested need")
  check(not w.meet_need(desk,"me",n),"no duplicate task")
 check(r.queue.size()==6 and not r.free,"full manual queue without changing autonomy")
 valid(sim,"queued by need")

func run():
 if not "--smoke" in OS.get_cmdline_user_args():
  quit(2)
  return
 tour()
 hosts()
 handoffs()
 validation()
 direct_care()
 print("Lights house visits: ",tested," checks, failures=",failed)
 quit(1 if failed else 0)
