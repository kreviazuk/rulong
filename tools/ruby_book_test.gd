extends SceneTree

# Use the actual life clock, housing, diary and save system. The scratch slot
# below is unique to each test process and never refers to the player's save.
const Life=preload("res://scripts/life.gd")
const Book=preload("res://scripts/features/ruby_book.gd")
var book=Book.new()
var checks=0
var errors=0

func check(ok,note):
 checks+=1
 if ok:return
 errors+=1
 printerr("FAIL ",note)

func opening():
 var sim=Life.new(false)
 var legacy=sim.s.duplicate(true)
 legacy.erase("extensions")
 check(sim.valid(legacy) and Book.valid({}),"old saves")
 sim.s.extensions.other={"name":"keep"}
 var before=sim.s.duplicate(true)
 check(book.day_no(sim)==1 and book.current(sim,0)=="red_socks","first morning")
 check(book.period(sim)==0 and book.preferred(sim)==0,"new game recommendation")
 check(book.place(sim,"bedroom")=="inn" and book.place(sim,"lounge")=="inn","inn")
 check(book.place(sim,"classroom")=="school","activity room")
 check(book.available(sim,0) and not book.available(sim,1) and not book.available(sim,2),"first period")
 check(book.memories(sim)==[] and book.yesterday(sim,"red_socks")==[],"no first-day memory")
 check(book.growth(sim).collected==0 and sim.s==before,"browsing does not select a starting day")
 check(not book.start(sim,"red_socks","home"),"wrong building")
 check(not book.start(sim,"unknown","inn") and not book.start(sim,"teddy_breakfast","inn"),"unknown and future")
 check(not book.start(sim,book.current(sim,1),"school"),"afternoon locked")
 check(not book.review(sim,"red_socks",true) and not book.review(sim,"missing",false),"no review before completion")
 check(not book.wait_for(sim,-1) and not book.wait_for(sim,0) and not book.wait_for(sim,3),"invalid time skip")
 check(sim.s==before,"denied commands have no side effects")
 sim.s.time=719.9
 check(book.period(sim)==0 and book.wait_for(sim,1) and sim.s.time==720.,"noon boundary")
 check(book.period(sim)==1 and book.preferred(sim)==1 and not book.wait_for(sim,1),"no backward wait")
 check(book.available(sim,0) and book.available(sim,1) and not book.available(sim,2),"morning catch-up")
 sim.s.time=1079.9
 check(book.period(sim)==1 and book.wait_for(sim,2) and sim.s.time==1080.,"evening boundary")
 check(book.period(sim)==2 and book.preferred(sim)==2,"evening selected")
 check(book.available(sim,0) and book.available(sim,1) and book.available(sim,2),"evening catch-up")
 check(sim.s.energy==before.energy and sim.s.cash==before.cash and sim.s.extensions==before.extensions,"waiting only advances time")

