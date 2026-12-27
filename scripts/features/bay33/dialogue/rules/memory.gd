extends RefCounted

# A per-resident index into completed 0.32 events, never a transcript. Mutators
# take the caller's working copy. No Desk.open, save, reward or dialogue input.
const KEY="bay33_dialogue"
const CAP=6
const Visits=preload("res://scripts/features/bay33/visitors/rules/book.gd")
const Friends=preload("res://scripts/features/friend_book.gd")
const Num=Friends.Learning
const Camp=preload("res://scripts/features/camp_book.gd")
const Stars=preload("res://scripts/features/stars_book.gd")
const Darts=preload("res://scripts/features/dart_record.gd")
const Pool=preload("res://scripts/features/pool_book.gd")
const Town=preload("res://scripts/features/lights/town_memory.gd")

# One completion per source and day. Several different star patterns may
# be found on one night, so each pattern has its own cursor.
enum { OUTING, SHARED, CAMP, DARTS, POOL, STAR, VISITOR }
const SLOTS=STAR+6+1
const INVITES=[
 ["visit","I came over to your place.","What shall we do next time?"],
 ["wedding","We toasted the happy couple together.","What would you say in a wedding toast?"],
 ["help","You helped me out.","How can I return the favor?"]]
const OUTINGS=[
 ["meal","We had a meal together at Sunset Diner.","What would you order next time?"],
 ["flowers","We arranged flowers together.","Which color would you put in another bouquet?"],
 ["museum","We went to the museum together.","Which painting would you hang at home?"]]
# Sharing a story is not proof the listener took part in it.
const NEWS=[
 ["bowling","that bowling game","How did the last frame go?"],
 ["racing","the race at Pony Club","How did the jumps feel?"],
 ["fishing","that fishing trip","Did the fish put up a fight?"],
 ["travel","your travel stamp","Which place would you visit again?"],
 ["college","starting college","How are your classes going?"],
 ["business","your new business","What do you hope to sell?"],
 ["cottage","the cottage","What color would you paint the door?"],
 ["park","the park vote","What would you love to see there?"],
 ["pottery","the pottery wheel","Was it hard to keep the clay steady?"],
 ["train","the train workshop","How did it feel to drive a train?"],
 ["power","getting the power back on","What did you switch on first?"],
 ["school","the walk to school","What did the kids notice along the way?"]]

static func _state(s):
 if not s is Dictionary or not Num.integer(s.get("day"),1,INF):return false
 var ext=s.get("extensions")
 if not ext is Dictionary or not ext.get("lights",{}) is Dictionary:return false
 if not Friends.LifePath.valid(ext):return false
 var daily=ext.get("daily",{})
 if not daily is Dictionary or not daily.get("archive",[]) is Array:return false
 var archive=daily.get("archive",[])
 return archive.is_empty() or (archive.back() is Dictionary and Num.integer(archive.back().get("day"),1,s.day))

# The conversation passes npc; all event sources and stored keys use PEOPLE.
# Slot 16 is Ruby, never the 16th adult from a compacted directory.
static func resident(s,npc)->int:
 if not _state(s) or not Num.integer(npc,0,19):return -1
 if npc==15 and not Friends.LifePath.has_child(s):return -1
 return int(npc)+1

static func _archive(s):
 return s.extensions.get("daily",{}).get("archive",[])

static func _slot(row):
 if row[1]==VISITOR:return SLOTS-1
 return int(row[1])+int(row[2]) if row[1]==STAR else int(row[1])

static func _id(who,row):
 return "%d-%d-%d-%d"%[who,row[0],row[1],row[2]]

static func _recent(a,b):
 return a[0]>b[0] if a[0]!=b[0] else _slot(a)<_slot(b)

static func _valid_page(page,s,who):
 if not page is Dictionary or page.size()!=2 or not page.get("seen") is Array or not page.get("rows") is Array:return false
 if page.seen.size() not in [SLOTS-1,SLOTS] or page.rows.size()>CAP:return false
 for day in page.seen:
  if not Num.integer(day,0,s.day):return false
 if page.seen[DARTS] and who not in Darts.PARTNERS:return false
 if page.seen[POOL] and who not in Pool.RIVALS:return false
 var last=[]
 var days={}
 for row in page.rows:
  if not row is Array or row.size()!=3 or not Num.integer(row[0],1,s.day):return false
  if not Num.integer(row[1],OUTING,VISITOR):return false
  var limit=[OUTINGS.size(),NEWS.size(),Camp.SITES.size(),1,1,Stars.Patterns.NAMES.size(),INVITES.size()][int(row[1])]
  if not Num.integer(row[2],0,limit-1):return false
  var slot=_slot(row)
  if slot>=page.seen.size() or row[0]>page.seen[slot] or (last and not _recent(last,row)):return false
  if slot!=CAMP and days.has(slot):return false
  days[slot]=true
  last=row
 return true

static func valid(d,s)->bool:
 if not d is Dictionary or not _state(s):return false
 if d.is_empty():return true
 if d.size()!=2 or not Num.integer(d.get("generation"),0,_archive(s).size()):return false
 if not d.get("people") is Dictionary or d.people.size()>19:return false
 for key in d.people:
  if not key is String or not key.is_valid_int() or key!=str(int(key)):return false
  var who=int(key)
  if who<1 or who>20 or who==16 or not _valid_page(d.people[key],s,who):return false
 return true

