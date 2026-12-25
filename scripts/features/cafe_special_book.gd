extends RefCounted

const KEY="cafe_special"
const PRICE=7
const Lab=preload("res://scripts/features/cafe_lab.gd")
const Paths=preload("res://scripts/features/cafe_path_book.gd")
const Coach=preload("res://scripts/features/cafe_coaching.gd")
const LifePath=preload("res://scripts/features/life_path.gd")
const Learning=preload("res://scripts/features/learning_book.gd")

static func read(s):return s.get("extensions",{}).get(KEY,{})
static func last(s):return read(s).get("last",{})

static func unlocked(s,i):
 if not Learning.integer(i,0,Lab.NAMES.size()-1) or not LifePath.is_solo(s):return false
 return Paths.read(s).get("lab",{}).get("shifts",0)>i

static func current(s):
 var r=read(s)
 return int(r.index) if r.get("day")==s.day else -1

static func sold(s):
 var r=read(s)
 return int(r.sold) if r.get("day")==s.day else 0

static func _count(s,field,i):
 var counts=read(s).get(field,[])
 return int(counts[int(i)]) if Learning.integer(i,0,counts.size()-1) else 0

static func sales(s,i):return _count(s,"sales",i)
static func perfect(s,i):return _count(s,"perfect",i)

# The menu expires by date. Its counters and most recent guest survive changes
# to the menu, and the old reception journal remains the source of shift IDs.
static func select(sim,i):
 var s=sim.s
 if sold(s)>0 or not Learning.integer(i,-1,Lab.NAMES.size()-1):return false
 if i==-1:
  if current(s)<0:return false
 elif not unlocked(s,i):return false
 if current(s)==i:return true
 var r=read(s)
 if r.is_empty():
  r={"sales":[0,0,0,0],"perfect":[0,0,0,0],"last":{}}
  s.extensions[KEY]=r
 r.day=s.day
 r.index=int(i)
 r.start=int(Coach.read(s).get("shifts",0))
 r.sold=0
 sim.save()
 return true

# Called after Coach.finish in the same payroll transaction. Neither personal
# purchases nor replaying a completed receipt can advance the guest counters.
static func finish(sim,pay,i,guest,issue):
 var s=sim.s
 if not unlocked(s,i) or current(s)!=i or sold(s)>=2:return false
 var c=Coach.read(s)
 if pay.get("job")!="barista" or c.get("day")!=s.day:return false
 if pay.get("coaching",{}).get("shift")!=c.shifts:return false
 if guest not in Coach.GUESTS[0] or not Coach.FEEDBACK.has(issue):return false
 if guest!=c.guests[0] or issue!=c.issues[0]:return false
 var r=read(s)
 if c.shifts!=r.start+r.sold+1:return false
 r.sold+=1
 r.sales[int(i)]+=1
 if issue=="":r.perfect[int(i)]+=1
 r.last={"index":int(i),"guest":guest,"day":s.day,"issue":issue,"shift":int(c.shifts)}
 return true

static func valid(s):
 if not s.get("extensions",{}).has(KEY):return true
 var r=read(s)
 if not r is Dictionary or not Paths.valid(s) or not Coach.valid(s) or not unlocked(s,0):return false
 if not Learning.integer(r.get("day"),1,s.day):return false
 if not Learning.integer(r.get("index"),-1,Lab.NAMES.size()-1):return false
 if r.index!=-1 and not unlocked(s,r.index):return false
 var coach=Coach.read(s)
 var shifts=coach.get("shifts",0)
 if not Learning.integer(r.get("start"),0,minf(shifts,r.day*2)):return false
 if not Learning.integer(r.get("sold"),0,mini(2,int(shifts-r.start))):return false
 if r.day==s.day and not Learning.integer(s.get("shift"),r.sold,2):return false
 for field in ["sales","perfect"]:
  if not r.get(field) is Array or r[field].size()!=Lab.NAMES.size():return false
 var total=0
 var clean=0
 for i in Lab.NAMES.size():
  if not Learning.integer(r.sales[i],0,shifts) or not Learning.integer(r.perfect[i],0,r.sales[i]):return false
  if r.sales[i]>0 and not unlocked(s,i):return false
  total+=r.sales[i]
  clean+=r.perfect[i]
 if total<r.sold or total-r.sold>r.start or not r.get("last") is Dictionary:return false
 if total==0:return r.last.is_empty()
 # Every special is the first ticket of a real reception shift. Its successes
 # and retries are subsets of that ticket's lifetime history.
 if clean>coach.hits[0] or total-clean>shifts-coach.hits[0]:return false
 var receipt=r.last
 if not unlocked(s,receipt.get("index")) or receipt.get("guest") not in Coach.GUESTS[0]:return false
 if not Coach.FEEDBACK.has(receipt.get("issue")):return false
 if not Learning.integer(receipt.get("day"),1,minf(r.day,coach.day)):return false
 if not Learning.integer(receipt.get("shift"),total,minf(shifts,receipt.day*2)):return false
 if receipt.shift==shifts:
  if receipt.day!=coach.day or receipt.guest!=coach.guests[0] or receipt.issue!=coach.issues[0]:return false
 var i=int(receipt.index)
 if receipt.issue=="" and r.perfect[i]==0:return false
 if receipt.issue!="" and r.sales[i]==r.perfect[i]:return false
 if r.sold==0:return receipt.day<r.day and receipt.shift<=r.start
 return receipt.day==r.day and i==r.index and r.sales[i]>=r.sold and receipt.shift==r.start+r.sold