func carry_over():
 var sim=Life.new(false)
 sim.s.day=35
 sim.s.time=1085.
 sim.s.cn=false
 check(book.day_no(sim)==1 and book.current(sim,0)=="red_socks","late adoption starts at first activity")
 var morning=book.current(sim,0)
 var noon=book.current(sim,1)
 var evening=book.current(sim,2)
 check(book.start(sim,noon,"school") and book.preferred(sim)==1,"pending beats recommendation")
 check(book.start(sim,evening,"inn") and book.start(sim,morning,"inn"),"three independent starts")
 var pending=book.read(sim).pending
 check(pending.size()==3 and pending.bedroom.language=="en","language and independent rooms")
 pending.bedroom.language="audio"
 pending.bedroom.clean=false
 check(book.advance_step(sim,morning,"inn","find"),"morning found")
 check(book.advance_step(sim,evening,"inn","find") and book.advance_step(sim,evening,"inn","say"),"evening ready")
 sim.rent()
 check(sim.housed() and book.place(sim,"lounge")=="home" and book.place(sim,"bedroom")=="home","move in")
 check(not book.advance_step(sim,morning,"inn","say") and book.finish(sim,evening,"inn","solo").is_empty(),"old address invalid")
 check(sim.sleep_at(1) and book.day_no(sim)==2,"new day")
 check(book.current(sim,0)==morning and book.current(sim,1)==noon and book.current(sim,2)==evening,"held across midnight")
 check(book.available(sim,1) and book.available(sim,2) and book.preferred(sim)==0,"carry-over even before noon")
 check(book.start(sim,morning,"home") and pending.bedroom.language=="audio" and not pending.bedroom.clean,"resume assistance and language")
 check(pending.bedroom.started==35 and pending.bedroom.phase=="say","preserve original day and phase")
 check(book.advance_step(sim,morning,"home","say"),"resume at home")
 var receipt=book.finish(sim,morning,"home","solo")
 check(receipt.get("xp")==10 and receipt.get("bond")==2,"no reset bonus after move")
 check(book.current(sim,0)==morning and not book.available(sim,0),"one per time slot")
 check(not book.start(sim,book.by_room.bedroom[2],"home"),"cannot double up after carry-over")
 check(not book.finish(sim,evening,"home","together").is_empty(),"yesterday's evening choice")
 check(book.preferred(sim)==1 and book.memories(sim).is_empty(),"credit goes to completion day")
 check(sim.sleep_at(1) and book.memories(sim)==[morning,evening],"ordered memories")
 check(book.yesterday(sim,morning)==Book.stories[morning].solo.later,"remember correct route")
 check(book.yesterday(sim,evening)==Book.stories[evening].together.later,"second route independent")
 check(book.yesterday(sim,noon)==[],"unfinished activity has no follow-up")
 while sim.housed():sim.sleep_at(1)
 check(book.place(sim,"bedroom")=="inn" and book.memories(sim).is_empty(),"lease expiry and stale memory")
 check(book.current(sim,1)==noon and book.place(sim,"classroom")=="school","school held through rent expiry")
 sim.s.cash=1200
 check(sim.buy_home(sim.apartment_quote()) and book.place(sim,"lounge")=="home","homeowner")

func campaign():
 var sim=Life.new(false)
 sim.s.cash=1500
 check(sim.buy_home(sim.apartment_quote()),"campaign house")
 var money=sim.s.cash
 var xp=sim.s.xp
 var bond=sim.greet(16)
 var total=0
 var solo=0
 var mastered={}
 var retry={}
 var seen={}
 for week in 2:
  for day in Book.DAYS:
   check(book.day_no(sim)==day+1,"weekly rotation")
   var completed=[]
   for index in 3:
    var room=Book.ROOMS[index]
    if index>0:check(book.wait_for(sim,index),"wait for "+room)
    var id=book.current(sim,index)
    var here=book.place(sim,room)
    var branch="together" if week==0 else "solo"
    var row=Book.stories[id]
    var clean=(total+week)%3!=1
    var t=sim.s.time
    check(int(row.day)==day+1 and row.room==room and not seen.has(id+branch),"one narrative per day "+id)
    seen[id+branch]=true
    check(book.available(sim,index) and book.start(sim,id,here),"start "+id)
    var p=book.pending(sim,room)
    check(p.phase=="find" and p.clean,"fresh challenge")
    p.clean=clean
    check(not book.advance_step(sim,id,here,"say") and book.finish(sim,id,here,branch).is_empty(),"cannot skip search")
    check(book.advance_step(sim,id,here,"find") and not book.advance_step(sim,id,here,"find"),"single find")
    check(book.finish(sim,id,here,branch).is_empty(),"cannot skip reply")
    check(book.advance_step(sim,id,here,"say") and not book.advance_step(sim,id,here,"say"),"single reply")
    check(not book.advance_step(sim,id,here,"choose") and book.finish(sim,id,here,"other").is_empty(),"invalid choice")
    check(book.finish(sim,id,"cafe",branch).is_empty() and book.pending(sim,room).phase=="choose","venue check")
    check(sim.s.time==t and sim.s.cash==money and sim.s.xp==xp and sim.greet(16)==bond,"no early payment")
    var result=book.finish(sim,id,here,branch)
    var reward=12 if clean else 10
    var change=mini(100-bond,3-week)
    xp+=reward
    bond+=change
    total+=1
    solo+=week
    if clean:mastered[id]=true
    if clean:retry.erase(id)
    else:retry[id]=true
    check(result.get("first")== (week==0) and result.get("branch")==branch and result.get("clean")==clean,"first and repeat "+id)
    check(result.get("xp")==reward and result.get("bond")==change,"display exact reward, including cap")
    check(sim.s.xp==xp and sim.greet(16)==bond and sim.s.cash==money and sim.s.time==t+10.,"life changes")
    var rec=book.records(sim)[id]
    check(rec.visits==week+1 and rec.mastered==mastered.has(id) and rec.retry==not clean,"mastery persists")
    check(book.pending(sim,room).is_empty() and book.finished(sim,index) and not book.available(sim,index),"cleared pending")
    var before=sim.s.duplicate(true)
    check(not book.start(sim,id,here) and book.finish(sim,id,here,branch).is_empty() and sim.s==before,"no replay payment")
    var growth=book.growth(sim)
    check(growth.total==total and growth.solo==solo and growth.bond==bond,"growth counters")
    check(growth.joy==mini(100,50+3*total-solo) and growth.independence==mini(100,2*(total+solo)),"growth caps")
    check(growth.english==mastered.size() and growth.retry==retry.size(),"growth counts unique lines")
    check(sim.s.today.back().contains(row[branch].reaction[0]),"diary quote")
    check(Book.valid(JSON.parse_string(JSON.stringify(book.read(sim))),sim.s.day) and sim.valid(sim.s),"valid after "+id)
    completed.append(id)
   check(sim.sleep_at(1) and book.memories(sim)==completed,"three stories next morning")
   for id in completed:
    var branch="together" if week==0 else "solo"
    check(book.yesterday(sim,id)==Book.stories[id][branch].later,"next-day continuity "+id)
    check(sim.s.diary.back().lines.any(func(sentence):return sentence.contains(Book.stories[id][branch].reaction[0])),"saved diary")
 check(seen.size()==2*Book.stories.size() and book.growth(sim).collected==Book.stories.size(),"both paths everywhere")
 var last=book.memories(sim).back()
 var remembered=book.yesterday(sim,last)
 for status in [false,true,false]:
  var expected=sim.s.duplicate(true)
  var record=expected.extensions.ruby.record[last]
  record.reviews+=1
  record.retry=not status
  if status:record.mastered=true
  check(book.review(sim,last,status) and sim.s==expected,"review only changes practice fields")
  check(book.yesterday(sim,last)==remembered,"practice does not rewrite yesterday")

