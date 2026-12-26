extends SceneTree

const Life=preload("res://scripts/life.gd")
const Book=preload("res://scripts/features/season_book.gd")
const Weather=preload("res://scripts/features/climate.gd")
const START="window_blooms"
const FESTIVALS=["flower_day","lantern_night","harvest_day","star_fest"]
const WET=["shared_umbrella","rainy_fort","rainy_art","snowman"]
const DAYS=392 # Fourteen complete years of four seven-day seasons.
var checks=0
var errors=0

func check(ok,label):
 checks+=1
 if ok:return
 errors+=1
 if errors<=15:printerr("FAIL season book ",label)

func round_trip(value):return JSON.parse_string(JSON.stringify(value))

func calendar():
 var sim=Life.new(false)
 var sky=Weather.new()
 check(Book.entries.size()==20 and Weather.SEASONS==["Spring","Summer","Fall","Winter"],"content")
 check(Weather.FESTIVALS==["Flower Festival","Lantern Night","Harvest Festival","Starlight Festival"],"holiday themes")
 check(Book.today(sim.s,1)==START and Book.record(sim.s).is_empty(),"first visit without a seed")
 sim.extension_state("seasons").seed=2147483647
 var stored=round_trip(sim.s)
 var another=sim.s.duplicate(true)
 another.extensions.seasons.seed=1729
 var varied=false
 var week={}
 var schedule=[]
 # A calendar query must not consume randomness used by other features.
 seed(511)
 var expected=randi()
 seed(511)
 for day in range(1,DAYS+1):schedule.append(Book.today(sim.s,day))
 check(randi()==expected,"local RNG")
 for day in range(1,DAYS+1):
  var season=((day-1)%28)/7
  var weekday=(day-1)%7
  var holiday=weekday>=5
  var weather=Weather.forecast(day)
  var id=schedule[day-1]
  var label="day "+str(day)
  var act=Book.entries[id]
  check(Weather.season(day)==season and Weather.weekend(day)==holiday,"calendar "+label)
  check(Weather.at_time(day,480)==weather,"morning forecast "+label)
  check(Book.today(stored,day)==id and Book.today(sim.s,day)==id,"reproducible "+label)
  if Book.today(another,day)!=id:varied=true
  check(act.season==season and id in Book.events(season),"season pool "+label)
  if holiday:
   check(id==FESTIVALS[season] and act.kind=="festival","weekend takes priority "+label)
  elif weekday==2:
   check(id==WET[season] and act.kind=="wet" and weather==("Light snow" if season==3 else "Light rain"),"rain or snow "+label)
  else:
   check(act.kind=="daily" and weather not in ["Light rain","Light snow"],"weekday "+label)
  week[id]=true
  if weekday==6:
   check(week.size()==5 and Book.events(season).size()==5,"all five encounters "+label)
   week.clear()
 check(varied and schedule[0]==START and Book.today(another,1)==START,"seed varies encounters after tutorial")
 check(round_trip(sim.s)==stored,"planning is read only")
 check(Weather.forecast(1)!=Weather.forecast(29),"next year's weather")
 for day in [3,10,17,24,27]:
  sim.s.day=day
  var rain="Light snow" if day>=22 else "Light rain"
  for pair in [[719,rain],[720,"Cloudy"],[959,"Cloudy"],[960,rain],[1139,rain],[1140,"Breezy"]]:
   sim.s.time=pair[0]
   check(sky.weather(sim.s)==pair[1] and sim.weather()==pair[1],"passing shower "+str(day)+" "+str(pair))
 check(Weather.at_time(1,810)=="Breezy" and Weather.at_time(1,975)=="Clear","afternoon breeze")
 check(Weather.at_time(4,899)=="Cloudy" and Weather.at_time(4,900)=="Clear","cloud break")
 var before=sim.s.duplicate(true)
 sky.preview=true
 for i in 4:
  sky.which=i
  sky.period=i
  sky.wet=true
  sky.holiday=i%2==0
  check(sky.current_season(sim.s)==i and sky.current_time(sim.s)==Weather.TIMES[i],"preview season and time")
  check(sky.weather(sim.s)==("Light snow" if i==3 else "Light rain") and sky.festival(sim.s)==sky.holiday,"preview weather and festival")
  sky.wet=false
  check(sky.weather(sim.s)=="Clear","preview clear")
 sky.preview=false
 check(sim.s==before and sky.current_time(sim.s)==before.time and sky.current_season(sim.s)==3 and sky.festival(sim.s),"preview restores game")
 check(sky.weather(sim.s)==sim.weather(),"live weather")

