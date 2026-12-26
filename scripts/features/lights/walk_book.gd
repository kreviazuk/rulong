extends RefCounted

const N=preload("res://scripts/features/neighborhood_book.gd")
const Kids=preload("res://scripts/features/lights/kids.gd")
const Visits=preload("res://scripts/features/lights/visit_book.gd")
const Residents=preload("res://scripts/features/lights/residents.gd")
const Num=N.Learning
const IDS=N.Date.ADULTS
const STOPS=[15,16,17,18,14,0,4,10,9,1,2,3,5,6,7,8,11,12,13,19,20,21,22,23,24]
const CAP=6
const LEG=1200 # 12 metres, stored in centimetres
const MAX_PHOTO=65536
const KEY="walk"

static func read(s):
 return s.get("extensions",{}).get("lights",{}).get(KEY,{})

static func route(s):
 var r=read(s).get("route",{})
 return r if r.get("day",0)==s.day else {}

static func _kid_name(k):
 return k is String and (k=="" or k in Kids.NAMES or k in N.CHILDREN)

static func _party(r,s):
 return r is Dictionary and Num.integer(r.get("day"),1,s.day) and N.Date._adult(r.get("who")) and _kid_name(r.get("kid"))

static func photo_ok(value):
 if not value is String or value.length()<128 or value.length()>MAX_PHOTO:return false
 if value.length()%4 or not value.begins_with("/9j/"):return false
 var raw=Marshalls.base64_to_raw(value)
 return raw.size()>90 and raw[-2]==255 and raw[-1]==217

static func valid(d,s):
 if not d is Dictionary:return false
 if d.is_empty():return true
 if d.size()!=5 or not d.get("route") is Dictionary or not d.get("cards") is Dictionary:return false
 if not Num.integer(d.get("today"),0,s.day) or not Num.integer(d.get("passed"),0,s.day):return false
 if not d.route.is_empty():
  if not _party(d.route,s) or not Num.integer(d.route.get("site"),0,24):return false
  if d.route.size()!=(5 if d.route.has("relay") else 4):return false
  if d.route.has("relay"):
   var r=d.route.relay
   if not r is Array or r.size()!=4 or not Num.integer(r[0],0,1 if d.route.kid=="" else 2):return false
   for i in range(1,4):
    if not Num.integer(r[i],0,LEG):return false
   if d.route.kid=="" and r[3]!=0:return false
 if d.cards.size()>25 or not d.get("photos") is Array or d.photos.size()>CAP:return false
 var recent=0
 for key in d.cards:
  if not key is String or not key.is_valid_int() or str(int(key))!=key or int(key)<0 or int(key)>24:return false
  var a=d.cards[key]
  if not _party(a,s) or a.size()!=(7 if a.has("other") else 6):return false
  if a.has("other"):
   var b=a.other
   if not _party(b,s) or b.size()!=4 or b.day>a.day or not Num.integer(b.get("time"),0,1439) or a.get("seen")!=3:return false
  if not Num.integer(a.get("pick"),0,1) or not Num.integer(a.get("seen"),1,3) or not (int(a.seen)&(1<<int(a.pick))):return false
  if not Num.integer(a.get("time"),0,1439):return false
  recent=maxi(recent,int(a.day))
 if d.today!=recent:return false
 var used=[]
 for photo in d.photos:
  if not photo is Dictionary or photo.size()!=2 or not Num.integer(photo.get("site"),0,24):return false
  if not d.cards.has(str(int(photo.site))) or int(photo.site) in used:return false
  if not photo_ok(photo.get("jpg")):return false
  used.append(int(photo.site))
 return true

static func children(s,who):
 var result=[]
 var f=N.family(s)
 if f.get("who",-1)!=who or not f.get("born",0):return result
 for k in Kids.profiles(s):
  if Kids.at_home(s,k) and Kids.Years.age(s,k.born)>=3:result.append(k.name)
 return result

static func age(s,kid):
 if kid!="":
  for k in Kids.profiles(s):
   if kid==k.name:return mini(22,Kids.Years.age(s,k.born))
 return -1

static func blocked(s,who,kid):
 if not N.Date._adult(who):return "Pick a friend first"
 if who==N.visitor(s) or who==N.villa_visitor(s):return "Say goodbye to your guest first"
 if Residents.date_guest(s)==who:return "Go to your date at White Beach first"
 var a=s.extensions.get("lights",{}).get("family",{})
 if a.get("apart",false) and a.get("pair")==who and N.partner(s)==who:return "Make up in Status first"
 if kid!="" and kid not in children(s,who):return "Children can come along from age three"
 if s.time+25>1439:return "Too late. Go tomorrow."
 return ""

static func invitation(s):
 var day=int(s.day)-1
 var who=IDS[day*7%19]
 for n in IDS.size():
  var candidate=IDS[(day*7+n)%IDS.size()]
  if blocked(s,candidate,"")=="":
   who=candidate
   break
 var first=(day*7)%25
 # Prefer unopened locations and rotate the invitation every day.
 var cards=read(s).get("cards",{})
 for i in 25:
  var site=STOPS[(first+i)%25]
  if not cards.has(str(site)):return [who,site]
 return [who,STOPS[first]]

