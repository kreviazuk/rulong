extends RefCounted

const KEY="friend_plans"
const PLACES=[11,10,13]
const TITLES=["Eat together","Arrange flowers","Visit an exhibit"]
const COST=[12,6,0]
const MINUTES=45
const Schedule=preload("res://scripts/features/friend_schedule.gd")
const Returns=preload("res://scripts/features/friend_return_lines.gd")
const OPEN=Schedule.OPEN
const LATEST=Schedule.LATEST
const Lines=preload("res://scripts/features/friend_lines.gd")
const Games=preload("res://scripts/features/friend_cases.gd")
const LifePath=preload("res://scripts/features/life_path.gd")
const Learning=preload("res://scripts/features/learning_book.gd")

static func read(s):return s.get("extensions",{}).get(KEY,{})

static func eligible(s,who):
 return LifePath.is_solo(s) and Learning.integer(who,1,20) and who!=16

static func _kind(kind):return Learning.integer(kind,0,PLACES.size()-1)

# Crossing midnight expires a missed plan without rewriting yesterday's save.
static func pending(s):
 var p=read(s).get("pending",{})
 if p.is_empty() or p.day<s.day or not eligible(s,p.who):return {}
 var plan={"who":int(p.who),"kind":int(p.kind),"day":int(p.day)}
 if p.has("previous"):
  plan.previous=int(p.previous)
  plan.index=int(p.index)
 return plan

static func record(s,who):
 if not eligible(s,who):return {}
 return read(s).get("records",{}).get(str(int(who)),{})

static func scenario(s,who,kind):
 if not eligible(s,who) or not _kind(kind):return -1
 var counts=record(s,who).get("counts",[0,0,0])
 return (int(counts[int(kind)])+int(who)-1)%3

static func _done_today(s):
 for r in read(s).get("records",{}).values():
  if r.day==s.day:return true
 return false

# There can be only one completed outing per day. Deriving the letter from
# that record makes the calendar, contacts and inbox share a single decision.
static func offer(s):
 if not LifePath.is_solo(s) or s.day<3 or not pending(s).is_empty() or _done_today(s):return {}
 var records=read(s).get("records",{})
 for id in records:
  var r=records[id]
  if r.day!=s.day-2 or r.has("previous") or r.get("answered",false):continue
  var who=int(id)
  var previous=int(r.kind)
  return {"who":who,"day":int(s.day),"kind":Returns.next_kind(who,previous),
          "previous":previous,"index":posmod(scenario(s,who,previous)-1,3),"seen":r.get("seen",false)}
 return {}

static func view_offer(sim):
 var o=offer(sim.s)
 if o.is_empty() or o.seen:return
 record(sim.s,o.who).seen=true
 sim.save()

static func window(s):
 var p=pending(s)
 return Schedule.window(p.who,p.kind,p.day) if p.has("previous") else {}

static func conflict(sim,who,day):
 for msg in sim.s.extensions.get("social",{}).get("inbox",[]):
  if msg.get("kind")=="invite" and msg.stage=="booked" and msg.due==day and msg.sender==sim.PEOPLE[who]:
   return true
 return false

static func available(sim,o,day):
 if not can_plan(sim.s,day,o.kind) or conflict(sim,o.who,day):return false
 return day>sim.s.day or sim.s.time<=Schedule.window(o.who,o.kind,day).last

static func respond(sim,choice):
 var s=sim.s
 var o=offer(s)
 if o.is_empty() or not Learning.integer(choice,0,2):return false
 if choice!=2:
  var day=int(s.day+choice)
  if not available(sim,o,day):return false
  read(s).pending={"who":o.who,"kind":o.kind,"day":day,"previous":o.previous,"index":o.index}
 var r=record(s,o.who)
 r.seen=true
 r.answered=true
 sim.save()
 return true

static func wait_until(sim):
 var s=sim.s
 var p=pending(s)
 var w=window(s)
 if w.is_empty() or p.day!=s.day or s.time>=w.start or s.cash<COST[p.kind]:return false
 sim.advance(w.start-s.time)
 sim.save()
 return true

# The date check also handles rescheduling. The player can earn the money
# between inviting a friend and starting the activity.
static func can_plan(s,day,kind):
 if not LifePath.is_solo(s) or not _kind(kind) or not Learning.integer(day,s.day,s.day+1):return false
 return day>s.day or (not _done_today(s) and s.time<=LATEST[int(kind)])

static func plan(sim,who,kind,day):
 var s=sim.s
 if not eligible(s,who) or not pending(s).is_empty() or not can_plan(s,day,kind):return false
 var book=sim.extension_state(KEY)
 book.get_or_add("records",{})
 book.pending={"who":int(who),"kind":int(kind),"day":int(day)}
 sim.save()
 return true

static func move(sim,day):
 var p=pending(sim.s)
 if p.is_empty() or not can_plan(sim.s,day,p.kind) or p.day==day:return false
 if p.has("previous") and not available(sim,p,day):return false
 read(sim.s).pending.day=int(day)
 sim.save()
 return true

static func cancel(sim):
 if pending(sim.s).is_empty():return false
 read(sim.s).pending={}
 sim.save()
 return true

