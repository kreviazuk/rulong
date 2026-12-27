extends RefCounted

const Life=preload("res://scripts/life.gd")
const B=preload("res://scripts/features/bay33/visitors/rules/book.gd")
const V=preload("res://scripts/features/lights/visit_book.gd")
const Calls=preload("res://scripts/features/lights/call_book.gd")
const Plan=preload("res://scripts/features/lights/build_plan.gd")
const Walk=preload("res://scripts/features/lights/walk_book.gd")
var checks=0
var failed=0

func check(ok,label):
 checks+=1
 if not ok:
  failed+=1
  printerr("FAIL visitors rules / ",label)

func fresh():
 var sim=Life.new(false)
 sim.choose_start("solo")
 sim.s.pace=false
 sim.s.rent=7
 sim.s.time=480.
 for id in V.IDS:sim.reward(id,12)
 return sim

func villa(sim,style):
 var home=Plan.create(style)
 home.owned=true
 home.clean=sim.s.day
 sim.extension_state("lights").build=home

func run():
 var sim=fresh()
 var before=sim.s.duplicate(true)
 check(V.IDS.size()==19 and 16 not in V.IDS,"adult roster")
 check(B.valid({},sim.s),"missing key")
 for id in V.IDS:
  for story in B.STORIES:
   var event=B.next_event(sim,{},story,id)
   var label="%s %s"%[id,story]
   check(B.reason(sim,id,story)=="" and event.get("id")==id and event.get("story")==story,label+" eligible")
   check(event.get("phase")=="offer" and B.next_event(sim,{},story,id)==event,label+" deterministic")
 check(before==sim.s,"scanning is read only")
 for id in [0,16,21,2.5]:
  check(B.next_event(sim,{},"visit",id).is_empty(),"ineligible id "+str(id))
 for time in [479,480,1259,1260,1439]:
  sim.s.time=float(time)
  check((B.reason(sim,1,"visit")=="")==(time>=480 and time<1260),"hours "+str(time))
 sim.s.time=480.
 sim.s.rent=0
 check(B.next_event(sim,{},"visit").is_empty() and B.next_event(sim,{},"wedding").is_empty(),"no house")
 check(not B.next_event(sim,{},"help").is_empty(),"phone does not require a house")
 sim.s.rent=7
 sim.s.friends.clear()
 check(B.next_event(sim,{}).is_empty(),"no relationship")
 V._change(sim,1,0,8)
 check(B.reason(sim,1,"visit")=="","trust alone")
 V.interact(sim,1,"fight")
 check(B.reason(sim,1,"visit")!="","hurt")
 sim=fresh()
 sim.extension_state(V.N.KEY).family={"who":1}
 for story in B.STORIES:check(B.reason(sim,1,story)!="","cohabiting "+story)
 sim=fresh()
 var event=B.next_event(sim,{},"visit",2)
 Walk.begin(sim,2,1,"")
 check(B.reason(sim,2,"visit")!="" and B.decide(sim,{},event,"accept")!="","walk started after offer")
 sim=fresh()
 event=B.next_event(sim,{},"visit",1)
 V.interact(sim,3,"visit")
 check(Calls.active(sim.s)==3 and Calls.pending(sim.s)=="","outgoing visit active")
 check(B.next_event(sim,{}).is_empty() and B.decide(sim,{},event,"accept")!="","outgoing plan protected")
 Calls.complete(sim,0,0)
 check(Calls.pending(sim.s)!="" and B.reason(sim,1,"visit")!="","unfinished activities")
 Calls.leave_now(sim)
 check(B.reason(sim,1,"visit")=="","outgoing visit over")
 V.interact(sim,2,"invite")
 check(B.next_event(sim,{}).is_empty() and B.decide(sim,{},event,"accept")!="","existing guest protected")
 check(B.reason(sim,2,"visit")!="" and V.visitor(sim.s)==2,"same visitor cannot toggle goodbye")
 V.leave(sim,2)
 check(B.reason(sim,1,"visit")!="","already hosted today")
 sim=fresh()
 event=B.next_event(sim,{},"visit",1)
 villa(sim,1)
 check(B.decide(sim,{},event,"accept")!="" and V.visitor(sim.s)<0,"old address invalid")
 event=B.next_event(sim,{},"visit",1)
 check(B.decide(sim,{},event,"accept")=="" and V.N.villa_visitor(sim.s)==1 and V.N.visitor(sim.s)<0,"new home only")
 check(sim.valid(JSON.parse_string(JSON.stringify(sim.s))),"villa legacy save")
 var legacy=Life.new(false)
 legacy.choose_start("family")
 before=legacy.s.duplicate(true)
 check(B.next_event(legacy,{}).is_empty() and B.decide(legacy,{},event,"accept")!="" and before==legacy.s,"legacy family left intact")
 for story in B.STORIES:
  for choice in ["accept","defer","decline"]:_decision(story,choice)
 _expired()
 _corrupt()
 print("Visitors rules: ",checks," checks, failures=",failed)

