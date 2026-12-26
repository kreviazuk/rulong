extends SceneTree

# --headless --audio-driver Dummy -s tools/picnic_book_test.gd -- --smoke
const Life=preload("res://scripts/life.gd")
const Book=preload("res://scripts/features/picnic_book.gd")
const Daily=preload("res://scripts/features/daily_book.gd")
const Legacy=preload("res://scripts/features/daily_legacy.gd")
const Events=preload("res://scripts/features/daily_events.gd")
const Learning=preload("res://scripts/features/learning_book.gd")
var checks=0
var failures=0

func check(ok,label):
 checks+=1
 if not ok:
  failures+=1
  printerr("FAIL picnic book ",label)
 return ok

func ticket(sim,who=-1,letter=4):
 var season=sim.extension_state("seasons")
 for n in range(1,4097):
  season.seed=n
  var pick=Events.today(sim.s)
  if pick[0]==letter and (who==-1 or pick[1]==who):return true
 return false

func invited():
 var sim=Life.new(false)
 sim.choose_start("solo")
 check(ticket(sim),"find birthday ticket")
 return sim

func reject(sim,key,value):
 var s=sim.s.duplicate(true)
 s.extensions[Book.KEY][key]=value
 check(not Book.valid(s) and not sim.valid(s),"reject %s=%s"%[key,str(value)])

func validation():
 var sim=invited()
 var old=sim.s.duplicate(true)
 old.erase("extensions")
 check(Book.valid(old) and sim.valid(old) and Book.current(old).is_empty(),"legacy without extensions")
 var family=Life.new(false)
 family.choose_start("family")
 check(ticket(family) and Book.current(family.s).is_empty() and Book.reply(family,"yes")!="","family untouched")
 var before=sim.s.duplicate(true)
 check(Book.current(sim.s).state=="open" and Book.memory(sim.s,1)==-1 and sim.s==before,"read without writing")
 check(Book.reply(sim,"maybe")!="" and Book.gift(sim,0)!="" and Book.finish(sim)!="" and sim.s==before,"no skipped reply")
 check(Events.respond(sim,true)!="" and Events.respond(sim,false)!="" and sim.s==before,"no one-tap daily shortcut")
 var a=Daily.state(sim)
 a.response=1
 a.letter=4
 a.choice=1
 check(sim.valid(sim.s) and Book.current(sim.s).is_empty() and Book.reply(sim,"yes")!="","old answered birthday")
 sim=invited()
 check(Book.reply(sim,"yes")=="" and sim.valid(sim.s) and Book.valid(JSON.parse_string(JSON.stringify(sim.s))),"accepted JSON")
 family.s.extensions[Book.KEY]=Book.read(sim.s)
 check(not Book.valid(family.s),"solo invitation cannot enter family slot")
 for v in [-1,0,2,1.5,"1",true,null,INF]:
  reject(sim,"sent",v)
 for v in [0,3,1.5,"1",true,null,INF]:
  reject(sim,"day",v)
 for v in [0,16,21,1.5,"1",true,null]:
  reject(sim,"who",v)
 for v in [-2,3,1.5,"1",true,null]:
  reject(sim,"gift",v)
 for v in ["open","done","declined","",true,null]:
  reject(sim,"state",v)
 var m={"gift":0,"recalled":false}
 for v in [[],true,null,{"0":m},{"01":m},{"16":m},{"21":m},{"1":null},{"1":{"gift":0}},{"1":{"gift":3,"recalled":false}},{"1":{"gift":0,"recalled":1}}]:
  reject(sim,"memories",v)
 for v in [null,[],true,{}]:
  sim.s.extensions[Book.KEY]=v
  check(not Book.valid(sim.s),"invalid extension "+str(v))

