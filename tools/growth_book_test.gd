extends SceneTree

const Life=preload("res://scripts/life.gd")
const Book=preload("res://scripts/features/growth_book.gd")
var checks=0
var errors=0

func check(ok,label):
 checks+=1
 if ok:return
 errors+=1
 if errors<=15:printerr("FAIL growth book ",label)

func round_trip(value):return JSON.parse_string(JSON.stringify(value))

func fresh():
 var sim=Life.new(false)
 var s=sim.s
 var before=s.duplicate(true)
 check(Book.stories.size()==9 and Book.GOALS==[0,1,3,6,10,15,21,28,36],"ages and milestones")
 check(Book.ready(s) and Book.next_age(s)==4 and Book.age(s)==4,"first birthday needs no stars")
 check(Book.read(s).is_empty() and Book.stars(s)==0 and Book.favorite(s)=="","no history")
 check(not Book.unlocked(s,4) and Book.wish(s,4)==-1 and Book.yesterday(s).is_empty(),"nothing unlocked")
 check(not Book.choose(sim,0) and not Book.light(sim,0) and not Book.finish(sim),"no party")
 check(not Book.complete(sim,4,0,Book.chapter(4).episodes[0].say,true),"birthday first")
 check(before==s and not sim.dirty,"browsing or blocked actions leave no extension")
 check(Book.begin_party(sim) and Book.party(s)=={"age":4,"choice":-1,"lit":0},"start party")
 before=s.duplicate(true)
 for n in [-1,0.5,2]:
  check(not Book.choose(sim,n) and before==s,"invalid wish "+str(n))
 check(not Book.light(sim,0) and not Book.finish(sim) and before==s,"wish before candles")
 check(Book.choose(sim,1),"pick wish")
 before=s.duplicate(true)
 check(not Book.choose(sim,0) and not Book.light(sim,1) and before==s,"no switch or skipped candle")
 check(Book.light(sim,0) and Book.begin_party(sim) and Book.party(s).lit==1,"resume without reset")
 check(not Book.light(sim,0) and not Book.finish(sim),"duplicate candle or early finish")
 check(Book.light(sim,1) and Book.light(sim,2) and not Book.light(sim,3),"three candles only")
 check(Book.finish(sim) and Book.unlocked(s,4) and not Book.ready(s),"age five locked")
 before=s.duplicate(true)
 check(not Book.finish(sim) and not Book.begin_party(sim) and before==s,"no duplicate birthday")
 for year in [3,4.5,5,13,"4",null]:
  check(not Book.complete(sim,year,0,Book.chapter(4).episodes[0].say,true) and s==before,"locked year "+str(year))
 for n in [-1,0.5,2]:
  check(not Book.complete(sim,4,n,[],false) and s==before,"invalid episode "+str(n))
 check(Book.complete(sim,4,0,Book.chapter(4).episodes[0].say,true) and Book.ready(s),"first story unlocks age five")
 check(Book.favorite(s)=="kindness" and Book.interests(s).art==1,"wish leads interest")
 check(Book.begin_party(sim) and Book.choose(sim,0),"next party")
 for i in 3:check(Book.light(sim,i),"next candle")
 check(Book.finish(sim) and Book.favorite(s)=="nature","latest birthday breaks a tie")
 check(Book.favorite(s,4)=="kindness" and Book.interests(s,4).nature==0,"age filter")
 check(Book.complete(sim,4,1,Book.chapter(4).episodes[1].say,true) and Book.favorite(s)=="kindness","return to an earlier age")

