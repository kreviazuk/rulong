extends RefCounted

const GOALS=[0,1,3,6,10,15,21,28,36]
const TAGS={"art":"Art","nature":"Nature","science":"Science","kindness":"Kindness"}
const BIRTHDAY_TIME=20
const LESSON_TIME=10
static var stories=JSON.parse_string(FileAccess.get_file_as_string("res://data/growing_up.json"))

static func read(s):return s.extensions.get("growth",{})
static func birthdays(s):return read(s).get("birthdays",[])
static func party(s):return read(s).get("party",{})
static func lessons(s):return read(s).get("lessons",{})
static func next_age(s):return 4+birthdays(s).size()
static func age(s):return maxi(4,next_age(s)-1)
static func key(year,n):return "%d-%d"%[year,n]
static func chapter(year):return stories[str(int(year))]
static func unlocked(s,year):return number(year,4,12) and year<next_age(s)
static func wish(s,year):return int(birthdays(s)[int(year)-4].choice) if unlocked(s,year) else -1
static func remembers(s,row):
 return row.has("memory") and lessons(s).has(row.memory.requires)
static func birthday_reply(s,year):
 var row=chapter(year).wishes[wish(s,year)]
 # An earlier chapter can be played later. Keep the original party dialogue.
 if birthdays(s)[year-4].get("echo",false) and row.has("memory"):return row.memory.reply
 return row.reply
static func reply(s,ep):
 return ep.memory.reply if remembers(s,ep) else ep.reply

# Derive progress from durable first completions. Browsing never edits legacy saves.
static func sources(s):
 var e=s.extensions
 var lines=0
 for code in s.book:
  if code.begins_with("15-"):lines+=1
 return {"Family life":e.get("ruby",{}).get("record",{}).size(),
  "Seasons":e.get("seasons",{}).get("album",{}).size(),
  "Family Theater":e.get("playhouse",{}).get("record",{}).size(),
  "Family outings":e.get("outings",{}).get("memories",{}).size(),
  "Cook together":mini(7,int(s.get("dishes",0))),
  "Family chat · Every 5 lines":mini(10,lines/5),
  "Growth stories":lessons(s).size()}
static func stars(s):
 var count=0
 for n in sources(s).values():count+=n
 return count
static func ready(s):
 var year=next_age(s)
 return year<=12 and (not party(s).is_empty() or stars(s)>=GOALS[year-4])
static func interests(s,year=12):
 var score={"art":0,"nature":0,"science":0,"kindness":0}
 for y in range(4,mini(next_age(s),year+1)):
  var row=chapter(y)
  score[row.wishes[wish(s,y)].tag]+=2
  for n in 2:
   if lessons(s).has(key(y,n)):score[row.episodes[n].tag]+=1
 return score
static func favorite(s,year=12):
 var score=interests(s,year)
 var best=""
 var high=0
 for y in range(4,mini(next_age(s),year+1)):
  var tag=chapter(y).wishes[wish(s,y)].tag
  if score[tag]>=high:
   best=tag
   high=score[tag]
 for tag in score:
  if score[tag]>high:
   best=tag
   high=score[tag]
 return best
static func yesterday(s):
 var keys=[]
 for id in lessons(s):
  if lessons(s)[id].day==s.day-1:keys.append(id)
 return keys
static func store(sim):
 sim.dirty=true
 sim.save()
static func begin_party(sim):
 if not ready(sim.s) or sim.s.time+BIRTHDAY_TIME>1439:return false
 if party(sim.s).is_empty():
  sim.extension_state("growth").party={"age":next_age(sim.s),"choice":-1,"lit":0}
  store(sim)
 return true
static func choose(sim,n):
 var p=party(sim.s)
 if p.is_empty() or p.choice!=-1 or n not in [0,1]:return false
 p.choice=n
 store(sim)
 return true
static func light(sim,n):
 var p=party(sim.s)
 if p.is_empty() or p.choice==-1 or not number(n,0,2) or p.lit!=n:return false
 p.lit=n+1
 store(sim)
 return true
static func finish(sim):
 var p=party(sim.s)
 if p.is_empty() or p.lit!=3 or p.age!=next_age(sim.s) or sim.s.time+BIRTHDAY_TIME>1439:return false
 var data=read(sim.s)
 if not data.has("birthdays"):data.birthdays=[]
 var chosen=chapter(p.age).wishes[int(p.choice)]
 data.birthdays.append({"day":sim.s.day,"choice":int(p.choice),"echo":remembers(sim.s,chosen)})
 data.erase("party")
 sim.advance(BIRTHDAY_TIME)
 sim.reward(16,3)
 sim.s.xp+=15
 sim.event(chosen.diary)
 store(sim)
 return true

# The answers are checked here as well as in the UI. Reviews can improve
# mastery, but never double-pay time, XP, relationship or interest points.
static func complete(sim,year,n,answer,clean):
 var s=sim.s
 if not unlocked(s,year) or n not in [0,1]:return false
 var ep=chapter(year).episodes[n]
 if answer!=ep.say:return false
 var id=key(year,n)
 var old=lessons(s).get(id,{})
 if old.is_empty():
  if s.time+LESSON_TIME>1439:return false
  sim.advance(LESSON_TIME)
  sim.reward(16,1)
  s.xp+=8
  sim.event(ep.diary)
 var data=read(s)
 if not data.has("lessons"):data.lessons={}
 data.lessons[id]={"day":old.get("day",s.day),"mastered":clean or old.get("mastered",false)}
 store(sim)
 return true

static func number(v,lo,hi):
 return (v is int or v is float) and is_finite(v) and v==int(v) and v>=lo and v<=hi
static func valid(data,day):
 if not data is Dictionary:return false
 var events=data.get("birthdays",[])
 if not events is Array or events.size()>GOALS.size():return false
 var last=1
 for event in events:
  if not event is Dictionary or not number(event.get("day"),last,day) or not number(event.get("choice"),0,1):return false
  if not event.get("echo",false) is bool:return false
  last=event.day
 var p=data.get("party",{})
 if not p is Dictionary:return false
 if not p.is_empty():
  if not number(p.get("age"),4+events.size(),12) or p.age!=4+events.size():return false
  if not number(p.get("choice"),-1,1) or not number(p.get("lit"),0,3) or (p.choice<0 and p.lit>0):return false
 var done=data.get("lessons",{})
 if not done is Dictionary:return false
 var allowed={}
 for idx in events.size():
  for n in 2:allowed[key(4+idx,n)]=events[idx].day
 for id in done:
  var r=done[id]
  if not allowed.has(id) or not r is Dictionary or not number(r.get("day"),allowed[id],day) or not r.get("mastered") is bool:return false
 for i in events.size():
  if events[i].get("echo",false):
   var ref=chapter(i+4).wishes[int(events[i].choice)].get("memory",{}).get("requires","")
   if not done.has(ref) or done[ref].day>events[i].day:return false
 return true