func choices():
 var sim=invited()
 var s=sim.s
 var before=s.duplicate(true)
 check(Book.reply(sim,"yes")=="" and Daily.read(s).letter==4 and Daily.read(s).choice==1,"accept")
 check(Book.check_in(sim)!="" and Book.finish(sim)!="","gift required")
 for v in [-1,3,1.5,"0",true,null]:
  check(Book.gift(sim,v)!="" and Book.current(s).gift==-1,"invalid gift")
 check(Book.gift(sim,2)=="" and Book.reply(sim,"tomorrow")=="" and Book.current(s).day==2,"reschedule with cake")
 check(Book.reply(sim,"tomorrow")!="" and Book.check_in(sim)!="" and Book.finish(sim)!="","not before party")
 check(Book.reply(sim,"yes")=="" and Book.current(s).gift==2 and Book.check_in(sim)=="","change back")
 check(Book.gift(sim,1)=="" and Book.reply(sim,"no")=="" and Book.current(s).state=="declined","cancel")
 check(s.cash==before.cash and s.time==before.time and s.energy==before.energy and s.friends==before.friends,"no charges or friendship penalty")
 check(Daily.read(s).choice==2 and s.today.size()==1 and sim.valid(s),"latest plan only")
 var declined=s.duplicate(true)
 check(Book.reply(sim,"yes")!="" and Book.gift(sim,0)!="" and Book.finish(sim)!="" and s==declined,"terminal decline")
 sim=invited()
 Book.reply(sim,"tomorrow")
 sim.sleep_at(3)
 check(Book.reply(sim,"tomorrow")!="" and Book.reply(sim,"no")=="" and sim.valid(sim.s),"no rolling delay, decline on arrival day")
 check(Daily.read(sim.s).response==1 and Events.respond(sim,false)=="" and sim.valid(sim.s),"new letter still independent")
 sim=invited()
 Book.reply(sim,"yes")
 Book.gift(sim,1)
 sim.sleep_at(3)
 check(ticket(sim,-1,7) and Book.current(sim.s).is_empty() and Book.finish(sim)!="" and sim.valid(sim.s),"missed party expires")
 check(Events.respond(sim,true)=="" and sim.s.bread==1,"ordinary letter still works")

func overlapping_letters():
 var sim=invited()
 var who=Book.current(sim.s).who
 Book.reply(sim,"tomorrow")
 Book.gift(sim,0)
 sim.sleep_at(3)
 # Select a seed whose raw day-two ticket is another birthday.
 var other=Life.new(false)
 other.choose_start("solo")
 other.s.day=2
 check(ticket(other),"second birthday ticket")
 sim.s.extensions.seasons.seed=other.s.extensions.seasons.seed
 check(Events.today(sim.s)[0]==7 and Book.current(sim.s).who==who,"preserve rescheduled host and offer bread")
 check(Book.finish(sim)=="" and Events.today(sim.s)[0]==7 and Events.respond(sim,true)=="" and sim.s.bread==1,"today's offer survives party")
 check(Book.current(sim.s).state=="done" and sim.valid(sim.s),"both responses valid")
 sim=invited()
 Daily.state(sim)
 sim.s.day=6
 check(ticket(sim) and Book.reply(sim,"tomorrow")=="" and Book.gift(sim,0)=="","schedule on player's birthday")
 sim.sleep_at(3)
 check(Events.today(sim.s)[0]==8 and Events.respond(sim,true)=="" and Book.finish(sim)=="","both birthdays can be celebrated")
 check(Daily.read(sim.s).letter==8 and sim.valid(sim.s),"player letter preserved")
 sim.s.day=97
 check(Legacy.inherit_home(sim) and Book.read(sim.s).is_empty(),"successor has no personal birthday records")
 check(Daily.read(sim.s).archive.back().memories.picnic.state=="done" and sim.valid(sim.s),"archive keeps birthday memory")