static func _facts(s,who):
 var rows=[]
 if who==16:return rows
 var ext=s.extensions
 if Friends.valid(s):
  var trip=Friends.record(s,who)
  if trip:rows.append([int(trip.day),OUTING,int(trip.kind)])
 var invite=ext.get("lights",{}).get(Visits.KEY,{})
 if Visits.valid(invite,s) and invite.get("id")==who and invite.choice=="accept":
  rows.append([int(invite.day),VISITOR,Visits.STORIES.find(invite.story)])
 var phone=ext.get("lights",{}).get("phone",{})
 if phone is Dictionary and phone.get("shared") is Dictionary:
  var msg=phone.shared.get(str(who))
  if msg is Array and msg.size()==2 and Num.integer(msg[0],1,s.day) and Num.integer(msg[1],0,Town.LINES.size()-1):
   rows.append([int(msg[0]),SHARED,int(msg[1])])
 for card in Camp.album(s).values():
  if card.who==who:rows.append([card.day,CAMP,card.site-Camp.PARK])
 # The family keeps game records and the star chart, even on handover
 # day. Only subsequent discoveries can be attributed to the new heir.
 var archive=_archive(s)
 var after=0 if archive.is_empty() else int(archive.back().day)
 var darts=Darts.read(s)
 if Darts.valid(darts,s.day) and darts.get("who")==who and darts.played>after:
  rows.append([int(darts.played),DARTS,0])
 if who in Pool.RIVALS and Pool.valid(s):
  var pool=Pool.read(s,Pool.RIVALS.find(who))
  if pool.get("day",0)>after:rows.append([int(pool.day),POOL,0])
 if Stars.valid(s):
  for star in ext.get(Stars.KEY,{}).get("entries",[]):
   if star.who==who and star.day>after:rows.append([int(star.day),STAR,int(star.id)])
 rows.sort_custom(_recent)
 return rows

# Read only from the matching resident's authoritative records. If a rolling
# source has replaced an entry, a stale index can never recreate that story.
# Cursors advance even for overflow, and survive deletion without retaining
# the deleted sentence or the player's message.
static func _page(s,who,d):
 var old=d.get("people",{}).get(str(who),{}) if d.get("generation")==_archive(s).size() else {}
 var seen=[]
 seen.resize(SLOTS)
 seen.fill(0)
 var prior=old.get("seen",seen).duplicate()
 if prior.size()==SLOTS-1:prior.append(0)
 var active={}
 for row in old.get("rows",[]):active[_id(who,row)]=true
 var rows=[]
 for row in _facts(s,who):
  var slot=_slot(row)
  if rows.size()<CAP and (row[0]>prior[slot] or active.has(_id(who,row))):rows.append(row)
  seen[slot]=maxi(seen[slot],row[0])
 for i in SLOTS:seen[i]=maxi(seen[i],int(prior[i]))
 return {"rows":rows,"seen":seen}

static func _read(s):
 return s.extensions.get("lights",{}).get(KEY,{})

static func _put(s,who,page):
 var generation=_archive(s).size()
 var old=_read(s)
 var data=old.duplicate(true) if old.get("generation")==generation else {"generation":generation,"people":{}}
 if page.seen.max()>0:data.people[str(who)]=page
 if data.people.is_empty():data={}
 if not valid(data,s):return false
 if data!=old:s.extensions.get_or_add("lights",{})[KEY]=data
 return true

func sync(s,npc)->bool:
 var who=resident(s,npc)
 if who<0 or not valid(_read(s),s):return false
 return _put(s,who,_page(s,who,_read(s)))

func forget(s,npc,id:String)->bool:
 var who=resident(s,npc)
 if who<0 or not valid(_read(s),s):return false
 var page=_page(s,who,_read(s))
 for i in page.rows.size():
  if _id(who,page.rows[i])==id:
   page.rows.remove_at(i)
   return _put(s,who,page)
 return false

static func _speech(row):
 var n=int(row[2])
 match int(row[1]):
  VISITOR:return INVITES[n]
  OUTING:return OUTINGS[n]
  SHARED:return [NEWS[n][0],"You told me about "+NEWS[n][1]+".",NEWS[n][2]]
  CAMP:return ["camping","We went camping at "+Camp.SITES[Camp.PARK+n][0]+".","What would you cook over the fire next time?"]
  DARTS:return ["darts","We played darts together.","Fancy another round?"]
  POOL:return ["pool","We played pool together.","Want to take the first shot next time?"]
  _:return ["stars","We spotted the "+Stars.Patterns.NAMES[n][0]+" in the stars.","What else could those stars look like?"]

func events(s,npc)->Array[Dictionary]:
 var result:Array[Dictionary]=[]
 var who=resident(s,npc)
 if who<0 or not valid(_read(s),s):return result
 for row in _page(s,who,_read(s)).rows:
  var text=_speech(row)
  result.append({"id":_id(who,row),"who":who,"day":int(row[0]),"topic":text[0],"line":text[1],"reply":text[2]})
 return result