func serialization():
 var slot="user://qa-ruby-book-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
 var files=[slot,slot+".bak",slot+".writing"]
 for file in files:
  if FileAccess.file_exists(file):
   check(false,"scratch collision")
   return
 var sim=Life.new(false,slot)
 sim.s.extensions.independent={"points":14}
 var key=book.current(sim,0)
 book.start(sim,key,"inn")
 var p=book.pending(sim,"bedroom")
 p.clean=false
 p.language="audio"
 book.advance_step(sim,key,"inn","find")
 sim.local=true
 sim.save()
 sim.local=false
 var read=Life.new(true,slot)
 read.local=false
 check(sim.saved and not read.fallback and read.valid(read.s),"load active order")
 check(book.pending(read,"bedroom")==JSON.parse_string(JSON.stringify(p)),"JSON pending")
 check(book.advance_step(read,key,"inn","say") and not book.finish(read,key,"inn","solo").is_empty(),"resume order")
 read.local=true
 read.save()
 read.local=false
 var done=Life.new(true,slot)
 done.local=false
 check(not done.fallback and book.records(done)[key].retry and done.s.extensions.independent.points==14,"record and other features")
 check(done.sleep_at(3) and book.yesterday(done,key)==Book.stories[key].solo.later,"saved choice follow-up")
 recover_and_resume(slot,key,p)
 var dir=DirAccess.open("user://")
 for file in files:
  if FileAccess.file_exists(file):check(dir.remove(file)==OK,"remove scratch slot")

