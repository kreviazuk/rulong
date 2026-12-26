extends RefCounted

# Only stable job keys are persisted. Rank and pay are derived from experience.
const LEVELS=[0,3,8,16]
const RAISES=[0,12,28,55]
const Work=preload("res://scripts/features/lights/vitality_work.gd")
const Cashier=preload("res://scripts/features/cashier_coaching.gd")
const Hotel=preload("res://scripts/features/hotel_coaching.gd")
const Taxi=preload("res://scripts/features/taxi_coaching.gd")
const Developer=preload("res://scripts/features/developer_coaching.gd")
const ASSESSMENTS={"cashier":Cashier,"hotel":Hotel,"taxi":Taxi,"developer":Developer}
var jobs=JSON.parse_string(FileAccess.get_file_as_string("res://data/careers.json"))
var s
func _init(state):
 s=state
func valid(state):
 var ext=state.get("extensions",{})
 if not ext is Dictionary or not ext.get("careers",{}) is Dictionary:return false
 var history=ext.get("careers",{})
 for key in jobs:
  if not history.has(key):continue
  var info=history[key]
  if not info is Dictionary:return false
  for field in ["points","shifts","perfect"]:
   var n=info.get(field)
   if not (n is int or n is float) or not is_finite(n) or n<0 or n!=int(n):return false
  if info.perfect>info.shifts or info.points!=info.shifts+info.perfect:return false
 return true

func data():
 if not s.extensions.get("careers") is Dictionary:s.extensions.careers={}
 return s.extensions.careers
func hired(key):
 return jobs.has(key) and Work.hired(s,key)
func record(key):
 var prior=int(s.orders/3) if key=="barista" else 0
 var saved=data().get(key)
 if saved is Dictionary:return saved
 # Old saves have three orders per completed café shift, with no accuracy history.
 return {"points":prior,"shifts":prior,"perfect":0}
func score(key):
 var earned=int(record(key).points)
 if ASSESSMENTS.has(key):earned+=int(ASSESSMENTS[key].read(s).get("passes",0))
 return earned
func can_assess(sim,key):
 if not sim.is_solo() or not ASSESSMENTS.has(key) or not hired(key):return false
 var next=level(key)+1
 return next<LEVELS.size() and LEVELS[next]-score(key)<=3
func level(key):
 var points=score(key)
 for i in range(LEVELS.size()-1,0,-1):
  if points>=LEVELS[i]:return i
 return 0
func base(key):return int(jobs[key].base)+RAISES[level(key)]+Work.extra(s,key)
func current():
 var key=data().get("current","barista")
 return key if jobs.has(key) and hired(key) else "barista"
func promoted(key):
 return jobs[key].ranks[level(key)]
func hire(sim,key,save_now=true):
 if not jobs.has(key) or hired(key):return false
 data()[key]=record(key)
 data().current=key
 if key=="barista":s.employed=true
 Work.joined(sim,key)
 sim.reward(sim.KEY.find(jobs[key].place)+1,4)
 sim.event(jobs[key].hire)
 sim.advance(35,3)
 if save_now:sim.save()
 return true
func blocked():
 if s.shift>=2:return "Two shifts done. Come back tomorrow."
 if s.time>1200:return "Shifts start by 20:00. Come back tomorrow."
 if s.energy<18:return "You need 18 energy. Eat or rest first."
 return ""
func finish(sim,key,correct,total,before_save:Callable=Callable()):
 if not hired(key) or not blocked().is_empty() or total<1 or correct<0 or correct>total:return {}
 var r=record(key)
 var was=level(key)
 var bonus=roundi(9.0*correct/total)
 var amount=base(key)+bonus
 var perfect=correct==total
 r.points=int(r.points)+(2 if perfect else 1)
 r.shifts=int(r.shifts)+1
 if perfect:r.perfect=int(r.perfect)+1
 data()[key]=r
 data().current=key
 if key=="barista":s.orders+=total
 s.shift+=1
 s.pay+=amount
 s.cash+=amount
 s.xp+=roundi(15.0*correct/total)
 sim.advance(180,18)
 sim.Daily.benefit(sim,{"social":8,"fun":-6},"coding" if key=="developer" else "")
 sim.reward(sim.KEY.find(jobs[key].place)+1,roundi(3.0*correct/total))
 sim.event(jobs[key].diary)
 var receipt={"job":key,"correct":correct,"total":total,"wage":amount,"bonus":bonus}
 if before_save.is_valid():before_save.call(sim,receipt)
 receipt.level=level(key)
 receipt.promoted=receipt.level>was
 Work.shift(sim,key,receipt)
 if receipt.promoted:sim.event("I got a promotion at "+sim.EN[sim.KEY.find(jobs[key].place)]+".")
 sim.save()
 return receipt
