extends RefCounted

const KEY="friend_stories"
const Lines=preload("res://scripts/features/friend_story_lines.gd")
const Friends=preload("res://scripts/features/friend_book.gd")
const LifePath=preload("res://scripts/features/life_path.gd")
const Learning=preload("res://scripts/features/learning_book.gd")
const MINUTES=10

static func record(s,who):
 if not Friends.eligible(s,who):return {}
 return s.extensions.get(KEY,{}).get(str(int(who)),{})

static func phase(s,who):
 if not Friends.eligible(s,who):return "locked"
 var r=record(s,who)
 if r.is_empty():
  var visits=Friends.record(s,who)
  if visits.get("visits",0)<2 or (visits.visits==2 and visits.day>=s.day):return "locked"
  var friends=s.get("friends",{})
  if not friends is Dictionary or not Learning.integer(friends.get(str(int(who))),6,100):return "locked"
  return "ready"
 # The original conversation stays available even when another outing
 # replaces the friend's last visit in the separate appointment history.
 if r.choice==-1:return "ready"
 if r.kept>0:return "kept"
 return "update" if s.day>=r.day+2 else "waiting"

static func unread(s,who):
 match phase(s,who):
  "ready":return record(s,who).is_empty()
  "update":return record(s,who).read==0
 return false

static func mark_read(sim,who):
 if not unread(sim.s,who):return false
 var r=record(sim.s,who)
 if r.is_empty():
  var stories=sim.extension_state(KEY)
  stories[str(int(who))]={"opened":sim.s.day,"choice":-1,"day":0,"read":0,"kept":0}
 else:r.read=sim.s.day
 sim.save()
 return true

static func respond(sim,who,choice):
 if not Learning.integer(choice,0,1) or phase(sim.s,who)!="ready":return {}
 var r=record(sim.s,who)
 if r.is_empty():return {}
 var id=int(who)
 var option=int(choice)
 var say=Lines.get_story(id).paths[option].say
 r.choice=option
 r.day=sim.s.day
 var before=sim.greet(id)
 sim.reward(id,2)
 sim.event("I wrote back to %s."%sim.PEOPLE[id])
 var fresh=Learning.lock_in(sim,"friend-story-%d-%d"%[id,option],say[0],say[1])
 sim.save()
 return {"bond":sim.greet(id)-before,"fresh":fresh}

static func collect(sim,who,room):
 if sim.late() or phase(sim.s,who)!="update":return {}
 var r=record(sim.s,who)
 var id=int(who)
 if r.read==0 or room!=Lines.get_story(id).place:return {}
 r.kept=sim.s.day
 var before=sim.greet(id)
 sim.reward(id,2)
 sim.advance(MINUTES)
 sim.event("I met %s and received a keepsake."%sim.PEOPLE[id])
 sim.save()
 return {"bond":sim.greet(id)-before}

static func valid(s):
 if not s.get("extensions",{}).has(KEY):return true
 var stories=s.extensions[KEY]
 if not stories is Dictionary or not LifePath.is_solo(s) or not s.get("friends") is Dictionary:return false
 for key in stories:
  if not key is String or not key.is_valid_int() or key!=str(int(key)) or not Friends.eligible(s,int(key)):return false
  if not Learning.integer(s.friends.get(key,0),0,100):return false
  var r=stories[key]
  if not r is Dictionary or not Learning.integer(r.get("opened"),3,s.day):return false
  var history=Friends.record(s,int(key))
  if history.get("visits",0)<2 or (history.visits==2 and history.day>=r.opened):return false
  if not Learning.integer(r.get("choice"),-1,1):return false
  for field in ["day","read","kept"]:
   if not Learning.integer(r.get(field),0,s.day):return false
  if r.choice==-1:
   if r.day!=0 or r.read!=0 or r.kept!=0:return false
  elif r.day<r.opened:return false
  if r.read!=0 and r.read<r.day+2:return false
  if r.kept!=0 and (r.read==0 or r.kept<r.read):return false
 return true
