extends RefCounted

# One schedule for the skill of ordering, separate from phrase rewards.
# Completing a due visit rotates the shop and spaces out the next visit.
const KEY="cafe"
const SHOPS=[4,10,0]
const WAITS=[1,3,7,14,30]

static func _target(r):
 return SHOPS[int(r.transfers)%SHOPS.size()] if r.get("due",0)>0 else -1

static func _read(s):
 return s.get("extensions",{}).get("learning",{}).get(KEY,{})

static func info(s)->Dictionary:
 var r=_read(s)
 var today=r.get("day",0)==s.day
 var solo=int(r.get("solo",0))
 var assisted=int(r.get("assisted",0))
 return {
  "orders":solo+assisted,"solo":solo,"assisted":assisted,
  "transfers":int(r.get("transfers",0)),"last_help":int(r.get("last_help",-1)),
  "due":int(r.get("due",0)),"target":_target(r),
  "today_solo":int(r.today_solo) if today else 0,
  "today_assisted":int(r.today_assisted) if today else 0
 }

static func due(s)->int:
 var r=_read(s)
 return _target(r) if r.get("due",0)<=s.day else -1

# Call once per confirmed checkout. Only aggregate numbers persist.
static func record(sim,npc:int,help:int)->void:
 if npc not in SHOPS or help<0 or help>3:return
 var day=sim.s.day
 var r=sim.extension_state("learning").get_or_add(KEY,{
  "solo":0,"assisted":0,"transfers":0,"due":0,"day":0
 })
 if r.day!=day:
  r.day=day
  r.today_solo=0
  r.today_assisted=0
 var key="solo" if help==0 else "assisted"
 r[key]+=1
 r["today_"+key]+=1
 r.last_help=help
 if r.due==0 and npc==0:
  r.due=day+1
 elif r.due<=day and npc==_target(r):
  if help==0:
   r.transfers+=1
   r.due=day+WAITS[mini(int(r.transfers),WAITS.size()-1)]
  else:
   r.due=day+1
 sim.dirty=true

static func valid(r,day)->bool:
 if not r is Dictionary:return false
 # JSON numbers reload as floats. Reject incomplete or inconsistent snapshots.
 for field in ["day","solo","assisted","today_solo","today_assisted","last_help","transfers","due"]:
  var n=r.get(field)
  if not (n is int or n is float) or not is_finite(n) or n<0 or n!=int(n):return false
 if r.day<1 or r.day>day or r.last_help>3:return false
 if r.today_solo>r.solo or r.today_assisted>r.assisted:return false
 if (r.today_solo if r.last_help==0 else r.today_assisted)<1:return false
 if r.transfers>r.solo or r.transfers>=r.day:return false
 if r.due==0:return r.transfers==0
 return r.due>=2 and r.due<=r.day+WAITS[mini(int(r.transfers),WAITS.size()-1)]
