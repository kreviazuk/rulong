extends RefCounted

const Camp=preload("res://scripts/features/camp_book.gd")
const Patterns=preload("res://scripts/features/stars_patterns.gd")
const Learning=preload("res://scripts/features/learning_book.gd")
const LifePath=preload("res://scripts/features/life_path.gd")
const KEY="stars"
const MINUTES=10
const DUSK=19*60+30
const DAWN=6*60
const SAVING="Couldn't save the star chart. Check your save and retry."

static func site(id)->int:
 if not Learning.integer(id,0,5):return -1
 return Camp.PARK if id<3 else Camp.LIGHT

static func _solo(s):
 var ext=s.get("extensions")
 return ext is Dictionary and LifePath.valid(ext) and LifePath.is_solo(s) and Learning.integer(s.get("day"),1,INF)

static func _friend(who):
 return Learning.integer(who,1,20) and who!=16

# The chronological list keeps the actual first choice even when several
# patterns were traced on the same night. Camp photos can be replaced or
# archived at succession, so only a new discovery needs today's photo.
static func valid(s)->bool:
 var ext=s.get("extensions",{})
 if not ext is Dictionary:return false
 if not ext.has(KEY):return true
 var book=ext[KEY]
 if not _solo(s) or not book is Dictionary or book.size()!=1:return false
 if not book.get("entries") is Array or book.entries.size()>19*6:return false
 var seen={}
 var last={}
 for row in book.entries:
  if not row is Dictionary or row.size()!=3 or not _friend(row.get("who")) or site(row.get("id"))<0:return false
  if not Learning.integer(row.get("day"),last.get("day",1),s.day):return false
  if row.day==last.get("day",0) and (row.who!=last.who or site(row.id)!=site(last.id)):return false
  var key=int(row.who)*6+int(row.id)
  if seen.has(key):return false
  seen[key]=true
  last=row
 return true

static func _entries(s):
 return s.get("extensions",{}).get(KEY,{}).get("entries",[]) if valid(s) else []

static func _copy(row):
 return {"who":int(row.who),"day":int(row.day),"id":int(row.id)}

static func date(s,who,id)->int:
 if not _friend(who) or site(id)<0:return 0
 for row in _entries(s):
  if row.who==who and row.id==id:return int(row.day)
 return 0

static func first(s,id)->Dictionary:
 if site(id)<0:return {}
 for row in _entries(s):
  if row.id==id:return _copy(row)
 return {}

static func count(s)->int:
 var shapes={}
 for row in _entries(s):shapes[int(row.id)]=true
 return shapes.size()

static func friends(s)->Array:
 var people={}
 for row in _entries(s):
  var who=int(row.who)
  if not people.has(who):people[who]=_copy(row)
 return people.values()

static func _clock(s):
 var t=s.get("time")
 return (t is int or t is float) and t>=0 and t<1440

static func night(s)->bool:
 return _clock(s) and (s.time<DAWN or s.time>=DUSK)

static func wait_minutes(s)->int:
 return DUSK-int(s.time) if _clock(s) and not night(s) else 0

static func _ready(sim)->String:
 var s=sim.s
 if sim.choosing or sim.source=="blocked" or not _solo(s) or not _clock(s) or not valid(s):return SAVING
 if Camp.today(s).is_empty():return "Camp with a friend first."
 return ""

static func wait_for_night(sim)->String:
 var error=_ready(sim)
 if error!="":return error
 if night(sim.s):return "The stars are out!"
 return _save(sim,-1)

static func blocked(sim,id)->String:
 var error=_ready(sim)
 if error!="":return error
 var s=sim.s
 var camp=Camp.today(s)
 if site(id)!=camp.site:return "Pick a chart for this island."
 if not night(s):return "Stargazing starts at 19:30."
 if date(s,camp.who,id)>0:return ""
 if s.time<DAWN and s.time+MINUTES>=DAWN:return "Almost dawn. Come back tonight."
 if s.time+MINUTES>1439:return "Almost midnight. Try tomorrow."
 # A successor can make a different camp plan on the handover day.
 for row in _entries(s):
  if row.day==s.day and (row.who!=camp.who or site(row.id)!=camp.site):return "You watched the stars with someone else today."
 return ""

static func finish(sim,id)->String:
 var error=blocked(sim,id)
 if error!="":return error
 var who=Camp.today(sim.s).who
 if date(sim.s,who,id)>0:return ""
 return _save(sim,int(id),who)

static func _save(sim,id:int,who:int=0)->String:
 var s=sim.s
 var before=s.duplicate(true) if sim.local else {}
 var dirty=sim.dirty
 if id<0:
  # Walking can leave a fractional minute on the clock.
  sim.advance(DUSK-s.time)
 else:
  sim.advance(MINUTES)
  var entries=sim.extension_state(KEY).get_or_add("entries",[])
  entries.append({"who":who,"day":int(s.day),"id":id})
  var name=Patterns.NAMES[id]
  var tale=Patterns.TALES[who]
  Learning.lock_in(sim,"stars-shape-%d"%id,Patterns.sentence(id),"I spotted the %s in the night sky."%name[1])
  Learning.lock_in(sim,"stars-tale-%d"%who,tale[0],tale[1])
  sim.event("I found the %s in the stars with %s."%[name[0],sim.PEOPLE[who]])
 sim.save()
 if sim.local and not sim.saved:
  s.merge(before,true)
  sim.dirty=dirty
  return SAVING
 return ""
