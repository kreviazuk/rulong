extends RefCounted

const Climate=preload("res://scripts/features/climate.gd")
const COST=15
const EARN=10
const FRIEND=2
static var entries=JSON.parse_string(FileAccess.get_file_as_string("res://data/season_events.json"))

static func record(s):
 return s.extensions.get("seasons",{})

static func album(s):
 return record(s).get("album",{})

static func finished(s):
 return record(s).get("day",0)==s.day

static func events(index):
 var out=[]
 for id in entries:
  if entries[id].season==index:out.append(id)
 return out

# Shuffle the three weekday encounters for each game week without using the
# global RNG. Reopening the calendar or reloading a save keeps the same trip.
static func today(s,day):
 var kind="daily"
 if Climate.weekend(day):kind="festival"
 elif Climate.forecast(day) in ["Light rain","Light snow"]:kind="wet"
 var pool=[]
 for id in events(Climate.season(day)):
  if entries[id].kind==kind:pool.append(id)
 if pool.size()==1:return pool[0]
 if day==1:return "window_blooms"
 var week=(day-1)/7
 var rng=RandomNumberGenerator.new()
 rng.seed=int(record(s).get("seed",1))+week*1093
 pool.sort()
 if week==0:pool.erase("window_blooms")
 for i in range(pool.size()-1,0,-1):
  var j=rng.randi_range(0,i)
  var swap=pool[i]
  pool[i]=pool[j]
  pool[j]=swap
 if week==0:pool.push_front("window_blooms")
 var pick=[0,1,0,2,0][(day-1)%7]
 if (day-1)%7==4:pick=rng.randi_range(0,pool.size()-2)
 return pool[pick]

static func valid(data,day):
 if not data is Dictionary or not data.get("album",{}) is Dictionary:return false
 var seed_value=data.get("seed",1)
 if not (seed_value is int or seed_value is float) or seed_value<1 or seed_value>2147483647 or seed_value!=int(seed_value):return false
 if not data.get("item","") is String or not data.get("last","") is String:return false
 for k in ["day","pending"]:
  var n=data.get(k,0)
  if not (n is int or n is float) or n<0 or n!=int(n) or n>day:return false
 for id in data.get("album",{}):
  if not entries.has(id):return false
  var photo=data.album[id]
  if not photo is Dictionary:return false
  var n=photo.get("first",0)
  if not (n is int or n is float) or n<1 or n!=int(n) or n>day:return false
  var paths=photo.get("paths")
  var last=photo.get("last")
  if not (paths is int or paths is float) or paths<1 or paths>3 or int(paths)!=paths:return false
  if not (last is int or last is float) or last<0 or last>1 or int(last)!=last:return false
  if (int(photo.paths)&(1<<int(photo.last)))==0:return false
 if data.get("day",0)>0 and not data.get("album",{}).has(data.get("last","")):return false
 if data.has("pending")!=data.has("item") or data.has("day")!=data.has("last"):return false
 if data.has("day") and data.day<=0:return false
 if data.has("pending"):
  if data.pending<=data.get("day",0) or not entries.has(data.item):return false
 return true

static func can_play(s,id,replay=false):
 if not entries.has(id):return false
 if replay or id!=today(s,s.day) or finished(s):return album(s).has(id)
 return s.time<=1439-COST

static func choosing(s,id,replay=false):
 if replay:return false
 var d=record(s)
 return d.get("pending",0)==s.day and d.get("item","")==id

static func remember_item(sim,id,replay=false):
 if replay or not can_play(sim.s,id) or id!=today(sim.s,sim.s.day) or finished(sim.s):return
 var d=sim.extension_state("seasons")
 d.pending=sim.s.day
 d.item=id
 sim.save()

# Only the first completion of today's visit advances the clock and writes
# today's diary. Other branches can still be collected through free replays.
static func finish(sim,id,branch,replay=false):
 var s=sim.s
 if branch not in [0,1] or not can_play(s,id,replay):return {}
 var fresh=not replay and id==today(s,s.day) and not finished(s)
 if fresh and not choosing(s,id):return {}
 var d=sim.extension_state("seasons")
 if not d.has("album"):d.album={}
 var photo=d.album.get(id,{"first":s.day,"paths":0})
 var unlocked=(int(photo.paths)&(1<<branch))==0
 photo.paths=int(photo.paths)|(1<<branch)
 photo.last=branch
 d.album[id]=photo
 if fresh:
  d.day=s.day
  d.last=id
  d.erase("pending")
  d.erase("item")
  s.xp+=EARN
  sim.reward(16,FRIEND)
  sim.event(entries[id].choices[branch].diary)
  sim.advance(COST)
 sim.save()
 return {"id":id,"branch":branch,"fresh":fresh,"unlocked":unlocked}

static func count_paths(s):
 var total=0
 for id in album(s):
  if entries.has(id):total+=2 if album(s)[id].paths==3 else 1
 return total
