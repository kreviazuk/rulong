extends SceneTree

const Life=preload("res://scripts/life.gd")
const C=Life.Lights.Circles
const T=Life.Lights.Town
const R=T.R
const Clock=preload("res://scripts/features/neighborhood_clock.gd")
var sim
var s
var d
var tested=0
var failures=0

func check(ok,msg):
 tested+=1
 if not ok:
  failures+=1
  printerr("FAIL ",msg)
 return ok

func start():
 sim=Life.new(false)
 sim.choose_start("solo")
 s=sim.s
 check(C.read(s).is_empty() and C.friends(s,1).is_empty() and not s.extensions.has("lights"),"queries do not opt in")
 d=T.open(sim)

func cross_pairs():
 var found=[]
 for id in R.IDS:
  var p=T.person(d,id)
  var other=int(p.partner)
  if not other or other<id or other==R.peer(s,id):continue
  var q=T.person(d,other)
  check(p.action==2 and q.action==2 and int(q.partner)==id and p.at==q.at,"two-way meeting")
  var g={"s":s,"Life":Life}
  check(Clock.at(g,id)[0]==Clock.at(g,other)[0] and Clock.at(g,id)[1].contains(Life.PEOPLE[other]),"map and itinerary agree")
  found.append([id,other])
 return found

func progression():
 start()
 var pairs=cross_pairs()
 if not check(pairs.size()==1,"morning meeting"):return
 var a=pairs[0][0]
 var b=pairs[0][1]
 var c=R.peer(s,a)
 if c<0:c=R.peer(s,b)
 var first=C.strength(s,a,b)
 check(first>=C.FRIEND and first<=34 and a in C.friends(s,b),"new contact")
 var w=R.world(s)
 var news=w.news.size()
 check(C.influence(sim,b,a,60-first)==60-first and w.news.size()==news+1,"close friends milestone")
 C.influence(sim,a,b,-1)
 C.influence(sim,b,a,1)
 check(w.news.size()==news+1 and C.strength(s,a,b)==60,"no duplicate news")
 check(C.influence(sim,a,b,70)==40 and w.news.size()==news+2 and C.friends(s,a)[0]==b,"best friends and cap")
 check(C.influence(sim,b,a,-200)==-100 and a not in C.friends(s,b),"falling out")
 var mate=R.peer(s,c)
 var saved=C.read(s).duplicate(true)
 var before=C.strength(s,c,mate)
 C.influence(sim,c,mate,5)
 check(C.strength(s,mate,c)==before+5 and C.read(s)==saved,"one score for existing partners")
 for bad in [0,16,21,a,"1",null,3.5]:
  check(C.strength(s,a,bad)==0 and C.influence(sim,a,bad,10)==0,"invalid resident")
 check(sim.valid(JSON.parse_string(JSON.stringify(s))),"save")
 w.on=false
 T.paused(sim)
 sim.advance(660)
 sim.sleep_at(3)
 check(C.influence(sim,a,b,10)==0 and C.read(s)==saved,"disabled day")
 w.on=true
 T.paused(sim)
 check(C.strength(s,a,b)==0,"cooling off")
 var copy=s.duplicate(true)
 var history={}
 T.inherit(copy,history)
 check(C.read(copy)==C.read(s) and sim.valid(copy),"world friendships survive succession")

func matching():
 start()
 var available=R.IDS.filter(func(id):return id not in [5,15])
 var a=available[0]
 var b=available[1] if R.peer(s,a)!=available[1] else available[2]
 s.extensions.lights.erase("circles")
 for p in d.people:
  p.action=1
  p.partner=0
 for id in [a,b]:
  T.person(d,id).action=6
  T.person(d,id).goal=4
 check(C.strength(s,a,b)==25 and sim.valid(s),"pre-upgrade save")
 C.round_at(sim,d,3)
 check(C.read(s).is_empty(),"ordinary 15:00 round unchanged")
 d.invite={"who":a,"goal":4,"later":true}
 C.round_at(sim,d,4)
 check(C.read(s).is_empty(),"player invitation has priority")
 d.invite={}
 s.extensions.friend_plans={"pending":{"who":a,"kind":1,"day":s.day}}
 C.round_at(sim,d,1)
 check(C.read(s).is_empty(),"reserved outing")
 s.extensions.erase("friend_plans")
 C.influence(sim,a,b,-15)
 C.round_at(sim,d,1)
 check(T.person(d,b).partner==0,"strained friends keep their distance")
 C.influence(sim,a,b,30)
 C.round_at(sim,d,1)
 check(T.person(d,b).partner==a and C.strength(s,a,b)>=48,"shared hobby and reunion")
 var after=C.read(s).duplicate(true)
 for id in [a,b]:
  T.person(d,id).action=6
  T.person(d,id).partner=0
 C.round_at(sim,d,4)
 check(C.read(s)==after and T.person(d,b).partner==0,"one extra outing per resident per day")
 for p in d.people:
  check(p.action in [1,6],"work preserved")

func records():
 start()
 var w=R.world(s)
 var net=C.read(s)
 if not check(not net.is_empty(),"sparse record"):return
 var key=net.keys()[0]
 var link=net[key]
 for bad in [null,[],true,{"101":link},{"116":link},{"201":link},{"0102":link},{120:link},{C._key(w.order[0],w.order[1]):link}]:
  check(not C.valid(bad,s),"reject bad link")
 for entry in [["bond",101],["bond",0.5],["peak",0],["changed",0],["met",s.day+1],["extra",2]]:
  var sample=s.duplicate(true)
  C.read(sample)[key][entry[0]]=entry[1]
  check(not sim.valid(sample),"reject "+entry[0])

func long_run():
 start()
 var touched={}
 var reunions=0
 for n in 42:
  if n==1:s.extensions.short_ride={"branch":1,"solo":0,"detail":1,"arrived":1,"reunited":2}
  var fast=Life.new(false)
  fast.s.merge(JSON.parse_string(JSON.stringify(s)),true)
  fast.advance(660)
  var seen=[]
  for minutes in [0,120,180,120,120,120]:
   sim.advance(minutes)
   var pairs=cross_pairs()
   check(pairs.size()<=C.LIMIT[d.slot],"time block limit")
   for pair in pairs:
    for id in pair:
     check((id!=15 or n>0) and (id!=5 or d.slot!=4),"story commitments")
     check(id not in seen,"one extra outing")
     seen.append(id)
     touched[id]=true
    if C.strength(s,pair[0],pair[1])>=35:reunions+=1
  var coarse=JSON.parse_string(JSON.stringify([C.read(fast.s),T.read(fast.s).people]))
  var fine=JSON.parse_string(JSON.stringify([C.read(s),d.people]))
  check(coarse==fine,"time jump after reload")
  check(C.read(s).size()<=162 and sim.valid(JSON.parse_string(JSON.stringify(s))),"bounded data")
  sim.sleep_at(3)
 check(touched.size()==19 and reunions>10,"all residents meet new people and reconnect")
 check(d.people.all(func(p):return p.wins>0),"personal goals still progress")

func _init():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 progression()
 matching()
 records()
 long_run()
 print("Lights circles: ",tested," checks, failures=",failures)
 quit(1 if failures else 0)
