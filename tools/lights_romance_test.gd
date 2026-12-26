extends "res://tools/lights_hearth_test.gd"

const R=Life.Lights.Residents
const C=Life.Lights.Circles
const Love=R.Romance
class Canvas extends NullCanvas:
 func draw_texture_rect_region(_texture,_r,_src):pass

func residents(seed_value=29):
 fresh()
 sim.extension_state("seasons").seed=seed_value
 h.open(sim,"residents",R)
 h.ui=Canvas.new()
 return h.data

func select_id(id):
 var p=h.game.seat(R.IDS.find(id)).get_center()
 tap(p.x,p.y)
 check(R.IDS[h.game.index]==id,"selected profile")

func advice():
 var d=residents()
 var s=sim.s
 var a=d.order[12]
 var b=d.order[13]
 var l=d.links[6]
 var before=d.duplicate(true)
 select_id(a)
 tap(295,39)
 check(h.game.love and not h.game.logs,"open love lives")
 for id in R.IDS:
  select_id(id)
  h.game.draw(h)
  tap(935,120)
  h.game.draw(h)
  tap(475,120)
 check(d==before and not d.has("romance"),"reading doesn't change an older save")
 select_id(a)
 var start=s.time
 tap(570,395)
 var r=Love.record(sim,a,b)
 check(d.help==s.day and r.why=="ask" and s.time==start+25 and l.phase==0,"send encouragement")
 tap(850,395)
 check(r.why=="ask" and s.time==start+25,"one tip each day")
 check(sim.valid(JSON.parse_string(JSON.stringify(s))),"pending save")
 sim.sleep_at(3)
 check(l.phase==1 and R.attached(s,a)==b and r.why=="date","chose to date")
 l.fight=s.day
 r.strain=90
 tap(850,395)
 sim.sleep_at(3)
 check(r.strain==58 and l.phase==1 and not l.fight and r.why=="slow","time apart helped")
 l.fight=s.day
 sim.sleep_at(3)
 check(l.phase==0 and R.attached(s,a)<0 and r.split==s.day and r.why=="split","broke up")
 check(d.news.any(func(x):return "broke up" in x),"story visible")
 l.fight=0
 check(Love.cooling(r,s.day),"cooling off")
 start=s.time
 tap(570,395)
 check(s.time==start,"can't immediately rematch")
 tap(295,39)
 l.trust=100
 tap(843,395)
 check(l.phase==0 and s.time==start,"old shortcut respects cooldown")
 for n in 3:
  sim.sleep_at(3)
  check(sim.valid(sim.s),"cooldown save")
 check(not Love.cooling(r,s.day),"ready")
 if l.phase==0:
  l.fight=0
  l.trust=80
  tap(843,395)
 check(l.phase==1 and r.split==0 and r.why=="again","second chance")
 tap(81,38)
 check(h.game.logs,"can read town news")
 h.game.draw(h)

func new_matches():
 for n in [0,18]:
  var d=residents()
  var a=d.order[n]
  var b=d.order[7]
  var u=R.peer(sim.s,a)
  var v=R.peer(sim.s,b)
  var initial=d.order.duplicate()
  C.influence(sim,a,b,70)
  var contacts=Love.contacts(h,a)
  check(b in contacts,"introduced through friends")
  select_id(a)
  tap(295,39)
  h.game.other_id=b
  tap(565,395)
  sim.advance(1200-sim.s.time)
  var old=C.strength(sim.s,a,u)
  var old2=C.strength(sim.s,b,v)
  sim.sleep_at(3)
  check(R.attached(sim.s,a)==b and R.attached(sim.s,b)==a,"found a new partner")
  check(initial!=d.order and d.order.size()==19 and d.links.size()==9,"same roster")
  check(C.strength(sim.s,b,v)==old2,"old partner still a friend")
  if n==0:
   check(C.strength(sim.s,a,u)==old and R.peer(sim.s,u)==v,"both original friendships remembered")
  else:check(R.peer(sim.s,v)==-1,"solo slot moved")
  check(not C.read(sim.s).has(C._key(a,b)) and C.strength(sim.s,a,b)>=95,"no duplicate friendship")
  check(sim.valid(JSON.parse_string(JSON.stringify(sim.s))),"changed partners reload")
  var saved=d.duplicate(true)
  R.checkin(sim)
  check(saved==d,"no daily reroll")
  R.new_date(sim,a)
  check(R.attached(sim.s,b)<0 and R.attached(sim.s,a)<0,"player choice takes priority")

