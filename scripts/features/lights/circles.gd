extends RefCounted

# Friends outside the nine long-term partnerships. An unordered pair has one
# record, shared by both residents. Unmet pairs take no space in a save.
const R=preload("res://scripts/features/lights/residents.gd")
const Plans=preload("res://scripts/features/friend_book.gd")
const Ride=preload("res://scripts/features/short_ride_book.gd")
const Night=preload("res://scripts/features/coast_night.gd")
const KEY="circles"
const BASE=25
const FRIEND=30
const CLOSE=60
const BEST=85
const LIMIT=[1,2,0,0,2,0]

static func read(s):
 return s.get("extensions",{}).get("lights",{}).get(KEY,{})

static func _key(a,b):
 return str(mini(a,b)*100+maxi(a,b))

static func _pair(a,b):
 return R.Date._adult(a) and R.Date._adult(b) and int(a)!=int(b)

static func valid(d,s):
 if not d is Dictionary:return false
 if d.is_empty():return true
 var w=R.world(s)
 if not R.valid(w,s) or w.is_empty() or d.size()>162:return false
 for key in d:
  if not key is String or key.length()>4 or not key.is_valid_int():return false
  var a=int(key)/100
  var b=int(key)%100
  if not _pair(a,b) or key!=_key(a,b) or R.peer(s,a)==b:return false
  var link=d[key]
  if not link is Dictionary or link.size()!=4:return false
  if not R.Num.integer(link.get("bond"),0,100) or not R.Num.integer(link.get("peak"),maxi(BASE,link.bond),100):return false
  if not R.Num.integer(link.get("changed"),1,s.day) or not R.Num.integer(link.get("met"),0,link.changed):return false
 return true

static func strength(s,a,b):
 if not _pair(a,b):return 0
 var w=R.world(s)
 if R.peer(s,a)==b:return int(w.links[R.pos(w,a)/2].trust)
 return int(read(s).get(_key(a,b),{}).get("bond",BASE))

static func friends(s,id):
 var result=[]
 if not R.Date._adult(id):return result
 var scores={}
 for other in R.IDS:
  var value=strength(s,id,other)
  if value<FRIEND:continue
  scores[other]=value
  result.append(other)
 result.sort_custom(func(a,b):return scores[a]>scores[b] or (scores[a]==scores[b] and a<b))
 return result

# Return the actual gain or loss, including the limit at either end. Fixed
# partners use their own trust field so their profile and town news agree.
static func influence(sim,a,b,delta):
 var s=sim.s
 if not R.active(s) or not _pair(a,b) or delta==0:return 0
 var before=strength(s,a,b)
 var after=clampi(before+int(delta),0,100)
 var w=R.world(s)
 if R.peer(s,a)==b:
  w.links[R.pos(w,a)/2].trust=after
 else:
  var d=sim.extension_state("lights").get_or_add(KEY,{})
  var link=d.get_or_add(_key(a,b),{"met":0,"peak":BASE})
  link.bond=after
  link.changed=s.day
  # A milestone can only make the paper once, even if a disagreement
  # and apology bring the pair back across the same threshold.
  if after>=BEST and link.peak<BEST:
   R.bulletin(sim,sim.PEOPLE[a]+" and "+sim.PEOPLE[b]+" are inseparable.")
  elif after>=CLOSE and link.peak<CLOSE:
   R.bulletin(sim,sim.PEOPLE[a]+" and "+sim.PEOPLE[b]+" have become close friends.")
  link.peak=maxi(link.peak,after)
 sim.dirty=true
 return after-before

static func _morning(s):
 for link in read(s).values():
  var gap=int(s.day)-int(link.changed)
  if gap>=3 and link.bond<BASE:link.bond=mini(BASE,int(link.bond)+5)
  elif gap>7 and gap%3==0 and link.bond>BASE:link.bond-=1

# Low social needs, a shared hobby, and a friend's kindness all matter.
# The last invitation in a time block favors introductions over reunions.
static func _match(sim,d,index,free,meet_again):
 var s=sim.s
 var town=sim.Lights.Town
 var network=read(s)
 var best=[]
 var high=-999
 for i in free.size():
  var a=free[i]
  var p=town.person(d,a)
  var mate=R.peer(s,a)
  var nature=R.number(s,a)%5
  for j in range(i+1,free.size()):
   var b=free[j]
   if b==mate:continue
   var bond=int(network.get(_key(a,b),{}).get("bond",BASE))
   if bond<15:continue
   var q=town.person(d,b)
   var other=R.number(s,b)%5
   var shared=town.SKILL[p.goal]==town.SKILL[q.goal]
   var score=R.number(s,int(s.day)*8192+index*1024+a*32+b)%25
   score+=(200-int(p.social)-int(q.social))/5
   if shared:score+=15
   if nature==other:score+=6
   if (nature==1 and q.social<40) or (other==1 and p.social<40):score+=9
   if bond>=FRIEND:score+=mini(38,bond/2) if meet_again else -22
   elif bond<BASE:score-=18
   if score>high:
    high=score
    best=[a,b,5+3*int(shared)+int(nature==other)]
 return best

# Called between the town's work/family pass and its needs pass. Only free
# time can be traded for a meeting. Each person gets one extra outing a day.
static func round_at(sim,d,index):
 var s=sim.s
 if not R.active(s) or not LIMIT[index]:return
 if index==0:_morning(s)
 var used={}
 var free=[]
 var reserved=Plans.pending(s)
 # A time jump must check the street as it was at this particular hour.
 var night=Night.current(sim.Lights.Town.HOURS[index])
 if night>=0:used[Night.Lines.ROWS[night].who]=true
 if Ride.target(s)>=0:used[Ride.BEN]=true
 var links=read(s)
 for key in links:
  if links[key].met==s.day:
   used[int(key)/100]=true
   used[int(key)%100]=true
 var places=R.SPOTS.duplicate()
 for i in R.IDS.size():
  var id=R.IDS[i]
  var p=d.people[i]
  if p.partner:places.erase(int(p.at))
  if p.action!=6 or p.partner or used.has(id):continue
  if reserved.get("day")==s.day and reserved.who==id:continue
  if index==4 and d.invite.get("later",false) and d.invite.who==id:continue
  if Plans.conflict(sim,id,s.day):continue
  free.append(id)
 for n in LIMIT[index]:
  if free.size()<2 or places.is_empty():break
  var match_up=_match(sim,d,index,free,n==0)
  if match_up.is_empty():break
  var a=match_up[0]
  var b=match_up[1]
  var place=places.pop_at(R.number(s,int(s.day)*257+index*32+a)%places.size())
  for id in [a,b]:
   var p=sim.Lights.Town.person(d,id)
   p.action=2
   p.partner=b if id==a else a
   p.at=place
   free.erase(id)
  influence(sim,a,b,match_up[2])
  read(s)[_key(a,b)].met=s.day
