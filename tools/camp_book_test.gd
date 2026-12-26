extends SceneTree

# --headless --audio-driver Dummy -s tools/camp_book_test.gd -- --smoke
const Life=preload("res://scripts/life.gd")
const Book=preload("res://scripts/features/camp_book.gd")
const Lines=preload("res://scripts/features/camp_lines.gd")
const Learning=preload("res://scripts/features/learning_book.gd")
const Daily=preload("res://scripts/features/daily_book.gd")
const Legacy=preload("res://scripts/features/daily_legacy.gd")
const Friends=preload("res://scripts/features/friend_book.gd")
const Climate=preload("res://scripts/features/climate.gd")
var checks=0
var failures=0

func check(ok,label):
 checks+=1
 if not ok:
  failures+=1
  printerr("FAIL camp book ",label)
 return ok

func solo():
 var sim=Life.new(false)
 sim.choose_start("solo")
 return sim

func reject(sim,camp):
 var copy=sim.s.duplicate(true)
 copy.extensions[Book.KEY]=camp
 check(not Book.valid(copy) and not sim.valid(copy),"reject "+str(camp))

func validation():
 for test in [[359,2],[360,1],[405,0],[1019,0],[1020,1],[1169,1],[1170,2]]:
  check(Book.light(test[0])==test[1],"camp daylight "+str(test[0]))
 var sim=solo()
 var old=sim.s.duplicate(true)
 old.erase("extensions")
 check(sim.valid(old) and Book.valid(old) and Book.pending(old).is_empty() and Book.album(old).is_empty(),"legacy without extensions")
 var s=sim.s
 var before=s.duplicate(true)
 check(Book.today(s).is_empty() and Book.record(s,17,0).is_empty() and s==before,"read without writing")
 check(Book.advance(sim,0)!="" and Book.finish(sim,1)!="" and Book.cancel(sim)!="" and s==before,"no invitation")
 for who in [0,16,21,1.5,true,"1",null,INF,NAN]:
  check(Book.plan(sim,who,17)!="" and s==before,"bad companion "+str(who))
 for site in [0,16,19,17.5,true,"18",null,INF,NAN]:
  check(Book.plan(sim,1,site)!="" and s==before,"bad site "+str(site))
 sim.source="blocked"
 check(Book.plan(sim,1,17)!="" and s==before,"blocked slot")
 sim.source="new"
 sim.choosing=true
 check(Book.plan(sim,1,17)!="" and s==before,"undecided slot")
 sim.choosing=false
 if not check(Book.plan(sim,1,17)=="" and sim.valid(s),"solo plan"):return
 var family=Life.new(false)
 family.choose_start("family")
 before=family.s.duplicate(true)
 check(Book.plan(family,1,17)!="" and family.s==before,"family untouched")
 reject(family,s.extensions[Book.KEY])
 for bad in [false,null,[],{},{"album":[]},{"album":null},{"album":{},"pending":null}]:reject(sim,bad)
 var plan=s.extensions[Book.KEY].duplicate(true)
 for step in 4:check(Book.advance(sim,step)=="","valid checkpoint "+str(step))
 if not check(Book.finish(sim,1)=="" and sim.valid(s),"save memory"):return
 var done=s.extensions[Book.KEY].duplicate(true)
 var id=done.album.keys().front()
 var photo=done.album[id]
 reject(sim,{"pending":plan.pending,"album":done.album})
 reject(sim,{"album":{"bogus":photo}})
 reject(sim,{"album":{1:photo}})
 reject(sim,{"album":{id:null}})
 reject(sim,{"album":{id:photo.merged({"site":18},true)}})
 for day in [1,1.]:
  var other=photo.merged({"site":18,"day":day},true)
  reject(sim,{"album":{id:photo,"18-0":other}})
 var snapshot=s.duplicate(true)
 Book.album(s)[id].choice=0
 Book.today(s).day=8
 Book.record(s,17,0).site=18
 check(s==snapshot,"readers cannot edit the saved photo")
 s.day=8
 reject(sim,{"album":{id:photo.merged({"day":8},true)}})
 reject(sim,{"pending":plan.pending,"album":{id:photo.merged({"day":2},true)}})
 var bounds={"who":[0,16,21],"site":[16,19],"day":[0,9],"step":[-1,5],"choice":[-1,2],"minute":[89,1440]}
 for row in [plan.pending,photo]:
  for key in row:
   var copy=row.duplicate()
   copy.erase(key)
   var pending=row.has("step")
   reject(sim,{"pending":copy,"album":{}} if pending else {"album":{id:copy}})
   for value in bounds[key]+[null,true,str(row[key]),row[key]+.5,INF,NAN]:
    copy=row.merged({key:value},true)
    reject(sim,{"pending":copy,"album":{}} if pending else {"album":{id:copy}})

