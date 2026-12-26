extends RefCounted

const LifePath=preload("res://scripts/features/life_path.gd")
const Learning=preload("res://scripts/features/learning_book.gd")
const KEY="dive"
const MINUTES=5
const PER_ZONE=3
const ZONES=[["Coral Garden","Coral Garden"],["Kelp Forest","Kelp Forest"],["Shipwreck Cove","Shipwreck Bay"]]
# Stable photo IDs. The clue describes the animal before its name is revealed.
const ROWS=[
 ["Clownfish","Clownfish","Find the orange one with white stripes.","Look for white stripes on a little orange fish.","I spotted a clownfish in the coral.","I spotted a clownfish among the corals."],
 ["Butterflyfish","Butterflyfish","Find a yellow fish with a black eye stripe.","Find the yellow fish with a dark stripe over its eye.","I got a close-up of a butterflyfish.","I got a close-up of a butterflyfish."],
 ["Starfish","Starfish","Find the pink one with five points.","Look for five pink arms.","I counted five points on a starfish.","I counted five arms on a starfish."],
 ["Sea turtle","Sea Turtle","Find a green swimmer with a patterned shell.","Which green creature has a patterned shell?","I watched a sea turtle glide past.","I saw a sea turtle glide by."],
 ["Octopus","Octopus","Can you spot eight purple arms?","Look for eight purple arms.","I saw an octopus wave an arm.","An octopus waved at me."],
 ["Seahorse","Seahorse","Look for a curled golden tail.","Find a curled golden tail.","I found a seahorse in the kelp.","I found a seahorse in the kelp."],
 ["Ray","Ray","Look for wide wings and a long, thin tail.","Look for broad wings and a long, thin tail.","I saw a blue-gray ray glide past the wreck.","A blue-gray ray glided past the wreck."],
 ["Jellyfish","Jellyfish","Find a pale bell with pink ribbons.","Look for a pale bell with pink ribbons.","I watched a jellyfish drift by.","I watched a jellyfish drift past."],
 ["Crab","Crab","Look for two big red claws.","Find two big red claws.","I took a photo of a bright red crab.","I photographed a bright red crab."]]
const EMPTY={"dates":[0,0,0,0,0,0,0,0,0],"compass":0}
const SAVING="Couldn't save the guide. Check your save and retry."

static func _solo(s):
 var ext=s.get("extensions")
 return ext is Dictionary and LifePath.valid(ext) and LifePath.is_solo(s) and Learning.integer(s.get("day"),1,INF)

static func valid(s)->bool:
 var ext=s.get("extensions",{})
 if not ext is Dictionary:return false
 if not ext.has(KEY):return true
 var book=ext[KEY]
 if not _solo(s) or not book is Dictionary or book.size()!=2:return false
 if not book.get("dates") is Array or book.dates.size()!=ROWS.size():return false
 if not Learning.integer(book.get("compass"),0,s.day):return false
 # Zones can be visited in any order, but each clue follows the previous one.
 for id in ROWS.size():
  var day=book.dates[id]
  if not Learning.integer(day,0,s.day):return false
  if book.compass>0 and (day==0 or day>book.compass):return false
  if day>0 and id%PER_ZONE!=0:
   var previous=book.dates[id-1]
   if previous==0 or day<previous:return false
 return true

static func _read(s):
 return s.get("extensions",{}).get(KEY,EMPTY) if valid(s) else EMPTY

static func count(s)->int:
 var total=0
 for day in _read(s).dates:
  if day>0:total+=1
 return total

static func date(s,id)->int:
 if not Learning.integer(id,0,ROWS.size()-1):return 0
 return int(_read(s).dates[int(id)])

static func found(s,id)->bool:return date(s,id)>0
static func claimed(s)->bool:return _read(s).compass>0

static func target(s,zone)->int:
 if not Learning.integer(zone,0,ZONES.size()-1):return -1
 var dates=_read(s).dates
 var first=int(zone)*PER_ZONE
 for id in range(first,first+PER_ZONE):
  if dates[id]==0:return id
 return -1

static func start_zone(s)->int:
 for zone in ZONES.size():
  if target(s,zone)>=0:return zone
 return ZONES.size()-1

static func _writable(sim):
 return not sim.choosing and sim.source!="blocked" and _solo(sim.s) and valid(sim.s)

static func too_late(s):
 return s.time+MINUTES>1439

static func capture(sim,zone,id)->String:
 if not _writable(sim):return SAVING
 if not Learning.integer(id,0,ROWS.size()-1) or not Learning.integer(zone,0,ZONES.size()-1):return "Pick a dive site and a subject."
 if found(sim.s,id):return "Photo already in the guide."
 if target(sim.s,zone)!=id:return "Check the clue and try another creature."
 if too_late(sim.s):return "Nearly midnight. Take more photos tomorrow."
 return _save(sim,int(id))

static func claim(sim)->String:
 if not _writable(sim):return SAVING
 if claimed(sim.s):return "The brass compass is in your guide."
 if count(sim.s)<ROWS.size():return "Collect nine photos to open the chest."
 return _save(sim,-1)

static func _save(sim,id:int)->String:
 var s=sim.s
 var before=s.duplicate(true) if sim.local else {}
 var dirty=sim.dirty
 var book=_read(s).duplicate(true)
 if id>=0:
  book.dates[id]=int(s.day)
  sim.advance(MINUTES)
  Learning.lock_in(sim,"dive-photo-%d"%id,ROWS[id][4],ROWS[id][5])
 else:
  book.compass=int(s.day)
  sim.event("I found a brass compass in the shipwreck's treasure chest.")
 s.extensions[KEY]=book
 sim.dirty=true
 sim.save()
 if sim.local and not sim.saved:
  s.merge(before,true)
  sim.dirty=dirty
  return SAVING
 return ""