# Replaying can change the selected photo, but must not touch the player's day,
# relationships, inventory, location, diary, or any other extension.
func outside_album(s):
 var copy=s.duplicate(true)
 copy.extensions.seasons.erase("album")
 return copy

func replay(sim,id,branch,unlock):
 var before=outside_album(sim.s)
 var first=Book.album(sim.s)[id].first
 var paths=Book.count_paths(sim.s)
 check(Book.can_play(sim.s,id,true),"memory available "+id)
 Book.remember_item(sim,id,true)
 check(not Book.choosing(sim.s,id,true),"memory never resumes daily item "+id)
 var result=Book.finish(sim,id,branch,true)
 check(result=={"id":id,"branch":branch,"fresh":false,"unlocked":unlock},"replay "+id)
 check(outside_album(sim.s)==before,"free replay "+id)
 var photo=Book.album(sim.s)[id]
 check(photo.first==first and photo.last==branch and Book.count_paths(sim.s)==paths+int(unlock),"album "+id)

func campaign(branch):
 var sim=Life.new(false)
 sim.s.rent=30
 sim.extension_state("seasons").seed=48271
 var first_day={}
 for day in range(1,29):
  var s=sim.s
  var id=Book.today(s,day)
  var row=Book.entries[id]
  var unlock=not first_day.has(id)
  if unlock:first_day[id]=day
  check(not Book.finished(s) and Book.can_play(s,id) and not Book.choosing(s,id),"start "+id)
  check(Book.finish(sim,id,branch).is_empty(),"cannot bypass today's item "+id)
  check(row.place in Life.KEY and row.choices.size()==2 and row.items.size()==3,"venue and choices "+id)
  var xp=s.xp
  var friendship=sim.greet(16)
  var cash=s.cash
  var energy=s.energy
  var time=s.time
  var paths=Book.count_paths(s)
  Book.remember_item(sim,id)
  check(Book.choosing(s,id) and sim.valid(round_trip(s)),"pending "+id)
  check(Book.finish(sim,id,branch)=={"id":id,"branch":branch,"fresh":true,"unlocked":unlock},"award "+id)
  check(Book.finished(s) and not Book.choosing(s,id) and Book.record(s).last==id,"cleared progress "+id)
  check(s.xp==xp+10 and sim.greet(16)==friendship+2 and s.energy==energy and s.cash==cash,"reward "+id)
  check(s.time==time+15 and s.today==[row.choices[branch].diary],"time and diary "+id)
  check(Book.count_paths(s)==paths+int(unlock) and Book.album(s)[id].first==first_day[id],"first date "+id)
  replay(sim,id,branch,false)
  replay(sim,id,1-branch,unlock)
  var loaded=round_trip(s)
  check(Book.album(s)[id].paths==3 and sim.valid(loaded) and Book.count_paths(loaded)==Book.count_paths(s),"both endings "+id)
  check(sim.sleep_at(1) and s.diary.back().lines==[row.choices[branch].diary],"journal "+id)
 check(first_day.size()==20 and Book.album(sim.s).size()==20 and Book.count_paths(sim.s)==40,"all branches")
 check(sim.s.xp==280 and sim.greet(16)==56,"28 daily rewards")
 for id in Book.entries:
  check(Book.album(sim.s).has(id) and Book.album(sim.s)[id].paths==3 and Book.entries[id].choices[branch].diary in sim.s.done,"branch recorded "+id)
 # Replay at a different venue while today's choice is still pending.
 var pending=Book.today(sim.s,sim.s.day)
 Book.remember_item(sim,pending)
 replay(sim,"star_fest",0,false)
 check(Book.choosing(sim.s,pending) and not Book.finished(sim.s),"unrelated memory retains today's choice")