func safeguards():
 var d=residents()
 var a=d.order[0]
 var b=d.order[1]
 var other=d.order[3]
 var old=R.peer(sim.s,other)
 C.influence(sim,a,other,72)
 d.links[0].phase=3
 d.links[1].phase=2
 check(not Love.can_date(sim,a,other),"existing spouses")
 tap(295,39)
 select_id(a)
 h.game.other_id=other
 tap(570,395)
 check(d.help==0,"no new match for parents")
 for i in 24:
  d.links[0].fight=sim.s.day
  d.links[1].fight=sim.s.day
  sim.sleep_at(3)
  check(R.attached(sim.s,a)==b and R.attached(sim.s,other)==old and d.links[0].phase==3,"families remain together")
 d=residents()
 a=d.order[4]
 b=d.order[5]
 sim.reward(a,9)
 check(Love.reserved(sim,a) and not Love.can_date(sim,a,b),"established player friendship")
 Life.Lights.Bonds.state(sim).crush=b
 check(Love.reserved(sim,b),"crush")
 var stranger=d.order[7]
 sim.s.extensions.first_date={"active":{"step":"accepted","who":stranger}}
 check(not Love.can_date(sim,stranger,d.order[6]),"player's date")
 sim.s.extensions.erase("first_date")
 tap(870,39)
 var saved=d.duplicate(true)
 sim.sleep_at(3)
 sim.sleep_at(3)
 check(saved==d and sim.valid(sim.s),"paused")

func natural():
 var totals={"date":0,"split":0,"again":0,"married":0,"baby":0}
 var rotations=0
 for seed_value in [29,110,581]:
  var d=residents(seed_value)
  for n in 80:
   var ids=d.order.duplicate()
   sim.sleep_at(3)
   if d.order!=ids:rotations+=1
   var s=sim.s
   check(d.news.size()<=36 and d.romance.size()<=171,"bounded")
   for r in d.romance.values():
    if int(r.when)==s.day and r.why in totals:totals[r.why]+=1
   for id in R.IDS:
    var other=R.attached(s,id)
    check(other<0 or (other!=id and R.attached(s,other)==id),"reciprocal relationship")
   check(sim.valid(JSON.parse_string(JSON.stringify(s))) and R.Date.active(s).is_empty(),"independent town")
 print("Autonomous relationships ",totals," new pairings ",rotations)
 for k in totals:check(totals[k]>0,k+" without player input")
 check(rotations>0,"friends date outside their social slot")

func keep_plans():
 for wait in [false,true]:
  var d=residents()
  var s=sim.s
  var a=int(d.order[12])
  var b=int(d.order[13])
  var other=int(d.order[18])
  sim.advance(720)
  d.links[6].fight=0
  d.links[6].trust=80
  Love.advise(h,a,b,wait)
  C.influence(sim,a,other,70)
  C.read(s)[C._key(a,other)].met=s.day
  sim.sleep_at(3)
  check(R.peer(s,a)==b and R.peer(s,other)!=a,"a new introduction cannot displace advice")
  check(R.attached(s,a)==(-1 if wait else b),"requested time apart or date")
  check(sim.valid(s),"intervention persisted")

func broken_saves():
 var d=residents()
 sim.sleep_at(3)
 var code=d.romance.keys()[0]
 var r=d.romance[code]
 for bad in [null,true,[],{"116":r},{"101":r},{"201":r},{"0102":r},{120:r}]:
  var broken=sim.s.duplicate(true)
  R.world(broken).romance=bad
  check(not sim.valid(broken),"invalid pair")
 for entry in [["spark",101],["strain",-1],["when",sim.s.day+1],["split",99],["why","unknown"],["peak",2],["tamper",1]]:
  var broken=sim.s.duplicate(true)
  R.world(broken).romance[code][entry[0]]=entry[1]
  check(not sim.valid(broken),"invalid "+entry[0])

func _initialize():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 advice()
 new_matches()
 safeguards()
 natural()
 keep_plans()
 broken_saves()
 print("Love lives: ",tested," checks, failures=",failures)
 quit(1 if failures else 0)
