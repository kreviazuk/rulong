extends RefCounted

const Learning=preload("res://scripts/features/learning_book.gd")
const LifePath=preload("res://scripts/features/life_path.gd")
const KEY="dawn"
const LIGHTHOUSE=18
const EMPTY={"stage":0,"birds":3,"choice":-1}
const LINES=[
 ["Our new neighbor leaves before dawn with the same green bag.","New · neighbor · bag"],
 ["I saw him drop this sketch by the tide pools.","Saw · him · pools"],
 ["The striped tower must be on Lighthouse Island.","Striped · tower · island"],
 ["I count gulls here before the boats come in.","Count · gulls · boats"],
 ["I'll sketch the gulls for you.","Sketch · gulls"],
 ["I'll write down today's count.","Write · down · count"]]
const EXPRESSIONS=["bag","sketch","island","dawn","draw","tally"]
const JOURNAL=[
 "Nell gave me a gold bird pin she'd found outside the apartments.",
 "Gus showed me a sketch of a striped tower that my neighbor had dropped.",
 "I worked out where my neighbor goes every morning. Lighthouse Island!",
 "I returned Rowan's pin and found out why he gets up so early.",
 "I drew the gulls for Rowan. He gave me a birdwatching card.",
 "I recorded the gull count for Rowan. He gave me a birdwatching card."]

static func _solo(s):
 var ext=s.get("extensions")
 return ext is Dictionary and LifePath.valid(ext) and LifePath.is_solo(s) and Learning.integer(s.get("day"),1,INF)

static func valid(s):
 var ext=s.get("extensions",{})
 if not ext is Dictionary:return false
 if not ext.has(KEY):return true
 var p=ext[KEY]
 if not _solo(s) or not p is Dictionary or p.size()!=EMPTY.size():return false
 if not Learning.integer(p.get("stage"),0,5) or not Learning.integer(p.get("birds"),3,5):return false
 if not Learning.integer(p.get("choice"),-1,1):return false
 if p.stage==0 and p.birds!=EMPTY.birds:return false
 return (p.stage==5)==(p.choice>=0)

static func read(s):
 var ext=s.get("extensions",{})
 if not ext is Dictionary or not ext.has(KEY) or not valid(s):return EMPTY
 var p=ext[KEY].duplicate()
 for key in EMPTY:p[key]=int(p[key])
 p.make_read_only()
 return p

static func start(sim)->bool:
 return _advance(sim,0)

static func beach(sim)->bool:
 return _advance(sim,1)

static func guess(sim,place:int)->bool:
 return place==LIGHTHOUSE and _advance(sim,2)

static func meet(sim)->bool:
 return _advance(sim,3)

static func finish(sim,count:int,choice:int)->bool:
 return choice in [0,1] and count==read(sim.s).birds and _advance(sim,4,choice)

static func _advance(sim,step:int,choice:int=-1)->bool:
 var s=sim.s
 if sim.source=="blocked" or sim.choosing or not _solo(s) or not valid(s):return false
 var p=read(s).duplicate()
 if p.stage!=step:return false
 # Keep the flock fixed across sleep, retries and reloads, without touching
 # the RNG used by pedestrians or other activities.
 if step==0:
  var seasons=s.extensions.get("seasons",{})
  if not seasons is Dictionary or not Learning.integer(seasons.get("seed",1),1,2147483647):return false
  var rng=RandomNumberGenerator.new()
  rng.seed=int(seasons.get("seed",1))+int(s.day)*1733
  p.birds=rng.randi_range(3,5)
 p.stage+=1
 p.choice=choice
 var before=s.duplicate(true) if sim.local else {}
 var dirty=sim.dirty
 s.extensions[KEY]=p
 var i=step+maxi(0,choice)
 Learning.lock_in(sim,"dawn-"+EXPRESSIONS[i],LINES[i][0],LINES[i][1])
 sim.event(JOURNAL[i])
 sim.save()
 if sim.local and not sim.saved:
  s.merge(before,true)
  sim.dirty=dirty
  return false
 return true
