extends RefCounted

const KEY="developer_coaching"
const Lines=preload("res://scripts/features/developer_lines.gd")
const Learning=preload("res://scripts/features/learning_book.gd")
const TOPICS={"brief":"Accept","change":"Rule change","edit":"Run tests","review":"Review","report":"Release notes"}
const ASSISTED=["change","edit","review"]
const PHRASES=["change","review","report"]

static func read(s):
 return s.get("extensions",{}).get(KEY,{})

static func can_assess(sim):
 return sim.careers.can_assess(sim,"developer")

static func independent(r):
 return r.issues.is_empty() and not r.help.has(true)

static func passed(r):
 return r.exam and independent(r)

static func recommend(r):
 if not r.issues.is_empty():return r.issues.front()
 if r.help.has(true):return ASSISTED[r.help.find(true)]
 return PHRASES[int(r.shifts-1)%PHRASES.size()]

static func practice(r):
 match recommend(r):
  "brief":return ["I'll reproduce the issue first.","Reproduce it first."]
  "edit":return ["I'll test the cutoff and the values on either side.","Test at and around the cutoff."]
 return Lines.question(int(r.ticket),recommend(r)).answers[0]

static func valid(s,levels):
 var ext=s.get("extensions",{})
 if not ext.has(KEY):return true
 var r=read(s)
 var job=ext.get("careers",{}).get("developer",{})
 if not r is Dictionary or job.is_empty():return false
 if not Learning.integer(r.get("day"),1,s.day):return false
 if not Learning.integer(r.get("shifts"),1,minf(job.shifts,r.day*2)):return false
 if not Learning.integer(r.get("ticket"),0,Lines.CHANGES.size()-1):return false
 if r.ticket!=(int(job.shifts)-1)%Lines.CHANGES.size():return false
 if not r.get("exam") is bool or not Learning.integer(r.get("passes"),0,levels.size()-1):return false
 if r.passes>r.shifts or r.passes>job.perfect or job.points+r.passes<levels[int(r.passes)]:return false
 if not r.get("help") is Array or r.help.size()!=3 or not r.help.all(func(h):return h is bool):return false
 if not r.get("issues") is Array or r.issues.size()>TOPICS.size():return false
 var seen={}
 for step in r.issues:
  if not step is String or not TOPICS.has(step) or seen.has(step):return false
  seen[step]=true
 if passed(r):return r.passes>0
 return r.passes<r.shifts

static func followup(r):
 var step=recommend(r)
 var q={"brief":["How should we start on a bug report?","First step after a bug report?"],
        "edit":["How can we check the new rule?","Check the new rule?"]}.get(step)
 if q==null:
  var prompt=Lines.question(int(r.ticket),step)
  q=[prompt.ask,prompt.cn]
 var tip=Lines.revised(int(r.ticket))
 return {"ask":q,"options":[practice(r),["Let's go over the new rule together.","Review the rule together."]],
  "feedback":[["Exactly. Let's do that on our next ticket.","Good! Use that next time."],[tip.en,tip.cn]]}

static func finish(sim,pay,ticket,issues,help,exam):
 var old=read(sim.s)
 var r={"day":sim.s.day,"shifts":int(old.get("shifts",0))+1,"passes":int(old.get("passes",0)),
        "ticket":ticket,"issues":issues.duplicate(),"help":help.duplicate(),"exam":exam}
 var result={"shift":r.shifts,"passed":passed(r),"bond":0,"fresh":0}
 if result.passed:
  r.passes+=1
  sim.event("I passed my software developer assessment.")
 if not issues.is_empty():result.review=followup(r)
 if result.passed or (not old.is_empty() and not independent(old) and independent(r)):
  var before=sim.greet(10)
  sim.reward(10,1)
  result.bond=sim.greet(10)-before
 for step in PHRASES:
  if step in issues or (step in ASSISTED and help[ASSISTED.find(step)]):continue
  var pair=Lines.question(ticket,step).answers[0]
  if Learning.lock_in(sim,"developer-ticket-%d-%s"%[ticket,step],pair[0],pair[1]):result.fresh+=1
 sim.s.extensions[KEY]=r
 pay.coaching=result
