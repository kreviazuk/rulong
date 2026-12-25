extends SceneTree

# --headless --audio-driver Dummy -s tools/first_date_book_test.gd -- --smoke
const Book=preload("res://scripts/features/first_date_book.gd")
const Friends=preload("res://scripts/features/friend_book.gd")
const Story=preload("res://scripts/features/friend_story_book.gd")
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
  printerr("FAIL first date ",label)
 return ok

func solo():
 var sim=MemoryLife.new()
 sim.choose_start("solo")
 return sim

func reload_book(sim):
 check(Book.valid(sim.snapshot) and sim.valid(sim.snapshot),"JSON round trip")
 sim.s.extensions=sim.snapshot.extensions.duplicate(true)
 sim.s.friends=sim.snapshot.friends.duplicate(true)

func tomorrow(sim):
 sim.sleep_at(3)
 reload_book(sim)

# A pre-date save with one or two independent, completed friend stories.
func ready(ids):
 var sim=solo()
 var records={}
 var stories={}
 for i in ids.size():
  var id=ids[i]
  var day=2+i*2
  sim.reward(id,15)
  records[str(id)]={"day":day,"kind":0,"visits":2,"counts":[2,0,0],"clean":true}
  stories[str(id)]={"opened":day+1,"choice":0,"day":day+1,"read":day+3,"kept":day+3}
  sim.s.day=day+3
 sim.s.extensions[Friends.KEY]={"pending":{},"records":records}
 sim.s.extensions[Story.KEY]=stories
 sim.save()
 reload_book(sim)
 return sim

func legacy():
 var family=MemoryLife.new()
 check(Book.valid({}) and Book.valid(family.s) and not Book.express(family,1,true),"no life path")
 family.choose_start("family")
 check(Book.valid(family.s) and Book.phase(family.s,1)=="locked","old family profile")
 var sim=ready([1])
 var s=sim.s
 var before=s.duplicate(true)
 var writes=sim.writes
 check(Book.phase(s,1)=="ready" and Book.memory(s,1).is_empty() and Book.active(s).is_empty(),"old solo save")
 for who in [0,16,21,-1,"1",1.1,true,false,null]:
  check(Book.phase(s,who)=="locked" and Book.memory(s,who).is_empty(),"ineligible person "+str(who))
  check(not Book.express(sim,who,true) and not Book.book(sim,who,s.day) and not Book.wait_until(sim,who),"no invitation")
  check(not Book.finish(sim,who,0,true) and not Book.decide(sim,who,false),"no date")
 for value in [0,1,"yes",null]:
  check(not Book.express(sim,1,value),"require explicit choice")
 check(s==before and writes==sim.writes and not s.extensions.has(Book.KEY),"queries and invalid clicks do not migrate")
 for patch in [{"partner":"unspecified"},{"parent":true},{"companion":"ruby"},{"start":"family"}]:
  s.extensions.life_path=before.extensions.life_path.duplicate(true)
  s.extensions.life_path.merge(patch,true)
  var old=s.duplicate(true)
  check(Book.valid(s) and Book.phase(s,1)=="locked" and not Book.express(sim,1,true) and s==old,"preserve legacy profile "+str(patch))
 s.extensions.life_path.partner="dating"
 check(not Book.valid(s),"dating requires an active relationship")