# Use an existing player's validated progress. Multiple visits or alternate paths
# in the same record must not count as new stars.
func previous_progress(sim):
 var s=sim.s
 s.day=2
 s.rent=30
 s.book["1-0"]=20
 for i in 4:s.book["15-"+str(i)]=3
 check(Book.stars(s)==0,"only complete groups of five family phrases count")
 s.book["15-4"]=1
 check(Book.stars(s)==1,"first five family phrases")
 for i in 50:s.book["15-"+str(i)]=2
 s.dishes=12
 check(Book.stars(s)==17,"seven recipes and ten groups of phrases")
 s.extensions.ruby={"anchor":1,"total":2,"solo":0,"pending":{},"record":{"red_socks":{
  "branch":"together","visits":2,"reviews":1,"day":1,"mastered":true,"retry":false,"clean":true}}}
 s.extensions.seasons={"album":{"window_blooms":{"first":1,"paths":3,"last":0}}}
 s.extensions.playhouse={"order":["meadow"],"pending":{},"record":{"meadow":{
  "cast":"together","debut":true,"day":1,"stars":7,"ending":0,"seen":3,"visits":2}}}
 s.extensions.outings={"completed":["books"],"memories":{"books":{"day":1}}}
 var legacy=round_trip(s)
 check(sim.valid(legacy) and not s.extensions.has("growth"),"valid older save")
 check(Book.sources(legacy)=={"Family life":1,"Seasons":1,"Family Theater":1,"Family outings":1,"Cook together":7,
  "Family chat · Every 5 lines":10,"Growth stories":0},"all star sources")
 check(Book.stars(legacy)==21 and Book.next_age(legacy)==4 and Book.ready(legacy),"stars without skipped birthdays")
 check(legacy==round_trip(s) and not sim.dirty,"legacy browsing is read only")

func campaign(branch):
 var sim=Life.new(false)
 previous_progress(sim)
 var s=sim.s
 var old=s.extensions.duplicate(true)
 var scores={"art":0,"nature":0,"science":0,"kindness":0}
 for year in range(4,13):
  var row=Book.chapter(year)
  var label=str(year)+" / "+str(branch)
  var start=s.time
  var xp=s.xp
  var bond=sim.greet(16)
  var wish=row.wishes[branch]
  check(Book.next_age(s)==year and Book.ready(s) and Book.begin_party(sim),"begin "+label)
  check(Book.choose(sim,branch) and not Book.unlocked(s,year),"pending wish "+label)
  for n in 3:
   check(Book.light(sim,n) and sim.valid(round_trip(s)),"save lit candle "+label)
   s.extensions.growth=round_trip(Book.read(s))
  check(Book.finish(sim) and not Book.finish(sim) and Book.party(s).is_empty(),"once "+label)
  check(Book.wish(s,year)==branch and Book.age(s)==year and Book.unlocked(s,year),"unlocked "+label)
  check(s.time==start+20 and s.xp==xp+15 and sim.greet(16)==bond+3 and s.today==[wish.diary],"birthday reward "+label)
  scores[wish.tag]+=2
  check(Book.interests(s)==scores,"wish score "+label)
  var ids=[]
  for n in 2:
   var ep=row.episodes[n]
   var id=Book.key(year,n)
   ids.append(id)
   var wrong=ep.say.duplicate()
   wrong.reverse()
   var before=s.duplicate(true)
   check(not Book.complete(sim,year,n,wrong,true) and s==before,"reject wrong order "+id)
   check(Book.complete(sim,year,n,ep.say,n==1),"solve "+id)
   check(Book.lessons(s)[id]=={"day":s.day,"mastered":n==1},"first result "+id)
   scores[ep.tag]+=1
   check(Book.interests(s)==scores and Book.stars(s)==21+2*(year-4)+n+1,"first story points "+id)
   check(s.today.back()==ep.diary and ep.diary in s.done,"story diary "+id)
   before=s.duplicate(true)
   check(Book.complete(sim,year,n,ep.say,false) and s==before,"repeat cannot revoke mastery or pay twice "+id)
  check(s.time==start+40 and s.xp==xp+31 and sim.greet(16)==bond+5,"total daily cost and rewards "+label)
  check(sim.sleep_at(1) and s.diary.back().lines.size()==3,"save family day "+label)
  check(Book.yesterday(s)==ids,"next morning "+label)
  var expected=s.duplicate(true)
  expected.extensions.growth.lessons[ids[0]].mastered=true
  check(Book.complete(sim,year,0,row.episodes[0].say,true) and s==expected,"review only improves mastery "+label)
  var loaded=round_trip(s)
  check(sim.valid(loaded) and Book.interests(loaded)==scores and Book.yesterday(loaded)==ids,"reload "+label)
 check(Book.birthdays(s).size()==9 and Book.lessons(s).size()==18 and Book.stars(s)==39,"all stories")
 check(not Book.ready(s) and not Book.begin_party(sim) and Book.age(s)==12,"no thirteenth birthday")
 check(sim.sleep_at(1) and Book.yesterday(s).is_empty(),"old memories expire after one day")
 for name in old:check(s.extensions[name]==old[name],"preserve "+name)

