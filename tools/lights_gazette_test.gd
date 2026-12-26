extends "res://tools/lights_roots_test.gd"

const G=preload("res://scripts/features/lights/gazette.gd")
const R=G.R
var roads=[]

func show_page():
 h.open(sim,"gazette",G)
 h.action=func(op,id):roads.append([op,id])
 h.game.draw(h)
 check(sim.valid(h.s) and G.valid(h.data,h.s),"valid edition")

func reload_page():
 var s=JSON.parse_string(JSON.stringify(sim.s))
 check(sim.valid(s),"full JSON save")
 sim.s=s
 show_page()

func choose(op,v=null):
 if not press(op,v):return false
 for button in h.game.hot:check(Desk.FIELD.encloses(button[0]),"on screen")
 check(sim.valid(JSON.parse_string(JSON.stringify(sim.s))),"save after "+str([op,v]))
 return true

func arrive(site):
 check(G.nearby(h.s)==site,"nearby "+str(site))
 check(not h.game.arrive(h,(site+1)%25),"no remote action")
 if not check(h.game.arrive(h,site),"actual arrival"):return false
 h.game.draw(h)
 return true

func patrol():
 fresh()
 check(G.read(sim.s).is_empty() and G.nearby(sim.s)==15 and not G.blackout(sim.s),"first walk")
 check(not sim.s.extensions.has("lights"),"query is read only")
 show_page()
 for i in 5:choose("tab",i)
 choose("tab",0)
 choose("open","archive")
 choose("close")
 choose("tab",1)
 choose("guide",15)
 check(roads.back()==["guide",15],"park")
 if not arrive(15):return
 var e=h.game.at.duplicate()
 var clock=h.s.time
 var bond=sim.greet(e[1])
 choose("move",(G.cue(h.s,e,0)+1)%3)
 check(h.s.time==clock and not h.data.live,"safe retry")
 choose("move",G.cue(h.s,e,0))
 reload_page()
 if not arrive(15):return
 check(G.step(h.s,e)==1,"resume a search")
 choose("move",G.cue(h.s,e,1))
 check(h.s.time==clock+20 and sim.greet(e[1])==bond+3 and G.nearby(h.s)==-1,"returned home")
 check(not h.game.play(h,e,0),"no duplicate")
 reload_page()
 check(h.data.log.size()==1 and not h.data.live,"clipping retained")
 day()
 show_page()
 if not arrive(16):return
 var money=h.s.cash
 e=h.game.at
 for i in 4:
  h.game.pulse=1.57
  choose("move",G.cue(h.s,e,i))
  check(G.step(h.s,e)==i,"off beat")
  h.game.pulse=0.
  choose("move",G.cue(h.s,e,i))
 check(h.s.cash==money+5 and h.data.street==2,"paid tips")
 reload_page()
 day()
 var w=R.world(sim.s)
 w.on=false
 check(G.nearby(h.s)<0,"schedules paused")
 w.on=true
 check(G.Walk.begin(sim,1,17,"") and G.nearby(h.s)<0,"never interrupt a walk")

func parties():
 for option in [0,1,2,3]:
  fresh()
  show_page()
  var w=R.world(sim.s)
  var a=int(w.order[0])
  var b=int(w.order[1])
  var link=w.links[0]
  check(not G.pair(h.s,true),"no invented spouse")
  link.phase=2
  link.fight=1
  check(not G.pair(h.s,true),"no party during an argument")
  link.fight=0
  choose("tab",2)
  var clock=h.s.time
  choose("attend",option!=0)
  if not option:
   check(not G.booked(h.s) and h.s.time==clock and G.pair(h.s,true).is_empty(),"pass")
   reload_page()
   continue
  check(G.nearby(h.s)==17,"invitation accepted")
  choose("guide",17)
  reload_page()
  if not arrive(17):return
  var e=h.game.at
  for i in 3:
   choose("move",G.cue(h.s,e,i))
   if i==1:
    reload_page()
    if not arrive(17):return
  choose("move",option-1)
  check(h.data.last==1 and h.s.time==clock+40 and h.data.weddings[G.Love.key(a,b)][1]==option,"guestbook")
  check(R.attached(h.s,a)==b and sim.greet(a)==3 and sim.greet(b)==3,"both rewarded")
  check(not h.game.play(h,e,0) and G.nearby(h.s)==15,"daytime story still there")
  reload_page()
  check(not G.pair(h.s,true),"one ceremony per couple")
 fresh()
 show_page()
 var w=R.world(sim.s)
 w.links[0].phase=2
 choose("tab",2)
 choose("attend",true)
 w.links[0].phase=0
 check(not G.booked(h.s) and not h.game.arrive(h,17),"relationship changed")