static func state(sim):
 var d=sim.extension_state("lights").get_or_add(KEY,{})
 if d.is_empty():d.merge({"route":{},"today":0,"passed":0,"cards":{},"photos":[]})
 return d

static func begin(sim,who,site,kid,lead=0):
 if not sim.is_solo() or not Num.integer(site,0,24) or blocked(sim.s,who,kid)!="":return false
 if not route(sim.s).is_empty():return false
 if not Num.integer(lead,0,1 if kid=="" else 2) or (lead and N.family(sim.s).get("who",-1)!=who):return false
 var r={"day":sim.s.day,"who":who,"kid":kid,"site":site}
 if lead:r.relay=[lead,0,0,0]
 state(sim).route=r
 sim.dirty=true
 sim.save()
 return true

static func family_walk(s):
 var trip=route(s)
 return not trip.is_empty() and N.family(s).get("who",-1)==trip.who

static func leader(s):
 if not family_walk(s):return 0
 return int(route(s).get("relay",[0])[0])

static func take_lead(sim,index):
 var s=sim.s
 var trip=route(s)
 if not family_walk(s) or not Num.integer(index,0,1 if trip.kid=="" else 2):return false
 if blocked(s,trip.who,trip.kid)!="":return false
 var relay=trip.get_or_add("relay",[0,0,0,0])
 if relay[0]==index:return false
 relay[0]=index
 sim.dirty=true
 sim.save()
 return true

static func pace(sim,distance):
 if distance<=0. or distance>1.2 or not family_walk(sim.s):return false
 var relay=route(sim.s).get_or_add("relay",[0,0,0,0])
 var i=int(relay[0])+1
 if relay[i]>=LEG:return false
 relay[i]=mini(LEG,int(relay[i])+roundi(distance*100))
 sim.dirty=true
 if relay[i]<LEG:return false
 sim.save()
 return true

static func family_reward(sim,trip):
 var turns=trip.get("relay",[])
 if turns.is_empty() or N.family(sim.s).get("who",-1)!=trip.who:return ""
 var gains=[]
 if turns[1]==LEG:
  N.Daily.benefit(sim,{"fun":8},"sport")
  gains.append("Fitness")
 if turns[2]==LEG:
  sim.Lights.Bonds.remember(sim,int(trip.who),"family","You let me lead our walk by the bay.",3)
  gains.append("Trust")
 if trip.kid!="" and turns[3]==LEG:
  Kids.add_bond(sim.s,trip.kid,3)
  gains.append(trip.kid+" led the way")
 if gains.is_empty():return ""
 var summary="Family walk  ·  "+" / ".join(gains)
 sim.event(summary)
 return summary

static func cancel(sim):
 if route(sim.s).is_empty():return
 read(sim.s).route={}
 sim.dirty=true
 sim.save()

static func finish(sim,site,pick,jpg,title):
 var s=sim.s
 var r=route(s)
 if not sim.is_solo() or r.is_empty() or r.site!=site or not Num.integer(pick,0,1):return ""
 if blocked(s,r.who,r.kid)!="":return ""
 var d=read(s)
 var key=str(int(site))
 var seen=int(d.cards.get(key,{}).get("seen",0))
 var first=d.today!=s.day
 var fresh=not (seen&(1<<pick))
 var who=int(r.who)
 var name=sim.PEOPLE[who]+(" and "+r.kid if r.kid!="" else "")
 var old=d.cards.get(key,{})
 d.cards[key]={"who":who,"day":s.day,"kid":r.kid,"time":int(s.time),"pick":pick,"seen":seen|(1<<pick)}
 if not old.is_empty():
  if old.pick!=pick:
   d.cards[key].other={"day":old.day,"time":old.time,"who":old.who,"kid":old.kid}
  elif old.has("other"):d.cards[key].other=old.other
 d.route={}
 d.today=s.day
 # Each place keeps its latest story. Bound the photo strip separately.
 for i in d.photos.size():
  if d.photos[i].site==site:
   d.photos.remove_at(i)
   break
 if photo_ok(jpg):
  d.photos.push_front({"site":site,"jpg":jpg})
  if d.photos.size()>CAP:d.photos.pop_back()
 sim.Lights.Town.walked(sim,who)
 sim.advance(25)
 var detail="New ending" if fresh else "Another visit"
 if first:
  var skill=(int(site)+pick)%5
  var kind=N.Daily.SKILLS[skill]
  var before=N.Daily.points(s,kind)
  var bond=sim.greet(who)
  sim.reward(who,2)
  N.Daily.benefit(sim,{"social":18,"fun":18},kind)
  detail+="  ·  Bond +%d, %s +%d"%[sim.greet(who)-bond,N.Daily.TITLES[skill],N.Daily.points(s,kind)-before]
  var note="Walk with "+name+"  ·  "+title
  sim.event(note)
  Visits.remember(sim,who,title)
  if Residents.active(s):Residents.bulletin(sim,note)
  var bonus=family_reward(sim,r)
  if bonus!="":detail=bonus
 sim.save()
 return detail
