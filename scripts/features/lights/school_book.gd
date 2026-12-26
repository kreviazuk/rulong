extends RefCounted

# The school walk has its own log. It never consumes a family invitation,
# a classroom lesson or one of the existing childhood story slots.
const Kids=preload("res://scripts/features/lights/kids.gd")
const English=preload("res://scripts/features/legacy_english.gd")
const Num=Kids.Num
const ITEMS=["A sketchbook","A water bottle","A magnifier"]
const TOPICS=[
 ["Art class","I want to draw the boats.","Show your sketch to the class.","Find a quiet spot by the window.","My picture is on the wall!","I drew the whole harbor."],
 ["Sports day","I need a drink after the race.","Cheer for the whole team.","Take time to rest after the race.","Everyone cheered for us!","I saved energy for the relay."],
 ["Nature club","I want to see tiny leaf veins.","Look under the tallest tree.","Try drawing what you see.","We found a tiny green beetle.","My leaf drawing won a star!"]]
const LEG=12
const MAX_LOG=12

static func stored(s):
 return s.get("extensions",{}).get("lights",{}).get("school",{})

static func profile(s,k):
 return stored(s).get(k,{"log":[],"run":[]})

static func child(s,k):
 for p in Kids.profiles(s):
  if p.name==k:return p
 return {}

static func lesson(s,k):
 return posmod(int(s.day)+int(k.born),3)

static func today(s,k):
 var a=profile(s,k).run
 return a if not a.is_empty() and a[0]==s.day else []

static func eligible(s,k):
 var p=child(s,k)
 if p.is_empty():return false
 var years=Kids.Years.age(s,p.born)
 return years>=6 and years<=17 and Kids.at_home(s,p)

static func reason(sim,k):
 var s=sim.s
 if not sim.is_solo() or sim.source=="blocked":return "Please restore your save."
 if not eligible(s,k):return "Walk to school from ages 6 to 17."
 if not sim.Lights.Walk.route(s).is_empty():return "Finish your other walk first."
 var records=profile(s,k).log
 if not records.is_empty() and records.back()[0]==s.day:return "See you tomorrow!"
 if s.time+10>1439:return "Time for bed. Try tomorrow."
 return ""

static func pack(sim,k,pick):
 var s=sim.s
 if reason(sim,k)!="" or not today(s,k).is_empty() or pick!=lesson(s,child(s,k)):return false
 var p=sim.extension_state("lights").get_or_add("school",{}).get_or_add(k,{"log":[],"run":[]})
 # Day, who leads, metres led by parent, metres led by child.
 p.run=[int(s.day),0,0,0]
 sim.save()
 return true

static func finish(sim,k,choice):
 var s=sim.s
 var r=today(s,k)
 if not Num.integer(choice,0,1) or reason(sim,k)!="" or r.is_empty() or r[2]+r[3]<5:return ""
 var topic=lesson(s,child(s,k))
 var p=profile(s,k)
 var shared=r[2]==LEG and r[3]==LEG
 p.log.append([int(s.day),topic,choice,int(r[2]),int(r[3])])
 if p.log.size()>MAX_LOG:p.log.pop_front()
 p.run=[]
 var bonus=Kids.add_bond(s,k,4 if shared else 2)
 sim.advance(10,1)
 Kids.N.Daily.benefit(sim,{"social":12,"fun":8 if shared else 4})
 sim.event(English.display(k)+" and I walked to Oak School for "+TOPICS[topic][0].to_lower()+".")
 sim.save()
 return ("Both led!   ·   " if shared else "")+"Bond +%d   ·   10 min"%bonus

static func valid(d,s):
 if not d is Dictionary:return false
 if d.is_empty():return true
 if not Kids.valid(Kids.stored(s),s) or d.size()>3:return false
 for key in d:
  var k=child(s,key)
  var p=d[key]
  if k.is_empty() or not p is Dictionary or p.size()!=2 or not p.get("log") is Array or not p.get("run") is Array:return false
  if p.log.size()>MAX_LOG or (p.log.is_empty() and p.run.is_empty()):return false
  var last=0
  for row in p.log:
   if not row is Array or row.size()!=5 or not Num.integer(row[0],last+1,s.day):return false
   last=int(row[0])
   if Kids.Years.age(s,k.born,last) not in range(6,18):return false
   if not Num.integer(row[1],0,2) or row[1]!=posmod(last+int(k.born),3) or not Num.integer(row[2],0,1):return false
   if not Num.integer(row[3],0,LEG) or not Num.integer(row[4],0,LEG) or row[3]+row[4]<5:return false
  var r=p.run
  if r.is_empty():continue
  if r.size()!=4 or not Num.integer(r[0],last+1,s.day) or Kids.Years.age(s,k.born,int(r[0])) not in range(6,18):return false
  if not Num.integer(r[1],0,1) or not Num.integer(r[2],0,LEG) or not Num.integer(r[3],0,LEG):return false
 return true
