extends SceneTree

# --headless --audio-driver Dummy -s tools/friend_story_book_test.gd -- --smoke
const Book=preload("res://scripts/features/friend_story_book.gd")
const Friends=preload("res://scripts/features/friend_book.gd")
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
  printerr("FAIL friend story ",label)
 return ok

func solo():
 var sim=MemoryLife.new()
 sim.choose_start("solo")
 return sim

func reload_book(sim):
 check(Book.valid(sim.snapshot) and sim.valid(sim.snapshot),"valid JSON save")
 sim.s.extensions=sim.snapshot.extensions.duplicate(true)

func tomorrow(sim):
 sim.sleep_at(3)
 reload_book(sim)

func outing(sim,who):
 var kind=(Friends.Lines.favorite(who)+1)%3
 check(Friends.plan(sim,who,kind,sim.s.day),"invite friend")
 check(not Friends.finish(sim,who,kind,Friends.PLACES[kind],false).is_empty(),"complete outing")

func legacy():
 var family=MemoryLife.new()
 check(Book.valid(family.s) and not Book.mark_read(family,1),"old family save")
 var sim=solo()
 var s=sim.s
 var before=s.duplicate(true)
 check(Book.valid(s) and Book.record(s,1).is_empty() and Book.phase(s,1)=="locked","blank save")
 for id in [-1,0,16,21,1.5,true,"1",null]:
  check(Book.phase(s,id)=="locked" and not Book.unread(s,id),"invalid friend "+str(id))
  check(not Book.mark_read(sim,id) and Book.respond(sim,id,0).is_empty() and Book.collect(sim,id,0).is_empty(),"invalid friend cannot participate")
 check(before==s,"no read-time migration")
 outing(sim,1)
 tomorrow(sim)
 check(Book.phase(s,1)=="locked","one outing")
 outing(sim,1)
 check(sim.greet(1)==6 and Book.phase(s,1)=="locked","second outing still today")
 tomorrow(sim)
 s.friends["1"]=5
 check(Book.phase(s,1)=="locked" and not Book.mark_read(sim,1),"six friendship points required")
 s.friends["1"]=6
 check(Book.phase(s,1)=="ready" and Book.unread(s,1) and not s.extensions.has(Book.KEY),"day after second outing")
 check(Book.respond(sim,1,0).is_empty(),"opening the conversation comes first")
 outing(sim,1)
 check(Book.phase(s,1)=="ready","third outing cannot relock unread story")
 var writes=sim.writes
 before=s.duplicate(true)
 check(Book.mark_read(sim,1) and not Book.mark_read(sim,1) and sim.writes==writes+1,"open once")
 var after=s.duplicate(true)
 after.extensions.erase(Book.KEY)
 check(before==after and not Book.unread(s,1),"opening has no other effects")
 reload_book(sim)
 check(Book.record(s,1).opened==3 and Book.phase(s,1)=="ready","opened date survives JSON")
 tomorrow(sim)
 outing(sim,1)
 check(Book.phase(s,1)=="ready" and not Book.unread(s,1),"new outing does not reset the story")
 var original=Friends.read(s).duplicate(true)
 var cash=s.cash
 var time=s.time
 var bond=sim.greet(1)
 for choice in [-1,2,0.5,null,true,"1"]:
  check(Book.respond(sim,1,choice).is_empty(),"invalid answer "+str(choice))
 var answer=Book.respond(sim,1,1)
 check(answer.fresh and answer.bond==2 and sim.greet(1)==bond+2,"reply reward")
 check(s.cash==cash and s.time==time and sim.PEOPLE[1] in s.today.back(),"reply costs nothing and writes diary")
 check(Friends.read(s)==original,"leave invitation and outing data intact")
 reload_book(sim)
 var room=Book.Lines.get_story(1).place
 before=s.duplicate(true)
 check(Book.phase(s,1)=="waiting" and not Book.unread(s,1) and Book.record(s,1).day==4,"wait from reply date")
 check(Book.respond(sim,1,0).is_empty() and Book.collect(sim,1,room).is_empty() and before==s,"choice locked and update not available")
 tomorrow(sim)
 check(Book.phase(s,1)=="waiting" and not Book.mark_read(sim,1),"one day after reply")
 tomorrow(sim)
 check(Book.phase(s,1)=="update" and Book.unread(s,1),"two days after reply")
 check(Book.collect(sim,1,room).is_empty(),"must read the update")
 tomorrow(sim)
 check(Book.unread(s,1) and Book.mark_read(sim,1) and not Book.mark_read(sim,1),"unread update does not expire")
 reload_book(sim)
 check(Book.record(s,1).read==7 and not Book.unread(s,1),"update read date")
 check(Book.collect(sim,1,(room+1)%15).is_empty(),"visit the right venue")
 s.time=1380
 check(Book.collect(sim,1,room).is_empty(),"too late")
 tomorrow(sim)
 s.cash=0
 s.energy=0
 var gift=Book.collect(sim,1,room)
 check(gift.bond==2 and sim.greet(1)==bond+4,"keepsake friendship")
 check(s.time==490 and s.cash==0 and s.energy==0 and sim.PEOPLE[1] in s.today.back(),"ten minutes, no cost, logged")
 reload_book(sim)
 var kept=Book.record(s,1).duplicate(true)
 check(kept.kept==8 and kept.choice==1 and kept.day==4 and kept.opened==3,"permanent story dates")
 before=s.duplicate(true)
 writes=sim.writes
 check(Book.collect(sim,1,room).is_empty() and Book.respond(sim,1,1).is_empty() and not Book.mark_read(sim,1),"no duplicate gift or answer")
 check(s==before and sim.writes==writes,"replay cannot charge time, reward or save")
 tomorrow(sim)
 check(Book.phase(s,1)=="kept" and not Book.unread(s,1) and Book.record(s,1)==kept,"keepsake remains accessible")

