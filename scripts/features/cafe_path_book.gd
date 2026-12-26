extends RefCounted

const KEY="cafe_paths"
const Learning=preload("res://scripts/features/learning_book.gd")
const LifePath=preload("res://scripts/features/life_path.gd")
const Work=preload("res://scripts/features/lights/vitality_work.gd")
const Lines=preload("res://scripts/features/cafe_path_lines.gd")
const TITLES={"lab":"Drink design","lead":"Management"}
const STEPS={"lab":["Test a drink","Feedback","Fine-tune"],"lead":["Rush orders","Training","Check tray"]}

static func read(s):return s.get("extensions",{}).get(KEY,{})

static func _qualified(s,history=false):
 if not LifePath.is_solo(s):return false
 if not s.get("employed",false) and not (history and Work.former(s,"barista")):return false
 var job=s.extensions.get("careers",{}).get("barista")
 if job==null:return Learning.integer(s.get("orders"),9,INF)
 return job.points>=3

static func unlocked(sim):return _qualified(sim.s)

static func choose(sim,path):
 if not TITLES.has(path) or not unlocked(sim):return false
 var prior=read(sim.s)
 if prior.get("active")==path:return true
 if prior.is_empty():
  prior={"lab":{"shifts":0,"perfect":0},"lead":{"shifts":0,"perfect":0},"last":{}}
  sim.s.extensions[KEY]=prior
 prior.active=path
 sim.save()
 return true

static func next_index(s,path):
 return int(read(s).get(path,{}).get("shifts",0))%Lines.CASES[path].size()

static func lesson(path,i):return Lines.CASES[path][int(i)]

static func valid(s):
 if not s.get("extensions",{}).has(KEY):return true
 var r=read(s)
 if not r is Dictionary or not TITLES.has(r.get("active")) or not _qualified(s,true):return false
 var job=s.extensions.get("careers",{}).get("barista",{})
 var total=0
 var perfect=0
 for path in TITLES:
  var entry=r.get(path)
  if not entry is Dictionary or not Learning.integer(entry.get("shifts"),0,job.get("shifts",0)):return false
  if not Learning.integer(entry.get("perfect"),0,entry.shifts):return false
  total+=entry.shifts
  perfect+=entry.perfect
 var last=r.get("last")
 if not last is Dictionary:return false
 if total==0:return last.is_empty()
 if not TITLES.has(last.get("path")) or perfect>job.perfect:return false
 if not Learning.integer(last.get("day"),1,s.day) or total>last.day*2:return false
 # At least two ordinary shifts were required before the first promotion.
 if not Learning.integer(last.get("serial"),total+2,job.shifts):return false
 if not last.get("issues") is Array or last.issues.size()!=3 or not last.issues.all(func(b):return b is bool):return false
 var entry=r[last.path]
 if entry.shifts<1 or not Learning.integer(last.get("index"),0,Lines.CASES[last.path].size()-1):return false
 if last.index!=(int(entry.shifts)-1)%Lines.CASES[last.path].size():return false
 return entry.perfect<entry.shifts if last.issues.has(true) else entry.perfect>0

static func followup(path,index):
 var row=lesson(path,index)
 var alt=["I'll check the recipe before I mix it.","I'll check the recipe first."] if path=="lab" else ["I'll check the pickup ticket first.","I'll check the pickup order first."]
 return {"ask":[row.ask,row.cn],"options":[row.answers[0],alt],
  "feedback":[["That's right. Let's try it again next time.","Right. Let's practice again next time."],["Good idea. Then tell me what needs changing.","Good. Then tell me what to change."]]}

# Called only by barista payroll. Each path rotates independently of the other
# and of the older reception journal, even after switching back and forth.
static func finish(sim,pay,path,index,issues):
 var r=read(sim.s)
 var stats=r[path]
 stats.shifts+=1
 var serial=int(sim.careers.record("barista").shifts)
 r.last={"path":path,"index":index,"day":sim.s.day,"issues":issues.duplicate(),"serial":serial}
 var result={"shift":serial,"path":path,"fresh":false,"bond":0}
 if issues.has(true):
  result.review=followup(path,index)
 else:
  stats.perfect+=1
  var before=sim.greet(1)
  sim.reward(1,1)
  result.bond=sim.greet(1)-before
 if not issues[1]:
  var pair=lesson(path,index).answers[0]
  result.fresh=Learning.lock_in(sim,"cafe-path-%s-%d"%[path,index],pair[0],pair[1])
 sim.event("I tested a new iced drink with Mia." if path=="lab" else "I coached a new teammate through the café rush.")
 pay.coaching=result
