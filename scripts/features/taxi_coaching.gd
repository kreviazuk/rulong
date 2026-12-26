extends RefCounted

const KEY="taxi_coaching"
const STATION=14
const KINDS=["change","via","train"]
const Lines=preload("res://scripts/features/taxi_lines.gd")
const Learning=preload("res://scripts/features/learning_book.gd")
const LABELS={"change":"Reroute","via":"Extra stop","train":"Catch train"}
const FIXES={"request":"Route retry","update":"Reply retry","late":"Detour","reply":"Drop-off retry"}
const TIPS={
 "change":["Confirm the new destination and skip the original stop.","Confirm the new stop. Skip the old one."],
 "via":["Stop along the way, then continue to the original destination.","Add a stop before the original destination."],
 "train":["Take a direct route. Don't promise an arrival time.","Choose a direct route without promising arrival."]
}

static func read(s):
 return s.get("extensions",{}).get(KEY,{})

static func can_assess(sim):
 return sim.careers.can_assess(sim,"taxi")

static func recommend(r):
 for i in r.trips.size():
  if not r.trips[i].issues.is_empty():return i
 for i in r.trips.size():
  if r.trips[i].help:return i
 return int(r.shifts-1)%r.trips.size()

static func independent(r):
 return r.trips.all(func(t):return t.issues.is_empty() and not t.help)

static func passed(r):
 return r.get("exam",false) and r.trips.size()==3 and independent(r)

static func _trip_ok(t):
 if not t is Dictionary or not t.get("kind") is String or t.kind not in KINDS:return false
 if not Learning.integer(t.get("variant"),0,Lines.CASES[t.kind].size()-1):return false
 for field in ["pickup","original","stop"]:
  if not Learning.integer(t.get(field),0,STATION):return false
 if t.pickup==t.original or t.pickup==t.stop:return false
 if not Learning.integer(t.get("steps"),1,2147483647) or not Learning.integer(t.get("limit"),0,16):return false
 if not t.get("help") is bool or not t.get("issues") is Array:return false
 var seen={}
 for error in t.issues:
  if not error is String or not FIXES.has(error) or seen.has(error):return false
  seen[error]=true
 if t.kind=="train":
  return t.original==STATION and t.stop==STATION and t.limit>0 and (t.steps>t.limit)==seen.has("late")
 return t.stop!=t.original and t.limit==0 and not seen.has("late")

static func valid(s,levels):
 var ext=s.get("extensions",{})
 if not ext.has(KEY):return true
 var r=read(s)
 var job=ext.get("careers",{}).get("taxi",{})
 if not r is Dictionary or job.is_empty():return false
 if not Learning.integer(r.get("day"),1,s.day):return false
 if not Learning.integer(r.get("shifts"),1,minf(job.shifts,r.day*2)):return false
 if not Learning.integer(r.get("passes"),0,levels.size()-1):return false
 if r.passes>r.shifts or r.passes>job.perfect or job.points+r.passes<levels[int(r.passes)]:return false
 if not r.get("exam") is bool or not r.get("trips") is Array:return false
 if r.trips.size() not in [1,2,3] or r.exam!=(r.trips.size()==3):return false
 for i in r.trips.size():
  if not _trip_ok(r.trips[i]):return false
  if r.exam and r.trips[i].kind!=KINDS[i]:return false
 if passed(r):return r.passes>0
 return r.passes<r.shifts

static func followup(t):
 var alt={"change":["I'll confirm where they want to go now.","Confirm the new destination."],
  "via":["I'll check which stop comes first.","Check the first stop."],
  "train":["I'll check the route before moving off.","Check the route first."]}
 var prompts={"change":["The passenger changed plans. What should we confirm?","Change of plan. What should you confirm?"],
  "via":["How do we handle an extra stop?","How do you add a stop?"],
  "train":["What if the passenger is running late for a train?","How do you handle a tight train connection?"]}
 return {"ask":prompts[t.kind],"options":[Lines.CASES[t.kind][t.variant].answers[0],alt[t.kind]],
  "feedback":[["That's a clear reply. Let's use it next time.","Clear answer! Use that next time."],TIPS[t.kind]]}

static func finish(sim,pay,trips,exam):
 var old=read(sim.s)
 var r={"day":sim.s.day,"shifts":int(old.get("shifts",0))+1,"passes":int(old.get("passes",0)),
        "exam":exam,"trips":trips.duplicate(true)}
 var result={"shift":r.shifts,"passed":passed(r),"bond":0,"fresh":0,"assisted":0}
 if result.passed:
  r.passes+=1
  sim.event("I passed my taxi assessment at Bay Station.")
 var focus=trips[recommend(r)]
 if not focus.issues.is_empty():result.review=followup(focus)
 if result.passed or (not old.is_empty() and not independent(old) and independent(r)):
  var before=sim.greet(STATION+1)
  sim.reward(STATION+1,1)
  result.bond=sim.greet(STATION+1)-before
 for t in trips:
  if t.help:result.assisted+=1
  if t.help or "update" in t.issues:continue
  var pair=Lines.CASES[t.kind][t.variant].answers[0]
  if Learning.lock_in(sim,"taxi-ride-%s-%d"%[t.kind,t.variant],pair[0],pair[1]):result.fresh+=1
 sim.s.extensions[KEY]=r
 pay.coaching=result
