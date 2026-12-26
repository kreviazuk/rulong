extends "res://tools/lights_hearth_test.gd"

const E=Life.Lights.Street
const C=Life.Lights.Circles
const Town=E.T
const R=E.R
const PERMUTATIONS=[[0,1,2],[0,2,1],[1,0,2],[1,2,0],[2,0,1],[2,1,0]]
var town
var a
var b

func crew(place):
 fresh()
 check(E.read(sim.s).is_empty() and E.groups(sim.s).is_empty(),"legacy saves stay untouched")
 town=Town.open(sim)
 var pairs=E.groups(sim.s)
 if not check(pairs.size()>0,"morning introductions"):return
 a=pairs[0]
 b=E.live(sim.s,a)
 for id in [a,b]:Town.person(town,id).at=place
 check(E.live(sim.s,a)==b and E.live(sim.s,b)==a,"symmetric pair")

func ready_tomorrow():
 sim.sleep_at(3)
 for id in [a,b]:
  Town.person(town,id).energy=80
  R.world(sim.s).people[R.IDS.find(id)].money=150

func every_stall():
 check(E.POP.size()==10,"ten venues")
 for at in R.SPOTS:
  var row=E.POP[at]
  check(row.size()==6 and row[3].size()==3 and row[4].size()==3,"three jobs")
  for skill in row[4]:check(skill in sim.Daily.SKILLS,"existing skill")
  var ratings={}
  for roles in PERMUTATIONS:
   for choice in [1,2]:
    crew(at)
    var s=sim.s
    var money=s.cash
    var initial=C.strength(s,a,b)
    var grade=E.matches(s,a,b,roles)
    ratings[grade]=true
    check(E.setup(sim,a,b,roles)!="","assign jobs")
    var d=E.read(s)
    check(s.time==500 and d.at==at and d.job==roles[2] and d.score==grade and E.pending(d),"preparations")
    check(C.strength(s,a,b)==initial+[-3,2,7][grade],"reaction affects the same friendship")
    check(sim.Daily.points(s,row[4][roles[2]])>=1,"player practiced")
    for id in [a,b]:
     check(sim.greet(id)>0 and Life.Lights.Bonds.person(s,id).log[0].text.contains(row[0]),"personal memory")
    check(E.finish(sim,a,b,choice)=="" and E.setup(sim,a,b,roles)=="" and s.time==500,"no early payout or repeat")
    check(sim.valid(JSON.parse_string(JSON.stringify(s))),"save before opening")
    ready_tomorrow()
    sim.advance(120)
    if not check(E.reunion(s,a,b) and E.live(s,a)==b and E.groups(s)[0]==a,"same people"):return
    check(Town.person(town,a).at==at and Town.person(town,b).at==at,"same venue")
    check(E.notice(s)=="Pop-up open","priority notice")
    var cash=[]
    var bonds=[]
    for id in [a,b]:
     cash.append(R.world(s).people[R.IDS.find(id)].money)
     bonds.append(sim.greet(id))
    check(E.finish(sim,b,a,choice)!="" and not E.pending(d),"either member can start")
    var gain=0 if choice==1 else 8+5*grade
    for i in 2:
     var id=[a,b][i]
     check(R.world(s).people[R.IDS.find(id)].money==cash[i]+gain,"equal shares")
     check(sim.greet(id)==bonds[i]+(2 if choice==1 else 0),"give it away")
    check(s.cash==money+gain and E.has_stamp(d,at) and d.end==choice,"passport and earnings")
    check(not E.opening(s),"notice cleared")
    check(E.finish(sim,a,b,choice)=="" and s.time==625 and s.cash==money+gain,"no double reward")
    check(sim.valid(JSON.parse_string(JSON.stringify(s))),"opening day save")
  check(ratings.size()==3,"all teamwork outcomes")