func interruptions():
 var sim=solo()
 var s=sim.s
 check(Friends.plan(sim,2,0,2),"reserve an unrelated dinner")
 var other=s.extensions[Friends.KEY].duplicate(true)
 var before=s.duplicate(true)
 check(Book.plan(sim,1,17)=="" and Book.advance(sim,0)=="" and Book.cancel(sim)=="" and Book.pending(s).is_empty() and sim.valid(s),"pack up early")
 check(s.time==before.time and s.cash==before.cash and s.friends==before.friends and Book.album(s).is_empty(),"no rewards for cancelled trips")
 s.time=1350.
 before=s.duplicate(true)
 check(Book.plan(sim,20,18)!="" and s==before,"midnight boundary on invite")
 s.time=1349.
 s.cash=0
 if not check(Book.plan(sim,20,18)=="","last minute, no cash"):return
 for step in 5:
  s.time=1350.
  before=s.duplicate(true)
  check(Book.advance(sim,step)!="" and Book.finish(sim,1)!="" and s==before,"late at step "+str(step))
  s.time=1349.
  before=s.duplicate(true)
  check(Book.plan(sim,2,17)!="" and s==before,"no conflicting plan")
  for bad in [-1,0,1,2,3,4,5,"1",true,null,.5]:
   if bad is int and bad==step and step<4:continue
   check(Book.advance(sim,bad)!="" and s==before,"skip or repeat "+str(bad))
  if step<4:
   check(Book.finish(sim,0)!="" and s==before,"no early reward")
   check(Book.advance(sim,step)=="" and Book.pending(s).step==step+1 and sim.valid(s),"advance just one step")
 for bad in [-1,2,"0",true,.5,null]:
  check(Book.finish(sim,bad)!="" and s==before,"bad reply "+str(bad))
 check(Book.finish(sim,0)=="" and s.time==1439 and s.cash==0 and sim.greet(20)==2,"settle at last possible minute")
 check(s.extensions[Friends.KEY]==other and sim.valid(s),"outings independent")
 check(sim.sleep_at(3) and Friends.pending(s).day==2 and Book.today(s).is_empty(),"dinner still booked tomorrow")
 var album=Book.album(s).duplicate(true)
 check(Book.plan(sim,3,17)=="" and Book.cancel(sim)=="" and Book.album(s)==album,"cancel leaves memories intact")

func stories():
 var sim=solo()
 var s=sim.s
 for who in range(1,Life.PEOPLE.size()):
  if who==16:continue
  var story=Lines.story(who)
  if not check(story.choices.size()==2 and story.replies.size()==2 and story.replies[0]!=story.replies[1],"two endings for "+Life.PEOPLE[who]):return
  for choice in 2:
   var label="%s %d"%[Life.PEOPLE[who],choice]
   var site=17+choice
   check(Book.plan(sim,who,site)=="" and Book.pending(s).who==who,"invite "+label)
   for step in 4:check(Book.advance(sim,step)=="","setup "+label)
   var before=s.time
   if not check(Book.finish(sim,choice)=="" and sim.valid(s),"finish "+label):return
   var card=Book.today(s)
   check(card.who==who and card.choice==choice and card.site==site and card.minute==s.time,"selected reply "+label)
   var id="camp-reply-%d-%d"%[who,choice]
   check(Learning.row(s,id).slice(0,2)==story.choices[choice],"learn chosen answer "+label)
   if choice==0:check(not Learning.has(s,"camp-reply-%d-1"%who),"other reply waits "+label)
   check(sim.greet(who)==2*(choice+1) and s.time==before+90,"exact reward "+label)
   check(sim.sleep_at(3),"next trip "+label)
 check(Learning.count_all(s)==42,"four gear prompts and 38 different replies")

func seasons():
 var sim=solo()
 var s=sim.s
 Daily.state(sim)
 var previous={}
 for day in [1,2,8,9,15,16,22,23,29]:
  s.day=day
  s.time=480.
  var site=17 if day%7==1 else 18
  var season=Climate.season(day)
  var who=20 if day==29 else day%12+1
  var choice=day%2
  check(Book.plan(sim,who,site)=="","repeat visit day "+str(day))
  for step in 4:check(Book.advance(sim,step)=="","set up day "+str(day))
  if not check(Book.finish(sim,choice)=="" and sim.valid(s),"finish day "+str(day)):return
  var photo=Book.record(s,site,season)
  check(photo==Book.today(s) and photo.day==day and photo.choice==choice and photo.who==who and photo.site==site,"correct photo")
  var copy=JSON.parse_string(JSON.stringify(s))
  check(sim.valid(copy) and Book.record(copy,site,season)==photo and Book.album(copy)==Book.album(s),"season restored")
  previous[[site,season]]=photo.duplicate()
  check(Book.album(s).size()==previous.size(),"one card per site and season")
  for key in previous:check(Book.record(s,key[0],key[1])==previous[key],"retain other cards")
 check(Book.album(s).size()==8 and Book.record(s,17,0).day==29,"new year replaces only the spring park card")
 s.day=97
 check(Book.plan(sim,5,18)=="" and Book.advance(sim,0)=="","unfinished trip at handover")
 var history=s.extensions[Book.KEY].duplicate(true)
 if not check(Legacy.inherit_home(sim) and not s.extensions.has(Book.KEY),"new generation starts fresh"):return
 check(Daily.read(s).archive.back().memories.get(Book.KEY)==history and sim.valid(s),"prior album and plan archived")
 check(Learning.row(s,"camp-reply-20-1").slice(0,2)==Lines.story(20).choices[1],"language practice survives succession")
 check(Book.plan(sim,4,17)=="" and Daily.read(s).archive.back().memories.get(Book.KEY)==history,"successor cannot change earlier records")