func progression():
 var sim=solo()
 var s=sim.s
 for i in 2:
  var kind=(Friends.Lines.favorite(1)+1)%3
  check(Friends.plan(sim,1,kind,s.day) and not Friends.finish(sim,1,kind,Friends.PLACES[kind],false).is_empty(),"real outing")
  tomorrow(sim)
 check(Story.mark_read(sim,1) and not Story.respond(sim,1,1).is_empty(),"reply to friend")
 tomorrow(sim)
 tomorrow(sim)
 sim.reward(1,4)
 check(Story.mark_read(sim,1) and not Book.express(sim,1,true),"must collect gift even after reading")
 check(not Story.collect(sim,1,Story.Lines.get_story(1).place).is_empty(),"collect gift")
 var cash=s.cash
 var time=s.time
 check(Book.express(sim,1,true) and Book.phase(s,1)=="friends","not close enough")
 check(sim.greet(1)==14 and s.time==time and s.cash==cash and Book.active(s).is_empty(),"no penalty")
 sim.reward(1,1)
 check(not Book.express(sim,1,true),"no more requests today")
 tomorrow(sim)
 check(Book.express(sim,1,false) and Book.phase(s,1)=="friends" and sim.greet(1)==15,"explicitly stay friends")
 tomorrow(sim)
 check(Book.express(sim,1,true) and Book.phase(s,1)=="accepted","threshold reached")
 reload_book(sim)
 var asked=s.day
 check(Book.active(s).asked==asked and Book.active(s).day==0 and Book.active(s).choice==-1,"accepted without a date")
 check(Book.blocked(s,1)!="" and not Book.wait_until(sim,1) and not Book.decide(sim,1,true),"cannot skip booking")
 for day in [s.day-1,s.day+2,s.day+0.5,null,true,"7"]:
  check(not Book.book(sim,1,day),"invalid booking "+str(day))
 check(Book.book(sim,1,s.day+1) and not Book.wait_until(sim,1) and Book.blocked(s,1)!="","tomorrow")
 check(Book.book(sim,1,s.day) and not Book.book(sim,1,s.day),"reschedule today once")
 s.time=1110.01
 check(not Book.finish(sim,1,1,true) and Book.blocked(s,1)!="","too late")
 check(Book.book(sim,1,s.day+1) and not Book.book(sim,1,s.day),"late means tomorrow only")
 tomorrow(sim)
 tomorrow(sim)
 check(Book.phase(s,1)=="booked" and Book.active(s).day==asked+1 and not Book.wait_until(sim,1),"missed booking retained")
 check(Book.blocked(s,1)!="" and Book.book(sim,1,s.day) and Book.active(s).asked==asked,"rebook later")
 check(Friends.plan(sim,1,2,s.day) and not Friends.finish(sim,1,2,13,false).is_empty(),"ordinary outing on date day")
 check(Book.blocked(s,1)!="" and not Book.finish(sim,1,1,true),"too early")
 s.time=959.5
 check(Book.wait_until(sim,1) and s.time==960 and not Book.wait_until(sim,1) and Book.blocked(s,1)=="","wait until 16:00 once")
 reload_book(sim)
 var before=s.duplicate(true)
 var writes=sim.writes
 for invalid in [-1,3,1.5,"1",true,null]:
  check(not Book.finish(sim,1,invalid,true) and not Book.finish(sim,1,1,true,invalid),"bad answer or frame")
 check(not Book.finish(sim,1,2,true) and not Book.finish(sim,1,1,false) and not Book.finish(sim,1,1,1),"wrong choice or not at beach")
 check(s==before and sim.writes==writes,"rejected clicks have no effects")
 s.time=1110
 check(Book.finish(sim,1,1,true,2) and s.time==1140 and sim.greet(1)==before.friends["1"]+3,"18:30 still allowed")
 check(Book.phase(s,1)=="decide" and Book.active(s).frame==2 and Book.memory(s,1).choice==1,"take a photo before deciding")
 check(s.cash==before.cash and s.energy==before.energy and "Mia" in s.today.back(),"no fee or fatigue, diary entry")
 check(Friends.read(s)==Friends.read(before) and Story.record(s,1)==Story.record(before,1),"no change to prior friendships")
 reload_book(sim)
 before=s.duplicate(true)
 check(not Book.finish(sim,1,0,true) and not Book.decide(sim,1,1) and not Book.book(sim,1,s.day+1) and s==before,"no replay or implicit choice")
 tomorrow(sim)
 check(Book.decide(sim,1,true) and Book.phase(s,1)=="dating" and s.extensions.life_path.partner=="dating","choose to date another day")
 reload_book(sim)
 check(not Book.decide(sim,1,true) and not Book.express(sim,1,true),"no repeated confirmation")

func cancellation():
 for step in ["accepted","booked","decide","dating"]:
  var sim=ready([20,2])
  var s=sim.s
  check(Book.express(sim,20,true),"accepted")
  if step!="accepted":check(Book.book(sim,20,s.day),"booked")
  if step in ["decide","dating"]:
   check(Book.wait_until(sim,20) and Book.finish(sim,20,0,true),"default frame")
  if step=="dating":check(Book.decide(sim,20,true),"dating")
  reload_book(sim)
  var before=s.duplicate(true)
  check(Book.phase(s,20)==step and Book.phase(s,2)=="busy" and Book.phase(s,16)=="locked","exclusive "+step)
  check(not Book.express(sim,2,true) and not Book.finish(sim,2,0,true) and not Book.decide(sim,2,false) and s==before,"wrong person")
  check(Book.decide(sim,20,false) and not Book.decide(sim,20,false) and Book.active(s).is_empty(),"cancel once "+step)
  if step=="decide":check("Lily and I decided to stay friends." in s.today,"friendship after date in diary")
  elif step in ["accepted","booked"]:check(s.today==before.today,"no diary entry for an unplayed date")
  check(s.extensions.life_path.partner=="single" and Book.phase(s,20)=="friends" and Book.phase(s,2)=="ready","return to friendship")
  check(s.friends==before.friends and s.time==before.time and Book.memory(s,20)==Book.memory(before,20),"keep points and photo")
  check(not Book.express(sim,20,true) and Book.express(sim,2,true),"another friend still available")
  reload_book(sim)

