extends RefCounted

const KEY="first_date"
const Lines=preload("res://scripts/features/first_date_lines.gd")
const Stories=preload("res://scripts/features/friend_story_book.gd")
const LifePath=preload("res://scripts/features/life_path.gd")
const Learning=preload("res://scripts/features/learning_book.gd")
const MIN_BOND=15
const START=960
const LAST=1110
const MINUTES=30
# Alex and each listed resident are adults. Ruby is excluded, and adding a
# new NPC to the town or the friends list never makes them a date candidate.
const ADULTS=[1,2,3,4,5,6,7,8,9,10,11,12,13,14,15,17,18,19,20]

static func _profile(s):
 var path=s.get("extensions",{}).get(LifePath.KEY,{})
 return path.get("start")=="solo" and path.get("parent")==false and path.get("companion")=="none" and path.get("partner") in ["single","dating"]

static func _adult(who):
 return Learning.integer(who,1,20) and int(who) in ADULTS

static func _read(s):return s.get("extensions",{}).get(KEY,{})

static func active(s):return _read(s).get("active",{})

static func memory(s,who):
 if not _adult(who) or not _profile(s):return {}
 return _read(s).get("memories",{}).get(str(int(who)),{})

static func _unrelated(s,who):
 var d=s.extensions.get("daily",{})
 if not d is Dictionary or not d.get("parents",[]) is Array:return false
 for parent in d.get("parents",[]):
  if not _adult(parent) or int(parent)==int(who):return false
 return true

static func phase(s,who):
 if not _adult(who) or not _profile(s) or Stories.phase(s,who)!="kept" or not _unrelated(s,who):return "locked"
 var a=active(s)
 if (LifePath.read(s).partner=="dating")!=(a.get("step")=="dating"):return "locked"
 if not a.is_empty():return a.step if a.who==who else "busy"
 if _read(s).get("friends",{}).get(str(int(who)))==s.day:return "friends"
 return "ready"

static func express(sim,who,romantic):
 if not romantic is bool or phase(sim.s,who)!="ready":return false
 var id=int(who)
 var data=sim.extension_state(KEY)
 if data.is_empty():data.merge({"active":{},"friends":{},"memories":{}})
 var feelings=sim.Lights.Bonds
 var active_bonds=feelings.read(sim.s).get("on",false)
 if romantic and sim.greet(id)>=MIN_BOND and (not active_bonds or feelings.ready(sim,id)):
  data.active={"who":id,"step":"accepted","asked":sim.s.day,"day":0,"choice":-1}
  # Commit both relationships in one save from either proposal screen.
  if sim.s.extensions.get("lights",{}).has("residents"):sim.Lights.Residents.new_date(sim,id)
  feelings.dated(sim,id,"ask")
 else:
  data.friends[str(id)]=sim.s.day
  feelings.dated(sim,id,"friends")
 sim.save()
 return true

static func book(sim,who,day):
 var s=sim.s
 if phase(s,who) not in ["accepted","booked"] or not Learning.integer(day,s.day,s.day+1):return false
 var a=active(s)
 if a.day==day or (day==s.day and s.time>LAST):return false
 a.step="booked"
 a.day=int(day)
 sim.save()
 return true

static func wait_until(sim,who):
 var s=sim.s
 if phase(s,who)!="booked" or active(s).day!=s.day or s.time>=START:return false
 sim.advance(START-s.time)
 sim.save()
 return true

static func blocked(s,who):
 if phase(s,who)!="booked":return "No date set yet."
 var day=active(s).day
 if day>s.day:return "See you tomorrow at 4 pm."
 if day<s.day or s.time>LAST:return "Missed your date. Pick another day."
 if s.time<START:return "Meet at White Beach from 4 pm."
 return ""

static func finish(sim,who,choice,at_beach,frame=0):
 if not at_beach is bool or not at_beach or blocked(sim.s,who)!="":return false
 if not Learning.integer(choice,0,1) or not Learning.integer(frame,0,2):return false
 var id=int(who)
 var option=int(choice)
 var say=Lines.get_date(id).paths[option].say
 var data=_read(sim.s)
 data.active.step="decide"
 data.active.choice=option
 data.active.frame=int(frame)
 # A later date may take a different path. Only the first earns points and
 # owns the photo in the album, even after going back to being friends.
 if not data.memories.has(str(id)):
  data.memories[str(id)]={"day":sim.s.day,"choice":option,"frame":int(frame)}
  sim.reward(id,3)
 sim.advance(MINUTES)
 sim.Daily.benefit(sim,{"fun":24,"social":34})
 sim.event("I went on a date with %s at White Sand Beach."%sim.PEOPLE[id])
 sim.Lights.Bonds.record(sim,id,"romance","At White Beach · "+say[0],3)
 Learning.lock_in(sim,"first-date-%d-%d"%[id,option],say[0],say[1])
 sim.save()
 return true

