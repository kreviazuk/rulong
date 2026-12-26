extends "res://tools/lights_roots_test.gd"

const T=preload("res://scripts/features/lights/ties.gd")
const V=T.V
const B=T.B

func show_ties():
 h.open(sim,"ties",T)
 h.game.draw(h)
 check(T.valid(h.data,h.s) and sim.valid(h.s),"Bay Ties opens and validates")

func restore():
 var s=JSON.parse_string(JSON.stringify(sim.s))
 check(sim.valid(s),"full JSON validates")
 sim.s=s
 show_ties()

func choose(op,v=null):
 h.step(.05)
 h.step(.05)
 h.step(.05)
 var hit=press(op,v)
 for b in h.game.hot:
  check(Desk.FIELD.encloses(b[0]),"button in bounds")
 check(sim.valid(JSON.parse_string(JSON.stringify(sim.s))),"valid after "+str([op,v]))
 return hit

func visit(who):
 choose("picker","who")
 choose("select",who)
 check(h.game.who==who,"selected friend")

func confidences():
 fresh()
 check(T.read(sim.s).is_empty() and T.valid({},sim.s),"old save")
 show_ties()
 for id in T.IDS:
  visit(id)
  var start=sim.s.time
  choose("secret","listen")
  check(sim.s.time==start,"trust required")
  choose("chat")
  check(not T.chat(h,id),"one chat")
  choose("secret","listen")
  var r=T.profile(sim.s,id)
  check(r.secret==1,"confided")
  if id%3==0:
   choose("secret","keep")
   check(r.secret==4 and r.helper==0,"kept private")
  else:
   if id%3==2:V._change(sim,id,1,6)
   choose("secret","ask")
   var permission=id%3==2
   check(r.secret==(2 if permission else 3),"decision")
   choose("picker","tell")
   choose("select",T.witness(id))
   check(h.game.pending==T.witness(id),"confirmation")
   choose("cancel")
   check(r.helper==0,"no disclosure on cancel")
   var trust=V.profile(h.s,id).trust
   choose("picker","tell")
   choose("select",T.witness(id))
   choose("tell")
   check(r.secret==(5 if permission else 6) and r.helper==T.witness(id),"knowledge")
   check(V.profile(h.s,id).trust==(trust+4 if permission else maxi(0,trust-6)),"consequence")
  check(not T.secret(h,id,"keep") and not T.secret(h,id,"tell",T.recipient(id)),"no replay")
 restore()
 for id in T.IDS:check(T.profile(h.s,id).secret>=4,"survives")

func misunderstandings():
 fresh()
 show_ties()
 choose("tab",1)
 choose("rumor","hear")
 check(not T.rumor(h,1,"explain"),"witness cannot prove contents")
 restore()
 choose("tab",1)
 choose("rumor","check")
 choose("rumor","explain")
 check(T.profile(h.s,1).rumor==4,"facts")
 visit(2)
 choose("rumor","hear")
 choose("rumor","blame")
 check(not T.rumor(h,2,"mend") and B.person(h.s,2).grudge==3,"let it cool down")
 day()
 restore()
 choose("tab",1)
 visit(2)
 choose("rumor","mend")
 check(B.person(h.s,2).grudge==0,"made peace")

func close_friends():
 fresh()
 show_ties()
 choose("chat")
 choose("tab",2)
 choose("friend","invite")
 choose("friend","pass")
 check(not T.friendship(h,1,"invite") and sim.greet(1)==3,"refusal costs no friendship")
 day()
 restore()
 choose("tab",2)
 choose("friend","invite")
 restore()
 choose("tab",2)
 choose("friend","accept")
 var r=T.profile(h.s,1)
 check(r.since==h.s.day,"accepted")
 for i in 8:
  var answer=[0,2,1][T.request(h.s,1)]
  var t=h.s.time
  choose("help",(answer+1)%3)
  check(t==h.s.time,"no charge for guessing")
  choose("help",answer)
  check(not T.friendship(h,1,"help",answer) and h.s.time==t+20,"help once")
  if i<7:
   check(not T.friendship(h,1,"week"),"too soon")
   day()
   h.game.draw(h)
 var cash=h.s.cash
 choose("friend","week")
 check(h.s.cash==cash-5 and r.week==1,"one anniversary")
 restore()
 check(not T.friendship(h,1,"week"),"no duplicate after reload")