func conflicts():
 crew(10)
 check(E.setup(sim,a,b,[0,0,2])=="" and E.setup(sim,b,a,[2,0,1])=="","invalid assignments")
 var s=sim.s
 var w=R.world(s)
 w.on=false
 check(E.live(s,a)<0 and E.setup(sim,a,b,[0,1,2])=="","paused")
 w.on=true
 E.setup(sim,a,b,[0,1,2])
 ready_tomorrow()
 Town.person(town,a).energy=10
 sim.advance(120)
 check(E.read(s).slot==-1 and E.pending(E.read(s)),"energy wins")
 sim.advance(300)
 for id in [a,b]:Town.person(town,id).energy=80
 sim.advance(120)
 check(E.reunion(s,a,b),"second chance at five")
 var before=s.cash
 sim.advance(120)
 check(E.read(s).end==3 and not E.has_stamp(E.read(s),10) and s.cash==before,"missed opening, no player reward")
 crew(11)
 E.setup(sim,a,b,[1,2,0])
 ready_tomorrow()
 town.trustee=1
 sim.advance(120)
 var cash=sim.s.cash
 check(E.finish(sim,a,b,2).contains("trustee") and town.trustee==0 and cash==sim.s.cash,"trustee shares story ledger")
 crew(2)
 E.setup(sim,a,b,[2,0,1])
 ready_tomorrow()
 var waiting=E.read(sim.s)
 var bond=C.strength(sim.s,a,b)
 for i in [1,4,5]:
  E.round_at(sim,town,sim.s,i,[a])
 check(waiting.end==3 and waiting.slot<0 and C.strength(sim.s,a,b)==bond,"no invented meeting")
 crew(9)
 E.setup(sim,a,b,[0,2,1])
 R.world(sim.s).on=false
 Town.paused(sim)
 for i in 4:sim.sleep_at(3)
 R.world(sim.s).on=true
 Town.paused(sim)
 check(not E.pending(E.read(sim.s)) and sim.valid(sim.s),"resumed town has no overdue plans")

func save_checks():
 crew(2)
 E.setup(sim,a,b,[0,1,2])
 var old=sim.s.duplicate(true)
 for field in ["day","a","b","at","score","job","slot","end","stamps"]:
  for bad in [null,"",{},[],false,-2,999999,2.5]:
   if field=="stamps" and bad is Dictionary:continue # An empty passport is valid.
   var copy=old.duplicate(true)
   E.read(copy)[field]=bad
   check(not sim.valid(copy),"bad "+field)
 for key in ["stories","residents"]:
  var copy=old.duplicate(true)
  copy.extensions.lights.erase(key)
  check(not sim.valid(copy),"missing "+key)
 var same=old.duplicate(true)
 E.read(same).b=a
 check(not sim.valid(same),"cannot pair with self")
 var path="user://qa-street-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
 sim.local=true
 sim.path=path
 sim.save()
 sim.save()
 var file=FileAccess.open(path,FileAccess.WRITE)
 file.store_string(JSON.stringify({"version":1,"state":same}))
 file.close()
 var restored=Life.new(true,path,true)
 check(restored.source=="backup" and E.read(restored.s)==JSON.parse_string(JSON.stringify(E.read(old))),"fallback to valid pop-up")
 restored.save()
 check(Life.new(true,path,true).source=="primary","repaired")
 for filename in [path,path+".bak"]:DirAccess.remove_absolute(ProjectSettings.globalize_path(filename))

func passport():
 crew(13)
 E.setup(sim,a,b,[0,1,2])
 ready_tomorrow()
 sim.advance(120)
 E.finish(sim,a,b,1)
 var card=E.read(sim.s).stamps["13"]
 for key in card:
  var copy=sim.s.duplicate(true)
  E.read(copy).stamps["13"][key]=0 if key in ["a","b","visits","day","end"] else -1
  check(not sim.valid(copy),"reject invalid postcard "+key)
 var group=E.groups(sim.s)[0]
 var other=E.live(sim.s,group)
 for id in [group,other]:Town.person(town,id).at=9
 check(E.setup(sim,group,other,[0,2,1])!="" and E.has_stamp(E.read(sim.s),13),"prior stamp survives new project")
 a=group
 b=other
 ready_tomorrow()
 sim.advance(120)
 check(E.finish(sim,a,b,2)!="" and E.read(sim.s).stamps.size()==2,"two different stamps")
 check(sim.valid(JSON.parse_string(JSON.stringify(sim.s))),"passport reload")

func _initialize():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 fresh()
 every_stall()
 conflicts()
 save_checks()
 passport()
 print("Pop-ups: ",tested," checks, failures=",failures)
 quit(1 if failures else 0)