static func decide(sim,who,together):
 if not together is bool:return false
 var step=phase(sim.s,who)
 var data=_read(sim.s)
 if together:
  if step!="decide":return false
  data.active.step="dating"
  LifePath.read(sim.s).partner="dating"
  sim.event("%s and I started dating."%sim.PEOPLE[int(who)])
 else:
  if step not in ["accepted","booked","decide","dating"]:return false
  if step=="dating" and household(sim.s)!="":return false
  data.friends[str(int(who))]=sim.s.day
  data.active={}
  if step=="dating":
   LifePath.read(sim.s).partner="single"
   sim.event("%s and I decided to go back to being friends."%sim.PEOPLE[int(who)])
  elif step=="decide":sim.event("%s and I decided to stay friends."%sim.PEOPLE[int(who)])
 sim.Lights.Bonds.dated(sim,int(who),"couple" if together else ("ex" if step=="dating" else "friends"))
 sim.save()
 return true

static func household(s):
 return s.extensions.get("neighborhood",{}).get("family",{}).get("step","")

static func relationship(s):
 return {"living":"Living together","engaged":"Engaged","married":"Married"}.get(household(s),"Dating")

# FriendBook and FriendStory already validate the underlying visits and gifts.
static func _kept(s,key):
 if not key is String or not key.is_valid_int() or key!=str(int(key)) or not _adult(int(key)):return 0
 return Stories.record(s,int(key)).get("kept",0)

static func _photo(record):
 return Learning.integer(record.get("choice"),0,1) and Learning.integer(record.get("frame"),0,2)

static func _valid_active(s,data):
 var a=data.active
 if a.is_empty():return true
 if not _adult(a.get("who")) or a.get("step") not in ["accepted","booked","decide","dating"]:return false
 var id=str(int(a.who))
 if not _unrelated(s,a.who):return false
 var since=_kept(s,id)
 if since<=0 or not Learning.integer(a.get("asked"),since,s.day) or a.asked<=data.friends.get(id,0):return false
 for day in data.friends.values():
  if day>a.asked:return false
 if not Learning.integer(s.friends.get(id),MIN_BOND,100):return false
 if a.step in ["accepted","booked"]:
  if not Learning.integer(a.get("choice"),-1,-1) or a.has("frame"):return false
  if a.step=="accepted":return Learning.integer(a.get("day"),0,0)
  return Learning.integer(a.get("day"),a.asked,s.day+1)
 return _photo(a) and Learning.integer(a.get("day"),a.asked,s.day) and data.memories.has(id)

static func valid(s):
 var ext=s.get("extensions",{})
 if not ext is Dictionary or not ext.get(LifePath.KEY,{}) is Dictionary:return false
 var dating=ext.get(LifePath.KEY,{}).get("partner")=="dating"
 if not ext.has(KEY):return not dating
 if not Learning.integer(s.get("day"),1,INF):return false
 var data=_read(s)
 if not _profile(s) or not data is Dictionary or not data.get("active") is Dictionary:return false
 if not data.get("friends") is Dictionary or not data.get("memories") is Dictionary:return false
 var a=data.active
 for key in data.friends:
  var kept=_kept(s,key)
  if kept<=0 or not Learning.integer(data.friends[key],kept,s.day):return false
 if not _valid_active(s,data) or dating!=(a.get("step")=="dating"):return false
 for key in data.memories:
  var kept=_kept(s,key)
  var m=data.memories[key]
  if kept<=0 or not m is Dictionary or not _photo(m) or not Learning.integer(m.get("day"),kept,s.day):return false
  # Each photo comes either from this date or from a past relationship
  # that ended before another invitation was possible.
  if data.friends.get(key,0)<m.day:
   if a.get("who")!=int(key) or a.get("step") not in ["decide","dating"] or a.get("day")!=m.day:return false
   if a.get("choice")!=m.choice or a.get("frame")!=m.frame:return false
 return true
