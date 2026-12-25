extends SceneTree

# --headless --audio-driver Dummy -s tools/friend_book_test.gd -- --smoke
const Book=preload("res://scripts/features/friend_book.gd")
const Learning=preload("res://scripts/features/learning_book.gd")
var checks=0
var failures=0

class MemoryLife extends "res://scripts/life.gd":
 var snapshot={}
 var writes=0
 func _init():super(false)
 func save():
  writes+=1
  snapshot=JSON.parse_string(JSON.stringify(s))

func check(ok,label):
 checks+=1
 if ok:return
 failures+=1
 printerr("FAIL friend book ",label)

func solo():
 var sim=MemoryLife.new()
 sim.choose_start("solo")
 return sim

func reload_book(sim):
 check(Book.valid(sim.snapshot) and sim.valid(sim.snapshot),"valid JSON save")
 sim.s.extensions=sim.snapshot.extensions.duplicate(true)

func invitations():
 var family=MemoryLife.new()
 var old=family.s.duplicate(true)
 check(Book.valid(family.s) and not Book.plan(family,1,0,1) and family.s==old,"legacy family slot")
 var sim=solo()
 var s=sim.s
 var before=s.duplicate(true)
 check(Book.read(s).is_empty() and Book.pending(s).is_empty() and Book.record(s,1).is_empty(),"pre-feature life")
 for who in range(1,21):
  check(Book.eligible(s,who)==(who!=16) and not Book.eligible(family.s,who),"eligibility "+str(who))
 for who in [0,16,21,-1,1.5,"1",true,null]:
  check(not Book.plan(sim,who,0,1) and Book.scenario(s,who,0)==-1,"invalid friend "+str(who))
 for kind in [3,-1,1.2,null,"0"]:check(not Book.plan(sim,1,kind,1),"invalid activity")
 for day in [0,3,1.5,null,"1"]:check(not Book.plan(sim,1,0,day),"invalid date")
 check(s==before and not Book.cancel(sim) and not Book.move(sim,2),"no changes on reads or refusals")
 check(Book.plan(sim,20,1,2),"tomorrow's invitation")
 reload_book(sim)
 check(Book.pending(s)=={"who":20,"kind":1,"day":2} and not Book.blocked(s).is_empty(),"restore upcoming plan")
 check(not Book.plan(sim,1,0,1) and Book.finish(sim,20,1,10,true).is_empty(),"only one plan, no early payment")
 check(Book.move(sim,1) and Book.pending(sim.snapshot).day==1,"move to today")
 check(not Book.move(sim,3) and Book.cancel(sim) and Book.pending(sim.snapshot).is_empty(),"cancel")
 check(Book.plan(sim,17,0,1),"invite again after cancellation")
 sim.sleep_at(3)
 reload_book(sim)
 check(Book.pending(s).is_empty() and Book.read(s).pending.day==1,"expired plan safely retained")
 check(s.cash==before.cash and s.friends==before.friends and Learning.count_all(s)==0,"no cancellation or absence penalty")
 check(Book.plan(sim,18,2,2) and Book.pending(s).who==18,"replace expired plan")
 Book.note_retry(sim,18,2)
 reload_book(sim)
 var result=Book.finish(sim,18,2,13,true)
 check(not result.clean and not result.fresh and Learning.count_all(s)==0,"restarting after a miss keeps the retry")

func hours_and_cost():
 for kind in 3:
  var sim=solo()
  var s=sim.s
  var latest=[1335,1155,1275][kind]
  var cost=[12,6,0][kind]
  var room=[11,10,13][kind]
  s.time=479
  check(Book.plan(sim,1,kind,1) and not Book.blocked(s).is_empty(),"cannot start before 08:00")
  s.time=480
  check(Book.blocked(s).is_empty(),"08:00 is open")
  s.time=latest+1
  check(not Book.can_plan(s,1,kind) and not Book.blocked(s).is_empty(),"too late today")
  check(Book.finish(sim,1,kind,room,true).is_empty() and Book.move(sim,2),"reschedule after closing")
  check(not Book.move(sim,1),"cannot reschedule back into closed hours")
  sim.sleep_at(3)
  reload_book(sim)
  s.time=latest
  s.energy=30
  s.bank=100
  if cost>0:
   s.cash=cost-1
   var before=s.duplicate(true)
   check(not Book.blocked(s).is_empty() and Book.finish(sim,1,kind,room,true).is_empty(),"bank is not spending cash")
   check(s==before,"insufficient cash preserves reservation")
  s.cash=cost
  check(Book.blocked(s).is_empty(),"inclusive last start minute")
  var prior=s.duplicate(true)
  var writes=sim.writes
  for args in [[2,kind,room,true],[1,(kind+1)%3,room,true],[1,kind,room+1,true],[1,kind,room,1]]:
   check(Book.finish(sim,args[0],args[1],args[2],args[3]).is_empty(),"reject stale or mismatched inputs")
  check(s==prior and sim.writes==writes,"rejections are side-effect free")
  var pay=Book.finish(sim,1,kind,room,false)
  check(pay.cost==cost and s.cash==0 and s.bank==100,"debit exact wallet amount")
  check(s.time==latest+45 and s.energy==(50 if kind==0 else 30),"duration and energy")
  check(not pay.fresh and Learning.count_all(s)==0 and sim.writes==writes+1,"retry completes outing without a new expression")
  check(Book.record(s,1).visits==1 and not Book.record(s,1).clean,"retry retained")
  check(sim.PEOPLE[1] in s.today.back() and sim.EN[room] in s.today.back(),"diary names friend and place")
  var paid=s.duplicate(true)
  check(Book.finish(sim,1,kind,room,true).is_empty() and s==paid,"practice cannot pay or teach twice")
  check(not Book.plan(sim,2,2,s.day) and Book.plan(sim,2,2,s.day+1),"one outing across all friends per day")
  check(not Book.move(sim,s.day),"cannot move onto a completed day")
  reload_book(sim)