func round_trip(slot):
 var sim=Life.new(true,slot,true)
 if not check(sim.choose_start("solo"),"scratch life"):return
 sim.s.day=7
 sim.s.extensions.independent={"score":42}
 if not check(Book.plan(sim,8,18)=="" and sim.saved,"write plan"):return
 for step in 5:
  sim=Life.new(true,slot)
  var p=Book.pending(sim.s)
  if not check(sim.source=="primary" and p.get("step")==step and p.day==7 and p.who==8 and p.site==18,"restore checkpoint "+str(step)):return
  if step==2:check(sim.sleep_at(3) and sim.s.day==8 and Book.pending(sim.s)==p,"resume after season change")
  if step<4:check(Book.advance(sim,step)=="" and sim.saved,"save checkpoint "+str(step))
 var s=sim.s
 var before=s.duplicate(true)
 # A second game trying to create a slot that now exists must not award a trip.
 var concurrent=Life.new(false,slot)
 concurrent.s.merge(s.duplicate(true),true)
 concurrent.local=true
 check(Book.finish(concurrent,0)!="" and concurrent.s==before and not concurrent.saved and not concurrent.dirty,"failed save rolls back rewards")
 if not check(Book.finish(sim,1)=="" and sim.saved and sim.valid(s),"save choice"):return
 check(Book.record(s,18,0).is_empty() and Book.record(s,18,1).day==8,"use completion season")
 check(s.time==before.time+90 and s.cash==before.cash and sim.greet(8)==2 and s.extensions.independent.score==42,"one settlement, unrelated save intact")
 for need in ["hunger","fun","social"]:check(Daily.value(s,need)>Daily.value(before,need),"restore "+need)
 check(Daily.points(s,"cooking")>Daily.points(before,"cooking"),"gain cooking experience")
 check(s.today.size()==1 and s.today[0].contains(Life.PEOPLE[8]) and s.today[0].contains(Book.SITES[18][0]),"one journal entry naming companion and site")
 for i in Book.LESSONS.size():check(Learning.row(s,"camp-gear-"+str(i)).slice(0,2)==Book.LESSONS[i],"learn gear "+str(i))
 sim=Life.new(true,slot)
 if not check(sim.source=="primary" and Book.today(sim.s).get("choice")==1 and Book.pending(sim.s).is_empty(),"restore result"):return
 var done=sim.s.duplicate(true)
 check(Book.plan(sim,3,17)!="" and Book.advance(sim,3)!="" and Book.cancel(sim)!="" and Book.finish(sim,0)!="" and sim.s==done,"no repeated rewards")
 # Save again so the backup has the completed trip, then corrupt only the disposable primary.
 sim.save()
 var data=JSON.parse_string(FileAccess.get_file_as_string(slot))
 data.state.extensions[Book.KEY].album.values().front().choice=2
 var file=FileAccess.open(slot,FileAccess.WRITE)
 if not check(file!=null,"open scratch file"):return
 file.store_string(JSON.stringify(data))
 file.close()
 sim=Life.new(true,slot)
 check(sim.fallback and Book.today(sim.s).get("choice")==1 and Book.finish(sim,0)!="" and sim.greet(8)==2,"backup cannot pay twice")

func _init():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 validation()
 interruptions()
 stories()
 seasons()
 var slot="user://qa-camp-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
 var files=[slot,slot+".bak",slot+".writing"]
 for path in files:
  if not check(not FileAccess.file_exists(path),"unused scratch slot"):
   quit(1)
   return
 round_trip(slot)
 var dir=DirAccess.open("user://")
 for path in files:
  if FileAccess.file_exists(path):check(dir.remove(path)==OK,"scratch cleanup")
 print("Camp book: ",checks," checks, failures=",failures)
 quit(mini(failures,1))