# Advance only with legacy activities to test each threshold independently
# of story rewards. A player can still come back for missed lessons later.
func thresholds():
 var sim=Life.new(false)
 var s=sim.s
 var photos=Life.SeasonBook.entries.keys()
 s.day=21
 var album={}
 sim.extension_state("seasons").album=album
 for year in range(4,13):
  var goal=Book.GOALS[year-4]
  for points in range(maxi(0,goal-1),goal+1):
   s.dishes=mini(points,7)
   for i in 5*clampi(points-7,0,10):s.book["15-"+str(i)]=1
   for i in maxi(0,points-17):album[photos[i]]={"first":i+1,"paths":1,"last":0}
   check(sim.valid(round_trip(s)) and Book.stars(s)==points,"available stars "+str(points))
   if points<goal:
    var before=s.duplicate(true)
    check(not Book.ready(s) and not Book.begin_party(sim) and s==before,"one star short of age "+str(year))
  check(Book.ready(s) and Book.begin_party(sim) and Book.choose(sim,0),"exact threshold for age "+str(year))
  for i in 3:check(Book.light(sim,i),"threshold candles")
  check(Book.finish(sim) and Book.age(s)==year and Book.stars(s)==goal,"birthday grants no stars")
 check(Book.lessons(s).is_empty() and Book.complete(sim,4,0,Book.chapter(4).episodes[0].say,true),"catch up at twelve")

func deadlines():
 var sim=Life.new(false)
 var s=sim.s
 s.time=1420
 check(not Book.begin_party(sim) and not s.extensions.has("growth"),"not enough time to start")
 s.time=1419
 check(Book.begin_party(sim) and Book.choose(sim,0),"last party start")
 for n in 3:check(Book.light(sim,n),"light near midnight")
 s.time=1420
 var before=s.duplicate(true)
 check(not Book.finish(sim) and s==before,"too late to finish")
 check(sim.sleep_at(3) and Book.party(s).lit==3 and Book.ready(s),"party survives midnight")
 s.time=1419
 check(Book.finish(sim) and s.time==1439 and Book.birthdays(s)[0].day==2,"last minute party")
 var answer=Book.chapter(4).episodes[0].say
 before=s.duplicate(true)
 check(not Book.complete(sim,4,0,answer,true) and s==before,"no late first award")
 check(sim.sleep_at(3),"next day")
 s.time=1429
 check(Book.complete(sim,4,0,answer,false) and s.time==1439,"last minute lesson")
 check(Book.complete(sim,4,0,answer,true) and Book.lessons(s)["4-0"].mastered,"free late review")

func reject(sim,data,label):
 var state=sim.s.duplicate(true)
 state.extensions.growth=data
 check(not Book.valid(data,state.day) and not sim.valid(state),"reject "+label)

func validation():
 var sim=Life.new(false)
 sim.s.day=3
 var birthday={"day":2,"choice":0}
 var party={"age":5,"choice":1,"lit":2}
 var lesson={"day":2,"mastered":false}
 var data={"birthdays":[birthday],"party":party,"lessons":{"4-0":lesson}}
 check(Book.valid({},3) and Book.valid(data,3) and Book.valid(round_trip(data),3),"valid JSON")
 for bad in [[],null,5,{"birthdays":{}},{"birthdays":[null]},{"party":[]},{"lessons":null},
  {"birthdays":[birthday,{"day":1,"choice":1}]},{"lessons":{"4-0":lesson}},
  {"birthdays":[birthday],"lessons":{"5-0":lesson}},{"birthdays":[birthday],"lessons":{"4-2":lesson}},
  {"birthdays":[birthday],"lessons":{"4-0":[]}},{"party":{"age":4,"choice":-1,"lit":1}}]:
  reject(sim,bad,str(bad))
 for test in [["day",0],["day",4],["day",2.5],["day","2"],["choice",null],["choice",-1],["choice",2],["choice",0.5]]:
  var bad=birthday.duplicate()
  bad[test[0]]=test[1]
  reject(sim,{"birthdays":[bad]},"birthday "+str(test))
 for test in [["age",4],["age",6],["age",5.5],["choice",-2],["choice",2],["choice",true],["lit",-1],["lit",4],["lit",1.5]]:
  var bad=data.duplicate(true)
  bad.party[test[0]]=test[1]
  reject(sim,bad,"party "+str(test))
 for test in [["day",1],["day",4],["day","2"],["day",2.5],["mastered",0],["mastered",null]]:
  var bad=data.duplicate(true)
  bad.lessons["4-0"][test[0]]=test[1]
  reject(sim,bad,"lesson "+str(test))
 var birthdays=[]
 for i in 9:birthdays.append(birthday)
 reject(sim,{"birthdays":birthdays,"party":{"age":13,"choice":0,"lit":0}},"age thirteen")
 birthdays.append(birthday)
 reject(sim,{"birthdays":birthdays},"extra birthday")