static func blocked(s):
 var p=pending(s)
 if p.is_empty():return "No plans with friends yet."
 if p.day!=s.day:return "You're meeting tomorrow. Come back then."
 if _done_today(s):return "You've been out with a friend today."
 var w=window(s)
 if not w.is_empty():
  if s.time>w.last:return "Missed your meeting. Try tomorrow."
  if s.cash<COST[p.kind]:return "You need $%d more."%ceili(COST[p.kind]-s.cash)
  if s.time<w.start:return "It's %02d:%02d. A little early yet."%[int(s.time)/60,int(s.time)%60]
 if s.time<OPEN:return "Meet from 8 AM."
 if s.time>LATEST[p.kind]:return "Not enough time today. Try tomorrow."
 if s.cash<COST[p.kind]:return "You need $%d more."%ceili(COST[p.kind]-s.cash)
 return ""

static func note_retry(sim,who,kind):
 var p=pending(sim.s)
 if p.is_empty() or p.who!=who or p.kind!=kind or p.day!=sim.s.day:return
 var data=read(sim.s).pending
 if data.get("retry",false):return
 data.retry=true
 sim.save()

static func finish(sim,who,kind,room,clean):
 var s=sim.s
 if not clean is bool or not eligible(s,who) or not _kind(kind) or blocked(s)!="":return {}
 var p=pending(s)
 if p.who!=who or p.kind!=kind or room!=PLACES[p.kind]:return {}
 var index=scenario(s,p.who,p.kind)
 if not sim.pay(COST[p.kind]):return {}
 var book=read(s)
 clean=clean and not book.pending.get("retry",false)
 var prior=record(s,p.who)
 var counts=prior.get("counts",[0,0,0]).duplicate()
 counts[p.kind]+=1
 var visits=int(prior.get("visits",0))+1
 book.records[str(p.who)]={"day":s.day,"kind":p.kind,"visits":visits,"counts":counts,"clean":clean}
 if p.has("previous"):
  book.records[str(p.who)].merge({"previous":p.previous,"index":p.index})
 book.pending={}
 var before=sim.greet(p.who)
 var favorite=Lines.favorite(p.who)==p.kind
 sim.reward(p.who,4 if favorite else 3)
 sim.advance(MINUTES,-20 if p.kind==0 else 0)
 sim.Daily.benefit(sim,{"social":36,"fun":20,"hunger":46 if p.kind==0 else 0})
 var diary=["I had a meal with %s at %s.","I arranged flowers with %s at the %s.","I saw an exhibit with %s at the %s."]
 sim.event(diary[p.kind]%[sim.PEOPLE[p.who],sim.EN[PLACES[p.kind]]])
 if p.has("previous"):sim.event("%s invited me out this time."%sim.PEOPLE[p.who])
 var fresh=false
 if clean:
  var task=Games.activity(p.who,p.kind,index,p)
  var code="friend-art-%d"%task.palette if task.has("palette") else "friend-plan-%d-%d"%[p.kind,index]
  fresh=Learning.lock_in(sim,code,task.ask[0],task.ask[1])
 sim.save()
 return {"who":p.who,"kind":p.kind,"day":s.day,"index":index,"visits":visits,"cost":COST[p.kind],
         "bond":sim.greet(p.who)-before,"favorite":favorite,"clean":clean,"fresh":fresh}

static func _valid_link(s,who,row):
 if not row.has("previous") and not row.has("index"):return true
 if not _kind(row.get("previous")) or not Learning.integer(row.get("index"),0,2):return false
 var previous=int(row.previous)
 var prior=record(s,who)
 if prior.is_empty() or prior.counts[previous]<1:return false
 return Returns.next_kind(who,previous)==row.kind and row.index==posmod(scenario(s,who,previous)-1,3)

static func valid(s):
 if not s.get("extensions",{}).has(KEY):return true
 var book=read(s)
 if not book is Dictionary or not LifePath.is_solo(s) or not Learning.integer(s.get("day"),1,INF):return false
 if not book.get("pending") is Dictionary or not book.get("records") is Dictionary:return false
 var days={}
 for id in book.records:
  if not id is String or not id.is_valid_int() or id!=str(int(id)) or not eligible(s,int(id)):return false
  var r=book.records[id]
  if not r is Dictionary or not _kind(r.get("kind")) or not r.get("clean") is bool:return false
  if not Learning.integer(r.get("day"),1,s.day) or days.has(int(r.day)):return false
  if not Learning.integer(r.get("visits"),1,r.day) or not r.get("counts") is Array or r.counts.size()!=PLACES.size():return false
  var total=0
  for n in r.counts:
   if not Learning.integer(n,0,r.visits):return false
   total+=n
  if total!=r.visits or r.counts[int(r.kind)]<1:return false
  if not r.get("seen",false) is bool or not r.get("answered",false) is bool:return false
  if r.get("answered",false) and not r.get("seen",false):return false
  if r.get("seen",false) and (r.day>s.day-2 or r.has("previous")):return false
  if not _valid_link(s,int(id),r):return false
  days[int(r.day)]=r.visits
 # Each visit needs a distinct day no later than that friend's last outing.
 var ordered=days.keys()
 ordered.sort()
 var visits=0
 for day in ordered:
  visits+=days[day]
  if visits>day:return false
 var p=book.pending
 if p.is_empty():return true
 if not p.get("retry",false) is bool:return false
 var earliest=1 if ordered.is_empty() else ordered.back()+1
 if not eligible(s,p.get("who")) or not _kind(p.get("kind")) or not Learning.integer(p.get("day"),earliest,s.day+1):return false
 if not _valid_link(s,int(p.who),p):return false
 if p.has("previous"):
  var source=record(s,int(p.who))
  if not source.get("answered",false) or source.kind!=p.previous or p.day<source.day+2:return false
 return true