func rivals():
 fresh()
 show_ties()
 choose("tab",3)
 choose("race","solo")
 choose("stroke")
 restore()
 var r=T.profile(h.s,1)
 check(r.tries==1 and h.game.tab==3,"paid race retained")
 for i in 2:
  h.game.phase=4.
  choose("stroke")
 check(r.lost==1 and not T.race(h,1,"solo"),"loss recorded")
 day()
 h.game.draw(h)
 choose("race","solo")
 for i in 3:
  h.game.phase=PI-.4
  choose("stroke")
 check(r.won==1,"win recorded")
 day()
 h.game.draw(h)
 choose("race","team")
 for i in 3:
  h.game.phase=PI-.4
  choose("stroke")
 check(r.teams==1 and r.won==1,"team run")
 day()
 h.game.draw(h)
 choose("race","peace")
 restore()
 check(T.profile(h.s,1).truce,"truce kept")

func gathering():
 fresh()
 show_ties()
 choose("tab",4)
 choose("picker","guest")
 choose("select",5)
 choose("meal")
 choose("game")
 choose("game")
 choose("seat")
 var money=h.s.cash
 choose("host")
 check(h.data.dinner.score==3 and h.s.cash==money-10 and not T.mail(h),"wishes met")
 day()
 restore()
 check(h.game.tab==4,"open letter first")
 choose("mail")
 check(sim.greet(1)==4 and sim.greet(5)==4 and not T.mail(h),"reward both once")
 fresh()
 solo()
 if not couple():return
 B.state(sim).on=true
 B.write_letter(sim,1)
 show_ties()
 visit(20)
 choose("tab",1)
 check(not T.rumor(h,20,"hear"),"real letter is not hearsay")
 choose("repair")
 check(B.person(sim.s,20).envy==0,"partner boundaries")
 day()
 check(N.finish(sim,20,"baby","Sky"),"expecting")
 day()
 day()
 if not sim.housed():
  sim.s.cash+=500
  sim.rent()
 if not check(N.finish(sim,20,"birth"),"birth"):return
 sim.s.day+=40
 var kids=sim.extension_state("lights").get_or_add("kids",{})
 if not kids:kids.merge(Kids.initial())
 kids.first=Kids.record("Sky",N.family(sim.s).born)
 kids.first.away=true
 var before=Kids.bond(sim.s,"Sky")
 show_ties()
 choose("tab",4)
 choose("picker","guest")
 choose("select",21)
 choose("host")
 check(h.data.dinner.away,"away guest invited")
 day()
 restore()
 choose("mail")
 check(Kids.bond(sim.s,"Sky")>before and Kids.profiles(sim.s)[0].away,"invitation doesn't change residence")
 sim.s.day+=120
 check(Legacy.inherit_home(sim) and T.read(sim.s).is_empty(),"heir has no personal records")
 check(N.Daily.read(sim.s).archive.back().memories.lights.ties.dinner.read,"archived")
 persist()

func surprises():
 for scene in 3:
  for option in 3:
   fresh()
   var store={}
   var who=-1
   if scene==1:
    h.open(sim,"business",T.Counter.B)
    h.game.launch(h)
    store=h.data.stores["0"]
   if scene==2:
    var o=T.M.begin(sim).offer
    who=o.who
   show_ties()
   choose("tab",5)
   choose("scene",scene)
   if option==2:
    check(not T.incident(h,1,scene,option,0),"insufficient fund")
    check(T.Fund.move(sim,30),"save")
   var money=h.s.cash
   var clock=h.s.time
   choose("event",option)
   check(h.s.cash==money-(T.FEES[scene][option] if option==1 else 0),"cash spent once")
   if option==2:check(T.Fund.read(h.s).pot==30-T.FEES[scene][2],"fund spent once")
   check(h.s.time==clock+T.MINUTES[scene][option],"minutes")
   if scene==1:check(store.stock==(7 if not option else 9) and store.style>0,"shop stock and restoration")
   if scene==2:check(T.M.read(h.s).offer.is_empty()==(option!=0) and who>0,"move settled or protected")
   restore()
   check(not T.incident(h,1,scene,option,0),"one incident per day")