func _decision(story,choice):
 var sim=fresh()
 var d={}
 var event=B.next_event(sim,d,story,1)
 var before=sim.s.duplicate(true)
 var label=story+" / "+choice+" / "
 var dirty=sim.dirty
 var refused=func(_s,_d):return false
 check(B.decide(sim,d,event,choice,refused)!="" and d.is_empty() and before==sim.s and dirty==sim.dirty,label+"write rollback")
 check(B.decide(sim,d,event,choice)=="",label+"commit")
 var cost={"visit":15,"wedding":10,"help":25}[story] if choice=="accept" else 0
 check(sim.s.time==before.time+cost and sim.s.cash==before.cash,label+"cost")
 check((V.visitor(sim.s)==1)==(story=="visit" and choice=="accept"),label+"guest")
 if choice!="accept":check(sim.s.friends==before.friends and V.read(sim.s).is_empty(),label+"no relationship change")
 var same=sim.s.duplicate(true)
 d=JSON.parse_string(JSON.stringify(d))
 check(B.valid(d,sim.s) and sim.valid(JSON.parse_string(JSON.stringify(same))),label+"json")
 check(B.decide(sim,d,event,choice)!="" and sim.s==same and B.next_event(sim,d).is_empty(),label+"repeat after load")
 sim.sleep_at(1)
 var reply=B.next_event(sim,d)
 check(reply.get("phase")=="reply" and reply.get("choice")==choice and reply.get("story")==story,label+"personal reply")
 check(B.decide(sim,d,reply,"read",refused)!="" and B.next_event(sim,d)==reply,label+"reply write rollback")
 check(B.decide(sim,d,reply,"read")=="" and B.decide(sim,d,reply,"read")!="" and B.valid(d,sim.s),label+"read once")
 if choice!="defer":return
 var due=B.next_event(sim,d,"help",7)
 check(due.get("rescheduled")==true and due.get("id")==1 and due.get("story")==story,label+"reservation takes priority")
 check(B.decide(sim,d,event,"accept")!="" and B.decide(sim,d,due,"accept")=="",label+"redeem on due date")

func _expired():
 for overdue in [false,true]:
  var sim=fresh()
  var d={}
  B.decide(sim,d,B.next_event(sim,d,"wedding",7),"defer")
  sim.sleep_at(1)
  B.decide(sim,d,B.next_event(sim,d),"read")
  if overdue:sim.sleep_at(1)
  else:sim.s.rent=0
  var event=B.next_event(sim,d)
  check(event.get("phase")=="expired","conflicting or missed invitation")
  if not overdue:
   sim.s.rent=7
   check(B.decide(sim,d,event,"cancel")!="" and B.next_event(sim,d).get("phase")=="offer","can still attend")
   sim.s.rent=0
  var before=sim.s.duplicate(true)
  check(B.decide(sim,d,event,"accept")!="" and B.decide(sim,d,event,"cancel")=="" and B.valid(d,sim.s),"cancel only")
  check(before==sim.s and B.next_event(sim,d).is_empty(),"cancel free and final")

func _corrupt():
 var sim=fresh()
 var d={}
 var event=B.next_event(sim,d,"visit",10)
 B.decide(sim,d,event,"decline")
 for change in [{"id":16},{"id":1.1},{"day":0},{"day":2},{"story":"walk"},{"choice":"walk"},{"seen":1},{"seen":true},{"x":0}]:
  var bad=d.merged(change,true)
  var prior=bad.duplicate(true)
  check(not B.valid(bad,sim.s) and B.next_event(sim,bad).is_empty() and B.decide(sim,bad,event,"accept")!="" and prior==bad,"reject "+str(change))
 sim.source="blocked"
 var before=sim.s.duplicate(true)
 check(B.decide(sim,{},event,"accept")!="" and before==sim.s,"blocked slot remains blocked")