func restore(slot):
 var sim=Life.new(false,slot)
 previous_progress(sim)
 sim.local=true
 sim.save()
 sim.local=false
 var first=Life.new(true,slot)
 check(not first.fallback and Book.stars(first.s)==21 and not first.s.extensions.has("growth"),"old file")
 check(Book.begin_party(first) and Book.choose(first,1) and Book.light(first,0) and first.saved,"save first candle")
 first.local=false
 var resumed=Life.new(true,slot)
 check(not resumed.fallback and Book.party(resumed.s).get("lit")==1 and resumed.s.xp==0,"resume first candle")
 check(Book.light(resumed,1) and Book.light(resumed,2) and Book.finish(resumed),"finish resumed birthday")
 var answer=Book.chapter(4).episodes[1].say
 check(Book.complete(resumed,4,1,answer,false) and resumed.saved,"save lesson")
 resumed.local=false
 var loaded=Life.new(true,slot)
 loaded.local=false
 check(not loaded.fallback and Book.wish(loaded.s,4)==1 and Book.stars(loaded.s)==22,"load saved lesson")
 check(loaded.s.xp==23 and loaded.greet(16)==4 and loaded.s.today.size()==2,"persistent rewards")
 check(Book.complete(loaded,4,1,answer,true) and loaded.s.xp==23 and Book.lessons(loaded.s)["4-1"].mastered,"review after load")

func serialization():
 var slot="user://qa-growth-%d-%d.json"%[OS.get_process_id(),Time.get_ticks_usec()]
 var files=[slot,slot+".bak",slot+".writing"]
 for file in files:
  if FileAccess.file_exists(file):
   check(false,"isolated slot already exists")
   return
 restore(slot)
 var dir=DirAccess.open("user://")
 for file in files:
  if FileAccess.file_exists(file):check(dir.remove(file)==OK,"cleanup isolated save")

func callbacks():
 var sim=Life.new(false)
 var s=sim.s
 previous_progress(sim)
 # Unlock the entire timeline without either four-year-old episode.
 for i in 15:s.extensions.outings.memories[str(i)]={"day":1}
 for age in range(4,13):
  check(Book.begin_party(sim) and Book.choose(sim,0),"birthday without callbacks")
  for i in 3:check(Book.light(sim,i),"light")
  check(Book.finish(sim),"finish")
 var chapter=Book.chapter(12)
 var art=chapter.wishes[0]
 var story=chapter.episodes[0]
 check(Book.birthday_reply(s,12)==art.reply and Book.reply(s,story)==story.reply,"no invented memories")
 var wrong=round_trip(s)
 wrong.extensions.growth.birthdays[8].echo=true
 check(not sim.valid(wrong),"cannot claim an unplayed memory")
 for n in 2:check(Book.complete(sim,4,n,Book.chapter(4).episodes[n].say,true),"revisit childhood")
 check(Book.birthday_reply(s,12)==art.reply,"later activities cannot rewrite the party")
 check(Book.reply(s,story)==story.memory.reply,"current conversation can remember new details")
 for k in Book.stories:
  for entry in Book.stories[k].wishes+Book.stories[k].episodes:
   if not entry.has("memory"):continue
   var snapshot={"extensions":{"growth":{"lessons":{}}}}
   check(Book.reply(snapshot,entry)==entry.reply,"ordinary response")
   snapshot.extensions.growth.lessons[entry.memory.requires]={"day":1}
   check(Book.reply(snapshot,entry)==entry.memory.reply,"personal response")

func _init():
 if "--smoke" not in OS.get_cmdline_user_args():
  quit(2)
  return
 fresh()
 campaign(0)
 campaign(1)
 thresholds()
 deadlines()
 validation()
 callbacks()
 serialization()
 print("Growth book tests: ",checks," checks, failures=",errors)
 quit(mini(1,errors))
