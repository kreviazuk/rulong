extends RefCounted

# Keep family history independent of the careers, classroom deck and shopping list.
const ROOMS=["bedroom","classroom","lounge"]
const LABELS=["Morning","Afternoon","Evening"]
const HOURS=[8,12,18]
const BRANCHES=["together","solo"]
const PHASES=["find","say","choose"]
const MINUTES=10
const DAYS=7
static var stories=JSON.parse_string(FileAccess.get_file_as_string("res://data/ruby_days.json"))
var by_room={}
func _init():
 for room in ROOMS:by_room[room]={}
 for id in stories:
  var row=stories[id]
  by_room[row.room][int(row.day)]=id

static func whole(n):
 return (n is int or n is float) and is_finite(n) and n>=0 and int(n)==n
static func valid(d,today=INF):
 if not d is Dictionary:return false
 if d.is_empty():return true
 if not (today is int or today is float) or not whole(d.get("anchor")) or d.anchor<1 or d.anchor>today:return false
 if not d.get("pending") is Dictionary or not d.get("record") is Dictionary:return false
 for room in d.pending:
  var p=d.pending[room]
  if room not in ROOMS or not p is Dictionary or not stories.has(p.get("id")):return false
  if stories[p.id].room!=room or p.get("phase") not in PHASES or not p.get("clean") is bool:return false
  if p.get("language") not in ["cn","en","audio"] or not whole(p.get("started")):return false
  if p.started<d.anchor or p.started>today:return false
 for key in ["total","solo"]:
  if not whole(d.get(key)):return false
 var total=0
 var dates={}
 for id in d.record:
  var r=d.record[id]
  if not stories.has(id) or not r is Dictionary or r.get("branch") not in BRANCHES:return false
  for key in ["visits","reviews","day"]:
   if not whole(r.get(key)):return false
  if r.visits<1 or r.day<d.anchor or r.day>today:return false
  if d.pending.get(stories[id].room,{}).get("started",INF)<=r.day:return false
  for key in ["mastered","retry","clean"]:
   if not r.get(key) is bool:return false
  var slot=stories[id].room+str(int(r.day))
  if dates.has(slot):return false
  dates[slot]=true
  total+=int(r.visits)
 return total==d.total and d.solo<=total

func read(sim):return sim.s.extensions.get("ruby",{})
func state(sim):
 var d=sim.extension_state("ruby")
 if d.is_empty():d.merge({"anchor":sim.s.day,"pending":{},"record":{},"total":0,"solo":0})
 return d
func records(sim):return read(sim).get("record",{})
func pending(sim,room):return read(sim).get("pending",{}).get(room,{})
func period(sim):
 if sim.s.time>=HOURS[2]*60:return 2
 if sim.s.time>=HOURS[1]*60:return 1
 return 0
func day_no(sim):return 1+posmod(sim.s.day-int(read(sim).get("anchor",sim.s.day)),DAYS)
func place(sim,room):
 if room=="classroom":return "school"
 return "home" if sim.housed() else "inn"
func complete_on(sim,index,day):
 var all=records(sim)
 for id in all:
  if stories[id].room==ROOMS[index] and all[id].day==day:return id
 return ""
func current(sim,index):
 var p=pending(sim,ROOMS[index])
 if not p.is_empty():return p.id
 var done=complete_on(sim,index,sim.s.day)
 if done!="":return done
 return by_room[ROOMS[index]][day_no(sim)]
func finished(sim,index):return complete_on(sim,index,sim.s.day)!=""
func available(sim,index):
 return not finished(sim,index) and (index<=period(sim) or not pending(sim,ROOMS[index]).is_empty())
func preferred(sim):
 for index in 3:
  if not pending(sim,ROOMS[index]).is_empty():return index
 for index in range(period(sim),-1,-1):
  if available(sim,index):return index
 return mini(2,period(sim)+1)
func memories(sim):
 var result=[]
 for i in 3:
  var id=complete_on(sim,i,sim.s.day-1)
  if id!="":result.append(id)
 return result
func yesterday(sim,id):
 var rec=records(sim).get(id,{})
 if rec.get("day")!=sim.s.day-1:return []
 return stories[id][rec.branch].later
func growth(sim):
 var d=read(sim)
 var total=int(d.get("total",0))
 var solo=int(d.get("solo",0))
 var mastered=0
 var retry=0
 for rec in records(sim).values():
  mastered+=int(rec.mastered)
  retry+=int(rec.retry)
 return {"total":total,"solo":solo,"joy":mini(100,50+3*total-solo),"bond":sim.greet(16),
  "independence":mini(100,2*(total+solo)),"english":mastered,"retry":retry,"collected":records(sim).size()}
func wait_for(sim,index):
 if index not in [1,2] or period(sim)>=index or finished(sim,index):return false
 sim.advance(HOURS[index]*60-sim.s.time)
 return true
func start(sim,id,where):
 if not stories.has(id):return false
 var room=stories[id].room
 var idx=ROOMS.find(room)
 if not available(sim,idx) or id!=current(sim,idx) or where!=place(sim,room):return false
 var d=state(sim)
 if not d.pending.has(room):
  d.pending[room]={"id":id,"started":sim.s.day,"phase":"find","language":"cn" if sim.s.cn else "en","clean":true}
 return true
func advance_step(sim,id,where,phase):
 if not stories.has(id) or phase not in ["find","say"]:return false
 var room=stories[id].room
 var p=pending(sim,room)
 if p.get("id")!=id or p.phase!=phase or where!=place(sim,room):return false
 p.phase=PHASES[PHASES.find(phase)+1]
 return true
func finish(sim,id,where,branch):
 if branch not in BRANCHES or not stories.has(id):return {}
 var row=stories[id]
 var d=read(sim)
 var p=pending(sim,row.room)
 if p.get("id")!=id or p.phase!="choose" or place(sim,row.room)!=where:return {}
 if finished(sim,ROOMS.find(row.room)):return {}
 var old=d.record.get(id,{})
 var initial=growth(sim)
 var xp=12 if p.clean else 10
 var bond=3 if branch=="together" else 2
 d.record[id]={"day":sim.s.day,"branch":branch,"clean":p.clean,"mastered":old.get("mastered",false) or p.clean,
  "visits":int(old.get("visits",0))+1,"reviews":int(old.get("reviews",0)),"retry":not p.clean}
 d.pending.erase(row.room)
 d.total+=1
 if branch=="solo":d.solo+=1
 var before=sim.greet(16)
 sim.reward(16,bond)
 sim.s.xp+=xp
 sim.advance(MINUTES)
 sim.event("Ruby said, \""+row[branch].reaction[0]+"\"")
 var changed=growth(sim)
 return {"id":id,"branch":branch,"first":old.is_empty(),"clean":p.clean,"xp":xp,"bond":sim.greet(16)-before,
  "joy":changed.joy-initial.joy,"independence":changed.independence-initial.independence}
func review(sim,id,clean):
 if not records(sim).has(id):return false
 var rec=records(sim)[id]
 rec.reviews+=1
 rec.retry=not clean
 if clean:rec.mastered=true
 return true