func disputes():
 for advice in 2:
  fresh()
  show_page()
  day()
  day()
  var w=R.world(sim.s)
  for item in w.links:
   item.fight=0
   item.phase=0
  var a=int(w.order[0])
  var b=int(w.order[1])
  w.links[0].phase=1
  w.links[0].fight=h.s.day
  var trust=w.links[0].trust
  if not arrive(14):return
  choose("move",0)
  reload_page()
  if not arrive(14):return
  choose("move",1)
  choose("move",advice)
  w=R.world(h.s)
  check(w.help==h.s.day and w.links[0].phase==1,"one intervention")
  if not advice:check(w.links[0].trust==mini(100,int(trust)+8) and not w.links[0].fight,"mediation")
  else:
   check(G.Love.record(sim,a,b).why=="wait","cool down")
   day()
   check(w.links[0].fight==0,"next day")
  reload_page()

func election():
 for choice in [1,2,3]:
  fresh()
  show_page()
  choose("tab",3)
  choose("pick",choice)
  if choice!=G.leader(h.s):
   choose("open","pitch")
   choose("pitch",choice%3+1)
   check(h.data.canvass==0,"wrong argument")
   choose("pitch",choice)
   check(h.data.canvass==choice,"support")
   reload_page()
   choose("tab",3)
   choose("pick",choice)
  choose("open","review")
  choose("close")
  check(G.project(h.s)==0,"cancel")
  choose("open","review")
  choose("confirm")
  check(G.project(h.s)==choice and not h.game.cast(h,2),"project chosen once")
  reload_page()
  h.s.day+=120
  check(Legacy.inherit_home(sim) and G.project(h.s)==choice,"permanent park")
  reload_page()

func lights_out():
 fresh()
 show_page()
 h.s.time=1139
 check(not G.blackout(h.s),"before sunset")
 h.s.time=1140
 show_page()
 choose("tab",4)
 choose("guide",0)
 check(roads.back()==["guide",0],"cafe")
 if not arrive(0):return
 var first=G.grid_for(h.s)
 choose("clue")
 choose("move",h.game.flash)
 reload_page()
 if not arrive(0):return
 check(G.grid_for(h.s)!=first,"windows preserved")
 for i in 9:
  if not G.blackout(h.s):break
  choose("clue")
  choose("move",h.game.flash)
 check(not G.blackout(h.s) and h.s.time==1155 and h.data.fixed==h.s.day,"power restored")
 reload_page()
 h.s.day+=6
 check(not G.blackout(h.s),"no outage before week")
 h.s.day+=1
 check(G.blackout(h.s),"next week")
 h.s.time=1320
 check(not G.blackout(h.s),"repair crew")

func reject():
 fresh()
 show_page()
 for field in h.data:
  var broken=h.data.duplicate(true)
  broken.erase(field)
  check(not G.valid(broken,h.s),"missing "+field)
  for bad in ["oops",null,1.25,false,{"invalid":1}]:
   broken=h.data.duplicate(true)
   broken[field]=bad
   check(not G.valid(broken,h.s),"malformed "+field)
 for id in [-1,16,40,null,[]]:
  var d=h.data.duplicate(true)
  d.live={"day":1,"a":id,"b":0,"kind":0,"step":1}
  check(not G.valid(d,h.s),"street cast")
 check(G.valid({},h.s),"empty slot")

func _initialize():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 patrol()
 parties()
 disputes()
 election()
 lights_out()
 reject()
 print("Bay Gazette: ",tested," checks, failures=",failures)
 quit(1 if failures else 0)