func deadlines():
 var sim=Life.new(false)
 var s=sim.s
 var before=s.duplicate(true)
 for id in ["unknown","star_fest"]:
  Book.remember_item(sim,id)
  check(not Book.can_play(s,id) and Book.finish(sim,id,0).is_empty(),"locked "+id)
 check(not Book.can_play(s,START,true) and Book.finish(sim,START,0,true).is_empty(),"no photo yet")
 check(s==before,"locked choices leave state intact")
 s.time=1425
 check(not Book.can_play(s,START),"too late for a first visit")
 s.time=1424
 Book.remember_item(sim,START)
 check(Book.choosing(s,START),"last departure")
 before=s.duplicate(true)
 for bad in [-1,2,1.5]:
  check(Book.finish(sim,START,bad).is_empty() and s==before,"invalid answer")
 check(Book.finish(sim,START,0).get("fresh",false) and s.time==1439,"last minute of day")
 replay(sim,START,1,true)
 # Saturday and Sunday offer the same festival. Opening yesterday's memory
 # must never grant today's reward, even while today's visit is pending.
 s.day=6
 s.time=480
 var festival=Book.today(s,s.day)
 Book.remember_item(sim,festival)
 check(Book.finish(sim,festival,0).get("fresh",false) and sim.sleep_at(3),"Saturday festival")
 check(Book.today(s,s.day)==festival and not Book.finished(s),"Sunday repeats festival")
 replay(sim,festival,1,true)
 check(not Book.finished(s) and not Book.choosing(s,festival),"photo is not Sunday's visit")
 Book.remember_item(sim,festival)
 replay(sim,festival,0,false)
 check(Book.choosing(s,festival) and not Book.finished(s),"memory preserves pending item")
 s.time=1425
 before=s.duplicate(true)
 check(not Book.can_play(s,festival) and Book.finish(sim,festival,0).is_empty(),"no late award for returning guest")
 check(s==before,"insufficient time leaves state unchanged")
 replay(sim,festival,1,false)
 check(sim.sleep_at(3) and not Book.choosing(s,festival),"no stale item after midnight")
 check(sim.valid(round_trip(s)),"overnight pending state is loadable")

func reject(sim,bad,label):
 var state=sim.s.duplicate(true)
 state.extensions.seasons=bad
 check(not Book.valid(bad,state.day) and not sim.valid(state),"reject "+label)

func validation():
 var sim=Life.new(false)
 sim.s.day=2
 for bad in [[],null,4,{"album":null},{"album":{START:[]}},{"seed":0},{"seed":1.5},{"seed":"1"},{"seed":2147483648},{"day":-1},{"day":2.1},{"day":3},{"pending":3,"item":START},{"pending":1},{"item":START},{"pending":2,"item":3},{"pending":1,"item":"unknown"},{"day":1,"last":START}]:
  reject(sim,bad,str(bad))
 var known={"first":1,"paths":1,"last":0}
 var data={"day":1,"last":START,"album":{START:known}}
 check(Book.valid(data,2) and Book.valid(round_trip(data),2),"legacy entry without seed")
 for flags in [1,2,3]:
  for branch in 2:
   var mixed=data.duplicate(true)
   mixed.album[START].paths=flags
   mixed.album[START].last=branch
   var allowed=(flags&(1<<branch))!=0
   check(Book.valid(mixed,2)==allowed and Book.valid(round_trip(mixed),2)==allowed,"branch bits survive JSON")
 for test in [["first",0],["first",3],["first",1.5],["first","1"],["paths",0],["paths",4],["paths",1.5],["paths","3"],["last",-1],["last",1],["last",2],["last","0"]]:
  var bad=data.duplicate(true)
  bad.album[START][test[0]]=test[1]
  reject(sim,bad,str(test))
 for field in known:
  var bad=data.duplicate(true)
  bad.album[START].erase(field)
  reject(sim,bad,"missing "+field)
 var missed=data.duplicate(true)
 missed.album["unknown"]=known
 reject(sim,missed,"unknown activity")
 var conflict=data.duplicate(true)
 conflict.item=START
 conflict.pending=1
 reject(sim,conflict,"pending and completed on one day")
 var corrupt=data.duplicate(true)
 corrupt.last="unknown"
 reject(sim,corrupt,"missing last record")