# Simulate pre-story saves with real appointment history, no story metadata.
func ready(who):
 var sim=solo()
 sim.s.day=3
 sim.reward(who,6)
 var records={}
 records[str(who)]={"day":2,"kind":0,"visits":2,"counts":[2,0,0],"clean":true}
 sim.s.extensions[Friends.KEY]={"pending":{},"records":records}
 check(sim.valid(sim.s) and Book.mark_read(sim,who),"legacy history qualifies "+str(who))
 return sim

func independent():
 var sim=ready(1)
 var s=sim.s
 check(not Book.respond(sim,1,0).is_empty(),"Mia's first branch")
 outing(sim,2)
 tomorrow(sim)
 outing(sim,2)
 tomorrow(sim)
 check(Book.unread(s,1) and Book.unread(s,2),"one update and one new story")
 var mia=Book.record(s,1).duplicate(true)
 Book.mark_read(sim,2)
 Book.respond(sim,2,1)
 reload_book(sim)
 check(Book.record(s,1)==mia and Book.unread(s,1) and Book.phase(s,2)=="waiting","Arthur's reply preserves Mia's unread message")
 Book.mark_read(sim,1)
 Book.collect(sim,1,Book.Lines.get_story(1).place)
 tomorrow(sim)
 tomorrow(sim)
 check(Book.phase(s,1)=="kept" and Book.phase(s,2)=="update" and Book.record(s,2).choice==1,"independent dates and choices")

func choices():
 var covered=0
 for who in range(1,21):
  if who==16:continue
  var story=Book.Lines.get_story(who)
  if not check(story.get("paths",[]).size()==2,"two paths for "+str(who)):continue
  for choice in 2:
   var sim=ready(who)
   var s=sim.s
   var say=story.paths[choice].say
   var code="friend-story-%d-%d"%[who,choice]
   var result=Book.respond(sim,who,choice)
   check(result.fresh and Learning.count_all(s)==1,"learn one reply "+code)
   check(Learning.row(s,code).slice(0,2)==say,"learn the selected line "+code)
   check(Book.respond(sim,who,1-choice).is_empty(),"cannot switch branches")
   tomorrow(sim)
   tomorrow(sim)
   check(Book.mark_read(sim,who) and Book.record(s,who).choice==choice,"follow selected branch")
   check(not Book.collect(sim,who,story.place).is_empty(),"collect at story location")
   reload_book(sim)
   check(Book.phase(s,who)=="kept" and Book.phase(s,16)=="locked","kept after reload")
   covered+=1
 check(covered==38,"both choices for every friend")
 var known=ready(1)
 var pair=Book.Lines.get_story(1).paths[0].say
 Learning.lock_in(known,"friend-story-1-0",pair[0],pair[1])
 known.reward(1,93)
 var reply=Book.respond(known,1,0)
 check(not reply.fresh and reply.bond==1 and known.greet(1)==100,"known expression and friendship cap")
 tomorrow(known)
 tomorrow(known)
 Book.mark_read(known,1)
 check(Book.collect(known,1,Book.Lines.get_story(1).place).bond==0,"keepsake at maximum friendship")

func damaged():
 var sim=ready(1)
 Book.respond(sim,1,0)
 tomorrow(sim)
 tomorrow(sim)
 Book.mark_read(sim,1)
 tomorrow(sim)
 Book.collect(sim,1,Book.Lines.get_story(1).place)
 var state=sim.snapshot
 check(Book.valid(state) and sim.valid(state),"valid control")
 for bad in [{"opened":0},{"opened":2},{"opened":4},{"opened":3.5},{"choice":-1},{"choice":2},
             {"choice":false},{"choice":0.5},{"day":0},{"day":2},{"day":4},{"read":0},{"read":4},
             {"read":"5"},{"kept":4},{"kept":7},{"kept":5.5}]:
  var corrupt=state.duplicate(true)
  corrupt.extensions[Book.KEY]["1"].merge(bad,true)
  check(not Book.valid(corrupt) and not sim.valid(corrupt),"chronology or type "+str(bad))
 for key in ["opened","choice","day","read","kept"]:
  var missing=state.duplicate(true)
  missing.extensions[Book.KEY]["1"].erase(key)
  check(not Book.valid(missing),"missing "+key)
 for key in ["0","16","21","01","1.0","abc","20"]:
  var corrupt=state.duplicate(true)
  corrupt.extensions[Book.KEY][key]=Book.record(state,1).duplicate(true)
  check(not Book.valid(corrupt),"invalid or unqualified friend "+key)
 for value in [[],null,{"20":[]},{"20":null}]:
  var corrupt=state.duplicate(true)
  corrupt.extensions[Book.KEY]=value
  check(not Book.valid(corrupt),"invalid story data")
 state.extensions.erase("life_path")
 check(not Book.valid(state),"reject family story data")

func _init():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 legacy()
 independent()
 choices()
 damaged()
 print("Friend story book: ",checks," checks, failures=",failures)
 quit(mini(failures,1))