func settle():
 var sim=invited()
 var s=sim.s
 var who=Book.current(s).who
 Book.reply(sim,"yes")
 Book.gift(sim,1)
 s.cash=4
 var before=s.duplicate(true)
 check(Book.check_in(sim)!="" and Book.finish(sim)!="" and s==before,"cash changed before attending")
 s.cash=0
 Book.gift(sim,0)
 s.time=1395
 before=s.duplicate(true)
 check(Book.check_in(sim)!="" and Book.finish(sim)!="" and s==before,"no midnight overflow")
 s.time=1394
 before=s.duplicate(true)
 check(Book.check_in(sim)=="" and s==before and Book.finish(sim)=="" and s.time==1439 and s.cash==0,"last possible minute, free card")
 check(Book.memory(s,who)==0 and not Book.recalled(s,who) and sim.valid(s),"first gift to host")
 Book.recall(sim,who)
 check(Book.recalled(s,who) and Book.memory(s,who)==0,"remember conversation")
 sim.sleep_at(3)
 check(ticket(sim,who) and Book.reply(sim,"yes")=="" and Book.gift(sim,2)=="","later party for same neighbor")
 check(Book.memory(s,who)==0 and Book.recalled(s,who),"new booking preserves old memory")
 s.cash=8
 check(Book.finish(sim)=="" and s.cash==0 and Book.memory(s,who)==2 and not Book.recalled(s,who),"new gift replaces old memory")
 sim.sleep_at(3)
 var other=1 if who!=1 else 2
 check(ticket(sim,other) and Book.reply(sim,"no")=="" and Book.memory(s,who)==2 and Book.memory(s,other)==-1,"different neighbor has own memory")

func round_trip(slot):
 var sim=Life.new(true,slot,true)
 if not check(sim.choose_start("solo") and ticket(sim),"scratch life"):return
 var who=Book.current(sim.s).who
 sim.s.extensions.independent={"points":17}
 check(Book.reply(sim,"tomorrow")=="" and Book.gift(sim,1)=="" and sim.saved,"save plan")
 sim=Life.new(true,slot)
 if not check(sim.source=="primary" and Book.current(sim.s).get("day")==2,"restore plan"):return
 check(sim.sleep_at(3) and Book.current(sim.s).who==who and Book.current(sim.s).gift==1,"same host after midnight")
 check(Events.respond(sim,false)=="" and Book.check_in(sim)=="","other reply before attending")
 var s=sim.s
 var before=s.duplicate(true)
 check(Book.finish(sim)=="" and sim.saved and sim.valid(s),"settlement saved")
 check(s.cash==before.cash-5 and s.energy==before.energy-3 and s.time==before.time+45 and sim.greet(who)==2,"one charge and reward")
 check(Daily.value(s,"social")>Daily.value(before,"social") and Daily.value(s,"fun")>Daily.value(before,"fun") and Daily.value(s,"hunger")>Daily.value(before,"hunger"),"needs restored")
 check(Learning.row(s,"picnic-wish").slice(0,2)==Book.WISH and Learning.row(s,"picnic-tomorrow").slice(0,2)==Book.REPLIES.tomorrow,"learned lines")
 check(Daily.read(s).response==2 and Daily.read(s).choice==2 and s.extensions.independent.points==17,"other records preserved")
 sim=Life.new(true,slot)
 if not check(sim.source=="primary" and Book.current(sim.s).get("state")=="done","restore completed party"):return
 var done=sim.s.duplicate(true)
 check(Book.finish(sim)!="" and Book.reply(sim,"no")!="" and Book.gift(sim,2)!="" and sim.s==done,"no repeated payment or reward")
 Book.recall(sim,who)
 sim.save()
 var data=JSON.parse_string(FileAccess.get_file_as_string(slot))
 Book.read(data.state).gift=2
 var file=FileAccess.open(slot,FileAccess.WRITE)
 if not check(file!=null,"open disposable primary"):return
 file.store_string(JSON.stringify(data))
 file.close()
 sim=Life.new(true,slot)
 check(sim.fallback and Book.memory(sim.s,who)==1 and Book.finish(sim)!="" and sim.greet(who)==2,"recover finished party from backup")

func _init():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 validation()
 choices()
 overlapping_letters()
 settle()
 var slot="user://qa-picnic-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
 var files=[slot,slot+".bak",slot+".writing"]
 for path in files:
  if not check(not FileAccess.file_exists(path),"unused scratch slot"):
   quit(1)
   return
 round_trip(slot)
 var dir=DirAccess.open("user://")
 for path in files:
  if FileAccess.file_exists(path):check(dir.remove(path)==OK,"remove scratch file")
 print("Picnic book: ",checks," checks, failures=",failures)
 quit(mini(failures,1))