func write_json(slot,state):
 var file=FileAccess.open(slot,FileAccess.WRITE)
 if file==null:return false
 file.store_string(JSON.stringify({"version":1,"state":state}))
 file.close()
 return true

func disk_roundtrip(slot):
 var sim=Life.new(false,slot)
 var legacy=sim.s.duplicate(true)
 legacy.erase("extensions")
 check(write_json(slot,legacy),"create legacy save")
 var first=Life.new(true,slot)
 check(not first.fallback and first.s.extensions.is_empty() and first.valid(legacy),"load without extension data")
 first.extension_state("unrelated").coins=13
 first.extension_state("seasons").seed=72895
 Book.remember_item(first,START)
 first.local=false
 var waiting=Life.new(true,slot)
 check(first.saved and not waiting.fallback and Book.choosing(waiting.s,START),"pending saved")
 check(not Book.finished(waiting.s) and waiting.s.xp==0,"pending carries no reward")
 check(Book.finish(waiting,START,1).get("fresh",false),"resume pending visit")
 waiting.local=false
 var done=Life.new(true,slot)
 check(waiting.saved and not done.fallback and Book.finished(done.s),"completion saved")
 var photo=Book.album(done.s).get(START,{})
 check(photo.get("paths")==2 and photo.get("last")==1 and photo.get("first")==1 and Book.count_paths(done.s)==1,"photo restored")
 if photo.is_empty():return
 for day in range(1,29):check(Book.today(first.s,day)==Book.today(done.s,day),"schedule on disk "+str(day))
 var baseline=FileAccess.get_file_as_string(slot+".bak")
 var broken=done.s.duplicate(true)
 done.local=false
 broken.extensions.seasons.album[START].paths=0
 check(write_json(slot,broken),"corrupt only the test primary")
 var recovered=Life.new(true,slot)
 check(recovered.fallback and Book.choosing(recovered.s,START) and recovered.s.xp==0,"restore pending backup")
 check(Book.finish(recovered,START,0).get("fresh",false) and recovered.saved,"complete after recovery")
 check(not recovered.fallback and FileAccess.get_file_as_string(slot+".bak")==baseline,"good backup protected")
 replay(recovered,START,1,true)
 recovered.local=false
 var result=Life.new(true,slot)
 result.local=false
 check(not result.fallback and Book.count_paths(result.s)==2 and result.s.xp==10,"restored multiple paths")
 check(result.s.extensions.unrelated.coins==13 and result.s.today==[Book.entries[START].choices[0].diary],"preserve unrelated progress")

func serialization():
 var slot="user://qa-season-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
 var files=[slot,slot+".bak",slot+".writing"]
 for file in files:
  if FileAccess.file_exists(file):
   check(false,"isolated slot already exists")
   return
 disk_roundtrip(slot)
 var dir=DirAccess.open("user://")
 for file in files:
  if FileAccess.file_exists(file):check(dir.remove(file)==OK,"cleanup isolated save")

func _init():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 calendar()
 campaign(0)
 campaign(1)
 deadlines()
 validation()
 serialization()
 print("Season book tests: ",checks," checks, failures=",errors)
 quit(mini(1,errors))
