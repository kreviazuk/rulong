extends RefCounted

# Only the latest three tickets and lifetime totals survive the shift.
const Lines=preload("res://scripts/features/cafe_coaching_lines.gd")
const Specials=preload("res://scripts/features/cafe_special_lines.gd")
const Learning=preload("res://scripts/features/learning_book.gd")
const KEY="cafe_coaching"
const SKILLS=["Orders","Changes","Fixes"]
const GUESTS=[["Sam","Lena","Dev"],["Kim","Robin","Ava"],["Iris","Jules","Max"]]
const FEEDBACK={
 "":"Perfect on your first try.",
 "reply":"You corrected your reply to meet the request.",
 "tray":"You understood, then fixed the tray before serving.",
 "both":"You changed both your reply and the order."
}

static func read(s):
 return s.get("extensions",{}).get(KEY,{})

static func valid(s):
 if not s.get("extensions",{}).has(KEY):return true
 var r=read(s)
 if not r is Dictionary:return false
 var job=s.extensions.get("careers",{}).get("barista",{})
 if not Learning.integer(r.get("day"),1,s.day):return false
 if not Learning.integer(r.get("shifts"),1,mini(int(job.get("shifts",0)),int(r.day)*2)):return false
 if not Learning.integer(r.get("together"),0,r.shifts-1):return false
 for key in ["guests","issues","hits"]:
  if not r.get(key) is Array or r[key].size()!=SKILLS.size():return false
 for i in SKILLS.size():
  if r.guests[i] not in GUESTS[i] or not r.issues[i] is String or not FEEDBACK.has(r.issues[i]):return false
  var hit=1 if r.issues[i]=="" else 0
  if not Learning.integer(r.hits[i],hit,r.shifts-1+hit):return false
 return r.together<=r.hits[0]+r.hits[1]+r.hits[2]

# Prefer a repair from the most recent shift. Rotate ties when several
# skills have the same number of first-time successes.
static func recommend(r):
 var best=(int(r.shifts)-1)%SKILLS.size()
 for n in range(1,SKILLS.size()):
  var i=(int(r.shifts)-1+n)%SKILLS.size()
  if (r.issues[i]=="")!=(r.issues[best]==""):
   if r.issues[i]!="":best=i
  elif r.hits[i]<r.hits[best]:best=i
 return best

static func lesson(r,i):
 return Lines.LESSONS[r.guests[i]]

static func recall(r,i,special=-1):
 if i==0 and special>=0:return r.guests[i]+" "+Specials.note(r.guests[i],special)
 return r.guests[i]+" "+lesson(r,i).note

# Called inside the existing payroll transaction, before it saves or emits
# events. A warm-up on its own never changes the player's life.
static func finish(sim,pay,tickets,trained):
 var prior=read(sim.s)
 var r={"day":sim.s.day,"shifts":int(prior.get("shifts",0))+1,
        "hits":prior.get("hits",[0,0,0]).duplicate(),"together":int(prior.get("together",0)),
        "guests":[],"issues":[]}
 for i in SKILLS.size():
  r.guests.append(tickets[i].guest)
  r.issues.append(tickets[i].issue)
  if tickets[i].issue=="":r.hits[i]+=1
 var result={"shift":r.shifts,"trained":trained,"applied":false,"fresh":false,"bond":0}
 if pay.correct<pay.total:result.review=followup(r,tickets[0].get("special",-1))
 if trained>=0 and r.issues[trained]=="":
  result.applied=true
  r.together+=1
  var before=sim.greet(1)
  sim.reward(1,1)
  result.bond=sim.greet(1)-before
  var pair=lesson(prior,trained).answers[0]
  result.fresh=Learning.lock_in(sim,"cafe-coach-"+prior.guests[trained],pair[0],pair[1])
  sim.event(["I got the order right after practicing with Mia.",
             "I handled a last-minute change with Mia's help.",
             "I made things right for a guest after practicing with Mia."][trained])
 sim.s.extensions[KEY]=r
 pay.coaching=result

# Snapshot the actual issue for the existing two-way message thread.
static func followup(r,special=-1):
 var i=recommend(r)
 var guest=r.guests[i]
 var ask=["Remember %s's order? How can we catch extra requests?",
          "When %s changed the order, what helped you keep track?",
          "What would you do if another guest had a problem like %s?"][i]%guest
 var cn=recall(r,i,special)+["How will you remember special requests?","How will you track changes?","What will you do next time?"][i]
 return {"ask":[ask,cn],
  "options":[["I'll repeat the request back.","I'll repeat the request back."],["I'll check the tray before serving.","I'll check the tray before serving."]],
  "feedback":[["Great. Let's practice that together next shift.","Good. Let's practice next shift."],["Good call. Check both the drink and the pastry.","Great idea. Check the drink and snack."]]}
