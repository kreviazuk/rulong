extends RefCounted

const KEY="hotel_coaching"
const Lines=preload("res://scripts/features/hotel_lines.gd")
const Learning=preload("res://scripts/features/learning_book.gd")
const TOPICS=["办理入住","预订变更","投诉换房"]
const GROUPS=[["arrival","early","checkin"],["twin","double","extend"],["noise","ac","leak"]]
const LABELS={"arrival":"当晚订房","early":"寄存行李","checkin":"入住证件","twin":"改为双床","double":"改为大床","extend":"延住一晚","noise":"噪声投诉","ac":"空调故障","leak":"浴室漏水"}
const FIXES={"":"一次通过","room":"更正房单","reply":"重选回应","both":"回应和房单均更正"}
const TIPS=[
 ["Check the bed type and view before issuing the key.","发房卡前，先核对床型和景观。"],
 ["Repeat the change and check what stays the same.","复述变更要求，核对原单上要保留的信息。"],
 ["Apologize first. Offer the same room type at the same rate.","先致歉，再安排房型和房价相同的空房。"]
]

static func read(s):
 return s.get("extensions",{}).get(KEY,{})

static func recommend(r):
 for i in 3:
  if r.issues[i]!="":return i
 var assisted=r.help.find(true)
 return assisted if assisted>=0 else int(r.shifts)%3

static func independent(r):
 return r.issues.count("")==3 and not r.help.has(true)

static func passed(r):
 return r.get("exam",false) and independent(r)

static func can_assess(sim):
 return sim.careers.can_assess(sim,"hotel")

static func valid(s,levels):
 var ext=s.get("extensions",{})
 if not ext.has(KEY):return true
 var r=read(s)
 var job=ext.get("careers",{}).get("hotel",{})
 if not r is Dictionary or job.is_empty():return false
 if not Learning.integer(r.get("day"),1,s.day):return false
 if not Learning.integer(r.get("shifts"),1,minf(job.shifts,r.day*2)):return false
 if not r.get("exam") is bool or not Learning.integer(r.get("passes"),0,levels.size()-1):return false
 if r.passes>r.shifts or r.passes>job.perfect or job.points+r.passes<levels[int(r.passes)]:return false
 for field in ["cases","issues","help"]:
  if not r.get(field) is Array or r[field].size()!=3:return false
 for i in 3:
  if not r.cases[i] is String or r.cases[i] not in GROUPS[i]:return false
  if not r.issues[i] is String or not FIXES.has(r.issues[i]) or not r.help[i] is bool:return false
 if passed(r):return r.passes>0
 return r.passes<r.shifts

static func followup(r):
 var i=recommend(r)
 var ask=["How would you answer? \""+Lines.CASES[r.cases[i]].ask+"\"",
          "客人问起「"+LABELS[r.cases[i]]+"」，你会怎么回应？"]
 var other=[["I'll read the room details back.","我会复述房间信息。"],
  ["I'll check the original booking first.","我会先核对原预订。"],
  ["I'll apologize and check the available rooms.","我会先致歉，再看空房。"]][i]
 return {"ask":ask,"options":[Lines.CASES[r.cases[i]].answers[0],other],
  "feedback":[["That's a good way to put it. Try it on your next shift.","这个说法不错，下次上班试试。"],TIPS[i]]}

# Called once after the board accepts the shift. Registration details and
# room numbers are local to this shift, never the player's own accommodation.
static func finish(sim,pay,cases,issues,help,exam):
 var old=read(sim.s)
 var r={"day":sim.s.day,"shifts":int(old.get("shifts",0))+1,"passes":int(old.get("passes",0)),
        "cases":cases.duplicate(),"issues":issues.duplicate(),"help":help.duplicate(),"exam":exam}
 var result={"shift":r.shifts,"passed":passed(r),"bond":0,"fresh":0}
 if result.passed:
  r.passes+=1
  sim.event("I passed my front desk assessment at Harbor Inn.")
 if issues.count("")<3:result.review=followup(r)
 if result.passed or (not old.is_empty() and not independent(old) and independent(r)):
  var before=sim.greet(4)
  sim.reward(4,1)
  result.bond=sim.greet(4)-before
 for i in 3:
  if issues[i] in ["reply","both"] or help[i]:continue
  var pair=Lines.CASES[cases[i]].answers[0]
  if Learning.lock_in(sim,"hotel-desk-"+cases[i],pair[0],pair[1]):result.fresh+=1
 sim.s.extensions[KEY]=r
 pay.coaching=result