func repeat_dates():
 var sim=ready([1,20])
 var s=sim.s
 for i in 3:
  check(Book.express(sim,1,true) and Book.book(sim,1,s.day) and Book.wait_until(sim,1),"new date")
  reload_book(sim)
  check(Book.finish(sim,1,mini(i,1),true,i) and Book.active(s).frame==i,"new choice and frame")
  check(Book.memory(s,1).frame==0 and Book.memory(s,1).choice==0 and Book.memory(s,1).day==7,"first photo preserved")
  check(sim.greet(1)==18 and Learning.count_all(s)==mini(2,i+1),"one reward, each expression once")
  reload_book(sim)
  check(Book.decide(sim,1,true) and Book.decide(sim,1,false),"break up without losing friendship")
  tomorrow(sim)
 check(Book.express(sim,20,true) and Book.book(sim,20,s.day) and Book.wait_until(sim,20) and Book.finish(sim,20,1,true,2),"second friend's first date")
 reload_book(sim)
 check(Book.memory(s,1).frame==0 and Book.memory(s,20).frame==2 and sim.greet(20)==18,"independent album")

func all_friends():
 check(Book.ADULTS==[1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,17,18,19,20],"adult whitelist")
 var count=0
 for who in range(1,21):
  if who==16:continue
  for choice in 2:
   var sim=ready([who])
   var s=sim.s
   sim.reward(who,84)
   if not check(Book.Lines.get_date(who).get("paths",[]).size()==2,"two paths for "+str(who)):continue
   check(Book.express(sim,who,true) and Book.book(sim,who,s.day) and Book.wait_until(sim,who),"date with "+str(who))
   check(Book.finish(sim,who,choice,true,who%3) and sim.greet(who)==100,"cap friendship")
   var code="first-date-%d-%d"%[who,choice]
   var say=Book.Lines.get_date(who).paths[choice].say
   check(Learning.count_all(s)==1 and Learning.row(s,code).slice(0,2)==say,"learn selected line "+code)
   reload_book(sim)
   count+=1
 check(count==38,"all adult characters and choices")

func reject(sim,s,label):
 check(not Book.valid(s) and not sim.valid(s),"reject "+label)

func damaged():
 var sim=ready([1])
 Book.express(sim,1,true)
 var accepted=sim.snapshot
 Book.book(sim,1,sim.s.day)
 var booked=sim.snapshot
 Book.wait_until(sim,1)
 Book.finish(sim,1,1,true,2)
 var done=sim.snapshot
 Book.decide(sim,1,true)
 var dating=sim.snapshot
 Book.decide(sim,1,false)
 var friends=sim.snapshot
 for state in [accepted,booked,done,dating,friends]:
  check(Book.valid(state) and sim.valid(state),"control save")
  for field in ["active","friends","memories"]:
   var broken=state.duplicate(true)
   broken.extensions[Book.KEY].erase(field)
   reject(sim,broken,"missing "+field)
  for value in [null,[],{"active":[],"friends":{},"memories":{}}]:
   var broken=state.duplicate(true)
   broken.extensions[Book.KEY]=value
   reject(sim,broken,"bad structure")
  var lost=state.duplicate(true)
  lost.extensions[Story.KEY]["1"].kept=0
  reject(sim,lost,"lost story keepsake")
  var wrong=state.duplicate(true)
  wrong.extensions.life_path.partner="single" if state==dating else "dating"
  reject(sim,wrong,"mismatched partnership")
 for state in [accepted,booked,done,dating]:
  var patches=[{"who":16},{"who":20},{"who":"1"},{"who":1.5},{"step":"ready"},{"asked":4},{"asked":6},{"asked":true},{"choice":2},{"day":0.5}]
  if state==accepted:patches.append({"day":5})
  if state==booked:patches.append_array([{"day":0},{"day":7}])
  if state in [accepted,booked]:patches.append_array([{"choice":0},{"frame":2}])
  else:patches.append_array([{"day":6},{"choice":0},{"frame":0},{"frame":3}])
  for patch in patches:
   var bad=state.duplicate(true)
   bad.extensions[Book.KEY].active.merge(patch,true)
   reject(sim,bad,"invalid active "+str(patch))
 for patch in [{"frame":-1},{"frame":3},{"frame":false},{"day":4},{"day":6},{"choice":2},{"choice":"0"}]:
  var bad=friends.duplicate(true)
  bad.extensions[Book.KEY].memories["1"].merge(patch,true)
  reject(sim,bad,"invalid photo "+str(patch))
 for key in ["16","20","01","1.0","0","21","abc"]:
  for field in ["friends","memories"]:
   var bad=friends.duplicate(true)
   var values=bad.extensions[Book.KEY][field]
   values[key]=values["1"]
   reject(sim,bad,"invalid "+field+" key "+key)
 for day in [4,6,null,"5",true]:
  var bad=friends.duplicate(true)
  bad.extensions[Book.KEY].friends["1"]=day
  reject(sim,bad,"invalid friendship date")
 done.extensions[Book.KEY].memories={}
 reject(sim,done,"decision without first photo")
 friends.extensions[Book.KEY].friends={}
 reject(sim,friends,"unexplained photo")
 dating.extensions.erase(Book.KEY)
 reject(sim,dating,"dating without a partner record")

func _init():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 legacy()
 progression()
 cancellation()
 repeat_dates()
 all_friends()
 damaged()
 print("First date book: ",checks," checks, failures=",failures)
 quit(mini(failures,1))