func history():
 var sim=solo()
 var s=sim.s
 var who=3
 var counts=[0,0,0]
 var visits=0
 for kind in 3:
  for n in 4:
   var index=(who-1+n)%3
   check(Book.scenario(s,who,kind)==index and Book.plan(sim,who,kind,s.day),"personal scenario rotation")
   var bond=sim.greet(who)
   var result=Book.finish(sim,who,kind,Book.PLACES[kind],true)
   counts[kind]+=1
   visits+=1
   var gain=4 if kind==Book.Lines.favorite(who) else 3
   check(result.bond==gain and sim.greet(who)==bond+gain,"favorite activity bonus")
   check(result.index==index and result.fresh==(n<3),"learn each activity scenario once")
   reload_book(sim)
   var ask=Book.Games.get_case(kind,index).ask
   var id=Learning.lookup(sim,ask[0])
   if id=="":id="friend-plan-%d-%d"%[kind,index]
   check(Learning.row(s,id).slice(0,2)==ask,"learn the friend's bilingual request")
   var r=Book.record(s,who)
   check(r.clean and r.day==s.day and r.kind==kind and r.visits==visits,"latest meeting after load")
   for i in 3:check(r.counts[i]==counts[i],"individual activity totals")
   if kind==0:check(s.energy==100,"meal recovery is capped")
   sim.sleep_at(3)
 check(Learning.count_all(s)==9,"nine distinct prompts")
 sim.reward(6,99)
 check(Book.plan(sim,6,2,s.day),"second friend")
 var second=Book.finish(sim,6,2,13,true)
 check(second.bond==1 and sim.greet(6)==100 and not second.fresh,"capped bond and shared expression deduplication")
 check(Book.record(s,6).visits==1 and Book.record(s,who).visits==12 and sim.valid(sim.snapshot),"independent friend totals")

func damaged():
 var sim=solo()
 Book.plan(sim,1,0,1)
 Book.finish(sim,1,0,11,false)
 Book.plan(sim,2,1,2)
 var state=sim.snapshot
 check(Book.valid(state),"valid control")
 for bad in [{"pending":[]},{"records":null},{"pending":{"who":1}},{"records":{"16":{}}}]:
  var corrupt=state.duplicate(true)
  corrupt.extensions[Book.KEY].merge(bad,true)
  check(not Book.valid(corrupt) and not sim.valid(corrupt),"bad structure "+str(bad))
 for bad in [{"who":16},{"who":0},{"who":21},{"kind":3},{"kind":0.5},{"day":1},{"day":3},{"day":1.2},{"retry":1}]:
  var corrupt=state.duplicate(true)
  corrupt.extensions[Book.KEY].pending.merge(bad,true)
  check(not Book.valid(corrupt),"invalid pending "+str(bad))
 for bad in [{"kind":1},{"day":2},{"visits":0},{"visits":2},{"clean":1},{"counts":[]},
             {"counts":[0,0,0]},{"counts":[1,1,0]},{"counts":[0.5,0.5,0]},{"counts":[1,false,0]}]:
  var corrupt=state.duplicate(true)
  corrupt.extensions[Book.KEY].records["1"].merge(bad,true)
  check(not Book.valid(corrupt),"bad outing "+str(bad))
 for id in ["01","0","16","21","two","2"]:
  var corrupt=state.duplicate(true)
  corrupt.extensions[Book.KEY].records[id]=Book.record(state,1).duplicate(true)
  check(not Book.valid(corrupt),"invalid friend or two visits on the same day "+id)
 var overlapping=state.duplicate(true)
 overlapping.day=5
 var book=Book.read(overlapping)
 book.pending={}
 book.records["2"]={"day":2,"kind":1,"visits":2,"counts":[0,2,0],"clean":true}
 check(not Book.valid(overlapping),"three visits cannot fit into the first two days")
 state.extensions.erase("life_path")
 check(not Book.valid(state),"no social plans in a legacy family slot")

func _init():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 invitations()
 hours_and_cost()
 history()
 damaged()
 print("Friend book: ",checks," checks, failures=",failures)
 quit(mini(failures,1))
