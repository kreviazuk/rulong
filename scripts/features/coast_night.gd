extends RefCounted

const Lines=preload("res://scripts/features/coast_night_lines.gd")
const Learning=preload("res://scripts/features/learning_book.gd")
const KEY="night_walk"
# Opening minute inclusive, closing minute exclusive. Light previews never
# change the clock used for either checkout or the neighbourhood timetable.
const HOURS={4:[420,1140],10:[480,1200],2:[420,1410],11:[480,1380]}
const NAMES={4:"Bakery",10:"Florist",2:"Market",11:"Diner"}

static func is_open(id,minutes):
 return not HOURS.has(id) or (minutes>=HOURS[id][0] and minutes<HOURS[id][1])

static func clock(minutes):
 return "%02d:%02d"%[int(minutes)/60,int(minutes)%60]

static func closed(g,id:int)->String:
 if not HOURS.has(id) or not g.s.has("time") or g.venues.get("coast")==null:return ""
 if is_open(id,g.s.time) or not g.sim.is_solo():return ""
 var start=HOURS[id][0]
 return NAMES[id]+(" opens at " if g.s.time<start else " is closed. Opens tomorrow at ")+clock(start)

static func current(minutes):
 for i in range(Lines.ROWS.size()-1,-1,-1):
  if minutes>=Lines.ROWS[i].from_min:return i
 return -1

static func read(s):
 return s.extensions.get(KEY,{})

static func valid(data,day):
 if not data is Dictionary or data.size()>Lines.ROWS.size():return false
 for id in data:
  var row=data[id]
  if not row is Dictionary or not row.get("solo") is bool:return false
  if not Learning.integer(row.get("day"),1,day) or not Learning.integer(row.get("pick"),0,1):return false
  if not Lines.ROWS.any(func(entry):return entry.id==id):return false
 return true

static func finish(g,index,pick,solo):
 if index<0 or current(g.s.time)!=index or pick not in [0,1] or not g.sim.is_solo():return false
 var scene=Lines.ROWS[index]
 if read(g.s).has(scene.id):return false
 var option=scene.options[pick]
 var record=g.sim.extension_state(KEY)
 record[scene.id]={"day":g.s.day,"pick":pick,"solo":solo}
 g.sim.event(option.diary)
 g.sim.reward(scene.who,2)
 var key=scene.id+"-"+str(pick)
 if Learning.lock_in(g.sim,key,option.en,option.zh) and Learning.has(g.s,key):
  Learning.review(g.sim,key,solo)
 g.venues.estate.sync(g)
 g.sim.save()
 return true