func recover_and_resume(slot,key,original):
 # Keep the JSON readable but make the completion date impossible. Life
 # should roll back to the earlier save at the English reply, not reset.
 var backup=FileAccess.get_file_as_string(slot+".bak")
 var corrupt=JSON.parse_string(FileAccess.get_file_as_string(slot))
 corrupt.state.extensions.ruby.record[key].day=corrupt.state.day+1
 var file=FileAccess.open(slot,FileAccess.WRITE)
 if file==null:
  check(false,"open scratch primary")
  return
 file.store_string(JSON.stringify(corrupt))
 file.close()
 var restored=Life.new(true,slot)
 var expected=JSON.parse_string(JSON.stringify(original))
 check(not restored.valid(corrupt.state),"life rejects future completion in JSON")
 check(restored.fallback and restored.s.day==1,"load backup on invalid Ruby progress")
 check(book.pending(restored,"bedroom")==expected and book.records(restored).is_empty(),"resume from backup before choice")
 check(restored.sleep_at(3) and restored.saved and not restored.fallback,"save after rollback")
 check(FileAccess.get_file_as_string(slot+".bak")==backup,"do not rotate corrupt data over usable backup")
 var next=Life.new(true,slot)
 next.local=false
 check(not next.fallback and next.s.day==2 and book.day_no(next)==2,"load repaired primary next day")
 check(book.current(next,0)==key and book.pending(next,"bedroom")==expected,"unfinished story survives sleep and reload")
 check(book.start(next,key,"inn") and book.advance_step(next,key,"inn","say"),"continue saved step on a later day")
 var result=book.finish(next,key,"inn","together")
 check(result.get("xp")==10 and result.get("bond")==3 and result.get("first")==true,"assistance survives backup and reload")
 check(book.current(next,0)==key and not book.available(next,0) and not book.start(next,book.by_room.bedroom[2],"inn"),"only one morning award after recovery")
 next.local=true
 check(next.sleep_at(3) and next.saved,"save changed choice after recovery")
 var third=Life.new(true,slot)
 third.local=false
 check(not third.fallback and third.s.day==3 and book.memories(third)==[key],"follow-up counted from completion day")
 check(book.yesterday(third,key)==Book.stories[key].together.later and book.pending(third,"bedroom").is_empty(),"remember only recovered choice")
 check(book.growth(third).solo==0 and book.growth(third).total==1 and third.s.extensions.independent.points==14,"rollback counters and unrelated data")

func reject(sim,bad,note):
 var state=sim.s.duplicate(true)
 state.extensions.ruby=bad
 check(not Book.valid(bad,state.day),"book rejects "+note)
 check(not sim.valid(state),"life rejects "+note)

func validation():
 var sim=Life.new(false)
 sim.s.day=4
 var id=book.current(sim,0)
 book.start(sim,id,"inn")
 var d=book.read(sim)
 check(sim.valid(sim.s),"valid pending")
 reject(sim,[],"non-dictionary extension")
 for pair in [["anchor",0],["anchor",1.5],["anchor",5],["pending",[]],["record",false],["total",-1],["solo",3]]:
  var bad=d.duplicate(true)
  bad[pair[0]]=pair[1]
  reject(sim,bad,str(pair))
 for pair in [["id","other"],["id",book.current(sim,1)],["phase","end"],["language","de"],["clean",0],["started",-1],["started",3],["started",4.5],["started",5]]:
  var bad=d.duplicate(true)
  bad.pending.bedroom[pair[0]]=pair[1]
  reject(sim,bad,"pending "+str(pair))
 var pending=d.pending.duplicate(true)
 book.advance_step(sim,id,"inn","find")
 book.advance_step(sim,id,"inn","say")
 book.finish(sim,id,"inn","together")
 for pair in [["branch","maybe"],["day",0],["day",3],["day",4.5],["day",5],["day","4"],["visits",0],["reviews",0.5],["clean",1],["retry",null],["mastered","yes"]]:
  var bad=d.duplicate(true)
  bad.record[id][pair[0]]=pair[1]
  reject(sim,bad,"record "+str(pair))
 var bad=d.duplicate(true)
 bad.pending=pending
 reject(sim,bad,"pending and completed in the same period")
 bad=d.duplicate(true)
 bad.record[book.by_room.bedroom[2]]=d.record[id].duplicate(true)
 bad.total+=1
 reject(sim,bad,"two stories in one period on one day")
 check(Book.valid(d,sim.s.day) and sim.valid(sim.s),"original record intact")

func _init():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 opening()
 carry_over()
 campaign()
 serialization()
 validation()
 print("Ruby book tests: ",checks," checks, failures=",errors)
 quit(mini(1,errors))
