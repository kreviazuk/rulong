extends SceneTree

# --headless --audio-driver Dummy -s tools/friend_return_test.gd -- --smoke
const Book=preload("res://scripts/features/friend_book.gd")
const Schedule=preload("res://scripts/features/friend_schedule.gd")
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
 if not ok:
  failures+=1
  printerr("FAIL friend return ",label)
 return ok

func solo():
 var sim=MemoryLife.new()
 sim.choose_start("solo")
 return sim

func reload_book(sim):
 check(Book.valid(sim.snapshot) and sim.valid(sim.snapshot),"valid JSON save")
 sim.s.extensions=sim.snapshot.extensions.duplicate(true)

func next_day(sim):
 sim.sleep_at(3)
 reload_book(sim)

func invite(sim,who,kind):
 check(Book.plan(sim,who,kind,sim.s.day),"player invitation")
 check(Book.offer(sim.s).is_empty(),"no second booking while a plan is pending")
 var pay=Book.finish(sim,who,kind,Book.PLACES[kind],true)
 check(not pay.is_empty() and Book.offer(sim.s).is_empty(),"no offer after completing today's activity")
 reload_book(sim)
 return pay.index

func due(sim,who,kind):
 var day=sim.s.day
 var index=invite(sim,who,kind)
 next_day(sim)
 check(Book.offer(sim.s).is_empty() and not Book.respond(sim,0),"not the following morning")
 next_day(sim)
 var old=sim.s.duplicate(true)
 var offer=Book.offer(sim.s)
 check(offer.who==who and offer.day==day+2 and offer.previous==kind and offer.index==index,"offer recalls correct outing")
 check(not offer.seen and offer.kind!=kind and old==sim.s,"reading is side-effect free")
 return offer

func legacy():
 var family=MemoryLife.new()
 check(Book.valid(family.s) and Book.offer(family.s).is_empty() and not Book.respond(family,0),"legacy family")
 var sim=solo()
 var s=sim.s
 check(Book.valid(s) and Book.offer(s).is_empty() and not Book.wait_until(sim),"no friendship history")
 # Original appointments contained neither return metadata nor an inbox.
 s.extensions[Book.KEY]={"pending":{"who":20,"day":1,"kind":1},"records":{}}
 check(Book.valid(s) and Book.window(s).is_empty(),"old player invitations keep their all-day availability")
 check(not Book.wait_until(sim) and not Book.finish(sim,20,1,10,true).is_empty(),"old appointment can be completed")
 next_day(sim)
 next_day(sim)
 s.extensions[Book.KEY]={"pending":{},"records":{"20":{"day":1,"kind":1,"visits":1,"counts":[0,1,0],"clean":true}}}
 check(Book.valid(s) and sim.valid(s),"old records remain readable")
 var offer=Book.offer(s)
 check(offer.who==20 and offer.kind==2 and offer.index==1,"derive a return from an older bouquet")
 next_day(sim)
 check(Book.offer(s).is_empty() and not Book.respond(sim,1),"unanswered offer expires the next day")

func weekend():
 var sim=solo()
 var s=sim.s
 # The second bouquet has a different index from the first museum exhibit.
 invite(sim,20,1)
 next_day(sim)
 next_day(sim)
 var offer=due(sim,20,1)
 check(offer.day==5 and offer.kind==2 and offer.index==2,"Lily recalls the second bouquet on Friday")
 Book.view_offer(sim)
 reload_book(sim)
 check(Book.offer(s).seen,"read flag survives save")
 check(Book.respond(sim,0) and Book.offer(s).is_empty(),"accept today")
 reload_book(sim)
 var p=Book.pending(s)
 check(p.who==20 and p.kind==2 and p.previous==1 and p.index==2 and p.day==5,"restore original details")
 check(Book.window(s)==Schedule.window(20,2,5) and Book.window(s).slot==2,"Friday evening at the museum")
 check(not Book.respond(sim,0) and not Book.blocked(s).is_empty(),"no second response or early start")
 check(Book.finish(sim,20,2,13,true).is_empty(),"no early settlement")
 check(Book.move(sim,6) and not Book.wait_until(sim),"cannot wait through midnight")
 reload_book(sim)
 var w=Book.window(s)
 check(w==Schedule.window(20,2,6) and w.slot==1,"reschedule using Saturday's agenda")
 check(Book.pending(s).index==2 and Book.pending(s).previous==1,"rescheduling preserves the memory")
 next_day(sim)
 var cash=s.cash
 var bond=sim.greet(20)
 var energy=s.energy
 check(Book.wait_until(sim) and s.time==w.start and sim.snapshot.time==w.start,"wait until appointment and save")
 check(s.cash==cash and s.energy==energy and sim.greet(20)==bond and not Book.wait_until(sim),"waiting cannot award or charge")
 check(Book.blocked(s).is_empty() and Book.finish(sim,1,2,13,true).is_empty(),"correct guest required")
 s.time=w.last
 var pay=Book.finish(sim,20,2,13,true)
 check(pay.index==1 and pay.fresh and s.time==w.last+45,"play the new scene at the last possible minute")
 reload_book(sim)
 var r=Book.record(s,20)
 check(r.kind==2 and r.previous==1 and r.index==2 and r.visits==3,"keep original memory distinct from new scene")
 var after=s.duplicate(true)
 var writes=sim.writes
 check(Book.finish(sim,20,2,13,true).is_empty() and not Book.respond(sim,1),"no duplicate visit")
 check(after==s and writes==sim.writes,"no replayed reward or write")
 next_day(sim)
 next_day(sim)
 check(Book.offer(s).is_empty(),"a return never triggers an endless chain")

