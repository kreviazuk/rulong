extends RefCounted

# Store the last three outcomes, never the player's cart or a live till.
const KEY="cashier_coaching"
const LABELS={"missing":"Missed item","extra":"Extra item","coupon":"Missed coupon","short":"Too little","over":"Too much"}
const TIPS={
 "missing":["Check each item in the basket against the receipt to see what's missing.","Compare the receipt with the basket for missing items."],
 "extra":["Check each item on the receipt against the basket to spot the extra one.","Check for extra items on the receipt."],
 "coupon":["Apply the coupon first. Then subtract the discounted total from the cash received.","Discount first, then subtract the total from payment."],
 "short":["Add the change to the total to see how much you're short.","Add change to the total. What's missing?"],
 "over":["Check the change due and put the extra bills back in the drawer.","Check the amount and return extra bills."]
}
const QUESTIONS={
 "missing":"One item was missing from the receipt. How can we spot that?",
 "extra":"We rang up an extra item. How can we spot that?",
 "coupon":"We missed a coupon. When should we apply it?",
 "short":"One customer was short on change. How can we check?",
 "over":"We almost gave too much change. How can we check?"
}

static func read(s):
 return s.get("extensions",{}).get(KEY,{})

static func first_issue(r):
 for list in r.get("issues",[]):
  if not list.is_empty():return list[0]
 return ""

static func passed(r):
 return r.get("exam",-1)==3 and not r.help.has(true) and first_issue(r)==""

static func can_assess(sim):
 return sim.careers.can_assess(sim,"cashier")

static func _integer(v,lo,hi):
 return (v is int or v is float) and is_finite(v) and v>=lo and v<=hi and v==int(v)

static func valid(s,levels):
 var ext=s.get("extensions",{})
 if not ext.has(KEY):return true
 var r=read(s)
 var job=ext.get("careers",{}).get("cashier",{})
 if not r is Dictionary or job.is_empty():return false
 if not _integer(r.get("day"),1,s.day):return false
 if not _integer(r.get("shifts"),1,minf(job.shifts,r.day*2)):return false
 if not _integer(r.get("exam"),-1,3) or not _integer(r.get("passes"),0,levels.size()-1):return false
 if r.passes>r.shifts or r.passes>job.perfect:return false
 # Each pass must have earned a distinct promotion.
 if job.points+r.passes<levels[int(r.passes)]:return false
 for field in ["issues","help"]:
  if not r.get(field) is Array or r[field].size()!=3:return false
 for i in 3:
  if not r.help[i] is bool or not r.issues[i] is Array:return false
  var seen={}
  for code in r.issues[i]:
   if not code is String or not LABELS.has(code) or seen.has(code):return false
   seen[code]=true
 if passed(r) and r.passes==0:return false
 if not passed(r) and r.passes==r.shifts:return false
 return true

static func followup(code):
 var scan=code in ["missing","extra"]
 var coupon=code=="coupon"
 var replies=[["I'll count the change back to the customer.","Count change aloud."],["I'll add the change to the total to check.","Add change to the total."]]
 if scan:replies=[["I'll compare the receipt with the basket.","Compare receipt and basket."],["I'll read the items back before taking payment.","Read back the items."]]
 if coupon:replies=[["I'll apply it before counting the change.","Apply the coupon before counting."],["I'll check the discount before taking payment.","Check discounts before payment."]]
 return {"ask":[QUESTIONS[code],"Last issue · "+LABELS[code]+". How will you check next time?"],
  "options":replies,"feedback":[TIPS[code],
  ["That works. I'll be nearby if you need me.","Good idea! Ask if you need help."]]}

# The career board has admitted and paid the shift, but has not computed
# the new rank or written the save yet. Merit is separate from wage points.
static func finish(sim,pay,issues,help,exam):
 var old=read(sim.s)
 var r={"day":sim.s.day,"shifts":int(old.get("shifts",0))+1,"issues":issues.duplicate(true),
        "help":help.duplicate(),"exam":exam,"passes":int(old.get("passes",0))}
 var result={"shift":r.shifts,"passed":passed(r),"bond":0,"fresh":0}
 var first=first_issue(r)
 if first!="":result.review=followup(first)
 if result.passed:
  r.passes+=1
  sim.event("I passed my checkout assessment at Fresh Market.")
 if result.passed or (first_issue(old)!="" and first=="" and not help.has(true)):
  var before=sim.greet(3)
  sim.reward(3,1)
  result.bond=sim.greet(3)-before
 sim.s.extensions[KEY]=r
 pay.coaching=result