func weekend():
 fresh()
 sim.s.day=6
 check(T.Weekend.offer(sim).is_empty(),"single player gets no romantic invitation")
 fresh()
 solo()
 if not couple():return
 var w=T.Weekend
 var photo=D.memory(sim.s,20).duplicate()
 while (int(sim.s.day)-1)%7!=5:day()
 var sat=sim.s.duplicate(true)
 show_ties()
 var invite=h.game.letter
 if not check(invite and invite.who==20 and invite.photo==photo.day,"partner remembers original photo"):return
 check(invite.title==D.Lines.get_date(20).paths[photo.choice].title,"recall first date activity")
 var first=h.s.time
 choose("later")
 check(h.s.time==first,"read later")
 choose("read")
 choose("weekend","pass")
 check(w.offer(sim).is_empty() and h.s.time==first,"pass with no penalty")
 day()
 restore()
 check(not h.game.letter,"no repeat Sunday")
 sim.s=sat.duplicate(true)
 show_ties()
 choose("weekend","sunday")
 check(not w.offer(sim) and not w.answer(h,invite,"go"),"reschedule once")
 day()
 restore()
 var second=h.game.letter
 if not check(second and second.day==sim.s.day and second.site==invite.site,"same destination Sunday"):return
 var jumps=[]
 h.action=func(kind,site):jumps.append([kind,site])
 check(not w.answer(h,second,"go"),"cannot start early")
 choose("weekend","wait")
 check(h.s.time==second.slot.start,"wait until scheduled time")
 choose("weekend","go")
 var route=w.Walk.route(sim.s)
 if not check(route and route.who==20 and route.site==second.site and jumps==[["depart",route.site]],"real coast route requested"):return
 check(w.Walk.leader(sim.s)==1 and route.kid=="","partner leads family route")
 restore()
 check(not w.answer(h,second,"go") and jumps.size()==1,"no repeat departure after reload")
 var before=sim.greet(20)
 check(w.Walk.finish(sim,route.site,1,"","Weekend walk")!="" and sim.greet(20)==before+2,"collect postcard at destination")
 check(not w.offer(sim) and D.memory(sim.s,20)==JSON.parse_string(JSON.stringify(photo)),"preserve photo and limit invitations")
 restore()
 sim.s=sat.duplicate(true)
 show_ties()
 check(w.Walk.begin(sim,1,17,""),"preexisting walk")
 check(not w.offer(sim) and not w.answer(h,invite,"pass") and w.Walk.route(sim.s).who==1,"existing walk untouched")
 sim.s=sat.duplicate(true)
 check(Book.plan(sim,1,1,sim.s.day) and not w.offer(sim),"no conflict with friend's plan")
 sim.s=sat.duplicate(true)
 sim.s.time=invite.slot.last+1
 check(not w.offer(sim),"partner has left for the day")
 sim.s=sat.duplicate(true)
 sim.s.extensions.lights.family.apart=true
 check(not w.offer(sim),"respect time apart")
 sim.s=sat.duplicate(true)
 sim.s.extensions.lights.routines={"people":{"p20":{"stamp":0,"wins":0,"agenda":[0,0,0,0,0,0,7,7,7,7,7,7]}},"log":[]}
 check(not w.offer(sim),"let a tired partner rest")
 sim.s=sat.duplicate(true)
 sim.s.extensions.lights.cinema={"active":{"guest":20}}
 check(not w.offer(sim),"finish film first")
 sim.s=sat.duplicate(true)
 sim.s.extensions.lights.ties=T.fresh()
 for row in [{},{"day":1,"since":1,"reply":"go","who":20},{"day":6,"since":2,"reply":"go","who":16},{"day":7,"since":2,"reply":"sunday","who":20}]:
  if row:check(not w.valid(row,sim.s),"invalid reply rejected")
 h.action=Callable()

func corrupt():
 fresh()
 show_ties()
 choose("chat")
 for key in T.blank():
  for v in [-1,1.1,null,"",[],{},9999999]:
   var d=h.data.duplicate(true)
   d.people["1"][key]=v
   check(not T.valid(d,h.s),"reject malformed "+key)
 for field in ["dinner","event","people"]:
  for v in [null,[],{"bogus":true},false,1]:
   var d=h.data.duplicate(true)
   d[field]=v
   check(not T.valid(d,h.s),"reject malformed "+field)
 h.s.time=1437
 check(not T.incident(h,1,0,0,0) and not T.race(h,1,"solo") and not T.secret(h,1,"listen"),"late")
 check(T.valid(h.data,h.s),"still valid")

func _initialize():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 confidences()
 misunderstandings()
 close_friends()
 rivals()
 gathering()
 surprises()
 weekend()
 corrupt()
 print("Bay Ties: ",tested," checks, failures=",failures)
 quit(1 if failures else 0)