func responses():
 var sim=solo()
 var s=sim.s
 invite(sim,1,1)
 next_day(sim)
 invite(sim,3,0)
 next_day(sim)
 check(Book.offer(s).who==1,"first friend's turn")
 var before=s.duplicate(true)
 for choice in [-1,3,0.5,"0",null]:
  check(not Book.respond(sim,choice) and before==s,"reject invalid response")
 check(Book.respond(sim,2) and not Book.respond(sim,2),"decline once")
 reload_book(sim)
 check(Book.offer(s).is_empty() and Book.pending(s).is_empty() and s.cash==before.cash and s.friends==before.friends,"decline persists without penalty")
 next_day(sim)
 var offer=Book.offer(s)
 check(offer.who==3 and offer.previous==0 and offer.kind==2 and not offer.seen,"Kai suggests his favorite, independent of Mia's decline")
 check(Book.respond(sim,1) and Book.pending(s).day==5 and not Book.wait_until(sim),"choose tomorrow")
 reload_book(sim)
 check(Book.cancel(sim),"cancel an accepted return")
 reload_book(sim)
 check(Book.offer(s).is_empty() and Book.pending(s).is_empty() and not Book.respond(sim,0),"cancellation cannot resurrect the offer")
 next_day(sim)
 check(Book.offer(s).is_empty() and Book.finish(sim,3,2,13,true).is_empty(),"cancelled visit stays cancelled")

func late_and_retry():
 var sim=solo()
 var s=sim.s
 var offer=due(sim,3,2)
 check(offer.kind==0 and Book.respond(sim,0),"Kai suggests dinner after the museum")
 s.time=Book.window(s).last+1
 check(not Book.blocked(s).is_empty() and not Book.wait_until(sim) and Book.finish(sim,3,0,11,true).is_empty(),"no late entry")
 check(Book.move(sim,s.day+1),"move late return to tomorrow")
 next_day(sim)
 check(Book.wait_until(sim),"wait on the new day")
 Book.note_retry(sim,3,0)
 reload_book(sim)
 var learned=Learning.count_all(s)
 var cash=s.cash
 var pay=Book.finish(sim,3,0,11,true)
 check(not pay.clean and not pay.fresh and Learning.count_all(s)==learned,"retry flag survives a reload")
 check(s.cash==cash-12 and Book.finish(sim,3,0,11,true).is_empty() and s.cash==cash-12,"charge dinner exactly once")

func conflicts():
 var sim=solo()
 var s=sim.s
 due(sim,1,1)
 var other={"kind":"invite","stage":"booked","due":s.day,"sender":sim.PEOPLE[1]}
 s.extensions.social={"inbox":[other]}
 var before=s.duplicate(true)
 check(not Book.respond(sim,0) and s==before,"a booked invitation conflicts for this friend today")
 check(Book.respond(sim,1) and not Book.move(sim,s.day),"tomorrow is free, moving back conflicts")
 other.sender=sim.PEOPLE[2]
 check(Book.move(sim,s.day),"another friend's booking does not conflict")
 next_day(sim)
 check(Book.pending(s).is_empty() and Book.offer(s).is_empty(),"skipped return expires without another offer")
 check(Book.record(s,1).visits==1 and s.friends==before.friends,"missed return carries no reward or penalty")

func rewards():
 var sim=solo()
 for who in [1,7]:
  var offer=due(sim,who,1)
  check(offer.kind==2 and Book.respond(sim,0),"return invitation to museum")
  check(Book.wait_until(sim),"wait for scheduled visit")
  var pay=Book.finish(sim,who,2,13,true)
  check(pay.fresh==(who==1) and Learning.count_all(sim.s)==2,"same scenes with two friends teach each phrase once")
  next_day(sim)

func damaged():
 var sim=solo()
 due(sim,20,1)
 Book.respond(sim,0)
 var pending=sim.snapshot
 Book.wait_until(sim)
 Book.finish(sim,20,2,13,true)
 var finished=sim.snapshot
 for state in [pending,finished]:
  check(Book.valid(state) and sim.valid(state),"valid return fixture")
  var data=state.duplicate(true)
  var book=Book.read(data)
  var row=book.pending if not book.pending.is_empty() else book.records["20"]
  for field in ["previous","index"]:
   var correct=row[field]
   row.erase(field)
   check(not Book.valid(data),"partial return metadata "+field)
   for invalid in [-1,3,0.5,0,null,true,"1"]:
    row[field]=invalid
    check(not Book.valid(data) and not sim.valid(data),"invalid "+field+" "+str(invalid))
   row[field]=correct
 var wrong=pending.duplicate(true)
 Book.read(wrong).pending.who=3
 check(not Book.valid(wrong),"cannot use another friend's memory")
 for bad in [{"seen":1},{"answered":"yes"},{"seen":false},{"answered":false}]:
  var corrupt=pending.duplicate(true)
  Book.record(corrupt,20).merge(bad,true)
  check(not Book.valid(corrupt),"inconsistent accepted invitation "+str(bad))

func _init():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 legacy()
 weekend()
 responses()
 late_and_retry()
 conflicts()
 rewards()
 damaged()
 print("Friend returns: ",checks," checks, failures=",failures)
 quit(mini(failures,1))
